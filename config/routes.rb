# frozen_string_literal: true

RailsAiAdmin::Engine.routes.draw do
  # HTML only: "/orders/1.5" is not record 1 in format "5" (RAA-022).
  scope format: false do
  root to: "dashboard#index"
  # Drawn only for hosts that opt in and load rails_tool_views themselves.
  if RailsAiAdmin.configuration.surfaces
    get "assistant/surfaces/:surface_id", to: "surfaces#show", as: :admin_surface
    post "assistant/surfaces/:surface_id/actions", to: "surfaces#act", as: :admin_surface_actions
    post ":resource/:id/operations/:operation/surface", to: "surfaces#create", as: :operation_surface
  end
  # Drawn only for hosts that opt in and load ruby_llm themselves.
  if RailsAiAdmin.configuration.assistant
    get "assistant", to: "assistant#index", as: :assistant
    get "assistant/drawer", to: "assistant#drawer", as: :assistant_drawer
    post "assistant/conversations", to: "assistant#create", as: :assistant_conversations
    get "assistant/conversations/:chat_ref", to: "assistant#show", as: :assistant_conversation
    post "assistant/conversations/:chat_ref/messages", to: "assistant#message", as: :assistant_messages
    post "assistant/conversations/:chat_ref/cancel", to: "assistant#cancel", as: :cancel_assistant_conversation
    post "assistant/conversations/:chat_ref/retry", to: "assistant#retry_turn", as: :retry_assistant_conversation
    post "assistant/conversations/:chat_ref/archive", to: "assistant#archive", as: :archive_assistant_conversation
    # Reviews of an assistant's bulk change; the page writes nothing.
    get "selections/:selection_ref/bulk_change", to: "bulk_changes#show", as: :bulk_change
    post "selections/:selection_ref/bulk_change", to: "bulk_changes#create", as: :apply_bulk_change
    post "selections/:selection_ref/bulk_change/revise", to: "bulk_changes#revise", as: :revise_bulk_change
  end
  # Drawn only for hosts that opt in; MCP builds on the assistant setup.
  if RailsAiAdmin.configuration.mcp
    post "mcp", to: "mcp#handle", as: :mcp
    get "mcp", to: "mcp#unsupported"
    delete "mcp", to: "mcp#unsupported"
    get "mcp/tokens", to: "mcp_tokens#index", as: :mcp_tokens
    post "mcp/tokens", to: "mcp_tokens#create"
    # An older app instance must never handle a form that requests read-only access.
    post "mcp/tokens/issue", to: "mcp_tokens#create", as: :issue_mcp_token
    post "mcp/tokens/:id/revoke", to: "mcp_tokens#revoke", as: :revoke_mcp_token
  end
  get "search", to: "search#index", as: :global_search
  get "audit", to: "audit#index", as: :audit_log
  get "tasks", to: "tasks#index", as: :admin_tasks
  get "tasks/recipes/library", to: "recipes#index", as: :admin_recipes
  post "tasks/recipes/:slug/run", to: "recipes#create", as: :trigger_admin_recipe
  get "tasks/:id", to: "tasks#show", as: :admin_task
  post "tasks/:id/approve", to: "tasks#approve", as: :approve_admin_task
  post "tasks/:id/dismiss", to: "tasks#dismiss", as: :dismiss_admin_task
  post "tasks/:id/undo", to: "tasks#undo", as: :undo_admin_task
  get "jobs", to: "collection_jobs#index", as: :collection_jobs
  get "jobs/:job_ref", to: "collection_jobs#show", as: :collection_job
  post "jobs/:job_ref/cancel", to: "collection_jobs#cancel", as: :cancel_collection_job
  post "jobs/:job_ref/retry_failed", to: "collection_jobs#retry_failed", as: :retry_failed_collection_job
  get ":resource/operations/:operation", to: "collection_operations#new", as: :collection_operation_form
  post ":resource/operations/:operation/preflight", to: "collection_operations#preflight", as: :collection_operation_preflight
  post ":resource/operations/:operation/execute", to: "collection_operations#execute", as: :collection_operation_execute
  post ":resource/selections", to: "selections#create", as: :capture_selection
  get ":resource/reports", to: "saved_queries#index", as: :saved_queries
  post ":resource/reports", to: "saved_queries#create"
  patch ":resource/reports/:id", to: "saved_queries#update", as: :saved_query
  delete ":resource/reports/:id", to: "saved_queries#destroy"
  post ":resource/views", to: "saved_views#create", as: :saved_views
  get ":resource/quality/rules", to: "quality_rules#index", as: :quality_rules
  get ":resource/quality/rules/:rule/merge/:group/:id", to: "quality_rules#merge", as: :quality_merge
  get ":resource/quality/rules/:rule", to: "quality_rules#show", as: :quality_rule
  get ":resource/deleted", to: "deleted_records#index", as: :deleted_records
  post ":resource/deleted/:id/restore", to: "deleted_records#restore", as: :restore_deleted_record
  delete ":resource/views/:id", to: "saved_views#destroy", as: :saved_view
  post ":resource/exports", to: "exports#create", as: :resource_export
  get ":resource/imports/new", to: "imports#new", as: :new_resource_import
  get ":resource/imports/template", to: "imports#template", as: :resource_import_template
  get ":resource/imports/drafts/:id", to: "imports#show", as: :resource_import_draft
  match ":resource/imports/drafts/:id", to: "imports#update", via: [ :patch, :post ]
  post ":resource/imports/drafts/:id/suggest", to: "imports#suggest", as: :suggest_resource_import_draft
  get ":resource/imports/drafts/:id/failed", to: "imports#failed", as: :failed_resource_import
  post ":resource/imports/drafts/:id/cancel", to: "imports#cancel", as: :cancel_resource_import
  post ":resource/imports/drafts/:id/retry", to: "imports#retry_failed", as: :retry_resource_import
  post ":resource/imports/drafts/:id/confirm", to: "imports#confirm", as: :confirm_resource_import_draft
  post ":resource/imports", to: "imports#create", as: :resource_imports
  get "selections/:selection_ref", to: "selections#show", as: :selection
  get "selections/:selection_ref/destroy", to: "selections#confirm_destroy", as: :confirm_destroy_selection
  post "selections/:selection_ref/destroy", to: "selections#destroy", as: :destroy_selection
  get ":resource/:id/operations/:operation", to: "operations#new", as: :operation_form
  post ":resource/:id/operations/:operation/preflight", to: "operations#preflight", as: :operation_preflight
  post ":resource/:id/operations/:operation/execute", to: "operations#execute", as: :operation_execute
  get ":resource/forms/recover", to: "resources#recover_form", as: :recover_resource_form
  get ":resource/references/search", to: "references#search", as: :reference_search
  get ":resource/new", to: "resources#new", as: :new_resource
  get ":resource/:id/edit", to: "resources#edit", as: :edit_resource
  get ":resource/:id/confirm_destroy", to: "resources#confirm_destroy", as: :confirm_destroy_resource
  get ":resource/:id/history", to: "resources#history", as: :resource_history
  get ":resource/:id/files/:field", to: "files#show", as: :resource_file
  get ":resource", to: "resources#index", as: :resources
  post ":resource", to: "resources#create"
  get ":resource/:id", to: "resources#show", as: :resource
  patch ":resource/:id", to: "resources#update"
  delete ":resource/:id", to: "resources#destroy"
  end
end
