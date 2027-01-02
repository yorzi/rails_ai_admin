# frozen_string_literal: true

require "test_helper"
require "support/application"
require "minitest/mock"

class TaskInboxOperation < RailsAiAdmin::Operation
  approval_mode :separate_actor
  reversible true
  input do
    integer :points, required: true, nullable: false
    text :reason, required: true, max_length: 120
  end

  def preflight(_context, _record, input)
    { points: input.fetch("points") }
  end

  def undo_snapshot(_context, record, _input)
    { "previous_points" => record.points }
  end

  def perform(_context, record, input)
    record.update!(points: input.fetch("points"))
    success(record)
  end

  def verify(_context, record, input)
    [ check_pass("points_applied", "Points updated to #{record.points}") ] if record.points == input.fetch("points")
  end

  def compensate(_context, record, snapshot)
    record.update!(points: snapshot.fetch("previous_points"))
    success(record)
  end
end

class TaskInboxCollectionOperation < RailsAiAdmin::Operation
  lease_duration 10
  execution_window 120
  max_duration 2
  input do
    integer :bonus, required: true, nullable: false
  end

  def preflight(_context, record, input)
    { points: record.points + input.fetch("bonus") }
  end

  def perform(_context, record, input)
    record.update!(points: record.points + input.fetch("bonus"))
    success(record)
  end
end

class TaskInboxCustomerAdmin < RailsAiAdmin::Resource
  model "Customer"
  key :task_customers
  title :name
  fields do
    id :id
    text :name
    integer :points
  end
  operation :adjust_points, handler: "TaskInboxOperation"
  operation :grant_bonus, handler: "TaskInboxCollectionOperation", scope: :collection
  operation :reviewed_bonus, handler: "TaskInboxCollectionOperation", scope: :collection, approval: :separate_actor
  undoable :update
end

class TaskInboxHiddenAdmin < RailsAiAdmin::Resource
  model "Memo"
  key :task_hidden_memos
  title :name
  fields do
    id :id
    text :name
  end
end

class TaskInboxPolicy < RailsAiAdmin::Authorization::Adapter
  def view_tasks?(context:)
    [ 1, 2, 3 ].include?(context.actor.id)
  end

  def scope(context:, resource:, relation:)
    return relation.none if resource == TaskInboxHiddenAdmin && context.actor.id != 3
    relation.where(account_id: context.tenant.id)
  end

  def allowed?(context:, action:, resource:, record: nil)
    return false if resource == TaskInboxHiddenAdmin && context.actor.id != 3
    [ 1, 2, 3 ].include?(context.actor.id)
  end

  def fields(context:, resource:, action:, record: nil)
    return [] if resource == TaskInboxHiddenAdmin && context.actor.id != 3
    return %i[id name points] if action == :read
    return %i[name points] if action == :write
    []
  end

  def operation_fields(context:, resource:, operation:, record: nil)
    %i[grant_bonus reviewed_bonus].include?(operation.to_sym) ? [ :bonus ] : %i[points reason]
  end

  def select_records?(context:, resource:) = [ 1, 2 ].include?(context.actor.id)
  def read_operation_receipt?(context:, resource:, operation:, record:) = [ 1, 2 ].include?(context.actor.id)
  def cancel_operation?(context:, resource:, operation:) = [ 1, 2 ].include?(context.actor.id)

  def approve_operation?(context:, resource:, operation:, record: nil, proposed_by_actor_ref: nil)
    context.actor.id == 2
  end

  def undo_operation?(context:, resource:, operation:, record: nil)
    context.actor.id == 2
  end
end

