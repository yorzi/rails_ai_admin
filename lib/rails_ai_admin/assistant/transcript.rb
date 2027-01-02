# frozen_string_literal: true

require "json"

module RailsAiAdmin
  module Assistant
    # Display entries for one chat, rebuilt per request. Stored tool output is
    # never shown as is: record references are re-read through current grants
    # and Surfaces are restored through the admin scope and policy.
    class Transcript
      MESSAGE_LIMIT = 200
      LINK_LIMIT = 20
      # review is set for a bulk change card: its selection, token and size.
      Entry = ::Data.define(:kind, :text, :links, :surface_id, :at, :review)
      BulkReview = ::Data.define(:selection_ref, :token, :records, :resource_label)
      Link = ::Data.define(:resource_key, :id, :label)
      ACTIVITY = {
        "list_resources" => "Listed the available resources",
        "describe_resource" => "Read the fields of %<resource>s",
        "search_records" => "Searched %<resource>s",
        "count_records" => "Counted records in %<resource>s",
        "aggregate_records" => "Calculated totals in %<resource>s",
        "get_record" => "Opened a record in %<resource>s",
        "propose_operation" => "Prepared a review in %<resource>s",
        "propose_change" => "Prepared a review in %<resource>s",
        "propose_bulk_change" => "Prepared one review for several records in %<resource>s",
        "record_history" => "Read a record's history in %<resource>s",
        "list_quality_rules" => "Listed the data quality rules of %<resource>s",
        "run_quality_rule" => "Ran a data quality rule on %<resource>s",
        "preview_csv_import" => "Opened the CSV import review for %<resource>s"
      }.freeze
      # The line for a call whose stored result is an error (RAA-018).
      FAILED_ACTIVITY = {
        "list_resources" => "Tried to list the available resources",
        "describe_resource" => "Tried to read the fields of %<resource>s",
        "search_records" => "Tried to search %<resource>s",
        "count_records" => "Tried to count records in %<resource>s",
        "aggregate_records" => "Tried to calculate totals in %<resource>s",
        "get_record" => "Tried to open a record in %<resource>s",
        "propose_operation" => "Tried to prepare a review in %<resource>s",
        "propose_change" => "Tried to prepare a review in %<resource>s",
        "propose_bulk_change" => "Tried to prepare a review of several records in %<resource>s",
        "record_history" => "Tried to read a record's history in %<resource>s",
        "list_quality_rules" => "Tried to list the data quality rules of %<resource>s",
        "run_quality_rule" => "Tried to run a data quality rule on %<resource>s",
        "preview_csv_import" => "Tried to open a CSV import review for %<resource>s"
      }.freeze
      FAILURE_REASONS = {
        "NOT_FOUND" => "not available", "INVALID_QUERY" => "the request was not valid", "CONFLICT" => "the record changed",
        "VALIDATION_FAILED" => "the input was not valid", "UNAVAILABLE" => "not available",
        "LIMIT_REACHED" => "too many reviews in one reply", "TOO_MANY" => "too many records"
      }.freeze

      def initialize(context, chat)
        @context, @chat = context, chat
      end

      def entries
        continuation_ids = @chat.turns.where(kind: "continuation").where.not(user_message_id: nil).pluck(:user_message_id).to_set
        messages = @chat.messages.where.not(role: "system").includes(:ruby_llm_tool_calls, :ruby_llm_parent_tool_call)
          .reorder(id: :desc).limit(MESSAGE_LIMIT).to_a.reverse
        @results = messages.select { |message| message.role == "tool" && message.ruby_llm_parent_tool_call }
          .to_h { |message| [ message.ruby_llm_parent_tool_call.id, message.content ] }
        persisted = messages.flat_map do |message|
          case message.role
          when "user"
            [ entry(continuation_ids.include?(message.id) ? :continuation : :user, message.content, message) ]
          when "assistant"
            activity = message.ruby_llm_tool_calls.map { |call| entry(:activity, activity_text(call), message) }
            message.content.present? ? activity + [ entry(:assistant, message.content, message) ] : activity
          when "tool" then tool_entries(message)
          else []
          end
        end
        persisted + waiting
      end

      private

      # Saved turns whose human text the worker has not added to the chat yet,
      # so a sent message shows at once instead of after the provider call.
      def waiting
        @chat.turns.where(status: Turn::ACTIVE, user_message_id: nil).reorder(:sequence).map do |turn|
          Entry.new(turn.kind == "continuation" ? :continuation : :user, turn.content, [], nil, turn.created_at, nil)
        end
      end

      def entry(kind, text, message, links: [], surface_id: nil, review: nil)
        Entry.new(kind, text.to_s, links, surface_id, message.created_at, review)
      end

      # Derived from the stored result, so a failed call never reads as done.
      def activity_text(call)
        return "Used a tool" unless ACTIVITY.key?(call.name)
        resource = resource_label(call.arguments.is_a?(Hash) ? call.arguments["resource"] : nil)
        code = result_error(call)
        return format(ACTIVITY.fetch(call.name), resource: resource) unless code
        "#{format(FAILED_ACTIVITY.fetch(call.name), resource: resource)} (#{FAILURE_REASONS.fetch(code, 'not available')})"
      end

      def result_error(call)
        data = JSON.parse(@results.fetch(call.id, nil).to_s)
        data["error"].to_s if data.is_a?(Hash) && data["error"].is_a?(String)
      rescue JSON::ParserError
        nil
      end

      def resource_label(key)
        resource = exposed(key)
        resource ? resource.label : "a resource"
      end

      def exposed(key)
        return unless key.is_a?(String)
        resource = RailsAiAdmin.registry.fetch(key)
        Authorization::Access.new(@context, resource).authorize_assistant!
        resource
      rescue AccessDenied, ConfigurationError, KeyError
        nil
      end

      SURFACE_TOOLS = %w[propose_operation propose_change get_record search_records aggregate_records run_quality_rule].freeze

      def tool_entries(message)
        data = JSON.parse(message.content.to_s)
        return [] unless data.is_a?(Hash)
        if RailsAiAdmin.configuration.surfaces && data["surface"].is_a?(String) && SURFACE_TOOLS.include?(message.ruby_llm_parent_tool_call&.name)
          return [ entry(:surface, nil, message, surface_id: data["surface"]) ]
        end
        if message.ruby_llm_parent_tool_call&.name == "propose_bulk_change" && data["bulk_change"].is_a?(String) && data["selection"].is_a?(String)
          resource = exposed(data["resource"])
          return [] unless resource && data["records"].is_a?(Integer)
          return [ entry(:bulk_review, nil, message, review: BulkReview.new(data["selection"], data["bulk_change"], data["records"], resource.label),
            surface_id: bulk_progress_surface(data["selection"])) ]
        end
        links = record_links(data["resource"], data["records"])
        links.empty? ? [] : [ entry(:records, nil, message, links: links) ]
      rescue JSON::ParserError
        []
      end

      # The progress Surface of the background job a large review queued.
      def bulk_progress_surface(selection_ref)
        return unless RailsAiAdmin.configuration.surfaces
        Integrations::ToolViews.assistant_surface(@context, @chat, "bulk:#{selection_ref}")&.id
      end

      # Only records the actor can still see, labelled through current grants.
      def record_links(key, records)
        resource = exposed(key)
        return [] unless resource && records.is_a?(Array)
        ids = records.first(LINK_LIMIT).filter_map { |record| record["id"] if record.is_a?(Hash) && record["id"].is_a?(String) }
        return [] if ids.empty?
        access = Authorization::Access.new(@context, resource)
        found = access.relation.where(resource.model_class.primary_key => ids).index_by { |record| record.id.to_s }
        ids.filter_map do |id|
          record = found[id]
          next unless record
          access.authorize!(:show, record)
          Link.new(resource.key.to_s, id, access.record_label(record))
        rescue AccessDenied
          nil
        end
      end
    end
  end
end
