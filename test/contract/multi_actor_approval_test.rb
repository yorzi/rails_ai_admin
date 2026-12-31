# frozen_string_literal: true

require "test_helper"
require "support/operations"
require "active_support/testing/time_helpers"

# E06 Delta 2 (ADR 0026): multi-actor approval and separation of duties.
class MultiActorOperation < RailsAiAdmin::Operation
  input { text :note, required: true, nullable: false, max_length: 80 }

  def preflight(_context, _record, input)
    { name: input.fetch("note") }
  end

  def perform(_context, record, input)
    record.update!(name: input.fetch("note"), points: 10)
    success(record)
  end
end

class MultiActorCollectionOperation < RailsAiAdmin::Operation
  input { text :note, required: true, nullable: false, max_length: 80 }

  def preflight(_context, _record, input)
    { name: input.fetch("note") }
  end

  def perform(_context, record, input)
    record.update!(name: input.fetch("note"))
    success(record)
  end
end

# Its approval mode is switched in a test to prove open intents are invalidated.
class SwitchableApprovalOperation < RailsAiAdmin::Operation
  input { text :note, required: true, nullable: false, max_length: 80 }

  def preflight(_context, _record, input)
    { name: input.fetch("note") }
  end

  def perform(_context, record, input)
    record.update!(name: input.fetch("note"))
    success(record)
  end
end

class DualControlCustomerAdmin < RailsAiAdmin::Resource
  model "Customer"
  key :dual_customers
  title :name
  fields do
    id :id
    text :name
    integer :points
  end
  operation :refund, handler: "MultiActorOperation", approval: :separate_actor, surface: true, assistant: true
  operation :peer_review, handler: "MultiActorOperation", approval: :any_reviewer
  operation :bulk_refund, handler: "MultiActorCollectionOperation", scope: :collection, approval: :separate_actor
  operation :switchable, handler: "SwitchableApprovalOperation"
end

class RequestOnlyContext
  def resolve(_controller) = nil
end

class MultiActorPolicy < OperationContractPolicy
  class_attribute :reviewer_ids, default: [ 2 ]
  class_attribute :allowed_actor_ids, default: [ 1, 2 ]

  def select_records?(context:, resource:) = !denied && allowed_actor_ids.include?(context.actor.id)

  def allowed?(context:, action:, resource:, record: nil)
    return super unless resource.operation_declarations.key?(action.to_sym)
    !denied && allowed_actor_ids.include?(context.actor.id)
  end

  def operation_fields(context:, resource:, operation:, record: nil)
    !denied && input_grant && allowed_actor_ids.include?(context.actor.id) ? [ :note ] : []
  end

  def read_operation_receipt?(context:, resource:, operation:, record:)
    !denied && receipt_grant && allowed_actor_ids.include?(context.actor.id)
  end

  def approve_operation?(context:, resource:, operation:, record: nil, proposed_by_actor_ref: nil)
    !denied && reviewer_ids.include?(context.actor.id)
  end
end

