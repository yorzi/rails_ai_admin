# frozen_string_literal: true

module RailsAiAdmin
  # The job carries an encrypted list definition. Its receipt names the actor
  # and tenant. The host owns the private destination and its retention policy.
  class CsvExportJob < ActiveJob::Base
    queue_as { RailsAiAdmin.configuration.queue_name }
    self.log_arguments = false
    PURPOSE = "rails-ai-admin/csv-export/v1"

    def self.available?
      adapter = RailsAiAdmin.configuration.context_adapter&.constantize
      adapter && adapter.method_defined?(:resolve_job) && adapter.method_defined?(:deliver_csv_export)
    end

    def self.request!(context, resource, state)
      raise AccessDenied unless available?
      access = Authorization::Access.new(context, resource)
      access.authorize_export!
      scope = state["scope"] || access.named_scopes.find(&:default?)&.name&.to_s || Queries::NamedScope::NONE
      ref = SecureRandom.uuid
      payload = { "version" => context.security_version, "zone" => context.time_zone, "list" => state.merge("scope" => scope) }
      token = encryptor.encrypt_and_sign(payload, purpose: ref, expires_in: 24.hours)
      receipt = AuditEvent.create!(actor_ref: context.actor_ref, tenant_ref: context.tenant_ref, resource_key: resource.key.to_s,
        operation: "export", status: "requested", code: "QUEUED", correlation_ref: ref, origin: "ui", created_at: Time.current)
      unless perform_later(receipt.id, token)
        AuditEvent.create!(actor_ref: receipt.actor_ref, tenant_ref: receipt.tenant_ref, resource_key: receipt.resource_key,
          operation: "export", status: "failed", code: "ENQUEUE_FAILED", correlation_ref: ref, origin: "ui", created_at: Time.current)
        raise ConfigurationError, "CSV export could not be enqueued"
      end
      ref
    end

    def self.encryptor
      secret = Rails.application.key_generator.generate_key(PURPOSE, ActiveSupport::MessageEncryptor.key_len)
      ActiveSupport::MessageEncryptor.new(secret, serializer: JSON)
    end

    def perform(id, token)
      receipt = AuditEvent.find_by(id: id, operation: "export", status: "requested")
      return unless receipt
      receipt.with_lock do
        next if AuditEvent.where(correlation_ref: receipt.correlation_ref, operation: "export", status: %w[succeeded failed]).exists?
        begin
          payload = self.class.encryptor.decrypt_and_verify(token, purpose: receipt.correlation_ref)
          raise AccessDenied, "APPROVAL_EXPIRED" unless payload
          raise AccessDenied unless self.class.available?
          adapter = RailsAiAdmin.configuration.context_adapter.constantize.new
          context = adapter.resolve_job(actor_ref: receipt.actor_ref, tenant_ref: receipt.tenant_ref, security_version: payload.fetch("version"))
          unless context.is_a?(Context) && context.actor_ref == receipt.actor_ref && context.tenant_ref == receipt.tenant_ref &&
              context.security_version == payload.fetch("version") && context.time_zone == payload.fetch("zone")
            raise AccessDenied
          end
          resource = RailsAiAdmin.registry.fetch(receipt.resource_key)
          result = Presentation::CsvExport.new(context, resource).from_list(payload.fetch("list"))
        rescue AccessDenied => error
          finish(receipt, "failed", error.code)
          next
        end
        if result.too_many
          finish(receipt, "failed", "EXPORT_LIMIT")
          next
        end
        adapter.deliver_csv_export(context: context, resource: resource, csv: result.body, export_id: receipt.correlation_ref)
        finish(receipt, "succeeded", "OK", result.fields)
      end
    end

    private

    def finish(receipt, status, code, fields = [])
      AuditEvent.create!(actor_ref: receipt.actor_ref, tenant_ref: receipt.tenant_ref, resource_key: receipt.resource_key,
        operation: "export", status: status, code: code, correlation_ref: receipt.correlation_ref,
        origin: "job", changed_fields: fields, created_at: Time.current)
    end
  end
end
