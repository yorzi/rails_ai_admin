# frozen_string_literal: true

require "bundler/setup"
require "fileutils"
require "digest"
require "open3"
require "tmpdir"
require "rubygems/installer"
require "rubygems/package"
require_relative "../lib/rails_ai_admin/version"
require_relative "support/disposable_database"

# Upgrade a tagged fixture with a confirmed collection waiting, resume it,
# then boot the old gem on its pre-upgrade snapshot and resume it there too.
root = File.expand_path("..", __dir__)
old = ENV.fetch("RAA_PREVIOUS_GEM")
abort "Expected the published 0.5.0 gem" unless Digest::SHA256.file(old).hexdigest == "196ba3719b7671c2dccc51d424c719aeb727f7aba4db0ff57074a11d52e1d3dd"
version = RailsAiAdmin::VERSION
bundle_path = File.join(root, "vendor/bundle")
install_dir = File.join(bundle_path, "ruby", RbConfig::CONFIG.fetch("ruby_version"))
[ old, File.join(root, "pkg/rails_ai_admin-#{version}.gem") ].each do |package|
  Gem::Installer.at(package, install_dir: install_dir, ignore_dependencies: true, wrappers: false).install
end

postgres = ENV.key?("RAA_UPGRADE_DATABASE_URL")
host = postgres ? "devise_postgres" : "session_sqlite"
archive = IO.popen([ "git", "-C", root, "archive", "v0.5.0:spec_hosts/#{host}" ], "rb", &:read)
abort "Missing v0.5.0 fixture" unless $?.success?
Dir.mktmpdir("raa-upgrade-") do |app|
  _output, status = Open3.capture2e("tar", "-xf", "-", "-C", app, stdin_data: archive, binmode: true)
  abort "Cannot extract the 0.5.0 fixture" unless status.success?
  # The tagged host needs gem versions that today's bundle no longer has. Keep
  # them inside the temporary fixture, including after the snapshot restore.
  if postgres
    gemfile = File.join(app, "Gemfile")
    [
      [ "webmock", "3.41.0", "~> 3.0", "RAA_UPGRADE_WEBMOCK_GEM", "9648ac9f83881790f562130d04cf54d74c4bd5e90740c519535b14da0757ee74" ],
      # WebMock 3 needs hashdiff 1. The tagged Gemfile does not name it.
      [ "hashdiff", "1.3.0", nil, "RAA_UPGRADE_HASHDIFF_GEM", "0b6724b8f3fef3961acc09489b175698ce0b7fd22c9cc5aa559d280cc6b65649" ],
      [ "rails_tool_views", "1.0.2", "1.0.2", "RAA_UPGRADE_TOOL_VIEWS_GEM", "3d169601f62005fff6e510b604e377585edc308b31c92a4df6cc21b3a0789d50" ]
    ].each do |name, release, requirement, variable, sha256|
      published = ENV.fetch(variable) do
        target = File.join(app, "#{name}-#{release}.gem")
        system("curl", "-fsSL", "--retry", "3", "https://rubygems.org/downloads/#{name}-#{release}.gem", "-o", target, exception: true)
        target
      end
      abort "Expected the published #{name} #{release} gem" unless Digest::SHA256.file(published).hexdigest == sha256
      package = Gem::Package.new(published)
      package.extract_files(File.join(app, name))
      File.write(File.join(app, name, "#{name}.gemspec"), package.spec.to_ruby)
      source = File.read(gemfile)
      unless requirement
        File.write(gemfile, %(#{source}gem "#{name}", "#{release}", path: "#{name}"\n))
        next
      end
      declaration = %(gem "#{name}", "#{requirement}")
      abort "Unexpected #{name} dependency in v0.5.0" unless source.include?(declaration)
      File.write(gemfile, source.sub(declaration, %(#{declaration}, path: "#{name}")))
    end
  end
  FileUtils.mkdir_p(File.join(app, "storage"))
  env = { "BUNDLE_GEMFILE" => File.join(app, "Gemfile"), "BUNDLE_PATH" => bundle_path, "BUNDLE_APP_CONFIG" => File.join(app, ".bundle"),
    "RAILS_ENV" => "test", "DATABASE_URL" => nil }
  run = lambda do |*args|
    Bundler.with_unbundled_env { system(env, *args, chdir: app, exception: true) }
  end
  rails = ->(*args) { run.call("bundle", "exec", "rails", *args) }
  probe = ->(step, expected) { rails.call("runner", File.join(__dir__, "support/upgrade_collection_probe.rb"), step, expected) }
  migrate = lambda do
    rails.call("generate", "rails_ai_admin:install", "--skip")
    rails.call("db:migrate")
  end

  snapshot_command = []
  if postgres
    # CI keeps before.dump in the disposable service container so both tools
    # match the server even when the runner ships a different client version.
    if (container = ENV["RAA_UPGRADE_POSTGRES_CONTAINER"])
      snapshot_command = [ "docker", "exec", "--user", "postgres", "--workdir", "/tmp",
        "-e", "PGHOST", "-e", "PGPORT", "-e", "PGUSER", "-e", "PGDATABASE", "-e", "PGPASSWORD", container ]
    end
    databases = %w[RAA_UPGRADE_DATABASE_URL RAA_RESTORE_DATABASE_URL].map { |name| DisposableDatabase.validate!(ENV.fetch(name)) }
    # Use libpq environment variables for the database tools so credentials never appear in argv.
    connections = databases.map do |url|
      uri = URI.parse(url)
      { "PGHOST" => uri.host, "PGPORT" => (uri.port || 5432).to_s, "PGUSER" => uri.user && URI::DEFAULT_PARSER.unescape(uri.user),
        "PGPASSWORD" => uri.password ? URI::DEFAULT_PARSER.unescape(uri.password) : ENV["PGPASSWORD"], "PGDATABASE" => uri.path.delete_prefix("/") }
    end
    abort "Use distinct test database names" if connections.map { |connection| connection.fetch("PGDATABASE") }.uniq.size != 2
    connections.each do |connection|
      objects, status = Open3.capture2(connection, "psql", "-XAt", "-c",
        "SELECT count(*) FROM pg_class WHERE relnamespace = 'public'::regnamespace")
      abort "Use a fresh empty test database" unless status.success? && objects.strip == "0"
    end
    env["RAA_HOST_B_DATABASE_URL"] = databases.first
    env.merge!(connections.first)
  end

  run.call("bundle", "install", "--local")
  if postgres
    rails.call("generate", "ruby_llm:install", "chat:ProductChat", "message:ProductMessage", "--skip-active-storage", "--skip")
    FileUtils.rm_f(File.join(app, "config/initializers/ruby_llm.rb"))
    rails.call("generate", "rails_tool_views:install", "--skip")
    FileUtils.rm_f(File.join(app, "config/initializers/rails_tool_views.rb"))
    rails.call("generate", "rails_ai_admin:assistant", "--skip")
  end
  migrate.call
  rails.call("rails_ai_admin:doctor")
  probe.call("queue", "0.5.0")
  if postgres
    run.call(*snapshot_command, "pg_dump", "-Fc", "-f", "before.dump")
  else
    run.call("sqlite3", "storage/host.sqlite3", ".backup before.sqlite3")
  end

  pin = File.join(app, "Gemfile")
  original = File.read(pin)
  abort "Unexpected fixture pin" unless original.include?('gem "rails_ai_admin", "0.5.0"')
  File.write(pin, original.sub('gem "rails_ai_admin", "0.5.0"', %(gem "rails_ai_admin", "#{version}")))
  run.call("bundle", "install", "--local")
  rails.call("generate", "rails_ai_admin:assistant", "--skip") if postgres
  2.times { migrate.call }
  rails.call("rails_ai_admin:doctor")
  probe.call("resume", version)

  if postgres
    env["RAA_HOST_B_DATABASE_URL"] = databases.last
    env.merge!(connections.last)
    run.call(*snapshot_command, "pg_restore", "--exit-on-error", "-d", env.fetch("PGDATABASE"), "before.dump")
  else
    run.call("sqlite3", "storage/host.sqlite3", ".restore before.sqlite3")
  end
  File.write(pin, original)
  run.call("bundle", "install", "--local")
  probe.call("resume", "0.5.0")
  puts "Packaged #{host} upgrade and snapshot restore passed (0.5.0 -> #{version} -> 0.5.0)"
end
