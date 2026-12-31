---
layout: default
title: Review Surfaces
nav_order: 8
description: Save a native operation review as a persistent rails_tool_views Surface that confirms the same intent once.
---

# {{ page.title }}

{{ page.description }}
{: .fs-6 .fw-300 }

After reading this guide, you will know:

* How to opt in when your application already uses rails_tool_views.
* What the admin does and does not change in the shared runtime.
* How a Surface confirmation relates to the native confirmation page.
* Which authorization checks apply and what is not available yet.

## Opt In

Admin review Surfaces build on the host's own rails_tool_views installation. The
gem does not depend on it: add `rails_tool_views` (`>= 1.0.2`, `< 1.2`; boot checks the range)
to your Gemfile, run its installer migrations, then enable the admin
integration and choose the member operations that may be reviewed:

```ruby
# config/initializers/rails_ai_admin.rb
RailsAiAdmin.configure do |config|
  config.surfaces = true
end

class TicketAdmin < RailsAiAdmin::Resource
  # ...
  operation :triage, handler: "TriageTicketOperation", surface: true
end
```

Boot fails with a configuration error if `surfaces` is enabled but
rails_tool_views is not loaded, or if rails_tool_views' `parent_controller`
(by default `"::ApplicationController"`) does not name an
`ActionController::Base` subclass. rails_tool_views' own controller inherits that
class whenever the application eager loads, so an API-only or minimal host
without an `ApplicationController` would otherwise fail production boot. Add the
controller, or set `config.parent_controller` in your `RailsToolViews.configure`
block. Without the opt-in, the admin loads no
rails_tool_views code and draws no Surface routes. `rails_ai_admin:doctor`
reports the state under `surfaces`.

## What the Admin Leaves Alone

Your rails_tool_views `scope_resolver`, `parent_controller`, `agent_adapter`,
`auto_deliver`, mount and registry reset hook stay yours. The admin adds one
component, `raa_operation_review`, and its own endpoints under your admin mount:

| Route | Purpose |
| --- | --- |
| `POST /:resource/:id/operations/:operation/surface` | Save the current native review as a Surface |
| `GET /assistant/surfaces/:id` | Render it with fresh authorization |
| `POST /assistant/surfaces/:id/actions` | Confirm it |

These endpoints pass an explicit admin scope (`raa:actor:...` and
`raa:tenant:...`) and never your resolver. The component's policy denies any
caller that is not one of these endpoints for the same authenticated admin, so
your product mount cannot read or confirm admin Surfaces. Admin endpoints cannot
open your product Surfaces either. If your `to_prepare` hook calls
`RailsToolViews.reset_registry!`, the admin component re-registers itself
on next use; its contract never changes between reloads.

## One Intent, Two Places to Confirm

After an operation form's preview, the confirmation page offers **Continue in
an interactive review**. That saves the exact intent and input as a Surface the
user can reload or come back to until the intent expires
(`config.intent_ttl` for `:self`, [`config.approval_ttl`]({% link _core_features/approvals-and-undo.md %}#how-long-a-proposal-waits) for other approval modes). Submitting the Surface's **Confirm and execute** form is
the human confirmation. It runs the same shared Runner on the same intent, with
audit origin `surface`.

Whichever place confirms first performs the write; the other replays the
recorded receipt and changes nothing. The business write, audit, outbox Work
and the Surface's new revision commit together. If the record changed, access
was revoked or the intent expired, the Surface records that outcome and asks for
a new review. If the operation itself fails, nothing is saved and the user can
try again.

## Authorization

Every render and confirmation re-checks the current record through your policy
scope and show permission, and the Runner re-checks the operation, input grant,
security version, expiry and record version as it does for the native page. A
completed review is a receipt: viewing it requires your
`read_operation_receipt?` grant, and it shows the recorded input. Surface
props hold only the intent reference and canonical input; they grant nothing.

## Let an Assistant Propose

Mark an operation `assistant: true` (it requires `surface: true`) and give your
RubyLLM chat the admin's proposal tool, built for the signed-in admin and a
conversation reference your server owns:

```ruby
require "rails_ai_admin/integrations/propose_operation"

tool = RailsAiAdmin::Integrations::ProposeOperation.new(
  context: admin_context, conversation: "raa:conversation:#{conversation.id}"
)
RubyLLM.context { |config| config.openai_api_key = credentials.fetch(:admin_openai_key) }
  .chat(model: "gpt-4.1-mini").with_tools(tool).ask(question)
```

The tool offers only opted-in operations on resources the user can list. When
the model proposes one, the server re-runs the normal preflight with the user's
current permissions and presents the same review Surface. The model is told that
nothing has changed; the review says an assistant proposed it. Only the user's
own **Confirm and execute** applies it, once. A provider retry of the same tool
call shows the same review instead of creating another. Keep provider settings
in `RubyLLM.context`; the admin never changes your global RubyLLM
configuration.

Inside admin Chat, a resource that declares `assistant_changes :create, :update,
:destroy` also lets the model propose native changes with `propose_change`; see
[Admin Assistant]({% link _advanced/admin-assistant.md %}). Those reviews show before → after for
each field and use the same Confirm and Dismiss actions.

## Confirm or Dismiss

A Surface shows the operation's input and the proposed visible changes from its
pure preflight. **Confirm and execute** runs the operation once. **Dismiss**
expires the unconfirmed intent and changes nothing else; a dismissed review can
no longer be confirmed. A review shown inside an admin chat returns to that
chat after either action. The admin bundle registers rails_tool_views' own
Stimulus controller, so the Surface's saving and failure status texts appear.

## Edit Inputs Inside the Review

Declare `surface: :editable` instead of `surface: true` to let the reviewer
change the operation's inputs inside the Surface:

```ruby
operation :triage, handler: "TriageTicketOperation", surface: :editable, assistant: true
```

The native review and an assistant proposal in a chat then present
`raa_editable_form`. **Update preview** runs the operation's pure preflight on
the edited values, expires the shown intent and continues with a new one bound
to the new input; it writes no records. Confirm always applies the intent the
form currently shows. MCP sessions, which have no chat to show the form in,
keep the ordinary review.

## See the Result

After a review is confirmed, the Surface shows the committed receipt: the
changed fields you may read, the verification checks of an operation with a
`verify` hook, queued follow-up Work, and a link to its task, where an
undoable operation can be undone. See
[Approvals, Verification and Undo]({% link _core_features/approvals-and-undo.md %}).

The registered components are `raa_operation_review`, `raa_editable_form`,
`raa_execution_receipt`, `raa_task_progress` and the read-only cards
`raa_record_card`, `raa_record_table` and `raa_metric_card`. The doctor checks
that each key is registered by the admin.

## Not Available Yet

Surface templates are not in the override catalog. Assistant chats and their follow-up after a confirmation or a
dismissal are described in [Admin Chat]({% link _advanced/admin-assistant.md %}). A review ends by
Confirm or Dismiss; rails_tool_views' own close and retention of admin Surfaces
are not wired up.