class TaskInboxContextAdapter
  def resolve(controller)
    id = controller.session[:actor_id]
    tenant_id = controller.session[:tenant_id] || 1
    return unless id
    RailsAiAdmin::Context.new(actor: TestActor.new(id), tenant: TestTenant.new(tenant_id), security_version: "1")
  end

  class_attribute :departed, default: []

  def resolve_job(actor_ref:, tenant_ref:, security_version:)
    actor_id = actor_ref.split(":").last.to_i
    return if departed.include?(actor_id)
    tenant_id = tenant_ref.split(":").last.to_i
    RailsAiAdmin::Context.new(actor: TestActor.new(actor_id), tenant: TestTenant.new(tenant_id), security_version: security_version)
  end
end

class AdminTasksAndInboxTest < ActionDispatch::IntegrationTest
  include DatabaseHelpers
  self.use_transactional_tests = false

  def setup
    reset_database
    @second = Customer.create!(account_id: 1, name: "Bob", points: 5)
  end

  def with_task_inbox(assistant: false, surfaces: false)
    config = RailsAiAdmin::Configuration.new
    config.context_adapter = "TaskInboxContextAdapter"
    config.authorization_adapter = "TaskInboxPolicy"
    config.resources = %w[TaskInboxCustomerAdmin TaskInboxHiddenAdmin]
    config.assistant = assistant
    config.surfaces = surfaces
    config.finalize!
    registry = RailsAiAdmin::Registry.new(config.resources)
    operations = RailsAiAdmin::Operations::Registry.new(registry.resources)
    RailsAiAdmin.stub(:configuration, config) do
      RailsAiAdmin.stub(:registry, registry) do
        RailsAiAdmin.stub(:operation_registry, operations) { yield }
      end
    end
  end

  def ctx_for(actor_id, tenant_id: 1)
    RailsAiAdmin::Context.new(actor: TestActor.new(actor_id), tenant: TestTenant.new(tenant_id), security_version: "1")
  end

  def test_separate_actor_approval_inbox_workflow_undo_and_no_ai_dependency
    with_task_inbox(assistant: false, surfaces: false) do
      proposer_ctx = ctx_for(1)
      proposal = RailsAiAdmin::Operations::Runner.new.preflight(
        context: proposer_ctx,
        resource: TaskInboxCustomerAdmin,
        operation: :adjust_points,
        target_id: @customer.id,
        expected_version: @customer.lock_version,
        input: { "points" => 75, "reason" => "Loyalty tier adjustment" }
      )
      task = RailsAiAdmin::AdminTask.find_by!(operation_run_id: proposal.intent.id)
      assert_equal "awaiting_approval", task.status
      assert_equal "change_review", task.kind

      # Proposer (actor 1) sees task in "mine", NOT in "needs_approval", and sees NO approve button on show
      proposer_sess = open_session
      proposer_sess.post "/test/sign_in/1"
      proposer_sess.get "/backoffice/tasks", params: { tab: "mine" }
      assert_equal 200, proposer_sess.response.status
      assert_includes proposer_sess.response.body, task.title

      proposer_sess.get "/backoffice/tasks", params: { tab: "needs_approval" }
      refute_includes proposer_sess.response.body, task.id

      proposer_sess.get "/backoffice/tasks/#{task.id}"
      assert_equal 200, proposer_sess.response.status
      refute_includes proposer_sess.response.body, "/backoffice/tasks/#{task.id}/approve"

      # Self-approval POST by proposer is rejected
      digest = proposal.intent.reload.input_digest
      proposer_sess.post "/backoffice/tasks/#{task.id}/approve", params: { approval_note: "Trying self-approve", reviewed_digest: digest }
      assert_equal 409, proposer_sess.response.status
      assert_equal 0, @customer.reload.points

      # Reviewer (actor 2) sees task in "needs_approval", approves it, and can undo it
      reviewer_sess = open_session
      reviewer_sess.post "/test/sign_in/2"
      reviewer_sess.get "/backoffice/tasks", params: { tab: "needs_approval" }
      assert_equal 200, reviewer_sess.response.status
      assert_includes reviewer_sess.response.body, task.title

      reviewer_sess.get "/backoffice/tasks/#{task.id}"
      assert_equal 200, reviewer_sess.response.status
      assert_includes reviewer_sess.response.body, "/backoffice/tasks/#{task.id}/approve"
      # The approver sees exactly what will execute: the intent's input, the
      # target and the change recomputed under the approver's grants.
      page = Nokogiri::HTML(reviewer_sess.response.body)
      review = page.at_css("section[aria-labelledby='raa-task-review-heading']")
      assert review, "approval review section"
      assert_includes review.text, "Loyalty tier adjustment"
      assert_includes review.text, @customer.name
      assert_match(/Points\s*0\s*→\s*75/, review.text.squish)
      assert_equal digest, review.at_css("input[name='reviewed_digest']")["value"]

      # A decision without the reviewed digest, or with another one, changes nothing.
      reviewer_sess.post "/backoffice/tasks/#{task.id}/approve", params: { approval_note: "No digest" }
      assert_equal 0, @customer.reload.points
      reviewer_sess.post "/backoffice/tasks/#{task.id}/approve", params: { reviewed_digest: "0" * 64 }
      assert_equal 0, @customer.reload.points
      assert_equal "proposed", proposal.intent.reload.status

      reviewer_sess.post "/backoffice/tasks/#{task.id}/approve", params: { approval_note: "Verified customer tier", reviewed_digest: digest }
      assert_equal 303, reviewer_sess.response.status
      assert_equal 75, @customer.reload.points
      assert_equal "succeeded", task.reload.status
      assert_equal "passed", task.summary_metadata["verification_status"]
      assert_operator task.events.count, :>=, 2

      reviewer_sess.get "/backoffice/tasks/#{task.id}"
      assert_equal 200, reviewer_sess.response.status
      assert_includes reviewer_sess.response.body, "points_applied"
      assert_includes reviewer_sess.response.body, "/backoffice/tasks/#{task.id}/undo"
      undo_section = Nokogiri::HTML(reviewer_sess.response.body).at_css("section[aria-labelledby='raa-task-undo-heading']")
      assert_includes undo_section.text, "compensation step"

      reviewer_sess.post "/backoffice/tasks/#{task.id}/undo"
      assert_equal 303, reviewer_sess.response.status
      assert_equal 0, @customer.reload.points
      assert task.events.where(event_type: "undone").exists?
    end
  end

  def test_a_departed_proposers_change_can_be_dismissed_but_not_approved
    with_task_inbox do
      intent = RailsAiAdmin::Operations::Runner.new.preflight(context: ctx_for(1), resource: TaskInboxCustomerAdmin,
        operation: :adjust_points, target_id: @customer.id, expected_version: @customer.lock_version,
        input: { "points" => 30, "reason" => "Last day" }).intent
      path = "/backoffice/tasks/#{RailsAiAdmin::AdminTask.find_by!(operation_run_id: intent.id).id}"
      TaskInboxContextAdapter.departed = [ 1 ]
      post "/test/sign_in/2"
      get path
      assert_response :success
      assert_select "p.raa-notice", text: /access of the person who proposed this has changed/
      assert_select "form[action$='/approve']", count: 0
      post "#{path}/approve", params: { reviewed_digest: intent.input_digest }
      assert_response :conflict
      assert_includes response.body, "Access or the operation changed after this was prepared."
      assert_equal 0, @customer.reload.points
      post "#{path}/dismiss"
      assert_response :see_other
      assert_equal "cancelled", intent.reload.status
    ensure
      TaskInboxContextAdapter.departed = []
    end
  end

  # The badge is on every page and proposals wait for days: its cost must not
  # grow with each one, least of all for people who can approve none of them.
  def test_the_menu_badge_reads_waiting_proposals_in_batches
    with_task_inbox do
      runner = RailsAiAdmin::Operations::Runner.new
      30.times do |index|
        customer = Customer.create!(account_id: 1, name: "Waiting #{index}", points: 0)
        runner.preflight(context: ctx_for(1), resource: TaskInboxCustomerAdmin, operation: :adjust_points, target_id: customer.id,
          expected_version: customer.lock_version, input: { "points" => 30, "reason" => "Waiting" })
      end
      coordinator = RailsAiAdmin::Tasks::Coordinator
      { 1 => 0, 2 => coordinator::BADGE_CAP, 3 => 0 }.each do |actor, expected|
        queries = 0
        counter = ActiveSupport::Notifications.subscribe("sql.active_record") { |*, event| queries += 1 unless event[:name] == "SCHEMA" }
        assert_equal expected, coordinator.pending_approval_count(ctx_for(actor))
        assert_operator queries, :<=, 4, "actor #{actor}"
      ensure
        ActiveSupport::Notifications.unsubscribe(counter)
      end
      assert_equal 30, coordinator.list(context: ctx_for(2), tab: "needs_approval").size
      assert_empty coordinator.list(context: ctx_for(2), tab: "needs_approval", limit: 0)
    end
  end

  def test_cross_tenant_isolation_expired_approval_and_executing_bulk_task_progress
    with_task_inbox(assistant: false, surfaces: false) do
      proposer_ctx = ctx_for(1, tenant_id: 1)
      proposal = RailsAiAdmin::Operations::Runner.new.preflight(
        context: proposer_ctx,
        resource: TaskInboxCustomerAdmin,
        operation: :adjust_points,
        target_id: @customer.id,
        expected_version: @customer.lock_version,
        input: { "points" => 30, "reason" => "Cross-tenant test" }
      )
      task = RailsAiAdmin::AdminTask.find_by!(operation_run_id: proposal.intent.id)

      # Cross-tenant actor gets 404
      foreign_ctx = ctx_for(2, tenant_id: 2)
      assert_empty RailsAiAdmin::Tasks::Coordinator.list(context: foreign_ctx, tab: "needs_approval")
      assert_raises(RailsAiAdmin::AccessDenied) do
        RailsAiAdmin::Tasks::Coordinator.find_visible!(context: foreign_ctx, id: task.id)
      end

      # Expired approval shows expired and refuses confirmation
      RailsAiAdmin::OperationRun.where(id: proposal.intent.id).update_all(expires_at: 2.minutes.ago)
      task.update!(expires_at: 2.minutes.ago)

      reviewer_sess = open_session
      reviewer_sess.post "/test/sign_in/2"
      reviewer_sess.get "/backoffice/tasks/#{task.id}"
      assert_equal 200, reviewer_sess.response.status
      assert_includes reviewer_sess.response.body.downcase, "expired"

      reviewer_sess.post "/backoffice/tasks/#{task.id}/approve", params: { reviewed_digest: proposal.intent.reload.input_digest }
      assert_equal 409, reviewer_sess.response.status
      assert_equal 0, @customer.reload.points

      # Async bulk job creates executing task with live progress polling and reaches succeeded
      snap = RailsAiAdmin::Selections::Builder.new.capture(
        context: proposer_ctx,
        resource: TaskInboxCustomerAdmin,
        target_ids: [ @customer.id, @second.id ]
      )
      coll_prop = RailsAiAdmin::Collections::Runner.new.preflight(
        context: proposer_ctx,
        resource: TaskInboxCustomerAdmin,
        operation: :grant_bonus,
        selection_ref: snap.selection_ref,
        input: { "bonus" => 15 }
      )
      admitted = RailsAiAdmin::Collections::Runner.new.admit(
        context: proposer_ctx,
        intent_ref: coll_prop.intent.id,
        input: coll_prop.values,
        human_confirmed: true
      )
      bulk_task = RailsAiAdmin::AdminTask.find_by!(operation_run_id: admitted.job_ref)
      assert_equal "executing", bulk_task.status
      assert_equal "bulk_job", bulk_task.kind

      proposer_sess = open_session
      proposer_sess.post "/test/sign_in/1"
      proposer_sess.get "/backoffice/tasks/#{bulk_task.id}"
      assert_equal 200, proposer_sess.response.status
      assert_includes proposer_sess.response.body, 'data-controller="raa-poll"'

      RailsAiAdmin::Collections::Dispatcher.new.run(admitted.job_ref)
      assert_equal "succeeded", bulk_task.reload.status
      assert_equal 2, bulk_task.summary_metadata["succeeded_count"]
    end
  end

  def test_collection_approval_review_shows_targets_and_native_undo_shows_restored_values
    with_task_inbox do
      proposer_ctx = ctx_for(1)
      snap = RailsAiAdmin::Selections::Builder.new.capture(context: proposer_ctx, resource: TaskInboxCustomerAdmin,
        target_ids: [ @customer.id, @second.id ])
      proposal = RailsAiAdmin::Collections::Runner.new.preflight(context: proposer_ctx, resource: TaskInboxCustomerAdmin,
        operation: :reviewed_bonus, selection_ref: snap.selection_ref, input: { "bonus" => 15 })
      task = RailsAiAdmin::AdminTask.find_by!(operation_run_id: proposal.intent.id)

      reviewer = open_session
      reviewer.post "/test/sign_in/2"
      reviewer.get "/backoffice/tasks/#{task.id}"
      review = Nokogiri::HTML(reviewer.response.body).at_css("section[aria-labelledby='raa-task-review-heading']")
      assert review, "collection approval review"
      text = review.text.squish
      assert_match(/Bonus\s*15/, text)
      assert_includes text, "Target records (2)"
      assert_match(/Points\s*0\s*→\s*15/, text)
      assert_match(/Points\s*5\s*→\s*20/, text)

      # A target that changed after the proposal is reported and blocks approval.
      @second.update!(points: 6)
      reviewer.get "/backoffice/tasks/#{task.id}"
      review = Nokogiri::HTML(reviewer.response.body).at_css("section[aria-labelledby='raa-task-review-heading']")
      assert_nil review.at_css("input[name='reviewed_digest']")
      assert_includes review.text, "cannot be approved as shown"

      # Native update undo previews current → restored values.
      runner = RailsAiAdmin::Operations::Runner.new
      prop = runner.preflight(context: proposer_ctx, resource: TaskInboxCustomerAdmin, operation: :update,
        target_id: @customer.id, expected_version: @customer.reload.lock_version, input: { "points" => 42 })
      done = runner.execute(context: proposer_ctx, intent_ref: prop.intent.id, input: { "points" => 42 }, human_confirmed: true)
      assert_equal "OK", done.code
      run = RailsAiAdmin::OperationRun.find(prop.intent.id)
      undo_task = RailsAiAdmin::AdminTask.find_by!(operation_run_id: run.id)
      assert_equal "succeeded", undo_task.status
      reviewer.get "/backoffice/tasks/#{undo_task.id}"
      undo = Nokogiri::HTML(reviewer.response.body).at_css("section[aria-labelledby='raa-task-undo-heading']")
      assert undo, "undo review"
      assert_match(/Points\s*42\s*→\s*0/, undo.text.squish)
    end
  end

  def test_dismiss_is_audited_and_conflicts_with_a_decided_proposal
    with_task_inbox do
      runner = RailsAiAdmin::Operations::Runner.new
      first = runner.preflight(context: ctx_for(1), resource: TaskInboxCustomerAdmin, operation: :adjust_points,
        target_id: @customer.id, expected_version: @customer.lock_version, input: { "points" => 10, "reason" => "Withdrawn" })
      task = RailsAiAdmin::AdminTask.find_by!(operation_run_id: first.intent.id)
      proposer = open_session
      proposer.post "/test/sign_in/1"
      proposer.post "/backoffice/tasks/#{task.id}/dismiss"
      assert_equal 303, proposer.response.status
      assert_equal "cancelled", first.intent.reload.status
      assert_equal "cancelled", task.reload.status
      event = RailsAiAdmin::AuditEvent.find_by!(correlation_ref: first.intent.id, status: "cancelled")
      assert_equal ctx_for(1).actor_ref, event.actor_ref
      assert_equal ctx_for(1).actor_ref, event.proposed_by_actor_ref

      second = runner.preflight(context: ctx_for(1), resource: TaskInboxCustomerAdmin, operation: :adjust_points,
        target_id: @customer.id, expected_version: @customer.reload.lock_version, input: { "points" => 20, "reason" => "Approved" })
      second_task = RailsAiAdmin::AdminTask.find_by!(operation_run_id: second.intent.id)
      reviewer = open_session
      reviewer.post "/test/sign_in/2"
      reviewer.post "/backoffice/tasks/#{second_task.id}/approve", params: { reviewed_digest: second.intent.reload.input_digest }
      assert_equal 303, reviewer.response.status
      proposer.post "/backoffice/tasks/#{second_task.id}/dismiss"
      assert_equal 409, proposer.response.status
      assert_equal "succeeded", second.intent.reload.status
      assert_equal 20, @customer.reload.points
    end
  end

  def test_the_active_tab_and_filters_list_waiting_and_running_work
    with_task_inbox do
      runner = RailsAiAdmin::Operations::Runner.new
      waiting = runner.preflight(context: ctx_for(1), resource: TaskInboxCustomerAdmin, operation: :adjust_points,
        target_id: @customer.id, expected_version: @customer.lock_version, input: { "points" => 30, "reason" => "Waiting" })
      task = RailsAiAdmin::AdminTask.find_by!(operation_run_id: waiting.intent.id)
      running = RailsAiAdmin::AdminTask.create!(id: SecureRandom.uuid, tenant_ref: ctx_for(1).tenant_ref, created_by_actor_ref: ctx_for(1).actor_ref,
        kind: "bulk_job", status: "executing", title: "Running job", resource_key: "task_customers", operation: "grant_bonus", summary_metadata: {})
      post "/test/sign_in/1"
      listed = lambda do |query|
        get "/backoffice/tasks?#{query}"
        assert_response :success
        css_select("tbody a[href^='/backoffice/tasks/']").map { |link| link["href"].split("/").last }.uniq.sort
      end
      assert_equal [ task.id, running.id ].sort, listed.call("tab=active")
      assert_equal [ running.id ], listed.call("tab=active&kind=bulk_job")
      assert_empty listed.call("tab=active&resource=task_hidden_memos")
      task.update!(expires_at: 1.minute.ago)
      waiting.intent.update!(expires_at: 1.minute.ago)
      assert_equal [ running.id ], listed.call("tab=active")
      assert_equal [ task.id ], listed.call("tab=completed")
      # Approving from a page left open past the deadline changes nothing and says so.
      post "/test/sign_in/2"
      post "/backoffice/tasks/#{task.id}/approve", params: { reviewed_digest: waiting.intent.reload.input_digest }
      assert_response :conflict
      assert_select "[role=alert]", text: /expired before it was submitted/
      assert_equal 0, @customer.reload.points
    end
  end

  def test_undo_from_a_stale_page_changes_nothing
    with_task_inbox do
      runner = RailsAiAdmin::Operations::Runner.new
      proposed = runner.preflight(context: ctx_for(1), resource: TaskInboxCustomerAdmin, operation: :adjust_points,
        target_id: @customer.id, expected_version: @customer.lock_version, input: { "points" => 30, "reason" => "Approved" })
      task = RailsAiAdmin::AdminTask.find_by!(operation_run_id: proposed.intent.id)
      reviewer = open_session
      reviewer.post "/test/sign_in/2"
      # Nothing has run yet, so there is nothing to undo.
      reviewer.post "/backoffice/tasks/#{task.id}/undo"
      assert_equal 409, reviewer.response.status
      reviewer.post "/backoffice/tasks/#{task.id}/approve", params: { reviewed_digest: proposed.intent.reload.input_digest }
      assert_equal 30, @customer.reload.points
      reviewer.get "/backoffice/tasks/#{task.id}"
      assert_includes reviewer.response.body, "/backoffice/tasks/#{task.id}/undo"
      @customer.update!(points: 31)
      reviewer.post "/backoffice/tasks/#{task.id}/undo"
      assert_equal 409, reviewer.response.status
      refute_includes reviewer.response.body, "/backoffice/tasks/#{task.id}/undo"
      assert_equal 31, @customer.reload.points
      refute task.reload.summary_metadata.key?("undone_by_run_id")
    end
  end

  # The navigation badge renders on every admin page, so finished tasks must
  # be filtered in SQL rather than authorized one by one.
  def test_pending_approval_badge_authorizes_only_pending_tasks
    with_task_inbox do
      now = Time.current
      rows = Array.new(40) do |i|
        { id: SecureRandom.uuid, tenant_ref: ctx_for(1).tenant_ref, created_by_actor_ref: ctx_for(1).actor_ref,
          kind: "change_review", status: "succeeded", title: "Done #{i}", resource_key: "task_customers",
          operation: "adjust_points", summary_metadata: {}, completed_at: now, created_at: now, updated_at: now }
      end
      RailsAiAdmin::AdminTask.insert_all!(rows)
      RailsAiAdmin::Operations::Runner.new.preflight(context: ctx_for(1), resource: TaskInboxCustomerAdmin, operation: :adjust_points,
        target_id: @customer.id, expected_version: @customer.lock_version, input: { "points" => 3, "reason" => "Badge" })
      loaded = 0
      counter = ->(*, payload) { loaded += payload[:record_count] if payload[:class_name] == "RailsAiAdmin::AdminTask" }
      count = ActiveSupport::Notifications.subscribed(counter, "instantiation.active_record") do
        RailsAiAdmin::Tasks::Coordinator.pending_approval_count(ctx_for(2))
      end
      assert_equal 1, count
      assert_equal 1, loaded, "the badge loaded and authorized #{loaded} tasks"
      assert_equal 0, RailsAiAdmin::Tasks::Coordinator.pending_approval_count(ctx_for(1))
      assert_equal 40, RailsAiAdmin::Tasks::Coordinator.list(context: ctx_for(1), tab: "completed").size
      assert_equal 41, RailsAiAdmin::Tasks::Coordinator.list(context: ctx_for(1), tab: "mine").size
    end
  end

  def test_proposer_is_linked_to_the_waiting_task_and_the_approver_to_the_target
    with_task_inbox do
      proposer = open_session
      proposer.post "/test/sign_in/1"
      proposer.post "/backoffice/task_customers/#{@customer.id}/operations/adjust_points/preflight",
        params: { expected_version: @customer.lock_version, input: { points: 12, reason: "Linked" } }
      assert_equal 200, proposer.response.status
      page = Nokogiri::HTML(proposer.response.body)
      assert_empty page.css("input[name=intent_ref]"), "no Confirm form for the proposer"
      task = RailsAiAdmin::AdminTask.order(:created_at).last
      assert page.at_css("a[href='/backoffice/tasks/#{task.id}']"), "link to the waiting task"

      reviewer = open_session
      reviewer.post "/test/sign_in/2"
      reviewer.get "/backoffice/tasks/#{task.id}"
      review = Nokogiri::HTML(reviewer.response.body).at_css("section[aria-labelledby='raa-task-review-heading']")
      assert review.at_css("h4 a[href='/backoffice/task_customers/#{@customer.id}']")
      refute_includes reviewer.response.body, "Approved by"
    end
  end
end
