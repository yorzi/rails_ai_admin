# frozen_string_literal: true

require "test_helper"
require "support/recorded_provider"

class RecordedToolsTest < Minitest::Test
  Request = Struct.new(:body)

  def request(*tools)
    Request.new(JSON.generate("model" => "test", "messages" => [], "tools" => tools))
  end

  def tool(name, description: "Search records", type: "string")
    { "type" => "function", "function" => { "name" => name, "description" => description,
      "parameters" => { "type" => "object", "properties" => { "query" => { "type" => type } } } } }
  end

  def test_replay_detects_new_parameter_and_description_changes_with_identical_tool_names
    previous = request(tool("search"))
    refute VCR.request_matchers[:llm_shape].matches?(request(tool("search", type: "integer")), previous)
    refute VCR.request_matchers[:llm_shape].matches?(request(tool("search", description: "Find people")), previous)
    refute VCR.request_matchers[:llm_shape].matches?(request(tool("search"), tool("count")), previous)
  end

  def test_tool_order_and_json_key_order_do_not_change_the_contract
    search = tool("search")
    reordered = search.merge("function" => search.fetch("function").to_a.reverse.to_h)
    assert VCR.request_matchers[:llm_shape].matches?(request(tool("count"), reordered), request(search, tool("count")))
  end
end
