# frozen_string_literal: true

module RailsAiAdmin
  # Declares host adapters as names so development reload resolves fresh classes.
  class Configuration
    INTERNAL_PATH = /\A\/(?:[a-zA-Z0-9_-]+\/)*[a-zA-Z0-9_-]*\z/.freeze
    # Gems an opt-in feature needs in the host's own Gemfile. The gemspec does
    # not depend on them, so a conventional install pulls no AI code; boot
    # enforces the supported range instead (RAA-026).
    OPTIONAL_GEMS = {
      "rails_tool_views" => { constant: "::RailsToolViews::VERSION", requirement: [ ">= 1.0.2", "< 1.2" ].freeze }.freeze,
      "ruby_llm" => { constant: "::RubyLLM::VERSION", requirement: [ ">= 2.2.0", "< 3" ].freeze }.freeze
    }.freeze

    # Nil when the loaded version of an optional gem is supported, otherwise a
    # message naming the feature, the range and what is loaded.
    def self.optional_gem_problem(name, feature, version: OPTIONAL_GEMS.fetch(name).fetch(:constant).safe_constantize)
      requirement = Gem::Requirement.new(*OPTIONAL_GEMS.fetch(name).fetch(:requirement))
      return if version && requirement.satisfied_by?(Gem::Version.new(version))
      "#{feature} needs #{name} #{requirement} in the host Gemfile (#{version ? "#{version} is loaded" : 'it is not loaded'})"
    end

    attr_accessor :context_adapter, :authorization_adapter, :resources, :title, :intent_ttl,
      # How long a proposal waits for another reviewer. intent_ttl bounds only
      # what its own author confirms (ADR 0026).
      :approval_ttl,
      :quality_rules, :work_handlers, :outbox_auto_dispatch, :collection_auto_dispatch, :field_types, :authentication_path,
      # Opt-in rails_tool_views review Surfaces. The host loads rails_tool_views
      # and owns its global configuration; the admin never changes it.
      :surfaces,
      # Opt-in admin Chat. The host loads ruby_llm and names an adapter that
      # builds a RubyLLM::Context per admin Context; global RubyLLM settings
      # are never read for credentials or changed.
      :assistant, :assistant_adapter, :assistant_model, :assistant_provider, :assistant_protocol,
      # Up to three models RubyLLM tries in order when the assistant_model
      # request fails with a rate limit, overload, server or connection error.
      :assistant_fallback_models,
      # Ask the provider to cache the instructions and tool definitions every
      # request repeats (true by default). Anthropic-style providers then bill
      # repeated input at their cache-read price; OpenAI caches on its own.
      :assistant_prompt_caching,
      # Messages one actor may send the assistant in any 24 hours; nil removes
      # the limit. Each message can cost several provider calls.
      :assistant_daily_message_limit,
      # Spend per actor and tenant in any 24 hours, from RubyLLM's usage
      # ledger: every token bucket together, and the known cost in US dollars.
      # nil (the default) sets no limit.
      :assistant_daily_token_limit, :assistant_daily_cost_limit,
      # How long a conversation is kept after its last message; nil (the
      # default) keeps conversations until a person archives them and the host
      # deletes them. rails_ai_admin:assistant:prune applies it.
      :assistant_retention,
      # Stream replies into the transcript (true by default); turn off for a
      # provider endpoint that cannot stream.
      :assistant_streaming,
      # :model shows the host model's validation messages for writable fields;
      # :generic shows "is invalid" for each, for hosts whose messages may
      # carry values an editor should not see (RAA-011).
      :validation_messages,
      # Optional short header badge such as "Staging" (RAA-024); none by default.
      :environment_label,
      # Active Job queue for collection, outbox and assistant jobs (RAA-020).
      # Workers with explicit queue lists must include it.
      :queue_name,
      # Most rows one CSV export may contain (1..100,000). A larger list asks
      # the person to narrow it first.
      :export_limit,
      # Most data rows one CSV import may contain (1..5,000). Each row is its
      # own synchronous create.
      :import_limit,
      # Maximum targets in an asynchronous collection operation or bulk change
      # (100..10,000), and items processed per worker job chunk (10..100).
      :async_bulk_limit, :async_bulk_chunk_size,
      # Opt-in MCP server for outside agents; requires the assistant setup.
      :mcp,
      # Header identity (all optional). actor_label names a public method of
      # the actor, such as :email_address, whose text is shown to that person.
      # sign_out_path is the host's sign-out route and sign_out_method its verb.
      :actor_label, :sign_out_path, :sign_out_method

    attr_accessor :recipe_events, :recipe_daily_token_limit, :recipe_daily_cost_limit

    def initialize
      @recipe_events = []
      @recipe_daily_token_limit = 20_000
      @recipe_daily_cost_limit = BigDecimal("1.0")
      @authentication_path = nil
      @context_adapter = nil
      @authorization_adapter = "RailsAiAdmin::Authorization::Adapter"
      @resources = []
      @quality_rules = []
      @title = "Administration"
      @intent_ttl = 15.minutes
      @approval_ttl = 7.days
      @work_handlers = {}
      @outbox_auto_dispatch = false
      @collection_auto_dispatch = false
      @field_types = {}
      @surfaces = false
      @queue_name = "rails_ai_admin"
      @validation_messages = :model
      @assistant = false
      @assistant_adapter = nil
      @assistant_model = nil
      @assistant_provider = nil
      @assistant_protocol = nil
      @assistant_fallback_models = []
      @assistant_prompt_caching = true
      @assistant_daily_message_limit = 100
      @assistant_daily_token_limit = nil
      @assistant_daily_cost_limit = nil
      @assistant_retention = nil
      @assistant_streaming = true
      @export_limit = 10_000
      @import_limit = 500
      @async_bulk_limit = 1_000
      @async_bulk_chunk_size = 50
      @mcp = false
      @actor_label = nil
      @sign_out_path = nil
      @sign_out_method = :delete
    end

    # A proposal its author confirms expires with the form; one that waits for
    # another person gets the longer approval window.
    def proposal_ttl(approval_mode) = approval_mode.to_s == "self" ? intent_ttl : approval_ttl

    CONSTANT_NAME = /\A[A-Z]\w*(?:::[A-Z]\w*)*\z/.freeze
    # Validates and freezes the boot configuration without reading domain tables.
    def finalize!
      return self if frozen?
      unless context_adapter.nil? || context_adapter.is_a?(String) && context_adapter.match?(CONSTANT_NAME)
        raise ConfigurationError, "Adapters must be constant name strings"
      end
      unless authorization_adapter.is_a?(String) && authorization_adapter.match?(CONSTANT_NAME)
        raise ConfigurationError, "Adapters must be constant name strings"
      end
      unless resources.is_a?(Array) && resources.all? { |name| name.is_a?(String) && name.match?(CONSTANT_NAME) }
        raise ConfigurationError, "resources must contain constant name strings"
      end
      unless quality_rules.is_a?(Array) && quality_rules.all? { |name| name.is_a?(String) && name.match?(CONSTANT_NAME) }
        raise ConfigurationError, "quality_rules must contain constant name strings"
      end
      unless title.is_a?(String) && title.valid_encoding? && title.length.between?(1, 120) && !title.match?(/[[:cntrl:]]/)
        raise ConfigurationError, "title must be 1 to 120 characters of plain text"
      end
      raise ConfigurationError, "intent_ttl must be between 60 and 3600 seconds" unless (intent_ttl.is_a?(Numeric) || intent_ttl.is_a?(ActiveSupport::Duration)) && (60..3600).cover?(intent_ttl)
      raise ConfigurationError, "approval_ttl must be between 60 seconds and 30 days" unless (approval_ttl.is_a?(Numeric) || approval_ttl.is_a?(ActiveSupport::Duration)) && (60..30.days.to_i).cover?(approval_ttl)
      unless work_handlers.is_a?(Hash) && work_handlers.all? { |kind, name| kind.is_a?(String) && kind.match?(/\A[a-z][a-z0-9_.-]{0,99}\z/) && name.is_a?(String) && name.match?(CONSTANT_NAME) } && [ true, false ].include?(outbox_auto_dispatch)
        raise ConfigurationError, "work_handlers needs stable string keys/class names and outbox_auto_dispatch must be boolean"
      end
      raise ConfigurationError, "collection_auto_dispatch must be boolean" unless [ true, false ].include?(collection_auto_dispatch)
      raise ConfigurationError, "surfaces must be boolean" unless [ true, false ].include?(surfaces)
      unless environment_label.nil? || environment_label.is_a?(String) && environment_label.valid_encoding? && environment_label.length.between?(1, 40) && !environment_label.match?(/[[:cntrl:]]/)
        raise ConfigurationError, "environment_label must be nil or 1 to 40 characters of plain text"
      end
      environment_label&.freeze
      raise ConfigurationError, "validation_messages must be :model or :generic" unless %i[model generic].include?(validation_messages)
      raise ConfigurationError, "export_limit must be an Integer from 1 to 100000" unless export_limit.is_a?(Integer) && export_limit.between?(1, 100_000)
      raise ConfigurationError, "import_limit must be an Integer from 1 to 5000" unless import_limit.is_a?(Integer) && import_limit.between?(1, 5_000)
      raise ConfigurationError, "async_bulk_limit must be an Integer from 100 to 10000" unless async_bulk_limit.is_a?(Integer) && async_bulk_limit.between?(100, 10_000)
      raise ConfigurationError, "async_bulk_chunk_size must be an Integer from 10 to 100" unless async_bulk_chunk_size.is_a?(Integer) && async_bulk_chunk_size.between?(10, 100)
      unless (queue_name.is_a?(String) || queue_name.is_a?(Symbol)) && queue_name.to_s.match?(/\A[A-Za-z0-9][A-Za-z0-9_.:-]{0,63}\z/)
        raise ConfigurationError, "queue_name must be a short queue name"
      end
      self.queue_name = queue_name.to_s.freeze
      if surfaces && !defined?(::RailsToolViews::Engine)
        raise ConfigurationError, "surfaces requires the host to load rails_tool_views (add it to the Gemfile and run its installer)"
      end
      if surfaces && (problem = self.class.optional_gem_problem("rails_tool_views", "surfaces"))
        raise ConfigurationError, problem
      end
      if surfaces && (problem = surfaces_parent_controller_problem)
        raise ConfigurationError, problem
      end
      unless recipe_events.is_a?(Array) && recipe_events.all? { |name| name.is_a?(String) && name.match?(/\A[a-z][a-z0-9_.-]{0,99}\z/) }
        raise ConfigurationError, "recipe_events must contain stable event names"
      end
      unless recipe_daily_token_limit.is_a?(Integer) && recipe_daily_token_limit.positive? && cost_limit?(recipe_daily_cost_limit)
        raise ConfigurationError, "Recipe token and cost limits must both be positive"
      end
      recipe_events.each(&:freeze).freeze
      validate_assistant!
      raise ConfigurationError, "mcp must be boolean" unless [ true, false ].include?(mcp)
      raise ConfigurationError, "assistant_streaming must be boolean" unless [ true, false ].include?(assistant_streaming)
      raise ConfigurationError, "mcp requires config.assistant (its tables, ruby_llm and resolve_job)" if mcp && !assistant
      unless authentication_path.nil? || authentication_path.is_a?(String) && authentication_path.valid_encoding? && authentication_path.ascii_only? && authentication_path.match?(INTERNAL_PATH)
        raise ConfigurationError, "authentication_path must be a fixed internal path without query or fragment"
      end
      authentication_path&.freeze
      unless sign_out_path.nil? || sign_out_path.is_a?(String) && sign_out_path.valid_encoding? && sign_out_path.ascii_only? && sign_out_path.match?(INTERNAL_PATH)
        raise ConfigurationError, "sign_out_path must be a fixed internal path without query or fragment"
      end
      sign_out_path&.freeze
      raise ConfigurationError, "sign_out_method must be :delete, :post or :get" unless %i[delete post get].include?(sign_out_method)
      unless actor_label.nil? || (actor_label.is_a?(Symbol) || actor_label.is_a?(String)) && actor_label.to_s.match?(/\A[a-z_][a-zA-Z0-9_]{0,63}\z/)
        raise ConfigurationError, "actor_label must be nil or the name of a method on the actor"
      end
      self.actor_label = actor_label.to_sym if actor_label
      Fields::Registry.new(field_types).validate!
      field_types.each { |key, name| key.freeze; name.freeze }
      field_types.freeze
      work_handlers.each { |kind, name| kind.freeze; name.freeze }
      work_handlers.freeze
      quality_rules.each(&:freeze).freeze
      resources.each(&:freeze)
      resources.freeze
      title.freeze
      context_adapter&.freeze
      authorization_adapter.freeze
      [ assistant_adapter, assistant_model, assistant_provider, assistant_protocol ].each { |value| value&.freeze }
      assistant_fallback_models.each(&:freeze).freeze
      freeze
    end

    # rails_tool_views' own controller inherits its parent_controller when the
    # host eager loads; a missing "::ApplicationController" (an API-only or
    # minimal host) would otherwise fail production boot with a bare NameError
    # (RAA-009, DEP-010). Returns nil when the parent resolves.
    def surfaces_parent_controller_problem
      return unless defined?(::RailsToolViews) && ::RailsToolViews.respond_to?(:configuration)
      name = ::RailsToolViews.configuration.parent_controller.to_s
      parent = name.safe_constantize
      return if parent.is_a?(Class) && parent <= ::ActionController::Base
      "surfaces needs rails_tool_views' parent_controller (#{name.inspect}) to name an ActionController::Base subclass. " \
        "Add that controller, or set config.parent_controller in your RailsToolViews.configure block."
    end

    private

    def cost_limit?(value)
      (value.is_a?(Integer) || value.is_a?(BigDecimal) || value.is_a?(Rational) || value.is_a?(Float) && value.finite?) &&
        value.positive? && value <= 1_000_000
    end

    PROVIDER_NAME = /\A[a-z][a-z0-9_]{0,39}\z/
    MODEL_ID = %r{\A[A-Za-z0-9][A-Za-z0-9._:/-]{0,99}\z}

    def validate_assistant!
      raise ConfigurationError, "assistant must be boolean" unless [ true, false ].include?(assistant)
      models = assistant_fallback_models
      unless models.is_a?(Array) && models.all? { |id| id.is_a?(String) }
        raise ConfigurationError, "assistant_fallback_models must list at most three other model ids"
      end
      return unless assistant
      unless defined?(::RubyLLM::Railtie)
        raise ConfigurationError, "assistant requires the host to load ruby_llm (add it to the Gemfile)"
      end
      if (problem = self.class.optional_gem_problem("ruby_llm", "assistant"))
        raise ConfigurationError, problem
      end
      unless assistant_adapter.is_a?(String) && assistant_adapter.match?(CONSTANT_NAME)
        raise ConfigurationError, "assistant_adapter must be a constant name string"
      end
      unless assistant_model.is_a?(String) && assistant_model.match?(MODEL_ID)
        raise ConfigurationError, "assistant_model must name one model"
      end
      raise ConfigurationError, "assistant_prompt_caching must be boolean" unless [ true, false ].include?(assistant_prompt_caching)
      unless models.size <= 3 && models.all? { |id| id.match?(MODEL_ID) } &&
          models.uniq.size == models.size && !models.include?(assistant_model)
        raise ConfigurationError, "assistant_fallback_models must list at most three other model ids"
      end
      unless assistant_daily_message_limit.nil? || assistant_daily_message_limit.is_a?(Integer) && assistant_daily_message_limit.between?(1, 100_000)
        raise ConfigurationError, "assistant_daily_message_limit must be nil or a whole number from 1 to 100000"
      end
      unless assistant_daily_token_limit.nil? || assistant_daily_token_limit.is_a?(Integer) && assistant_daily_token_limit.between?(1, 10_000_000_000)
        raise ConfigurationError, "assistant_daily_token_limit must be nil or a whole number from 1 to 10000000000"
      end
      unless assistant_daily_cost_limit.nil? || cost_limit?(assistant_daily_cost_limit)
        raise ConfigurationError, "assistant_daily_cost_limit must be nil or an amount in US dollars above 0 and up to 1000000"
      end
      unless assistant_daily_cost_limit.nil?
        limit = assistant_daily_cost_limit.is_a?(Rational) ? BigDecimal(assistant_daily_cost_limit, 16) : BigDecimal(assistant_daily_cost_limit.to_s)
        self.assistant_daily_cost_limit = limit.freeze
      end
      unless assistant_retention.nil? || assistant_retention.is_a?(ActiveSupport::Duration) && assistant_retention.between?(1.day, 3660.days)
        raise ConfigurationError, "assistant_retention must be nil or a duration from 1 day to 10 years, such as 90.days"
      end
      [ assistant_provider, assistant_protocol ].each do |value|
        raise ConfigurationError, "assistant_provider and assistant_protocol must be short lowercase names" unless value.nil? || value.is_a?(String) && value.match?(PROVIDER_NAME)
      end
    end
  end
end
