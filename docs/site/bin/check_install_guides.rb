# frozen_string_literal: true

# Exercise the current guides as future tagged docs without creating a tag.
require "cgi"
require "tmpdir"
require "yaml"
require "fileutils"

docs = File.expand_path("..", __dir__)
Dir.mktmpdir("raa-docs-") do |tmp|
  source = File.join(tmp, "source")
  output = File.join(tmp, "site")
  system("rsync", "-a", "--exclude=_site", "--exclude=.bundle", "--exclude=.jekyll-cache",
    "--exclude=vendor", "#{docs}/", "#{source}/", exception: true)
  config = File.join(source, "_config.yml")
  settings = YAML.safe_load_file(config)
  checkout = settings.fetch("version")
  published = settings.fetch("published_version")
  versions = File.join(source, "_data/versions.yml")
  FileUtils.mkdir_p(File.dirname(versions))

  [ [ "stable", checkout ], [ "next", published ], [ "next", checkout ] ].uniq.each do |channel, release|
    base = channel == "next" ? "/next" : ""
    FileUtils.cp(File.join(docs, "bin/versions.yml"), versions)
    system("ruby", "bin/prepare_versions.rb", versions, channel, "", "v#{release}", chdir: docs, exception: true)
    system("bundle", "exec", "jekyll", "build", "--quiet", "--source", source, "--config", config,
      "--baseurl", base, "--destination", output, chdir: docs, exception: true)
    read = lambda do |page|
      html = File.read(File.join(output, page, "index.html"))
      # The theme also embeds a source copy of the guide. Check rendered code only.
      html = html[/<h2[^>]*>Upgrade from 0\.5\.0.*?(?=<h2|<\/main>)/m] if page == "upgrading"
      html || abort("Missing direct upgrade section")
    end
    [ ".", "getting-started", "quickstart", "whats-new-in-1-0", "upgrading" ].each do |page|
      codes = read.call(page).scan(/<code\b[^>]*>(.*?)<\/code>/m).flatten
      text = CGI.unescapeHTML(codes.join("\n").gsub(/<[^>]+>/, ""))
      pins = text.scan(/gem "rails_ai_admin", "([^"]+)"/).flatten
      abort "#{channel} #{page}: expected only #{release}, found #{pins.inspect}" unless pins == [ release ]
    end
    if channel == "next"
      abort "Missing checkout package" unless read.call("getting-started").include?("pkg/rails_ai_admin-#{checkout}.gem")
    end
    puts "#{channel} with stable #{release}: installation guides agree on #{release}"
  end
end
