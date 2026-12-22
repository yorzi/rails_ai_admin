# frozen_string_literal: true

# Runs once per build, after Jekyll reads the site.
#
# - docs_unreleased is true for the /next/ build, and for an unversioned build
#   while _config.yml says `released: false`. Pages use it to show the install
#   command for the default branch. A build of a release tag is never
#   unreleased, even when that tag forgot to set `released: true`.
# - A tagged build takes `version` from _data/versions.yml, which
#   bin/prepare_versions.rb fills in from the tag, so a tag that forgot to bump
#   `version` still shows the right install command.
# - An absolute canonical_url on this site becomes a path, so the theme adds
#   this build's base path (/next/, /v1/) and the page stays in its own
#   build's llms.txt and sitemap.
# - llms.txt names the documented version, and links to the site's /api/
#   point at this build's API reference.
# - The home page's install command names a version only for a prerelease.
Jekyll::Hooks.register :site, :post_read, priority: :high do |site|
  versions = site.data['versions'].is_a?(Hash) ? site.data['versions'] : {}
  current = versions['current'].to_s
  if current.empty?
    site.config['docs_unreleased'] = site.config['released'] == false
  else
    site.config['docs_unreleased'] = ['next', 'Next (unreleased)'].include?(current)
    release = versions['release'].to_s
    site.config['version'] = release unless release.empty? || site.config['docs_unreleased']
  end

  # Tagged guides always install their own release. On /next/ prefer the
  # newest published package, never the development version of the checkout.
  install = site.config.fetch('version')
  if site.config['docs_unreleased']
    published = [versions['release'], site.config['preview_version']].compact.reject(&:empty?)
    install = published.max_by { |version| Gem::Version.new(version) } || install
  end
  site.config['install_version'] = install
  site.config['awaiting_1_0'] = Gem::Version.new(install) < Gem::Version.new('1.0.0')
  # RubyGems skips prereleases unless one is named, so only they need a version.
  command = 'bundle add rails_ai_admin'
  command += %( --version "#{install}") if Gem::Version.new(install).prerelease?
  site.pages.each { |page| page.data['hero']['install'] = command if page.data.dig('hero', 'install') }

  origin = site.config['url'].to_s.delete_suffix('/')
  base = site.config['baseurl'].to_s.delete_suffix('/')
  root = "#{origin}#{versions.fetch('base', base).to_s.delete_suffix('/')}"
  unless origin.empty?
    (site.pages + site.collections.values.flat_map(&:docs)).each do |page|
      canonical = page.data['canonical_url']
      next unless canonical.is_a?(String) && canonical.start_with?("#{root}/")

      page.data['canonical_url'] = canonical.delete_prefix(root)
    end
  end

  llms = site.config.dig('jekyll_vitepress', 'llms')
  next unless llms.is_a?(Hash)

  label = if current.empty?
            site.config['version']
          elsif current == 'next'
            'Next (unreleased)'
          else
            current
          end
  llms['description'] = "Developer documentation for #{site.config['title']} #{label}."
  llms['details'] = llms['details'].to_s.gsub("#{root}/api/", "#{origin}#{base}/api/") unless origin.empty?
end
