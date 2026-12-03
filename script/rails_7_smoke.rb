# frozen_string_literal: true

require "bundler/setup"
require "fileutils"
require "rubygems/installer"
require_relative "support/disposable_database"
require_relative "../lib/rails_ai_admin/version"
require "tmpdir"

# Run through gemfiles/rails_7.gemfile to exercise the conventional engine
# without pulling in optional Rails-version-specific assistant integrations.
root = File.expand_path("..", __dir__)
package = File.join(root, "pkg/rails_ai_admin-#{RailsAiAdmin::VERSION}.gem")
Gem::Installer.at(package, install_dir: Bundler.bundle_path.to_s, ignore_dependencies: true, wrappers: false).install
Dir.mktmpdir("raa-rails7-") do |host|
  FileUtils.cp_r("#{root}/spec_hosts/session_sqlite/.", host)
  FileUtils.mkdir_p(File.join(host, "storage"))
  gemfile = File.join(host, "Gemfile")
  File.write(gemfile, File.read(File.join(root, "gemfiles/rails_7.gemfile")).sub('path: ".."', RailsAiAdmin::VERSION.inspect))
  env = { "RAILS_ENV" => "test", "BUNDLE_APP_CONFIG" => File.join(host, ".bundle"), "BUNDLE_FROZEN" => "false",
    "DATABASE_URL" => ENV["RAA_HOST_DATABASE_URL"] && DisposableDatabase.validate!(ENV.fetch("RAA_HOST_DATABASE_URL")), "BUNDLE_GEMFILE" => gemfile, "BUNDLE_PATH" => Bundler.bundle_path.to_s.delete_suffix("/#{Bundler.ruby_scope}") }
  Bundler.with_unbundled_env do
    system(env, "bundle", "install", "--local", chdir: host, exception: true)
    run = ->(*args) { system(env, "bundle", "exec", *args, chdir: host, exception: true) }
    run.call("rails", "generate", "rails_ai_admin:install", "--skip")
    run.call("rails", "db:migrate")
    run.call("rails", "zeitwerk:check")
    run.call("rails", "rails_ai_admin:doctor")
    run.call("rails", "runner", <<~'RUBY')
      events = []
      ActiveRecord::Base.transaction do
        RailsAiAdmin.after_commit { events << :committed }
        ActiveRecord::Base.transaction(requires_new: true) do
          RailsAiAdmin.after_commit { events << :rolled_back }
          raise ActiveRecord::Rollback
        end
        raise "Callback ran before commit" unless events.empty?
      end
      raise "Unexpected transaction callbacks" unless events == [ :committed ]
    RUBY
    run.call("ruby", "test/acceptance_test.rb")
  end
end
