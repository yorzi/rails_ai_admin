# frozen_string_literal: true

require "test_helper"
require "support/application"
require "support/assistant"
require "minitest/mock"

class RecipesTest < ActionDispatch::IntegrationTest
  self.use_transactional_tests = false
  include DatabaseHelpers
  include ContextHelpers
  include AssistantHelpers
  include ActiveJob::TestHelper

  class Adjust < RailsAiAdmin::Operation
    approval_mode :separate_actor
    input { integer :points, required: true }
    def preflight(_context, _record, input) = { points: input.fetch("points") }
    def perform(context, record, input)
      record.update!(points: input.fetch("points"))
      RailsAiAdmin::Recipes.emit("customer.changed", tenant_ref: context.tenant_ref, dedup_key: "recursive")
      success(record)
    end
  end

  class Picky < RailsAiAdmin::Operation
    approval_mode :separate_actor
    input { integer :points, required: true }
    def preflight(_context, _record, _input) = raise("host rule refused the proposal")
    def perform(_context, record, _input) = success(record)
  end

  class Resource < TestResource
    model "Customer"
    key :recipe_customers
    title :name
    fields do
      id :id
      text :name
      integer :points
    end
    operation :adjust, handler: "RecipesTest::Adjust"
    operation :bulk_adjust, handler: "RecipesTest::Adjust", scope: :collection, approval: :separate_actor
    operation :picky, handler: "RecipesTest::Picky"
  end

  class BlankPoints < RailsAiAdmin::QualityRule
    key :no_points
    resource :recipe_customers
    description "Customers without points"
    def detect(_context, relation)
      relation.where(points: 0).order(:id).pluck(:id).map { |id| RailsAiAdmin::Quality::Finding.new(id.to_s, [ id ], "No points", %i[name points]) }
    end
  end

  class Resolver < TestContext
    class_attribute :revoked
    def resolve_job(actor_ref:, tenant_ref:, security_version:)
      return if actor_ref == revoked
      RailsAiAdmin::Context.new(actor: TestActor.new(actor_ref.split(":").last.to_i),
        tenant: TestTenant.new(tenant_ref.split(":").last.to_i), security_version: "1")
    end
  end

  class Policy < TestPolicy
    class_attribute :audit, default: true
    def view_audit_log?(**) = audit
    def read_operation_receipt?(**) = true
    def run_quality_rule?(**) = true
    def assistant?(**) = true
    def run_recipe?(**) = true
    def view_tasks?(**) = true
    def select_records?(**) = true
    def operation_fields(**) = [ :points ]
    def approve_operation?(context:, **) = context.actor.id == 2
    def allowed?(context:, action:, **) = %i[adjust bulk_adjust picky].include?(action) || super
  end

  def setup
    reset_database
    Resolver.revoked = nil
    Policy.audit = true
    @config = RailsAiAdmin::Configuration.new
    @config.context_adapter = "RecipesTest::Resolver"
    @config.authorization_adapter = "RecipesTest::Policy"
    @config.recipe_events = [ "customer.changed" ]
    @config.resources = %w[RecipesTest::Resource]
    @registry = RailsAiAdmin::Registry.new(@config.resources)
  end

  def with_recipes(&block)
    RailsAiAdmin.stub(:configuration, @config) do
      RailsAiAdmin.stub(:registry, @registry) do
        RailsAiAdmin.stub(:operation_registry, RailsAiAdmin::Operations::Registry.new(@registry.resources), &block)
      end
    end
  end

  def install(**opts)
    RailsAiAdmin::Recipes.configure!(**{ owner: context(actor: 3), principal: context, slug: "overdue", name: "Order monitor",
      instructions: "Review the first eligible record.", resource: :recipe_customers,
      plan: { template: "order_monitor", operation: "adjust", input: { points: 9 } }, enabled: true }.merge(opts))
  end

  def fire(key) = RailsAiAdmin::Recipes.trigger!(context: context(actor: 3), slug: "overdue", key: key)
  def execute(run) = RailsAiAdmin::Recipes::Execution.call(run.id)

  def test_manual_review_keeps_domain_writes_behind_separate_approval
    with_recipes do
      recipe = install
      post "/test/sign_in/3"
      get "/backoffice/tasks/recipes/library"
      assert_response :success
      post "/backoffice/tasks/recipes/overdue/run", params: { occurrence: "one" }
      assert_response :see_other
      run = recipe.runs.sole
      execute(run)
      execute(run)
      assert_equal "succeeded", run.reload.status
      assert_equal 0, @customer.reload.points
      task = RailsAiAdmin::AdminTask.sole
      assert_equal [ "recipe_run", 1, run.id ], [ task.kind, task.summary_metadata["recipe_version"], task.summary_metadata["recipe_run_id"] ]
      assert_equal "awaiting_approval", task.status
      post "/test/sign_in/2"
      get "/backoffice/tasks/#{task.id}"
      assert_response :success
      post "/backoffice/tasks/#{task.id}/approve", params: { reviewed_digest: RailsAiAdmin::OperationRun.sole.input_digest }
      assert_response :see_other
      assert_equal 9, @customer.reload.points
      assert_equal "succeeded", task.reload.status
    end
  end

  # Every template in the guide's table, with the count its task shows and the
  # page that task links to.
  def test_read_only_templates_record_a_live_result_and_link_to_their_source
    with_recipes do
      quality = RailsAiAdmin::Quality::Registry.new([ "RecipesTest::BlankPoints" ], @registry)
      RailsAiAdmin.stub(:quality_registry, quality) do
        metric = RailsAiAdmin::Presentation::SavedQueries.save!(context: context, resource: Resource, name: "Customers",
          ast: { "kind" => "metric" }, shared: false, pinned: false)
        list = RailsAiAdmin::Presentation::SavedQueries.save!(context: context, resource: Resource, name: "Customer list",
          ast: { "kind" => "list" }, shared: false, pinned: false)
        seed_failures_and_audit_events
        rule = "/backoffice/recipe_customers/quality/rules/no_points"
        { "duplicate_detector" => [ { rule: "no_points" }, 1, rule ], "data_hygiene" => [ { rule: "no_points" }, 1, rule ],
          "integrity_checker" => [ { rule: "no_points" }, 1, rule ],
          "daily_business_brief" => [ { report_id: metric.id }, 1, "/backoffice/recipe_customers/reports#report-#{metric.id}" ],
          "failed_job_investigator" => [ {}, 2, nil ], "audit_reviewer" => [ {}, 3, "/backoffice/audit?resource=recipe_customers" ],
          "order_monitor" => [ {}, 1, nil ] }.each do |template, (binding, count, source)|
          assert_recipe_result(template, binding, count, source)
        end
        assert_recipe_result("daily_business_brief", { report_id: list.id }, 1, "/backoffice/recipe_customers/reports#report-#{list.id}", slug: "list_brief")
        assert_equal RailsAiAdmin::Recipes::Plan::GALLERY.keys.sort, RailsAiAdmin::Recipe.pluck(:plan).map { |plan| plan["template"] }.uniq.sort
      end
    end
  end

  def test_losing_the_audit_grant_hides_the_result_and_pauses_the_recipe
    with_recipes do
      seed_failures_and_audit_events
      recipe = install(slug: "audit", principal: context, owner: context, plan: { template: "audit_reviewer" })
      run = RailsAiAdmin::Recipes.trigger!(context: context, slug: "audit", key: "first")
      execute(run)
      Policy.audit = false
      post "/test/sign_in/1"
      get "/backoffice/tasks/#{run.reload.task_id}"
      assert_response :success
      assert_select "a", text: "Review findings", count: 0
      second = RailsAiAdmin::Recipes.trigger!(context: context, slug: "audit", key: "second")
      execute(second)
      assert_equal "paused_revoked", second.reload.status
      refute recipe.reload.enabled?
    end
  end

  def test_invalid_settings_are_refused_with_their_reason
    with_recipes do
      { { plan: { template: "unknown" } } => "Unknown recipe template",
        { plan: { template: "data_hygiene" } } => "A quality template requires a rule",
        { plan: { template: "data_hygiene", rule: "missing" } } => "The resource, rule or operation is not registered",
        { plan: { template: "order_monitor", rule: "no_points" } } => "A quality template requires a rule",
        { plan: { template: "daily_business_brief" } } => "daily_business_brief requires a report_id",
        { plan: { template: "order_monitor", scope: "missing" } } => "Unknown recipe scope",
        { plan: { template: "order_monitor", consult_model: "yes" } } => "Expected a boolean",
        { plan: { template: "order_monitor", consult_model: true } } => "A model decision requires an operation",
        { plan: { template: "order_monitor", input: { points: 1 } } } => "Recipe input requires an operation",
        { plan: { template: "audit_reviewer", operation: "adjust" } } => "Recipe proposals require a separately reviewed custom operation",
        { plan: { template: "order_monitor", sql: "1=1" } } => "Invalid recipe plan",
        { trigger: "schedule", cron: "@daily" } => "Expected a five-field cron",
        { trigger: "schedule", cron: "61 1 * * *" } => "Invalid recipe cron",
        { trigger: "schedule", cron: "30 1 * * *", time_zone: "Mars/Base" } => "Unknown schedule time zone" }.each do |options, reason|
        error = assert_raises(ActiveRecord::RecordInvalid, options.inspect) { install(slug: "invalid", **options) }
        assert_includes error.message, reason
      end
      assert_empty RailsAiAdmin::Recipe.all
    end
  end

  def test_collection_proposal_binds_the_manifest_and_rechecks_the_principal_before_admission
    with_recipes do
      second = @customer.dup
      second.update!(name: "Second customer")
      install(plan: { template: "order_monitor", operation: "bulk_adjust", input: { points: 8 } })
      run = fire("collection")
      execute(run)
      repeat = fire("collection-again")
      execute(repeat)
      assert_equal [ "succeeded", run.reload.task_id ], [ repeat.reload.status, repeat.task_id ]
      intent = RailsAiAdmin::OperationRun.sole
      assert_equal [ @customer.id.to_s, second.id.to_s ].sort, intent.manifest_payload.map(&:first).sort
      assert_empty RailsAiAdmin::BatchItem.all
      assert_equal 0, second.reload.points
      post "/test/sign_in/2"
      approve = -> { post "/backoffice/tasks/#{run.reload.task_id}/approve", params: { reviewed_digest: intent.input_digest } }
      Resolver.revoked = context.actor_ref
      approve.call
      assert_response :conflict
      assert_empty RailsAiAdmin::BatchItem.all
      Resolver.revoked = nil
      later = @customer.dup
      later.update!(name: "Later customer")
      approve.call
      assert_response :see_other
      RailsAiAdmin::Collections::Dispatcher.new.run(intent.id, enqueue_continuation: false)
      assert_equal "succeeded", intent.reload.status
      assert_equal [ 8, 8, 0, 0 ], [ @customer, second, later, @other ].map { |record| record.reload.points }
      assert_nil RailsAiAdmin::Recipes::Origin.recipe
    end
  end

  def test_revocations_revisions_and_budget_are_isolated
    with_recipes do
      recipe = install(daily_limit: 1)
      run = fire("first")
      assert_equal run, fire("first")
      assert_equal "skipped_overlap", fire("second").status
      execute(run)
      assert_equal "budget_exceeded", fire("third").status
      Resolver.revoked = context(actor: 3).actor_ref
      task = RailsAiAdmin::AdminTask.sole
      post "/test/sign_in/2"
      post "/backoffice/tasks/#{task.id}/approve", params: { reviewed_digest: RailsAiAdmin::OperationRun.sole.input_digest }
      assert_response :conflict
      assert_equal 0, @customer.reload.points
      recipe = install(daily_limit: 3, instructions: "New instructions")
      assert_equal 2, recipe.version
      run = fire("fourth")
      execute(run)
      assert_equal "paused_revoked", run.reload.status
      refute recipe.reload.enabled?
      assert_equal 2, run.recipe_version
    end
  end

  def test_queue_one_and_event_replay_do_not_widen_the_target
    with_recipes do
      recipe = install(trigger: "event", event: "customer.changed", overlap: "queue_one")
      emit = ->(key, id) { RailsAiAdmin::Recipes.emit("customer.changed", tenant_ref: context.tenant_ref, dedup_key: key, payload: { record_id: id }).sole }
      a = emit.call("a", @customer.id)
      assert_equal a, emit.call("a", @customer.id)
      assert_raises(RailsAiAdmin::AccessDenied) { emit.call("a", @other.id) }
      b = emit.call("b", @other.id)
      assert_equal "skipped_overlap", emit.call("c", @customer.id).status
      execute(b)
      assert_equal "queued", b.reload.status
      execute(a)
      execute(b)
      assert_equal 1, RailsAiAdmin::OperationRun.count
      assert_equal 0, @other.reload.points
      post "/test/sign_in/2"
      post "/backoffice/tasks/#{a.reload.task_id}/approve", params: { reviewed_digest: RailsAiAdmin::OperationRun.sole.input_digest }
      assert_response :see_other
      assert_equal 3, recipe.runs.count
    end
  end

  def test_provider_decision_and_budget_belong_to_recipe_runs
    reset_assistant
    @config.assistant = true
    @config.assistant_adapter = "TestAssistant"
    @config.assistant_provider = "openai"
    @config.assistant_protocol = "chat_completions"
    @config.assistant_model = "gpt-6-luna"
    @config.recipe_daily_token_limit = 10
    with_recipes do
      install(plan: { template: "order_monitor", consult_model: true, operation: "adjust", input: { points: 4 } })
      LLMFixture.reply({ review: false }.to_json)
      run = fire("model")
      execute(run)
      assert_equal "succeeded", run.reload.status
      assert_empty RailsAiAdmin::OperationRun.all
      assert_equal 1, RubyLLM::ActiveRecord::Usage.where(owner: run).count
      second = fire("model-2")
      execute(second)
      assert_equal "budget_exceeded", second.reload.status
      assert_equal 1, LLMFixture.requests.size
      assert_equal 0, RailsAiAdmin::Assistant::Budget.spend(actor_ref: context.actor_ref, tenant_ref: context.tenant_ref).tokens
    end
  end

  def test_a_rejected_proposal_fails_the_run_without_pausing_the_recipe
    with_recipes do
      recipe = install(plan: { template: "order_monitor", operation: "picky", input: { points: 1 } })
      run = fire("refused")
      execute(run)
      assert_equal [ "failed", "OPERATION_FAILED" ], [ run.reload.status, run.error_code ]
      assert recipe.reload.enabled?
      assert_nil recipe.pause_reason
      assert_empty RailsAiAdmin::OperationRun.all
      assert_empty RailsAiAdmin::AdminTask.all
    end
  end

  def test_a_repeated_occurrence_reuses_the_open_identical_proposal
    with_recipes do
      install
      first = fire("monday")
      execute(first)
      second = fire("tuesday")
      execute(second)
      assert_equal 1, RailsAiAdmin::OperationRun.count
      assert_equal [ "succeeded", first.reload.task_id ], [ second.reload.status, second.task_id ]
      task = RailsAiAdmin::AdminTask.find(first.task_id)
      assert_equal 2, task.events.where(event_type: "recipe_run").count
      # A changed target version is a new proposal.
      @customer.update!(name: "Renamed customer")
      third = fire("wednesday")
      execute(third)
      assert_equal 2, RailsAiAdmin::OperationRun.count
      refute_equal first.task_id, third.reload.task_id
    end
  end

  def test_one_broken_schedule_does_not_stop_the_other_recipes
    with_recipes do
      broken = install(slug: "broken", trigger: "schedule", cron: "30 1 * * *")
      healthy = install(slug: "healthy", trigger: "schedule", cron: "30 1 * * *")
      due = [ broken, healthy ].map(&:next_run_at).max
      broken.update_columns(schedule_cron: "not a cron")
      stale = healthy.runs.create!(recipe_version: healthy.version, tenant_ref: healthy.tenant_ref, principal_ref: healthy.principal_ref,
        trigger_kind: "schedule", dedup_key: "stale", status: "running", definition: {}, started_at: due - 1.day)
      RailsAiAdmin::Recipes.scan(now: due)
      assert_equal 0, broken.runs.count
      assert_equal "WORKER_INTERRUPTED", stale.reload.error_code
      assert_operator healthy.reload.next_run_at, :>, due
      assert_equal 1, healthy.runs.where.not(id: stale.id).count
    end
  end

  def test_a_waiting_run_is_enqueued_when_the_running_one_finishes
    with_recipes do
      install(overlap: "queue_one")
      first = fire("first")
      second = fire("second")
      assert_enqueued_with(job: RailsAiAdmin::Recipes::ExecutionJob, args: [ second.id ]) { execute(first) }
      assert_equal "queued", second.reload.status
      assert_no_enqueued_jobs(only: RailsAiAdmin::Recipes::ExecutionJob) { execute(second) }
    end
  end

  def test_scan_coalesces_due_occurrences_and_handles_both_dst_transitions
    with_recipes do
      travel_to(Time.utc(2026, 10, 31, 12)) do
        recipe = install(trigger: "schedule", cron: "30 1 * * *", time_zone: "America/New_York")
        first = Time.utc(2026, 11, 1, 5, 30)
        assert_equal first, recipe.next_run_at
        RailsAiAdmin::Recipes.scan(now: first)
        RailsAiAdmin::Recipes.scan(now: first + 1.hour)
        assert_equal 1, recipe.runs.count
        assert_equal Time.utc(2026, 11, 2, 6, 30), recipe.reload.next_run_at
        recipe.schedule_cron = "30 2 * * *"
        assert_equal Time.utc(2026, 3, 9, 6, 30), recipe.next_occurrence(after: Time.utc(2026, 3, 7, 7, 30))
      end
    end
  end

  private

  # Two failures the principal may see, one old failure, one of another person
  # and three audit events of today.
  def seed_failures_and_audit_events
    run = ->(**options) do
      RailsAiAdmin::OperationRun.create!(**{ id: SecureRandom.uuid, actor_ref: context.actor_ref, tenant_ref: context.tenant_ref, security_version: "1",
        resource_key: "recipe_customers", operation: "adjust", operation_version: "1", target_id: @customer.id.to_s, expected_version: 0,
        origin: "ui", status: "failed", expires_at: 1.hour.from_now }.merge(options))
    end
    run.call
    run.call(target_id: nil, operation: "bulk_adjust")
    run.call(updated_at: 2.days.ago)
    run.call(actor_ref: context(actor: 9).actor_ref)
    run.call(target_id: @other.id.to_s)
    { context.tenant_ref => 3, context(tenant: 2).tenant_ref => 1 }.each do |tenant, count|
      count.times do
        RailsAiAdmin::AuditEvent.create!(actor_ref: context.actor_ref, tenant_ref: tenant, resource_key: "recipe_customers", operation: "update",
          status: "succeeded", code: "OK", correlation_ref: SecureRandom.uuid, origin: "ui", changed_fields: [], created_at: Time.current)
      end
    end
  end

  def assert_recipe_result(template, binding, count, source, slug: template)
    install(slug: slug, name: "Check #{slug}", owner: context, plan: { template: template }.merge(binding))
    run = RailsAiAdmin::Recipes.trigger!(context: context, slug: slug, key: "once")
    assert_no_difference(-> { RailsAiAdmin::OperationRun.count }) { execute(run) }
    assert_equal [ "succeeded", nil ], [ run.reload.status, run.error_code ], template
    post "/test/sign_in/1"
    get "/backoffice/tasks/#{run.task_id}"
    assert_response :success, template
    result = css_select("turbo-frame#raa_task_workspace > p").map { |node| node.text.squish }.find { |text| text.start_with?("Current result under your permissions") }
    assert_equal "Current result under your permissions · #{count}", result, template
    assert_equal [ source ].compact, css_select("turbo-frame#raa_task_workspace > a").map { |link| link["href"] }, template
  end
end
