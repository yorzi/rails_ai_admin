# frozen_string_literal: true

step, expected = ARGV
raise "Incorrect installed gem" unless RailsAiAdmin::VERSION == expected
queue = step == "queue"
path = Rails.root.join("upgrade_job_ref")
migrations = ActiveRecord::Base.connection.select_value("SELECT COUNT(*) FROM schema_migrations").to_i
if defined?(CustomerAdmin)
  tenant = queue ? Account.create!(name: "Upgrade tenant") : Account.find_by!(name: "Upgrade tenant")
  record = queue ? Customer.create!(account: tenant, name: "Upgrade sample") : Customer.find_by!(account: tenant, name: "Upgrade sample")
  resource, operation, input = CustomerAdmin, :bulk_award_points, { "amount" => 7 }
else
  tenant = queue ? Tenant.create!(name: "Upgrade tenant") : Tenant.find_by!(name: "Upgrade tenant")
  record = queue ? SupportTicket.create!(tenant: tenant, subject: "Upgrade ticket") : SupportTicket.find_by!(tenant: tenant, subject: "Upgrade ticket")
  resource, operation, input = TicketAdmin, :bulk_triage, { "decision" => "triage" }
end

if queue
  attrs = { email: "upgrade@example.test", role: "admin", password: "synthetic-fixture-password" }
  actor = if resource.key == :customers
    User.create!(**attrs, account: tenant)
  else
    staff = StaffUser.create!(**attrs)
    staff.tenant_memberships.create!(tenant: tenant)
    staff
  end
  context = RailsAiAdmin::Context.new(actor: actor, tenant: tenant, security_version: actor.security_version.to_s)
  selection = RailsAiAdmin::Selections::Builder.new.capture(context: context, resource: resource, target_ids: [ record.id ])
  runner = RailsAiAdmin::Collections::Runner.new
  proposal = runner.preflight(context: context, resource: resource, operation: operation, selection_ref: selection.selection_ref, input: input)
  raise proposal.code unless proposal.respond_to?(:intent)
  result = runner.admit(context: context, intent_ref: proposal.intent.id, input: input, human_confirmed: true)
  raise result.code unless result.accepted?
  fixture = { job: result.job_ref, migrations: migrations, record: record.id, tenant: tenant.id }
  if ActiveRecord::Base.connection.table_exists?(:rails_ai_admin_access_tokens)
    require "rails_ai_admin/mcp"
    token, = RailsAiAdmin::Mcp::AccessToken.issue!(context, name: "Upgrade fixture", lifetime: "30")
    fixture[:token_id] = token.id
  end
  path.write(JSON.generate(fixture))
else
  initial = JSON.parse(path.read)
  extra = expected == "0.5.0" ? 0 : 8
  if initial["token_id"]
    require "rails_ai_admin/mcp"
    token = RailsAiAdmin::Mcp::AccessToken.active.find(initial.fetch("token_id"))
    if expected != "0.5.0"
      extra += 1 # The assistant-enabled host also installs the token access-mode migration.
      raise "Existing token lost its proposal access" unless token.access_mode == "propose"
    end
  end
  raise "Fixture or migration count changed" unless initial["record"] == record.id && initial["tenant"] == tenant.id &&
    migrations == initial.fetch("migrations") + extra
  job = RailsAiAdmin::OperationRun.find(initial.fetch("job"))
  raise "Pending job missing" unless job.status == "queued"
  dispatcher = RailsAiAdmin::Collections::Dispatcher.new
  2.times { dispatcher.run(job.id) }
  raise "Recovered job has status #{job.status}" unless job.reload.status == "succeeded"
  record.reload
  correct = resource.key == :customers ? record.points == 7 : record.state == "triaged" && RailsAiAdmin::WorkItem.count == 1
  raise "Duplicate or missing domain effect" unless correct
  puts "Resumed the 0.5.0 approved collection and checked repeat delivery on #{expected} (#{migrations} migrations)."
end
