# frozen_string_literal: true

require "test_helper"
require "support/collections"
require "support/assistant"
require "rake"

# The scheduled tasks the guides tell hosts to run, called as `bin/rails` does.
class RakeTasksTest < ActiveSupport::TestCase
  self.use_transactional_tests = false
  include DatabaseHelpers
  include AssistantHelpers
  include CollectionContractHelpers
  include ActiveJob::TestHelper

  TASKS = %w[doctor prune assistant:drain assistant:eval assistant:prune assistant:scan collections:drain collections:scan
    imports:scan recipes:scan work:drain work:scan].map { |name| "rails_ai_admin:#{name}" }.freeze

  def setup
    reset_database
    reset_assistant
    @second = Customer.create!(account_id: 1, name: "Second")
    @previous = Rake.application
    Rake.application = Rake::Application.new
    Rake::Task.define_task(:environment)
    load File.expand_path("../../lib/tasks/rails_ai_admin.rake", __dir__)
  end

  def teardown
    Rake.application = @previous
  end

  def run_task(name, env = {})
    saved = env.keys.to_h { |key| [ key, ENV[key] ] }
    env.each { |key, value| ENV[key] = value }
    task = Rake::Task["rails_ai_admin:#{name}"]
    task.reenable
    capture_io { task.invoke }.first
  ensure
    saved&.each { |key, value| ENV[key] = value }
  end

  def test_every_task_is_described_and_documented
    guides = Dir[File.expand_path("../../docs/site/**/*.md", __dir__)].map { |path| File.read(path, encoding: "UTF-8") }.join
    assert_equal TASKS.sort, Rake.application.tasks.map(&:name).grep(/\Arails_ai_admin:/).sort
    TASKS.each { |name| assert_match(/\b#{Regexp.escape(name)}\b/, guides, "#{name} is missing from the guides") }
  end

  def test_collection_and_work_tasks_finish_admitted_work
    with_collection do
      CollectionContractOperation.enqueue_work = true
      OperationContractWork.transport = ->(_delivery, _input) { true }
      accepted = admit
      assert_enqueued_jobs(1) { assert_includes run_task("collections:scan"), "Scheduled 1 collection runs." }
      assert_includes run_task("collections:drain"), "Visited 1 collection runs."
      assert_equal "succeeded", RailsAiAdmin::OperationRun.find(accepted.job_ref).status
      assert_equal 2, RailsAiAdmin::WorkItem.where(status: "pending").count
      assert_enqueued_jobs(2) { assert_includes run_task("work:scan"), "Scheduled 2 outbox items." }
      assert_includes run_task("work:drain"), "Visited 2 outbox items."
      assert_equal 2, RailsAiAdmin::WorkItem.where(status: "succeeded").count
    end
  end

  def test_assistant_tasks_recover_due_turns_and_prune_only_with_a_retention
    with_assistant do
      chat = new_chat
      admit_message(chat)
      assert_enqueued_jobs(1) { assert_includes run_task("assistant:scan"), "Scheduled 1 assistant chats." }
      LLMFixture.reply("Recovered")
      assert_includes run_task("assistant:drain"), "Visited 1 assistant chats."
      assert_includes transcript(chat).last.last, "Recovered"
      assert_raises(SystemExit) { capture_io { run_task("assistant:prune") } }
      RailsAiAdmin.configuration.assistant_retention = 30.days
      assert_includes run_task("assistant:prune"), "Deleted 0 assistant conversations."
      [ RailsAiAdmin::Assistant::Chat, RubyLLM::ActiveRecord::Usage ].each { |model| model.update_all(created_at: 31.days.ago, updated_at: 31.days.ago) }
      assert_includes run_task("assistant:prune"), "Deleted 1 assistant conversations."
    end
  end

  def test_prune_import_recipe_and_doctor_tasks
    with_collection do
      expired = selection
      RailsAiAdmin::Selection.where(id: expired.selection_ref).update_all(expires_at: 8.days.ago)
      assert_includes run_task("prune"), "Deleted 0 expired intents and 1 expired selections."
      assert_includes run_task("prune", "DAYS" => "0"), "Deleted 0 expired intents and 0 expired selections."
      assert_raises(SystemExit) { capture_io { run_task("prune", "DAYS" => "soon") } }
      assert_no_enqueued_jobs { run_task("recipes:scan") }
      draft = RailsAiAdmin::ImportDraft.create!(id: SecureRandom.uuid, actor_ref: context.actor_ref, tenant_ref: context.tenant_ref, security_version: "1",
        resource_key: "batch_customers", resource_signature: "x" * 64, filename: "rows.csv", row_count: 1, mapping: {}, excluded: [], status: "admitted", expires_at: 1.hour.from_now)
      draft.rows.create!(number: 2, status: "queued", input_blob: "sealed")
      assert_enqueued_with(job: RailsAiAdmin::ImportBatchJob, args: [ draft.id ]) { run_task("imports:scan") }
      assert_raises(SystemExit) { capture_io { run_task("doctor", "ONLY" => "warnings") } }
      output = begin
        run_task("doctor")
      rescue SystemExit
        flunk "the doctor reported an error for the contract host"
      end
      assert_match(/^\[\w+\] /, output)
    end
  end

  private

  def admit_message(chat)
    RailsAiAdmin::Assistant::Coordinator.admit!(chat, kind: "message", content: "Hello", admission_key: "message:#{SecureRandom.uuid}")
  end
end
