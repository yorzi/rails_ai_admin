# frozen_string_literal: true

require "test_helper"
require "date"
require "json"

# Providers retire models, and RubyLLM then drops them from its registry. The
# guides, the demo and the packaged host must name models that still answer.
class DocumentedModelsTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  SOURCES = Dir[File.join(ROOT, "docs/site/{index.md,_getting_started,_core_features,_advanced}/**/*.md"),
    File.join(ROOT, "docs/site/index.md"), File.join(ROOT, "README.md"), File.join(ROOT, "bin/demo"),
    File.join(ROOT, "script/demo/demo_config.rb"), File.join(ROOT, "spec_hosts/*/config/initializers/rails_ai_admin.rb")].uniq
  SETTING = /assistant_(?:model|fallback_models)\s*=\s*(.+)$|model:\s*("[^"]+")|RAA_DEMO_MODEL['"],\s*(['"][^'"]+['"])/

  def test_named_models_are_registered_and_not_retired
    registry = JSON.parse(File.read(File.join(Gem::Specification.find_by_name("ruby_llm").full_gem_path, "lib/ruby_llm/models.json")))
      .group_by { |model| model.fetch("id") }
    named = SOURCES.flat_map do |path|
      File.read(path, encoding: "UTF-8").scan(SETTING).flatten.compact.flat_map { |value| value.scan(%r{(?:[a-z]+/)?(?:gpt|claude|gemini|o\d)-[a-z0-9.-]+}) }
        .map { |id| [ id, path.delete_prefix("#{ROOT}/") ] }
    end.uniq
    assert_operator named.size, :>=, 4, "the settings are no longer found in the guides"
    named.each do |id, path|
      entry = Array(registry[id]).find { |model| %w[openai openrouter anthropic gemini].include?(model["provider"]) }
      assert entry, "#{path} names #{id}, which this RubyLLM does not know"
      shutdown = entry.fetch("metadata", {}) || {}
      refute shutdown["shutdown_date"] || shutdown["status"] == "deprecated", "#{path} names #{id}, which its provider is retiring"
    end
  end
end
