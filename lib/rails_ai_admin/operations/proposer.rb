# frozen_string_literal: true

module RailsAiAdmin
  module Operations
    # A proposal for another reviewer can wait for days (config.approval_ttl), so
    # the person who made it must still hold the access they made it with. The
    # reviewer's own grants govern the write; this keeps a second person behind
    # it. Recipes check their principal the same way (Recipes.check_approval!).
    module Proposer
      module_function

      # Without a context adapter that resolves people outside a request there is
      # no one to ask, and only the reviewer's checks apply.
      def current?(run, reviewer:)
        ref = run.try(:proposed_by_actor_ref).presence || run.actor_ref
        return reviewer.security_version == run.security_version if ref == reviewer.actor_ref
        adapter = RailsAiAdmin.configuration.context_adapter&.constantize&.new
        return true unless adapter.respond_to?(:resolve_job)
        context = ActiveRecord::Base.while_preventing_writes do
          adapter.resolve_job(actor_ref: ref, tenant_ref: run.tenant_ref, security_version: run.security_version)
        end
        context.is_a?(Context) && context.actor_ref == ref && context.tenant_ref == run.tenant_ref &&
          context.security_version == run.security_version
      rescue AccessDenied, ActiveRecord::RecordNotFound
        false # a deleted or refused person
      end
    end
  end
end