class MultiActorApprovalTest < Minitest::Test
  include DatabaseHelpers
  include OperationContractHelpers
  include ActiveSupport::Testing::TimeHelpers

  def setup
    reset_database
    MultiActorPolicy.denied = false
    MultiActorPolicy.reviewer_ids = [ 2 ]
    MultiActorPolicy.allowed_actor_ids = [ 1, 2 ]
    MultiActorPolicy.receipt_grant = true
    MultiActorPolicy.input_grant = true
    OperationJobContext.epoch = "1"
  end

  def teardown
    travel_back
  end

  def with_dual_control(context_adapter: "OperationJobContext", &block)
    config = RailsAiAdmin::Configuration.new
    config.context_adapter = context_adapter
    config.authorization_adapter = "MultiActorPolicy"
    config.resources = %w[DualControlCustomerAdmin]
    registry = RailsAiAdmin::Registry.new(config.resources)
    operations = RailsAiAdmin::Operations::Registry.new(registry.resources)
    work = RailsAiAdmin::Outbox::Registry.new({})
    RailsAiAdmin.stub(:configuration, config) do
      RailsAiAdmin.stub(:registry, registry) do
        RailsAiAdmin.stub(:operation_registry, operations) do
          RailsAiAdmin.stub(:work_registry, work, &block)
        end
      end
    end
  ensure
    OperationJobContext.epoch = "1"
  end

  def test_separate_actor_blocks_self_approval_and_allows_authorized_second_reviewer
    with_dual_control do
      proposer = context(actor: 1)
      reviewer = context(actor: 2)
      unprivileged = context(actor: 3)
      foreign_tenant = context(actor: 2, tenant: 2)

      runner = RailsAiAdmin::Operations::Runner.new
      proposal = runner.preflight(context: proposer, resource: DualControlCustomerAdmin, operation: :refund,
        target_id: @customer.id, expected_version: @customer.lock_version, input: { "note" => "Approved refund" })

      assert_equal "separate_actor", proposal.intent.approval_mode
      assert_equal proposer.actor_ref, proposal.intent.proposed_by_actor_ref
      assert_equal({ "note" => "Approved refund" }, proposal.intent.input_payload)

      # 1. Self-approval by proposer (even if proposer were in reviewer_ids) is forbidden.
      MultiActorPolicy.reviewer_ids = [ 1, 2 ]
      self_attempt = runner.execute(context: proposer, intent_ref: proposal.intent.id,
        input: { "note" => "Approved refund" }, human_confirmed: true)
      assert_equal "SELF_APPROVAL_FORBIDDEN", self_attempt.code
      assert_equal "Alice", @customer.reload.name
      assert_equal "proposed", proposal.intent.reload.status

      # 2. Cross-tenant reviewer is rejected as NOT_FOUND.
      foreign_attempt = runner.execute(context: foreign_tenant, intent_ref: proposal.intent.id,
        input: { "note" => "Approved refund" }, human_confirmed: true)
      assert_equal "NOT_FOUND", foreign_attempt.code

      # 3. Same-tenant actor without approve_operation? is rejected.
      MultiActorPolicy.allowed_actor_ids = [ 1, 2, 3 ]
      MultiActorPolicy.reviewer_ids = [ 2 ]
      denied_attempt = runner.execute(context: unprivileged, intent_ref: proposal.intent.id,
        input: { "note" => "Approved refund" }, human_confirmed: true)
      assert_equal "NOT_FOUND", denied_attempt.code
      assert_equal "Alice", @customer.reload.name

      # 4. Authorized second actor confirms; audit and run record both proposer and approver.
      approved = runner.execute(context: reviewer, intent_ref: proposal.intent.id,
        input: { "note" => "Approved refund" }, human_confirmed: true, approval_note: "Verified invoice match")
      assert_equal "OK", approved.code
      assert_equal "Approved refund", @customer.reload.name

      run = proposal.intent.reload
      assert_equal "succeeded", run.status
      assert_equal proposer.actor_ref, run.proposed_by_actor_ref
      assert_equal reviewer.actor_ref, run.approved_by_ref
      assert_equal reviewer.actor_ref, run.actor_ref
      assert_equal reviewer.security_version, run.approver_security_version
      assert_equal "Verified invoice match", run.approval_note

      audit = RailsAiAdmin::AuditEvent.find(run.audit_event_id)
      assert_equal reviewer.actor_ref, audit.actor_ref
      assert_equal proposer.actor_ref, audit.proposed_by_actor_ref

      # 5. Concurrent / second approve replays idempotently instead of double-writing.
      replay = runner.execute(context: reviewer, intent_ref: run.id,
        input: { "note" => "Approved refund" }, human_confirmed: true)
      assert_equal "OK", replay.code
      assert replay.replayed
    end
  end

  def test_any_reviewer_allows_proposer_only_when_granted_approve_operation
    with_dual_control do
      proposer = context(actor: 1)
      runner = RailsAiAdmin::Operations::Runner.new
      proposal = runner.preflight(context: proposer, resource: DualControlCustomerAdmin, operation: :peer_review,
        target_id: @customer.id, expected_version: @customer.lock_version, input: { "note" => "Peer checked" })

      # Actor 1 is not in reviewer_ids ([2]) -> denied.
      denied = runner.execute(context: proposer, intent_ref: proposal.intent.id,
        input: { "note" => "Peer checked" }, human_confirmed: true)
      assert_equal "NOT_FOUND", denied.code

      # Grant actor 1 reviewer permission -> allowed in any_reviewer mode.
      MultiActorPolicy.reviewer_ids = [ 1, 2 ]
      ok = runner.execute(context: proposer, intent_ref: proposal.intent.id,
        input: { "note" => "Peer checked" }, human_confirmed: true)
      assert_equal "OK", ok.code
      assert_equal "Peer checked", @customer.reload.name
    end
  end

  def test_any_reviewer_checks_the_proposers_version_even_when_they_approve_in_person
    with_dual_control do
      MultiActorPolicy.reviewer_ids = [ 1 ]
      runner = RailsAiAdmin::Operations::Runner.new
      intent = runner.preflight(context: context(actor: 1), resource: DualControlCustomerAdmin, operation: :peer_review,
        target_id: @customer.id, expected_version: @customer.lock_version, input: { "note" => "Peer checked" }).intent
      reviewer = context(actor: 1, version: "2")

      result = runner.execute(context: reviewer, intent_ref: intent.id, input: intent.input_payload, human_confirmed: true)
      assert_equal "APPROVAL_INVALIDATED", result.code
      assert_equal "Alice", @customer.reload.name
      assert_equal "proposed", intent.reload.status
      refute RailsAiAdmin::Tasks::Review.approval(context: reviewer, run: intent).ready?
    end
  end

  def test_collection_separate_actor_admission_runs_workers_under_approver_authority
    bob = Customer.create!(account_id: 1, name: "Bob", points: 0)
    with_dual_control do
      proposer = context(actor: 1)
      reviewer = context(actor: 2)
      selection = RailsAiAdmin::Selections::Builder.new.capture(context: proposer, resource: DualControlCustomerAdmin,
        target_ids: [ @customer.id.to_s, bob.id.to_s ])

      crunner = RailsAiAdmin::Collections::Runner.new
      proposal = crunner.preflight(context: proposer, resource: DualControlCustomerAdmin, operation: :bulk_refund,
        selection_ref: selection.selection_ref, input: { "note" => "Batch reviewed" })

      # Self-admission rejected.
      self_res = crunner.admit(context: proposer, intent_ref: proposal.intent.id,
        input: { "note" => "Batch reviewed" }, human_confirmed: true)
      assert_equal "SELF_APPROVAL_FORBIDDEN", self_res.code

      # Reviewer admits and worker executes under reviewer's live authority.
      admitted = crunner.admit(context: reviewer, intent_ref: proposal.intent.id,
        input: { "note" => "Batch reviewed" }, human_confirmed: true)
      assert_equal "QUEUED", admitted.code

      dispatched = RailsAiAdmin::Collections::Dispatcher.new.run(admitted.job_ref)
      assert_equal "succeeded", dispatched.status
      assert_equal [ "Batch reviewed", "Batch reviewed" ], [ @customer.reload.name, bob.reload.name ]

      parent = proposal.intent.reload
      assert_equal proposer.actor_ref, parent.proposed_by_actor_ref
      assert_equal reviewer.actor_ref, parent.approved_by_ref
      assert_equal reviewer.actor_ref, parent.actor_ref

      # Proposer and reviewer can both read the collection receipt.
      snap_proposer = RailsAiAdmin::Collections::Queries.new.fetch(context: proposer, job_ref: parent.id)
      snap_reviewer = RailsAiAdmin::Collections::Queries.new.fetch(context: reviewer, job_ref: parent.id)
      assert_equal "succeeded", snap_proposer.status
      assert_equal "succeeded", snap_reviewer.status
    end
  end

  def test_changing_approval_mode_changes_operation_fingerprint
    with_dual_control do
      fp_separate = RailsAiAdmin::Operations::RunnerFingerprint.call(
        DualControlCustomerAdmin,
        RailsAiAdmin.operation_registry.fetch(DualControlCustomerAdmin, :refund)
      )
      fp_any = RailsAiAdmin::Operations::RunnerFingerprint.call(
        DualControlCustomerAdmin,
        RailsAiAdmin.operation_registry.fetch(DualControlCustomerAdmin, :peer_review)
      )
      refute_equal fp_separate, fp_any
    end
  end

  # Two reviewers confirming at the same moment: the row lock serializes them,
  # the domain write and its audit event happen once, the second gets no write.
  def test_two_reviewers_confirming_at_once_execute_the_intent_once
    MultiActorPolicy.allowed_actor_ids = [ 1, 2, 3 ]
    MultiActorPolicy.reviewer_ids = [ 2, 3 ]
    with_dual_control do
      runner = RailsAiAdmin::Operations::Runner.new
      proposal = runner.preflight(context: context(actor: 1), resource: DualControlCustomerAdmin, operation: :refund,
        target_id: @customer.id, expected_version: @customer.lock_version, input: { "note" => "Race" })
      gate = Queue.new
      threads = [ 2, 3 ].map do |actor|
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do
            gate.pop
            RailsAiAdmin::Operations::Runner.new.execute(context: context(actor: actor), intent_ref: proposal.intent.id,
              input: { "note" => "Race" }, human_confirmed: true).code
          end
        end
      end
      2.times { gate << true }
      codes = threads.map(&:value)
      assert_equal 1, codes.count("OK"), codes.inspect
      assert_equal 1, RailsAiAdmin::AuditEvent.where(correlation_ref: proposal.intent.id, status: "succeeded").count
      assert_equal 1, @customer.reload.lock_version - proposal.intent.expected_version
    end
  end

  # Workers act with the approver's live authority: revoking the approver's
  # operation grant between chunks stops the rest, although the proposer
  # still holds the grant.
  def test_revoking_the_approver_between_chunks_stops_the_remaining_items
    bob = Customer.create!(account_id: 1, name: "Bob", points: 0)
    cara = Customer.create!(account_id: 1, name: "Cara", points: 0)
    with_dual_control do
      proposer, reviewer = context(actor: 1), context(actor: 2)
      selection = RailsAiAdmin::Selections::Builder.new.capture(context: proposer, resource: DualControlCustomerAdmin,
        target_ids: [ @customer.id.to_s, bob.id.to_s, cara.id.to_s ])
      crunner = RailsAiAdmin::Collections::Runner.new
      proposal = crunner.preflight(context: proposer, resource: DualControlCustomerAdmin, operation: :bulk_refund,
        selection_ref: selection.selection_ref, input: { "note" => "Chunked" })
      admitted = crunner.admit(context: reviewer, intent_ref: proposal.intent.id, input: { "note" => "Chunked" }, human_confirmed: true)
      assert_equal "QUEUED", admitted.code

      dispatcher = RailsAiAdmin::Collections::Dispatcher.new
      dispatcher.run(admitted.job_ref, limit: 1)
      assert_equal 1, Customer.where(name: "Chunked").count

      MultiActorPolicy.allowed_actor_ids = [ 1 ]
      dispatcher.run(admitted.job_ref, limit: 10)
      assert_equal 1, Customer.where(name: "Chunked").count, "no item runs after the approver lost the grant"
      refute_equal "succeeded", RailsAiAdmin::OperationRun.find(admitted.job_ref).status
    end
  end

  # A reviewer needs days, not the minutes a person has to confirm their own form.
  def test_a_proposal_for_another_reviewer_waits_for_approval_ttl_and_keeps_every_check
    with_dual_control do
      runner = RailsAiAdmin::Operations::Runner.new
      propose = lambda do |operation, note|
        runner.preflight(context: context(actor: 1), resource: DualControlCustomerAdmin, operation: operation,
          target_id: @customer.id, expected_version: @customer.reload.lock_version, input: { "note" => note }).intent
      end
      approve = ->(run, actor: 2) { runner.execute(context: context(actor: actor), intent_ref: run.id, input: run.input_payload, human_confirmed: true).code }
      freeze_time
      waiting, stale, late, own = propose.call(:refund, "Friday"), propose.call(:refund, "Changed since"), propose.call(:refund, "Too late"), propose.call(:switchable, "Mine")
      assert_equal [ 7.days, 7.days, 7.days, 15.minutes ], [ waiting, stale, late, own ].map { |run| run.expires_at - Time.current }
      assert_equal waiting.expires_at, RailsAiAdmin::AdminTask.find_by!(operation_run_id: waiting.id).expires_at

      travel 3.days
      assert_equal "APPROVAL_EXPIRED", approve.call(own, actor: 1)
      assert_equal "OK", approve.call(waiting)
      assert_equal "CONFLICT", approve.call(stale), "the record moved on, so the reviewed change is not applied"
      travel 4.days
      assert_equal "APPROVAL_EXPIRED", approve.call(late)
      assert_equal "Friday", @customer.reload.name
    end
  end

  def test_a_proposer_whose_access_changed_can_no_longer_have_a_change_approved
    with_dual_control do
      runner = RailsAiAdmin::Operations::Runner.new
      intent = runner.preflight(context: context(actor: 1), resource: DualControlCustomerAdmin, operation: :refund,
        target_id: @customer.id, expected_version: @customer.lock_version, input: { "note" => "Left the company" }).intent
      approve = ->(actor: 2) { runner.execute(context: context(actor: actor), intent_ref: intent.id, input: intent.input_payload, human_confirmed: true).code }

      OperationJobContext.epoch = "2"
      assert_equal "APPROVAL_INVALIDATED", approve.call
      MultiActorPolicy.allowed_actor_ids = [ 1, 2, 3 ]
      assert_equal "NOT_FOUND", approve.call(actor: 3), "only a reviewer learns that the proposal exists"
      OperationJobContext.epoch = "1"
      [ ->(**) { nil }, ->(**) { raise ActiveRecord::RecordNotFound } ].each do |gone|
        adapter = OperationJobContext.new
        adapter.define_singleton_method(:resolve_job, &gone)
        OperationJobContext.stub(:new, adapter) { assert_equal "APPROVAL_INVALIDATED", approve.call }
      end
      assert_equal "Alice", @customer.reload.name
      assert_equal "proposed", intent.reload.status
      assert_equal "OK", approve.call
    end
  end

  def test_a_host_without_background_identities_relies_on_the_reviewer
    with_dual_control(context_adapter: "RequestOnlyContext") do
      runner = RailsAiAdmin::Operations::Runner.new
      intent = runner.preflight(context: context(actor: 1), resource: DualControlCustomerAdmin, operation: :refund,
        target_id: @customer.id, expected_version: @customer.lock_version, input: { "note" => "No jobs here" }).intent
      assert_equal "OK", runner.execute(context: context(actor: 2), intent_ref: intent.id, input: intent.input_payload, human_confirmed: true).code
    end
  end

  # The fixed targets were captured for minutes; the proposal that binds their
  # digest is what a reviewer decides on days later.
  def test_a_collection_proposal_outlives_its_captured_selection_for_the_reviewer_only
    with_dual_control do
      proposer, builder = context(actor: 1), RailsAiAdmin::Selections::Builder.new
      crunner = RailsAiAdmin::Collections::Runner.new
      selection = builder.capture(context: proposer, resource: DualControlCustomerAdmin, target_ids: [ @customer.id.to_s ])
      intent = crunner.preflight(context: proposer, resource: DualControlCustomerAdmin, operation: :bulk_refund,
        selection_ref: selection.selection_ref, input: { "note" => "Monday" }).intent
      admit = -> { crunner.admit(context: context(actor: 2), intent_ref: intent.id, input: { "note" => "Monday" }, human_confirmed: true).code }

      travel 3.days
      error = assert_raises(RailsAiAdmin::AccessDenied) { builder.revalidate(context: proposer, selection_ref: selection.selection_ref) }
      assert_equal "SELECTION_EXPIRED", error.code
      OperationJobContext.epoch = "2"
      assert_equal "APPROVAL_INVALIDATED", admit.call
      OperationJobContext.epoch = "1"
      assert_equal "QUEUED", admit.call

      later = builder.capture(context: proposer, resource: DualControlCustomerAdmin, target_ids: [ @customer.id.to_s ])
      intent = crunner.preflight(context: proposer, resource: DualControlCustomerAdmin, operation: :bulk_refund,
        selection_ref: later.selection_ref, input: { "note" => "Monday" }).intent
      travel 8.days
      assert_equal "APPROVAL_EXPIRED", admit.call
    end
  end

  def test_approval_ttl_is_bounded_at_boot
    assert_equal 7.days, RailsAiAdmin::Configuration.new.approval_ttl
    [ 59, 31.days, "7 days", nil ].each do |value|
      config = RailsAiAdmin::Configuration.new
      config.approval_ttl = value
      assert_match(/approval_ttl/, assert_raises(RailsAiAdmin::ConfigurationError) { config.finalize! }.message)
    end
    [ 60, 30.days ].each do |value|
      config = RailsAiAdmin::Configuration.new
      config.approval_ttl = value
      assert_equal value, config.finalize!.proposal_ttl("any_reviewer")
      assert_equal 15.minutes, config.proposal_ttl("self")
    end
  end

  def test_tightening_an_operations_approval_mode_invalidates_open_intents
    with_dual_control do
      runner = RailsAiAdmin::Operations::Runner.new
      proposal = runner.preflight(context: context(actor: 1), resource: DualControlCustomerAdmin, operation: :switchable,
        target_id: @customer.id, expected_version: @customer.lock_version, input: { "note" => "Self" })
      assert_equal "self", proposal.intent.approval_mode
      SwitchableApprovalOperation.approval_mode(:separate_actor)
      MultiActorPolicy.reviewer_ids = [ 2 ]
      result = runner.execute(context: context(actor: 1), intent_ref: proposal.intent.id, input: { "note" => "Self" }, human_confirmed: true)
      assert_equal "APPROVAL_INVALIDATED", result.code
      assert_equal "Alice", @customer.reload.name
    ensure
      SwitchableApprovalOperation.instance_variable_set(:@approval_mode, nil)
    end
  end
end
