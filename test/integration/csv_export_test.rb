# frozen_string_literal: true

require "test_helper"
require "support/application"
require "support/essentials"

# CSV export of the current list behind its own grant.
class CsvExportIntegrationTest < ActionDispatch::IntegrationTest
  self.use_transactional_tests = false
  include DatabaseHelpers
  include EssentialFixtures

  def setup
    reset_database
    reset_essentials
    @article.update!(contact: "ada@example.com", settings: { "a" => 1 }, password: "stored password")
    Article.create!(account_id: 1, title: "=HYPERLINK(\"http://evil\")", views: -3)
    Article.create!(account_id: 1, title: "Quote \"me\", please", views: 7)
    Article.create!(account_id: 2, title: "Other tenant", views: 9)
    post "/test/sign_in/1"
  end

  def rows = response.body.delete_prefix("﻿").split("\r\n")

  def test_the_list_exports_with_its_grants_and_is_audited
    with_essential_resources do
      get "/backoffice/articles"
      assert_select "form[action='/backoffice/articles/exports'][data-turbo=false] input[type=submit][value='Export CSV']"
      post "/backoffice/articles/exports", params: { sort: "title", direction: "asc" }
      assert_response :success
      assert_equal "text/csv; charset=utf-8", response.media_type + "; charset=" + response.charset
      assert_match(/attachment; filename="articles-\d{8}-\d{4}\.csv"/, response.headers["Content-Disposition"])
      assert_includes response.headers["Cache-Control"], "no-store"
      assert_equal %("Id","Title","Views","Contact","Website","Opens at","Settings","Tags","Updated at"), rows.first
      assert_equal 4, rows.size
      # Title order depends on the database collation (punctuation may be
      # ignored), so rows are matched by content.
      data = rows.drop(1)
      assert data.any? { |row| row.include?(%("'=HYPERLINK(""http://evil"")","-3")) }, "formula text is neutralized"
      assert data.any? { |row| row.include?(%("First","1","ada@example.com","","","{""a"":1}")) }
      assert data.any? { |row| row.include?(%("Quote ""me"", please","7")) }
      refute_includes response.body, "Other tenant"
      refute_includes response.body, @article.password_digest
      audit = RailsAiAdmin::AuditEvent.last
      assert_equal [ "export", "succeeded", "articles" ], [ audit.operation, audit.status, audit.resource_key ]
      assert_includes audit.changed_fields, "title"
    end
  end

  def test_search_filters_and_read_grants_shape_the_file
    EssentialFixtures::Policy.read = %i[id title views]
    with_essential_resources do
      post "/backoffice/articles/exports", params: { q: "quote", filter: { views: { gte: "5" } } }
      assert_response :success
      assert_equal [ %("Id","Title","Views"), %("#{Article.find_by!(views: 7).id}","Quote ""me"", please","7") ], rows
    end
  end

  class ExportContext < TestContext
    class_attribute :delivery, :resolved_context

    def resolve_job(**) = resolved_context
    def deliver_csv_export(**options) = self.class.delivery.call(**options)
  end

  def queue_export(params = {})
    post "/backoffice/articles/exports", params: params.merge(delivery: "background")
    assert_response :see_other
    job = ActiveJob::Base.queue_adapter.enqueued_jobs.last
    assert_equal RailsAiAdmin::CsvExportJob, job.fetch(:job)
    job.fetch(:args)
  end

  def test_queued_export_is_private_scoped_and_delivered_once
    with_essential_resources do
      get "/backoffice/articles"
      assert_select "button[value=background]", count: 0
      post "/backoffice/articles/exports", params: { delivery: "background" }
      assert_response :not_found
    end
    with_essential_resources(context_adapter: ExportContext.name) do
      get "/backoffice/articles"
      assert_select "button[value=background]"
      args = queue_export(q: "Quote")
      refute_includes args.inspect, "Quote"
      ExportContext.resolved_context = context
      deliveries = []
      ExportContext.delivery = ->(**delivery) { deliveries << delivery }
      2.times { RailsAiAdmin::CsvExportJob.perform_now(*args) }
      file = deliveries.sole
      assert_equal [ context.actor_ref, :articles ], [ file.fetch(:context).actor_ref, file.fetch(:resource).key ]
      assert_includes file.fetch(:csv), 'Quote ""me""'
      refute_includes file.fetch(:csv), "First"
      refute_includes file.fetch(:csv), "Other tenant"
      assert_equal %w[requested succeeded], RailsAiAdmin::AuditEvent.where(correlation_ref: file.fetch(:export_id)).order(:id).pluck(:status)
    end
  ensure
    ExportContext.delivery = ExportContext.resolved_context = nil
  end

  def test_delivery_failure_can_retry_under_fresh_field_grants
    with_essential_resources(context_adapter: ExportContext.name) do
      ExportContext.resolved_context = context
      args = queue_export(q: "First")
      ExportContext.delivery = ->(**) { raise IOError }
      assert_raises(IOError) { RailsAiAdmin::CsvExportJob.perform_now(*args) }
      assert_equal "requested", RailsAiAdmin::AuditEvent.last.status
      EssentialFixtures::Policy.read = %i[id title]
      ExportContext.delivery = ->(csv:, **) do
        assert_includes csv, "First"
        refute_includes csv, "ada@example.com"
      end
      RailsAiAdmin::CsvExportJob.perform_now(*args)
      assert_equal "succeeded", RailsAiAdmin::AuditEvent.last.status
    end
  ensure
    ExportContext.delivery = ExportContext.resolved_context = nil
  end

  def test_worker_rechecks_export_grant_identity_expiry_and_row_limit
    ExportContext.delivery = ->(**) { flunk "Denied export reached the host" }
    with_essential_resources(context_adapter: ExportContext.name, export_limit: 2) do
      ExportContext.resolved_context = context
      over_limit = queue_export
      RailsAiAdmin::CsvExportJob.perform_now(*over_limit)
      assert_equal "EXPORT_LIMIT", RailsAiAdmin::AuditEvent.last.code
      changed_identity = queue_export
      ExportContext.resolved_context = context(actor: 2)
      RailsAiAdmin::CsvExportJob.perform_now(*changed_identity)
      assert_equal "failed", RailsAiAdmin::AuditEvent.last.status
      ExportContext.resolved_context = context
      revoked = queue_export(q: "Quote")
      EssentialFixtures::Policy.export = false
      RailsAiAdmin::CsvExportJob.perform_now(*revoked)
      assert_equal "failed", RailsAiAdmin::AuditEvent.last.status
      EssentialFixtures::Policy.export = true
      expired = queue_export(q: "Quote")
      travel 25.hours do
        RailsAiAdmin::CsvExportJob.perform_now(*expired)
        assert_equal "APPROVAL_EXPIRED", RailsAiAdmin::AuditEvent.last.code
      end
    end
  ensure
    ExportContext.delivery = ExportContext.resolved_context = nil
  end

  def test_export_needs_its_grant_csrf_and_a_bounded_list
    EssentialFixtures::Policy.export = false
    with_essential_resources do
      get "/backoffice/articles"
      assert_select "form.raa-export", count: 0
      post "/backoffice/articles/exports"
      assert_response :not_found
      EssentialFixtures::Policy.export = true
    end
    with_essential_resources(export_limit: 2) do
      post "/backoffice/articles/exports"
      assert_response :see_other
      follow_redirect!
      assert_select ".raa-notice, [role=status]", text: /more than 2 records/
    end
    with_essential_resources do
      post "/backoffice/articles/exports", params: { page: "2" }
      assert_response :success
      post "/backoffice/articles/exports", params: { sort: "views" }
      assert_response :unprocessable_content
    end
    assert_raises(RailsAiAdmin::ConfigurationError) do
      config = RailsAiAdmin::Configuration.new
      config.export_limit = 0
      config.finalize!
    end
  end

  def test_formula_injection_escapes_leading_newlines_and_whitespace_triggers
    Article.create!(account_id: 1, title: "\n=HYPERLINK(\"http://evil.example\")")
    Article.create!(account_id: 1, title: " =1+1")
    EssentialFixtures::Policy.read = %i[id title]
    with_essential_resources do
      post "/backoffice/articles/exports"
      assert_response :success
      assert_includes response.body, %("'\n=HYPERLINK(""http://evil.example"")")
      assert_includes response.body, %("' =1+1")
    end
  end
end
