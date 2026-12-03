# frozen_string_literal: true

# Run via rails runner in the packaged session/SQLite fixture on a new database.
raise "Use the test session/SQLite fixture" unless Rails.env.test? && defined?(CustomerAdmin) && defined?(OrderAdmin)
connection = ActiveRecord::Base.connection
raise "Use an empty disposable SQLite database" unless connection.adapter_name == "SQLite" && [ Account, Order, Customer, User ].none?(&:exists?)

module BenchmarkExportGrant
  def export_records?(context:, resource:)
    context.actor.role == "admin" && resource.key == :orders
  end
end

AdminPolicyAdapter.prepend(BenchmarkExportGrant)

def measure(size, name)
  2.times { yield }
  samples = Array.new(20) do
    queries = 0
    listener = ->(*) { queries += 1 }
    before = GC.stat(:total_allocated_objects)
    start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    ActiveSupport::Notifications.subscribed(listener, "sql.active_record") { yield }
    elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
    [ elapsed * 1000, queries, GC.stat(:total_allocated_objects) - before ]
  end
  latency, queries, allocations = samples.transpose
  puts "%d,%s,%.2f,%d,%d" % [ size, name, latency.sort.fetch(18), queries.max, allocations.sort.fetch(18) ]
end

ActiveRecord::Base.logger = nil
ActiveRecord::Base.transaction do
  tenant = Account.create!(name: "Synthetic benchmark")
  actor = User.create!(account: tenant, role: "admin", email: "bench@example.test", password: "synthetic-fixture-password")
  context = RailsAiAdmin::Context.new(actor: actor, tenant: tenant, security_version: actor.security_version.to_s)
  query = RailsAiAdmin::Queries::List
  puts "rows,workload,p95_ms,max_sql,p95_ruby_allocations"
  previous = 0
  [ 1_000, 100_000, 1_000_000 ].each do |size|
    range = "WITH RECURSIVE seq(n) AS (SELECT #{previous + 1} UNION ALL SELECT n + 1 FROM seq WHERE n < #{size})"
    connection.execute(<<~SQL)
      #{range} INSERT INTO customers (id, account_id, name, created_at, updated_at)
      SELECT n, #{tenant.id}, printf('Customer %07d', n), CURRENT_TIMESTAMP, CURRENT_TIMESTAMP FROM seq
    SQL
    connection.execute(<<~SQL)
      #{range} INSERT INTO orders (account_id, customer_id, number, state, created_at, updated_at)
      SELECT #{tenant.id}, n, printf('Order %07d', n), 'draft', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP FROM seq
    SQL
    previous = size
    measure(size, "customer_list") { raise unless query.new(context, CustomerAdmin).call.records.size == 25 }
    measure(size, "orders_by_customer") do
      page = query.new(context, OrderAdmin).call(filters: { "customer" => { "eq" => size.to_s } })
      raise unless page.records.sole.customer_id == size
    end
    measure(size, "export_matching_order") do
      export = RailsAiAdmin::Presentation::CsvExport.new(context, OrderAdmin).call(filters: { "customer" => { "eq" => size.to_s } })
      raise unless export.rows == 1
    end
  end
  raise ActiveRecord::Rollback
end
