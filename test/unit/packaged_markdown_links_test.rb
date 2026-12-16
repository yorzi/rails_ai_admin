# frozen_string_literal: true

require "minitest/autorun"

class PackagedMarkdownLinksTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  LINK = /!?\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)/

  def test_relative_links_in_packaged_markdown_name_packaged_files
    files = Dir.chdir(ROOT) { Gem::Specification.load("rails_ai_admin.gemspec").files }
    missing = files.grep(/\.md\z/i).flat_map do |markdown|
      text = File.read(File.join(ROOT, markdown), encoding: "UTF-8").gsub(/^```.*?^```/m, "")
      text.scan(LINK).flatten.filter_map do |target|
        next if target.match?(/\A[a-z][a-z0-9+.-]*:/i) || target.start_with?("#")

        path = File.expand_path(target.sub(/#.*\z/, ""), File.dirname(File.join(ROOT, markdown))).delete_prefix("#{ROOT}/")
        "#{markdown}: #{target}" unless files.include?(path)
      end
    end

    assert_empty missing, "Relative links in the packaged Markdown name files the gem does not ship"
  end
end
