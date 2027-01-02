# Changelog

## Unreleased

## 1.0.0 (2027-01-02)

The first stable release. It includes the internal 0.6 through 0.9 milestones: a Tasks inbox with second-person approval, undo, saved reports, staged CSV imports, data quality checks, background changes to more than 100 records, recipes, an assistant that knows the open page, read-only MCP connections and support for Rails 7. [What's new in 1.0](https://rails-ai-admin.wangyaodi.com/whats-new-in-1-0/)

- **From 0.5.0:** eight core migrations, the reserved `tasks` key and six changed template contracts. MCP hosts copy one more migration. [Upgrade guide](https://rails-ai-admin.wangyaodi.com/upgrading/)
- **From 1.0.0.rc2:** no new migrations, grants or template contract revisions. Proposals for a second person now wait seven days by default. [Upgrade notes](https://rails-ai-admin.wangyaodi.com/upgrading/#upgrade-from-100rc2-to-100)

The changes below are since `1.0.0.rc2`.

### Changed

- **Proposals wait for their reviewer.** A proposal that another person may approve now waits for the new `config.approval_ttl`, seven days by default (60 seconds to 30 days). Before, it lapsed after `intent_ttl`, which is 15 minutes by default and at most 60. This covers member and collection operations, merges and recipe proposals. `intent_ttl` still bounds `:self` operations. To keep the earlier wait, set `config.approval_ttl = config.intent_ttl`. [How long a proposal waits](https://rails-ai-admin.wangyaodi.com/approvals-and-undo/#how-long-a-proposal-waits)
- **The proposer must still have access.** The engine compares the proposer's current `security_version` with the one on the proposal. It uses the current request for a proposer approving in person and the context adapter's `resolve_job` for a different reviewer. A missing person or a version change invalidates the proposal (`APPROVAL_INVALIDATED`). The task page says so and still offers **Dismiss proposal**. Hosts without `resolve_job` cannot recheck an absent proposer.
- The Tasks badge in the menu reads waiting proposals in batches. Its number of queries no longer grows with each proposal.

### Fixed

- On phones and narrow windows, the open assistant no longer covers every page you open next. It closes when you follow a link and keeps the conversation. Beside the page on wide screens it stays open as before.
- The **Target** link on a review card in a conversation opens the record. Before, it did nothing.
- On Saved reports, **Remove from Overview** and **Delete report** are outlined buttons side by side, and deleting is red. Before, both looked like the page's main action.
- The CSV import review always shows its last step. **Confirm creation** stays disabled until every selected row is valid, and the page says what it waits for. Before, the button was missing without an explanation.
- Each value in the CSV import review names its field, so a row with empty cells can be read. **Suggest column mapping with AI** and **Update preview** are secondary buttons.
- A single-line input with an error has a red border, as text areas and selects already did.
- Rows in the job and conversation lists keep their side padding instead of touching the border.
- **Pin** and close in the assistant drawer are compact with a mouse. For touch they keep their size.
- Execution receipts and task progress cards lay out their title and status as a header row, like the other assistant cards. Their status has a color, as in the task list.
- **Review failed records for retry** on a collection job says why nothing can be retried, for example when you can no longer access the failed records. Before, the page failed with a server error.
- `RailsAiAdmin::Recipes.configure!` names the setting it refuses, such as an unknown scope or a missing rule. Before, every mistake in a plan or schedule read "Validation failed: is invalid".
- A conversation names data quality checks and CSV import reviews in its activity lines. Before, they read "Used a tool".
- The assistant guide, the offline demo and the packaged host use `gpt-6-luna`. OpenAI retires `gpt-4.1-mini` on 2027-01-14, and RubyLLM 2.3 no longer knows `gpt-4.1-nano`, the guide's earlier fallback model. If you copied either name, change `config.assistant_model` or `config.assistant_fallback_models` in your host.

## 1.0.0.rc2 (2026-12-22)

The second release candidate makes the admin interface more consistent, fixes recipes and CSV import reporting, and supports rails_tool_views 1.1. There are no new migrations, grants or template contract revisions since `1.0.0.rc1`. Copied templates keep working with their earlier look.

To upgrade, pin `gem "rails_ai_admin", "1.0.0.rc2"`, run `bundle update rails_ai_admin --conservative` and check the host with `bin/rails rails_ai_admin:doctor`. RubyGems still selects 0.5.0 by default. [Upgrade notes](https://rails-ai-admin.wangyaodi.com/next/upgrading/#upgrade-from-100rc1-to-100rc2)

### Admin interface

- Every menu entry has an icon, including the engine's own tools, and a resource without one shows the grid. The menu stays in view beside long pages. On phones the menu button sits in the header, and short pages no longer leave a gap below it.
- Lists put the match count, reset link and saved views on one line. Number columns align at the end. Empty lists replace the table and offer **Reset list** when search, a tab or filters hide the records.
- Every review page shows a proposed change the same way, with the new value marked. Tasks, jobs, conversations and MCP tokens show their status as a word with a color.
- Long forms keep **Save** in reach. Search results, related records, jobs and conversations are listed in rows. Status pages link back to Overview. Controls are more compact with a mouse and keep their 44-pixel size for touch.

### Fixed

- One recipe with an unreadable schedule no longer stops the scan for the recipes after it. The error is reported through `Rails.error`.
- With `overlap: "queue_one"`, the waiting run starts when the current run ends. Before, it waited for the next scan.
- The import review page lists the reason for each of the first 50 failed rows. Before, it showed only their count.
- Data quality results name each record by its label instead of only its ID.

### Changed

- `rails_tool_views` 1.1 is supported. The accepted range is `>= 1.0.2`, `< 1.2`.
- **Update Trix in your host.** The rich text editor comes from the host's `action_text-trix`. Version 2.1.20 fixes stored XSS through pasted HTML (GHSA-9r93-g3mq-3hqw) and a sanitizer bypass (GHSA-gvfx-pgvh-w672). Run `bundle update action_text-trix crass --conservative`. The development lockfile uses 2.1.21, and crass 1.0.10 for GHSA-cpc4-vxpc-8mf7 and GHSA-r354-rvfx-wqvc.
- The documentation site has a new home page and uses the admin's own colors and system fonts. It no longer loads fonts from Google.

## 1.0.0.rc1 (2026-12-12)

This first release candidate has the same runtime behavior, migration set and template revisions as `1.0.0.pre.3`. To upgrade from that preview, pin `gem "rails_ai_admin", "1.0.0.rc1"`, run `bundle update rails_ai_admin --conservative` and check the host with `bin/rails rails_ai_admin:doctor`. No new database migrations are required from pre.3.

- The [direct upgrade guide](https://rails-ai-admin.wangyaodi.com/next/upgrading/) covers the reserved `tasks` key, writable associations, all six changed template contracts since 0.5.0 and the additional migration for MCP hosts.
- SQLite and PostgreSQL CI now resume a queued collection after upgrading from 0.5.0 and after restoring the original snapshot.
- The assistant suite compares full tool definitions on replay. We refreshed 43 of 50 OpenRouter recordings using synthetic data. [Results and limits](https://github.com/yorzi/rails_ai_admin/blob/v1.0.0.rc1/COMPATIBILITY.md)
- The [installation guide](https://rails-ai-admin.wangyaodi.com/next/getting-started/) distinguishes the published package from the development checkout. RubyGems still selects 0.5.0 by default.

## 1.0.0.pre.3 (2026-12-10)

- **Breaking:** the engine reserves the `tasks` resource key for the task inbox. A resource registered with `key :tasks` now raises `ConfigurationError` at boot; previously `/tasks` and `/tasks/:id` opened the inbox instead of that resource. Rename the key, for example to `key :project_tasks`, and keep the model and table. The resource generator refuses a named `Task` and skips it during automatic discovery. [Upgrade instructions](https://rails-ai-admin.wangyaodi.com/next/upgrading/#upgrade-from-100pre2-to-100pre3)
- New MCP tokens default to read-only access. Operators can opt into reviewed proposals per connection. Existing tokens keep their proposal capability after the assistant migration. [Upgrade instructions](https://rails-ai-admin.wangyaodi.com/next/upgrading/#upgrade-mcp-connections-after-100pre2)
- The Pundit adapter forwards `share_reports?` and `run_recipe?(slug)` to the mapped resource policy. Before, Pundit hosts could not share a report or configure a recipe even when the policy allowed it. A missing, private or non-`true` predicate still denies. [Pundit guide](https://rails-ai-admin.wangyaodi.com/next/pundit-and-devise/)
- The sidebar lists Overview and the host's resource groups first. Assistant, Tasks, Collection jobs, Audit log and MCP access move to an **Admin tools** group below them and appear only when the operator has access. Hosts that override the layout keep their own order.
- When the assistant is opened from a list page, its context includes the tab and sort the page actually applies, including host defaults. The resource name above an assistant result table links to the native list only when that list can reproduce the same search, tab, sort and filters under current grants. Queries with OR groups or related-record conditions, and tables saved without a query definition, show the name as plain text and keep their record links.

## 1.0.0.pre.2 (2026-12-08)

- Resources can declare `require_import_review` to send every native CSV import through draft confirmation. Upload form overrides advance to revision 4.
- The doctor explains which integrations depend on the standard mount helper when the host uses a custom helper name.
- Upgrading from `1.0.0.pre.1` requires no new database migrations. Pin `gem "rails_ai_admin", "1.0.0.pre.2"` and run `bundle update rails_ai_admin --conservative`.

## 1.0.0.pre.1 (2026-12-05)

This is the first installable preview of 1.0. Pin `gem "rails_ai_admin", "1.0.0.pre.1"` to try it in a host app. The 0.6 through 0.9 milestones are included in the direct upgrade from 0.5.0. Hosts upgrading from 0.5.0 copy eight engine migrations with `bin/rails generate rails_ai_admin:install --skip` and run `bin/rails db:migrate`. Check overrides of the layout (contract 7), resource list (11), dashboard (5) and import upload form (3). See the [upgrade guide](https://rails-ai-admin.wangyaodi.com/next/upgrading/).

- **Rails 7 host support.** The 1.0 line supports Rails 7.0.10+, 7.1.6+ and 7.2.4+ within each minor, alongside Rails 8.1.4.1+. Ruby 3.3+ is required. On Rails 7 pin JSON to 2.x (at least 2.13). Chat with review Surfaces requires Rails 7.2 or later on a supported line.
- **Background CSV exports.** Hosts can enable private delivery through their context adapter. The worker rechecks identity, list scope and export permissions, and records the outcome under a stable delivery ID.
- **Scoped lists and reports.** Named scopes now stay lazy when a list, count or export applies the tenant policy and filters. This avoids allocating every matching model before pagination.
- **Stop a running CSV import.** The owner can stop remaining rows from the review page. Already committed rows keep their receipts. Tasks records cancellation and repeated delivery cannot restart the batch.
- **Association membership.** Reference fields can require separate attach and detach grants. Changing parents requires both decisions. Association panels respect each child’s back-reference visibility. Destructive direct collection writers are refused.
- **Admin interface.** Resource lists keep search, filters and creation in reach, with CSV and reporting under **List tools**. Selecting rows reveals bulk actions. Overview identifies counts limited to a default tab. The assistant docks on wide screens and opens a keyboard-accessible dialog on smaller screens. The local demo includes the updated account chooser and walkthrough.
- **Propose-only recipes.** Configure a manual, scheduled or event-driven recipe with an explicit owner, principal, time zone and budget. Read findings in Tasks or send a fixed proposal to a separate reviewer. A new recipe version or revoked grant invalidates pending approval. A run that finds the same targets as an open proposal adds to that task. A proposal the runner refuses fails only that run. [Recipes](https://rails-ai-admin.wangyaodi.com/next/recipes/).
- **Saved reports.** Save a list or a chat result, give it a name, optionally share it within the tenant and pin it to Overview. Grouped chat metrics and dashboard widgets display a chart together with the numbers, using current permissions.
- **Resumable CSV imports.** Larger reviewed files run in the background, 25 rows per job. A progress task keeps the receipt, and failed rows can be downloaded or retried without repeating successful creates. The offline demo includes a 125-row file and a two-person recipe review.
- **Data quality checks (0.8 development).** Register a host rule to check scoped records for duplicate or missing values. Operators can inspect the evidence from the resource list, correct a record through the existing form or operation, and run the check again. Empty or space-only text never counts as a duplicate value, and evidence must name declared, visible scalar fields. Chat and MCP expose read-only checks under the additional assistant grant. Resource list overrides advance to revision 10. [Data quality rules](https://rails-ai-admin.wangyaodi.com/next/data-quality/).
- **Reviewed merges and reference checks (0.8 development).** Compare duplicate candidates and their visible dependent counts, select a survivor and confirm a host-defined merge through the operation runner. Separate approvers can review the same candidates in Tasks. Quality rules can also flag unavailable `belongs_to` references. [Data quality rules](https://rails-ai-admin.wangyaodi.com/next/data-quality/).
- **Related searches and calendar breakdowns (0.8 development).** Filter by the presence or absence of scoped related records, search a related resource using its granted search fields, and group a metric by category and calendar period in one request.
- **Reviewed CSV imports (0.8 development).** Map unfamiliar headers, inspect validation errors and duplicate matches, and exclude rows before creating up to 100 records. Optional AI suggestions use only headers and permitted field definitions. A chat review card opens the latest draft under the operator’s current permissions. Existing hosts need the import-drafts migration and revision 2 of any upload-form override. [CSV export and import](https://rails-ai-admin.wangyaodi.com/next/csv-export/).
- **Recorded evidence for 0.8:** OpenRouter recordings (2026-11-26) send the new `relation_filters` schema (`_exists`, `_none`, `_query`) to `openai/gpt-6-luna`, `anthropic/claude-haiku-5.5` and `google/gemini-3.8-flash`, and all three answer the relation question correctly. The evaluation set has 33 questions (new: active customers without invoices, monthly counts split by status, a quality check); GPT-6 Luna used `_exists: false`, `period_field` and `run_quality_rule`, and the recorded run passes 32 of 33.
- **A second person can approve an operation (ADR 0026).** `approval_mode :separate_actor` or `:any_reviewer` on an operation, or `operation :key, ..., approval:` on a resource, makes another person confirm it. The proposer cannot confirm a `:separate_actor` proposal (`SELF_APPROVAL_FORBIDDEN`). Approving needs the new `approve_operation?` grant (never granted by `FullAccessAdapter`) plus the operation's own grants; the run and its audit event record proposer, approver, the approver's security version and an optional note. Background collection workers act with the approver's current authority. The approval mode is part of the operation fingerprint, so tightening it invalidates open intents.
- **Tasks page.** `/tasks`, behind the new `view_tasks?` grant, lists proposals you may approve, running jobs, finished operations and your own proposals, with a header badge for pending approvals. A proposal's page shows the input that will execute, each target (the first 25 of a selection) with changes recomputed under the approver's grants, and refuses approval when a target changed. Dismissing a proposal locks it and writes an audit event. Tasks are derived from operation runs; they hold no authority of their own.
- **Check a result after it commits.** A custom operation may define `verify(context, record, input)` returning `check_pass`, `check_warn` and `check_fail` results. It runs after the business write commits, with writes prevented and in its own savepoint, so a failing check, an exception or a database error never rolls the write back. The status (`passed`, `warning`, `failed`, `error`) is stored on the run and shown on the task, the receipt and `Result#verification`.
- **Undo a committed change once.** A custom operation declared `reversible true` saves `undo_snapshot` before it runs and implements `compensate`; a resource may declare `undoable :update` (previous values of the changed fields, never passwords, files, rich text, reference lists, hidden or virtual fields) and `undoable :destroy` (with `soft_delete`). Undo needs the new `undo_operation?` grant and the grant of the action it mirrors (update or restore), runs only while the record is at the version the operation left, at most once, as a new audited run. The task page shows what an undo will restore before you confirm it.
- **Collection operations and bulk changes above 100 records.** Selections for a collection operation, and `propose_bulk_change` by query, filters, `any` or `relation_filters`, may hold up to `config.async_bulk_limit` records (default 1,000, at most 10,000). The review previews 25 and checks the rest; confirming queues one background job that processes `config.async_bulk_chunk_size` items (default 50) per worker job and continues itself only after a full chunk. A large bulk change that cannot be queued stays open. A failed or partial job offers **Review failed records for retry**, a new selection of the failed records linked through `retry_of_run_id`. Bulk delete stays synchronous and limited to 100. `describe_resource` reports `max_records` and `max_ids`.
- **More review Surfaces.** `surface: :editable` presents `raa_editable_form`, where **Update preview** replaces the intent with a freshly checked one before confirming. A confirmed review shows the execution receipt (readable changed fields, verification, Work, undo link); a large bulk change queued from a chat shows `raa_task_progress` under its review card. A native receipt is shown to its own actor or to people with the record history grant. While a reply streams, the conversation polls a small status frame instead of re-rendering every card.
- **Contextual assistant drawer (`PageContext`):** An accessible shell drawer is available from the admin header on list, record and fixed-selection pages whenever `config.assistant` is enabled and the actor has assistant access. Pages issue an encrypted, actor/tenant/epoch-bound `PageContext` token representing the current record, fixed `Selection` or canonical `ListState`; operators can follow navigation, pin or remove the context chip, and capture a list selection directly into the assistant (`Ask assistant`). Tampered, foreign-tenant or revoked tokens fail closed. When a token (one hour) or its selection has expired, the message is not sent, its text stays in the message box and the drawer drops the context (and full-page start forms recover with top-level navigation). Drawer `sessionStorage` is scoped by an HMAC owner digest and recovers cleanly from missing frames. The drawer keeps the open conversation across page navigation.
- **Per-resource/field semantic descriptions, OR filters and single-hop relation filters:** Resources may declare `description "..."` and fields may declare `description: "..."`, surfaced in `list_resources` and `describe_resource` strictly under current read grants. `Queries::List`, `search_records`, `count_records` and `aggregate_records` now support bounded `OR` filter groups (`any`, up to 5 groups) and single-hop relation filters (`relation_filters`, up to 3 relations) across declared `belongs_to` fields and `has_many`/`has_one` panels compiled as `IN` subqueries over the target resource's policy scope, soft-delete filter, `assistant?` grant and target filter grants without multiplying aggregate rows. `describe_resource` lists granted `filter_relations`.
- **Read-only interactive `RailsToolViews` surfaces:** When `config.surfaces` is enabled, `get_record`, `search_records` and `aggregate_records` present server-registered read-only surfaces (`raa_record_card`, `raa_record_table`, `raa_metric_card`) through admin-owned endpoints without modifying host globals. Every render re-authorizes and re-reads/recomputes live data under current grants, and transcripts fall back cleanly when `config.surfaces` is off.
- **Recorded evidence for 0.6:** New OpenRouter recordings (2026-11-25) cover the drawer's record and selection context, `relation_filters` on `openai/gpt-6-luna`, `anthropic/claude-haiku-5.5` and `google/gemini-3.8-flash`, an `any` count and a revised bulk change. The evaluation set has 30 questions (new: invoices of a named customer, invoices by customer points, an OR count); the recorded run passes 29 of 30. The grader accepts `answer_none`.
- **Subset-selectable and editable bulk change reviews:** Bulk change reviews let operators untick records and edit proposed writable values (including clearing nullable boolean/choice fields) before confirming. **Update preview** submits to the shared form action under per-form CSRF protection (`decision=revise`; `POST selections/:selection_ref/bulk_change/revise` also remains available), writes no business records, atomically supersedes and invalidates the previous review token and signature, and opens a fresh immutable preview bound to the revised subset and values. Confirming a review whose rows or values were changed on the page without **Update preview** updates nothing and asks for a new preview.

## 0.5.0 (2026-11-22)

This Public Preview adds operator notes, fallback models, prompt caching,
calendar-period totals and an assistant evaluation task. Existing hosts need
the new index migration and should check their layout and bulk delete overrides.
See the [upgrade guide](https://rails-ai-admin.wangyaodi.com/upgrading/).

- A new engine migration indexes queued batch items, work deadlines, runs by selection and audit event, and the audit log by resource. Copy it with `bin/rails generate rails_ai_admin:install --skip`, then run `bin/rails db:migrate`.
- A bulk delete confirmation carries a signed list of the records it showed. If the records that can be deleted change before submission, nothing is deleted and the page reports a conflict. An override of `selections/confirm_destroy.html.erb` moves to contract 3 and must submit the `review_signature` field.
- The Pundit adapter grants an action only when the policy method returns exactly `true`, and never through a method that Ruby's `Object` defines. A policy that returns another truthy value now denies.
- `searchable:` takes `false`, `true`, `:prefix`, `:contains` or `:exact`, on text, textarea, email, url, enum, select and belongs_to fields only. Other declarations raise `ConfigurationError` at boot.
- Restoring a soft-deleted record runs its model validations. A record that no longer validates stays deleted, and the page reports a conflict.
- A Work handler's `lease_duration` must be longer than its `max_duration`.
- The assistant and MCP resolve reference labels, and search or sort through a reference, only for target resources that also grant `assistant?`. MCP tokens work only while their owner has the assistant on at least one resource. Proposals for disabled operations are refused, and a turn that hit the step limit can no longer be retried.
- Association panels and the deleted-records page leave out records the person may not show, instead of listing their labels. The audit log names an actor in its filter only when that actor appears in the visible log.
- Request logs filter the `Authorization` and `Cookie` headers. MCP reads at most its body limit before parsing and never parses an unauthenticated body. Files are served only for fields visible on the show or list page, with `frame-ancestors 'none'`. Rich text renders through a fixed tag allowlist, whatever the host's sanitizer settings. A rejected form never sends a password back to the browser. CSV export also escapes formulas that follow leading spaces.
- Models versioned only by `lock_version` now advance their version when an edit changes only files, rich text or a list, so a concurrent form conflicts. On PostgreSQL, locked lookups no longer combine `FOR UPDATE` with a policy's outer join, and a malformed key in a filter is refused instead of raising. The dashboard trend leaves out future dates, and `Time` values are no longer converted to UTC in place.

- `bin/rails rails_ai_admin:assistant:eval` asks the questions in
  `config/rails_ai_admin/assistant_eval.yml` as one person, through the real
  model, grants and operator notes, and checks the tools called, the answer
  text and, with reference answers, the meaning. It exits with status 1 on a
  failure. It is built on `RubyLLM::Evaluation`; the assistant generator writes
  a starter file.
- The assistant asks the provider to cache its instructions and tool
  definitions, which every request repeats. Anthropic models, directly or
  through OpenRouter, bill them at the cache-read price after the first
  request; the spend line shows tokens read from the cache. Set
  `config.assistant_prompt_caching = false` for a compatible server that
  rejects unknown fields.
- The assistant adapter may define `instructions(context:)` to explain the
  business to the model. The text follows the admin's own rules as a second
  system message on every turn, is never saved, and grants nothing.
- `config.assistant_fallback_models` lists up to three models RubyLLM tries
  when the assistant model is rate limited, overloaded or unreachable. The
  doctor names them.
- `aggregate_records` groups by calendar period: pass a date or datetime field
  the person may filter by as `group_by`, with `period` set to `day`, `week`,
  `month` or `year`. Periods run oldest first in the person's time zone,
  include periods without records, and stop at the latest 25.
  `describe_resource` lists these fields as `group_by_period`. The offline demo
  answers `sum orders total by week of delivery_on`.
- The default layout loads Trix in its head whenever a resource has a
  `rich_text` field. Opening an editor through a Turbo visit no longer shows
  the link dialog open, with Trix styles refused by the page's style policy.
  Layout overrides move to contract 5. Add `<%= admin_rich_text_assets %>` to
  an overridden layout's head; until then, Trix keeps loading beside each editor.
- `bin/demo` follows the supported RubyLLM range instead of pinning 2.2.0, so
  the demo runs the release the checkout was tested with.
- On a Rails version with `forgery_protection_verification_strategy` (Rails
  main, 8.2.0.alpha), engine controllers use `:header_or_legacy_token` whatever
  the host's default. Rails 8.2's `:header_only` accepts a plain-HTTP request
  without `Sec-Fetch-Site`; the admin asks such a request for its token.
- The field input partial compiles through Herb, which `load_defaults 8.2`
  uses for HTML templates: `case` and its first `when` are separate tags.
- The OpenRouter recordings were made again on 2026-11-22 with RubyLLM 2.2.3
  and prompt caching on, adding active customers per month and operator notes
  on `anthropic/claude-haiku-5.5`. The recorded evaluation passes 26 of 27
  questions. Fallbacks and the evaluation task are tested against a scripted
  provider only.
- A scheduled CI workflow runs the suite against Rails main on SQLite and
  PostgreSQL (`gemfiles/rails_main.gemfile`). It warns early and does not
  block releases; Rails 8.2 is not supported yet.

## 0.4.1 (2026-11-18)

This Public Preview patch fixes bulk reviews, joined lists, CSV imports and
attachment cleanup. Existing hosts need the new engine migration.

- Bulk change reviews require an explicit confirmation or dismissal. The
  first decision closes the review, and a confirmation checks that the set of
  writable records still matches the review page. Results include every record
  that was skipped or failed. Copy the new engine migration with
  `bin/rails generate rails_ai_admin:install --skip`, then run `bin/rails db:migrate`.
- Lists, counts and bulk selections use distinct records when a policy scope
  joins multiple rows per record. Pagination and the 100-record limit now count
  each record once.
- CSV import checks apply the host model's validations and the create policy
  to the populated row, before creating any records or audit events.
- CSV import rejects malformed quotation marks before writing any rows and
  reads multibyte UTF-8 text in a single pass.
- Rejected forms clean up newly uploaded files even when a later input fails
  before the save starts.
- CSV templates use exact field names where a label is ambiguous. Imports
  report ambiguous headers before writing any rows.

## 0.4.0 (2026-11-15)

The assistant earns its name: totals, one reviewed change for many records,
spending limits, retention and tests recorded with real models. No migration
is required; every new capability is opt-in. See the upgrade guide.

### Assistant

- Add an `aggregate_records` assistant tool (also offered over MCP): count,
  sum, average, minimum or maximum over the same search, filters and list
  scope as `search_records`, optionally grouped by a boolean, enum, select or
  `belongs_to` field. A field opts in with `aggregatable: true` (integer and
  decimal for every function, date and datetime for minimum and maximum; not
  computed or registered field types) and still needs the actor's read grant;
  grouping needs the group field's filter grant. Aggregates run over the
  policy relation's primary keys, so a join in a policy scope cannot count a
  record twice, and return at most 25 groups. `describe_resource` lists the
  aggregatable and group-by fields; the instructions are `PROMPT_VERSION` 4.
- Add bulk change proposals: a resource that declares
  `assistant_changes :update, :bulk_update` lets the assistant call
  `propose_bulk_change` to set the same values on up to 100 records, named by
  ids or by the same query, filters and scope as `search_records`. It needs the
  person's selection grant, captures a fixed selection and shows one review
  card in the conversation (MCP clients get a `review_url`). The review page
  writes nothing and lists each record's before → after; records the person
  cannot update are listed as skipped. Confirming updates each record as the
  person through the native update operation, each with its own grant check,
  version check, transaction and audit event (origin `assistant`); a record
  changed since the proposal makes the review out of date instead of being
  overwritten. Confirming or dismissing tells the conversation once. The
  proposed values travel in an encrypted token that expires with the
  selection, so they never appear in a URL or log as text.
- One assistant reply prepares at most three single-record reviews; further
  proposals in the same reply are refused with `LIMIT_REACHED`, so a request
  such as "set every customer's points to 0" no longer queues a review per
  record until the step limit.
- Add assistant spending limits per person and tenant over any 24 hours:
  `config.assistant_daily_token_limit` (every token bucket together) and
  `config.assistant_daily_cost_limit` (US dollars), both read from RubyLLM's
  usage ledger and unset by default. A message over a limit is refused before
  any provider call with its text kept, a running turn stops before its next
  provider request (`BUDGET_EXCEEDED`), and a continuation after a confirmed
  review is still admitted but stops the same way. The conversation page shows
  the use so far, and says when some requests have no known cost.
- Add conversation retention: with `config.assistant_retention = 90.days`,
  `bin/rails rails_ai_admin:assistant:prune` deletes conversations that had no
  message for that long, with their turns, messages and tool calls. It keeps
  RubyLLM's usage rows as the spend ledger, skips conversations with an active
  turn or with spend inside the 24-hour budget window, and leaves review
  Surfaces to rails_tool_views' own purge. Doctor reports the limits and
  retention in effect.
- A question asked from a record or list page over the message or spending
  limit now opens the new conversation with the question kept and the reason
  shown, instead of an access error.

### Fixed

- The bulk delete review form now submits without Turbo. When some selected
  records could not be deleted, its result page (a 200 response) was dropped by
  Turbo, so the person saw the review again instead of what was not deleted. A
  host that copied the `selection_destroy` template should add
  `data: { turbo: false }` to its form.

### Evidence

- Add recorded real-provider tests: seven conversations with real models
  through RubyLLM's OpenRouter provider (`openai/gpt-6-luna` for totals,
  tenant isolation with injected instructions and a bulk review;
  `openai/gpt-6-luna`, `anthropic/claude-haiku-5.5` and
  `google/gemini-3.8-flash` for a reviewed update), and the evaluation set
  answered by `openai/gpt-6-luna`. Their HTTP traffic is stored in
  `test/cassettes/openrouter` (no key or authorization header) and replayed
  offline in the suite: the admin tools, grants, usage accounting, budgets
  and review flows run for real on every replay, and every replayed request
  must have the recorded shape. A manifest pins the instructions' SHA-256 and
  each recording's tokens and cost; the whole recording cost about US$0.02.
- The evaluation set has 27 questions (new: totals, averages, per-group
  totals and a bulk change). The recorded run passes all 27 after the grader
  learned typographic apostrophes and three correct phrasings it had refused
  (each reviewed by hand). The first real run also exposed the per-record
  review loop that bulk changes and the three-review cap now prevent.

## 0.3.0 (2026-11-14)

Everyday list work. Requires the new saved views migration
(`bin/rails generate rails_ai_admin:install --skip`, then `db:migrate`); see
the upgrade guide.

### Finding records

- Add `contains` (part of the text) and `blank` (empty or not empty) filter
  operators. Text, textarea, email and url fields may declare `contains`; any
  filterable field may declare `blank`.
- Add an `in` filter operator for `enum` and `select` fields: a group of
  checkboxes that matches any of the ticked choices. List links, record pages
  and exports keep the list.
- `filterable: true` keeps its 0.2 defaults, so the new operators are always an
  explicit choice. The assistant's search and count tools accept them under the
  same filter grant.
- Sort and search lists by a `belongs_to` reference: `belongs_to :customer,
  sortable: true, searchable: :contains` orders and matches by the customer's
  title. It needs the field's own grant plus the target title's sort or search
  grant and index access, and reads titles only from the target's policy
  relation; unavailable targets sort last and never match.
- Number the pages of lists that use `count :exact`, mark the current page, and
  hide pagination on lists that fit on one page.
- Add saved views: each person can save a list's search, sort, tab and filters
  under a name, open it again from the list, replace it or delete it. Views are
  private to the person and tenant, keep no page number, and are rechecked
  against current grants whenever they are shown. They need the new
  `create_rails_ai_admin_saved_views` migration; `rails_ai_admin:doctor` reports
  whether it has run.

### Acting on records

- Act on ticked records in one step: the list's bulk bar offers **Delete
  selected** and each collection operation the actor may start, and opens that
  action's review page directly. "Capture selection" is now **Review
  selection**. A bulk delete with no deletable records returns to the selection
  with a notice instead of a 404, and Cancel on the delete review returns to the
  list.
- Select every record a list matches, across its pages, with **All N matching
  records** in the bulk bar when 100 or fewer match; above that the bar asks to
  narrow the list. Each record is still checked when captured.
- Add soft delete: `soft_delete :discarded_at` makes deleting set that
  timestamp through the usual reviewed and audited delete. Deleted records leave
  every admin list, page, search, export, selection and assistant answer, and a
  Deleted records page lets people with the separate `restore` grant
  (`restore?` in Pundit) bring one back with a version check and an audit
  event. The resource generator declares `discarded_at` or `deleted_at` columns
  this way, and doctor checks the column.
- Edit children from the parent page: child panels show **Edit** for each
  child the actor may update, and child forms opened from a panel (Add, Edit,
  Delete) return to the parent after saving or cancelling through a
  `back[resource]`/`back[id]` hint that never grants access.

### Setup and templates

- `rails_ai_admin:doctor` ends with a summary line counting checks by status,
  and `ONLY=review` or `ONLY=errors` hides the other lines.
- The `resource_index` template contract is revision 9 and adds
  `bulk_destroy`, `bulk_operations`, `saved_views` and `deleted_records`. A new
  `resource_deleted` template renders the deleted-records page. Regenerate
  copied index overrides.
- The demo shows the new filters, saved views, order sorting by customer, and
  soft delete on Articles and on the packaged host's new Notes.

## 0.2.0 (2026-11-14)

Public Preview. Requires Ruby 3.3+ and Rails 8.1.4.1 or newer below 8.2.

- Require Rails 8.1.4.1 or newer within 8.1; drop Rails 8.0. Ruby 3.3+
  remains supported. Rails 7 is not supported.
- Detect Rails authentication and Devise during installation, generate working
  contexts, and configure the signed-in identity and sign-out controls. Existing
  host files are preserved even with `--force`.
- Add an opt-in `--full-access` policy preset for trusted staff. It grants
  declared resource capabilities without tenant scoping; assistant access
  remains a separate grant. Default installation still denies all policy access.
- Generate and register multiple models, namespaced models or `--all`, with
  schema-suggested fields, list settings, references and child panels. Sensitive
  columns and sign-in sessions are excluded from discovery; models without a
  record version remain readonly. `--readonly` and `--no-register` narrow setup.
- Turn creating off in a generated resource whose model requires a
  `has_secure_password` password, until the host enables the commented
  write-only field. The form could otherwise only fail with "is invalid".
- Link list titles, shorten row actions, compact timestamps, and collapse the
  resource menu on narrow screens.
- Restrict automatic Devise admin-scope recognition to `admin` and `admin_user`,
  reject inactive accounts, and preserve microseconds in generated security versions.
- Reject colliding generated resource keys before writing files.

## 0.1.1 (2026-11-13)

- Clarify the documentation homepage and introductory guide.
- Add direct navigation to AI Chat, the demo, and GitHub.
- Use Inter for guide text and IBM Plex Mono for code examples.

## 0.1.0 (2026-11-13)

First Public Preview. Requires Ruby 3.3 or newer, Rails 8.0.5.2 or newer
below 8.2 and SQLite or PostgreSQL. Use Rails 8.1.4.1 or newer on the 8.1
series and keep `json` below 3 on Rails 8.0. Native admin works without AI.

Preview limits include association sorting, polymorphic writes, nested child
forms and separate attach/detach grants. Collection selections cover at most
100 explicitly selected targets. Chat has a per-person daily message limit.
Token and cost budgets, automatic conversation retention and native-provider
and live failure-recovery verification are open. Live provider evidence
covers an earlier build via OpenRouter. English ships with the engine. A
human screen-reader pass remains open. APIs, templates and storage may
change across 0.x releases. See the [upgrade guide](https://rails-ai-admin.wangyaodi.com/upgrading/)
for existing development hosts.

### Changes

- Give Admin Chat a scrollable conversation and a persistent composer, with
  keyboard shortcuts, live reply following and inline tool and review cards.
  Update the offline demo to stream readable tool summaries and confirm reviewed
  changes in the same conversation.
- Refine the overview, navigation, list controls, tables and forms in light and
  dark mode. Bound list searches so wide records scroll inside their table region.

- MCP server: with `config.mcp = true` (on top of the assistant setup),
  `POST <admin>/mcp` serves the admin Chat tools to agents such as Claude Code or
  Cursor over MCP's Streamable HTTP transport. People issue, list and revoke
  personal access tokens on an MCP access page (shown once, stored as SHA-256,
  bound to owner, tenant and security version and re-resolved through
  `resolve_job` on every request). Proposals return a `review_url` the person
  confirms in the admin. New assistant migration
  `add_streaming_and_access_tokens_to_rails_ai_admin_assistant`; `mcp` is a
  reserved resource key.
- Streaming: admin Chat replies stream into the conversation as they are
  written (saved on the turn under its lease and polled), and chat text is now
  escaped before formatting so model markup never renders as links or images.
- Admin Chat: resources may declare `assistant_changes :create, :update,
  :destroy`, and a new `propose_change` tool turns a model's suggestion into a
  review showing before → after (creates included); only the person's
  confirmation writes, as that person, with a version check and audit. A new
  `record_history` tool reads audited changes behind `view_history?`. Record
  and list pages offer "Ask the assistant", which starts a chat with a
  server-checked `Context:` line. `describe_resource` lists allowed changes;
  the prompt is version 3; the offline evaluation set has 23 questions.
- Dashboard widgets: `dashboard { metric :drafts, scope: :drafts; trend
  :created_at, days: 30 }` adds counts over granted list tabs and daily trend
  charts (inline SVG with a data table) to the overview, through the list's
  policy relation and field read grants.
- CSV import: with `import_records?` and the create grant, an Import CSV page
  checks a file without writing, then creates one record per valid row through
  the native create operation (own policy check, validations and audit), and
  lists the rows it could not create. Columns match writable create fields by
  label or name; exported files import back. `config.import_limit` (default
  500) bounds a file.
- Audit log: `<admin>/audit` lists the tenant's audit events across records for
  resources granting `view_audit_log?(context:, resource:)`, filterable by
  resource, change, outcome and actor, with field names under current grants.
- Association panels offer "Add <child>" when the actor may create a child with a
  writable reference back to the parent. New forms accept
  `prefill[<belongs_to>]=<key>` for writable references to visible targets;
  other prefills are ignored.
- `files` fields edit `has_many_attached` attachments: remove ticked files and add
  new uploads without replacing the list, with per-file `accept`/`max_size` and a
  `max_files` bound (default 20). Removed blobs are purged after commit; the
  record is touched and audited; show pages render a gallery whose downloads
  name their attachment and are checked like single files.
- `bin/demo` now adds articles, tags and summaries to the demo host by default
  (`--plain` leaves them out): every field type, cover and gallery images, rich
  text, tags, history, the audit log, CSV export and import (with a sample file),
  bulk delete and overview metrics and trends for articles and orders. `json` and `rich_text` fields stay off list pages unless declared
  `index: true`. The selection page no longer shows raw record versions, and
  rich-text and many-to-many inputs are named by their visible label instead of
  a `<label for>` that pointed at a non-form element.
- Search everything: a header search box (shown when the actor may search at
  least one menu resource) opens `<admin>/search`, which runs each resource's own
  list search and shows up to five records per resource through their show
  grants. **Breaking:** `search` is now a reserved resource key.
- The overview shows record counts for resources whose list opts into exact
  counts, with the list's bound. Dark mode already follows the system setting.
- Associations: `has_one :profile` shows a record's single child as a panel,
  with the same grants as `has_many` panels. A `references :tags` field edits a
  `has_many`/`:through`/HABTM list through `tag_ids=`: checkboxes for up to 100
  visible targets (a search picker beyond), only currently visible targets may be
  added, hidden stored targets are always kept, a changed list touches the record
  so its version advances and the audit names the field, and CSV, Chat and show
  pages label targets through their own grants.
- Rich text: a `rich_text` field edits a `has_rich_text` attribute with Trix from
  the host's Action Text assets (loaded only on forms that need it; file
  attachments refused). Show pages sanitize the stored HTML; lists, CSV and
  Chat use plain text; audit names the field when the content changes.
- File uploads: a `file` field for a `has_one_attached` attachment, with
  `accept:` content types and `max_size:` (default 10 MB). Uploads become new
  blobs only for fields the actor may write; the Runner accepts only new,
  unattached blobs that fit; refused writes purge them; a remove box clears an
  optional file; audit names the field. Downloads go through
  `<admin>/<resource>/<id>/files/<field>` with the record's scope, show grant
  and field read grant, streamed with a sandboxed CSP; only raster images show
  inline. Form recovery skips chosen files instead of failing.
- Bulk delete: a fixed selection offers "Delete the N selected records" when the
  resource allows `destroy` and the actor may delete at least one of them. After
  a review page, each record is deleted on its own through the native destroy
  operation (own policy check, version, transaction and audit); records that
  cannot be deleted are kept and listed with the reason. A changed selection
  deletes nothing. `Selections::Builder#revalidate` now yields current records
  to a block.
- CSV export: a default-deny `export_records?(context:, resource:)` grant (Pundit:
  `export_records?`) adds an Export CSV button that POSTs the current search,
  list tab, filters and sort to `<admin>/<resource>/exports`. Rows and columns
  follow the index, show and read grants; references export their labels;
  formula-like text is neutralized; `config.export_limit` (default 10,000)
  bounds a file, and each export is audited.
- Record History: with a new default-deny `view_history?(context:, resource:,
  record:)` grant (Pundit: `view_history?`), a record's page links to
  `<admin>/<resource>/<id>/history`, its audit trail newest first (50 per
  page): time, change, changed fields named only when currently readable or
  writable, actor and origin. Rejected writes now record their target, so a
  lost edit appears as "Not saved". A context adapter may answer
  `actor_labels(context:, actor_refs:)` to show names. New engine migration
  `add_record_index_to_rails_ai_admin_audit_events`.
- New field types: `time` (time of day), `email` (mailto link), `url` (only
  http/https addresses become links), `json` (indented editing and display on
  json/jsonb columns) and write-only `password` for `has_secure_password`. No
  read grant reveals a password; an empty box keeps the current one; audit
  names the field; input digests store a keyed hash of it. Schema suggestions
  offer `email`, `url`, `time` and `json` from column types and names.
  **Breaking:** a registered field type named `email`, `url`, `time`, `json` or
  `password` must be renamed, because those keys are now built in.
- Models no longer need a `lock_version` column. Without one, `updated_at`
  carries the record version (whole microseconds), compared after a row-locked
  load inside the write transaction; forms, intents, selections, collection
  items and Work delivery all use it. `updated_at` then cannot be a writable
  field, and doctor reports `version=lock_version`, `version=updated_at` or
  `version=missing` instead of `lock_version=true/false`.
- Framework I18n: every page heading, button, notice, status page, field
  validation message, Chat message and script message reads
  `config/locales/en.yml` (`rails_ai_admin.*`), and `<html lang>` follows
  `I18n.locale`. A new Translations guide shows how to add a locale. The
  English text is unchanged, except that the collection job backlog hint now
  renders the queue name as code instead of escaped `<code>` text. Host
  layout overrides keep working; their script messages stay English until
  they add `data-raa-messages` to `<body>`.
- Security regression sweep (RAA-0210): every state-changing engine route,
  including Surface and Chat routes, rejects a missing CSRF token without a
  side effect; unwritable, framework and tenant attributes are never mass
  assigned; record text and request values are escaped on every page; list
  and selection pages keep a constant query count as rows grow.
- Reference inputs past 100 targets keep the typed key input and add a search
  box that fills it. `GET <admin>/<target>/references/search?q=` returns at
  most 20 `{id, label}` results through the target's own policy relation,
  search grants and per-record show grant, plus an exact key match; filters
  use the same picker (RAA-030).
- Dependencies are on their latest releases: minitest 6.1.0, prism 2.1.0,
  Bundler 4.0.24, jekyll-vitepress-theme 1.12.0, Host B esbuild 0.28.2, and
  CI on ruby/setup-ruby v1.338.0 and Node 26. Ruby 4.0.9 and Rails 8.1.4.1
  were already current; the Rails 8.0 lock stays on 8.0.5.2 and json 2.x.
- Admin Chat runs on RubyLLM 2.2.0 and now requires it (`>= 2.2.0, < 3`).
  RubyLLM 2.2 broke Chat on the old 2.1 schema: a new
  `upgrade_rails_ai_admin_assistant_to_ruby_llm_2_2` migration adds its claim,
  phase, provider call id and usage columns and its queued-message and
  chat-file tables, skipping what a host already has. The provider context is
  bound before a turn's message is saved, since RubyLLM 2.2 builds its chat
  then, and usage ownership uses `RubyLLM.with_owner`.
- `bin/demo` copies the packaged session/SQLite host to `tmp/demo`, seeds it
  and serves it on 127.0.0.1 until Ctrl-C; `--assistant` adds admin Chat and a
  review Surface against an offline fake provider in `script/demo`.
- Schema suggestions and doctor's sensitivity check treat `admin` and
  `superuser` name parts as authority, so `users.admin` is no longer offered
  as an editable field.
- A ten-minute quickstart guide goes from a Rails 8 app with the
  authentication generator to a working Users admin, then to editing. The
  generated `AdminContext` and `AdminPolicyAdapter` stay closed but carry a
  commented, working example for that kind of app.
- `rails_ai_admin:resource Model --fields name:text points` writes the named
  schema suggestions as active (still readonly) fields, titles the resource by
  the first text field, and refuses a field the schema would not suggest or a
  type that differs from it.
- Generator output links the guides in the source repository instead of
  local `docs/` paths the gem does not ship, and the Chat generator names the
  supported ruby_llm range. The overview no longer calls Chat, Surfaces and
  associations later milestones (RAA-026).
- Support Ruby 3.3+ and Rails 8.0.5.2+ (was Ruby 4.0.9+ and Rails 8.1.4.1+).
  A CI compatibility job runs the engine suite on Ruby 3.3 and 4.0 with Rails
  8.0 and 8.1, on SQLite and PostgreSQL. Engine migrations declare
  `Migration[8.0]` (the same schema on 8.1); `json >= 2.13` is a dependency so
  override headers reject duplicate keys on json 2.x too; doctor reports a
  Rails 8.1 below the patched 8.1.4.1.
- The install and assistant generators keep an engine migration the host
  already has, even with `--force`. Rails would otherwise remove a changed
  one and copy it under a new timestamp, so an already-run migration ran
  again.
- `ruby_llm` and `rails_tool_views` are no longer runtime dependencies, so a
  conventional install pulls no AI code. Hosts that enable `config.assistant`
  or `config.surfaces` add the gem themselves; boot checks the supported range
  (`Configuration::OPTIONAL_GEMS`) (RAA-026).
- Make daily use pleasant (audit 2026-11-10). Model validation messages reach
  the page for writable fields (`config.validation_messages = :generic` keeps
  "is invalid"), and a field type's `valid?` may return a message (RAA-011).
  Timestamps use a native `datetime-local` input in the context zone and display
  as "30 Oct 2026 01:30 UTC" inside `<time>`; an unchanged save keeps stored
  fractions of a second; long text keeps line breaks (RAA-015). Required fields
  carry `required`, `aria-required` and a marker; readonly values are no longer
  `<output>` live regions (RAA-023). Pages have specific titles and headings,
  Cancel on edit returns to the record, the fixed "Development preview" became
  `config.environment_label`, a `session_links` partial holds the signed-in
  user, and a signed-out page visit redirects to `authentication_path` with
  `return_to` (RAA-024). Lists put search beside the heading, fold filters into
  `<details>`, add a page select-all and an Edit link per row (RAA-025). Codes
  become sentences on forms, failure pages and job tables (RAA-027). Search is
  trimmed and states its match mode; doctor names the fields it counts and gives
  index advice that matches the SQL (RAA-021, RAA-026). Empty values sort last
  (RAA-028); the collection review uses labels and formatting (RAA-029); only
  canonical ids address a record (RAA-022); `/jobs` follows its menu grant
  (RAA-030). Strings touched here moved to `config/locales/en.yml`.
- Make the assistant more trustworthy (audit 2026-11-10, partial). Searches
  cover the whole policy relation unless the model names a granted scope, and
  accept `sort`/`direction`; every result reports `applied_scope` and
  `applied_sort`, and `describe_resource` lists scopes, sortable fields and each
  search field's match mode (RAA-007, RAA-021). A new `count_records` tool
  answers "how many" with the capped index count. Tool values are typed JSON
  (null, booleans, integers, exact decimals, ISO times, `{value, label}`
  selects, `{id, label, resource}` references); `PROMPT_VERSION` is 2
  (RAA-017). Retryable provider failures schedule their own retry and the chat
  shows "Retrying (n of 3)" (RAA-008). Activity lines come from the stored
  tool result (RAA-018). A short assistant note precedes a new message after
  an unanswered one (RAA-030). `config.assistant_daily_message_limit`
  (default 100 per actor per 24 hours) is the minimal spend guard.
  Review Surfaces show the proposed visible changes, offer **Dismiss** (which
  expires the intent and tells the chat once), return to the chat after either
  action, and get rails_tool_views' Stimulus controller from the admin bundle
  (RAA-019).
- Unbreak ordinary flows (audit 2026-11-10). A list page leaves out an in-scope
  row whose `show` is denied and says so instead of returning 404 for the whole
  page; `TestKit.assert_scope_matches_show` finds the disagreement (RAA-001). An
  association panel's "View all" link carries the new `scope=_none` list state so
  the child's default tab no longer hides children the panel showed (RAA-006).
  "Capture selection" with nothing ticked returns to the list with a notice,
  duplicate ids collapse, and the button stays disabled until a row is ticked
  (RAA-013). A delete blocked by a foreign key or `restrict_with_error` returns
  the new `RESTRICTED` code with the model's reason instead of "Conflict… open a
  fresh form" (RAA-012). Form pages no longer write: they issue a signed form
  reference that becomes the intent on first submit or recovery, and
  `rails_ai_admin:prune` removes expired unused intents and selections (RAA-005,
  ADR 0025). Boot and doctor report a rails_tool_views `parent_controller` that
  does not resolve when Surfaces are on (RAA-009). Job pages say when work is
  waiting for a worker, doctor reports a backlog, and `config.queue_name`
  makes the `rails_ai_admin` queue name configurable (RAA-020). Error summaries use
  a sentence per result code with the code as secondary text.
- Stop silent data changes from conventional forms (audit 2026-11-10):
  blank or whitespace-only text is stored as null in a nullable field and
  rejected with "cannot be blank" when the field is `required` or
  `nullable: false` (RAA-002, RAA-003); decimals honour the column's precision
  and scale, or new `precision:`/`scale:` options, reject extra digits instead
  of rounding and display padded to the scale (RAA-004, RAA-014); impossible
  date-times such as `2026-02-30T10:00` are rejected (RAA-010); NUL and other
  control characters are rejected in text input, with tab and line breaks
  still allowed in `textarea` (RAA-016). The admin layout disables Turbo hover
  prefetch so hovering a link no longer prepares an intent (RAA-005).
  `required: true` now also rejects a null value.
- Reconcile the association/Chat branch with remote main, retaining the standalone
  assistant proposal API and its explicit `assistant: true` opt-in. Admin Chat
  now honors that flag too; native Surface permission alone grants no proposal.
- Fence assistant message persistence atomically against the current turn lease,
  including late provider answers/tool calls and stale-worker cleanup. Recovery
  removes abandoned placeholders without dropping billed usage.
- Fix Chat search pagination independently of native page size; byte-truncated
  results return `next_offset` so omitted records remain reachable.
- Distinguish `.dev` builds from approved alpha/beta/RC versions in release checks;
  published prereleases need versioned changelog/docs metadata and owner approval.
- Pin packaged consumers to Rails 8.1.4.1, discard stale generated locks and
  verify installed candidate metadata and all files before acceptance. The
  release checker rejects host Rails pins below the runtime floor.
- Raise the Rails dependency floor to 8.1.4.1 and refresh affected Ruby lockfiles
  (Rails, Addressable, Loofah, Nokogiri and rails-html-sanitizer).

- Add opt-in admin Chat (`config.assistant`, ADR 0022). The
  `rails_ai_admin:assistant` generator adds Engine-owned chat, message and turn
  tables and a closed `AdminAssistant` adapter whose `llm_context(context:)`
  returns a per-request `RubyLLM::Context`; global RubyLLM settings are never
  read or changed, and conventional hosts load no RubyLLM code.
- Add the default-deny `assistant?(context:, resource:)` grant (Pundit:
  `assistant?`). Read tools (`list_resources`, `describe_resource`,
  `search_records`, `get_record`) apply every current grant and return bounded
  JSON with fixed error codes.
- Add `propose_operation`, which prepares an `origin: assistant` intent and
  shows the existing review Surface in the conversation. The human's Surface
  confirmation writes once and admits one continuation turn in the same
  transaction.
- Add a persistent per-chat turn inbox: keyed admission, strict ordering,
  leases with fencing, a once-only human message, reconciliation of an answer
  persisted before a crash, retry, Stop and archive, plus
  `rails_ai_admin:assistant:scan`/`drain`. Doctor reports the assistant setup
  without calling the adapter or a provider.
- Fix `describe_resource` omitting the allowed values of an operation's `enum`
  input. A live model guessed `triaged` for the triage `decision` and needed two
  rejected proposals before trying `triage`; it now receives the choices.

- Add `belongs_to` reference fields. A reference is labelled and linked only
  through the target resource's current relation, show grant and title, and an
  index loads each reference column with one query. Missing, foreign and hidden
  targets render the same `Customer #42` placeholder. Forms offer up to 100
  visible targets (else a typed key); the Runner rejects a changed reference the
  actor cannot see, keeps an unchanged one and maps a foreign-key race to
  CONFLICT. References filter by `eq`; they cannot search or sort yet.
- Add readonly `has_many` show-page panels read through the child resource's
  index grant, policy relation and a readable reference field, with a filtered
  "View all" link while that field is filter-granted.
- Add `Field#column`; reads, writes, list queries, audit field names and doctor
  checks now distinguish a field's name from its column. Doctor adds an
  `associations:<resource>` reflection check.
- Add the `field_reference` and `resource_associations` override entries
  (catalog now 29). **Review overrides:** `resource_show` advances to revision 3
  and `field_form` to revision 2.
- The resource generator suggests a declared non-polymorphic, non-sensitive
  `belongs_to` as a commented `belongs_to` field; tenant-like references
  (account, tenant, organization, workspace, company, team) and other key
  columns stay omitted.
- `rake build` names the package from `RailsAiAdmin::VERSION`, and
  `rake release:check` reports release readiness without publishing.

- Merge Dependabot updates after verification: actions/checkout 7.0.1 and
  actions/setup-node 7.1.0 (still SHA-pinned), jekyll-vitepress-theme 1.11.0,
  esbuild 0.28.2 (prebuilt bundle rebuilt) and Minitest 6.0.6. Minitest 6
  extracted `minitest/mock`, so `minitest-mock` is now a development dependency
  and the packaged hosts pin Minitest `~> 6.0`.
- Add assistant operation proposals: `operation ..., assistant: true` and the
  on-demand `Integrations::ProposeOperation` RubyLLM tool, which preflights an
  `assistant`-origin intent and presents the review Surface; only the human's
  Surface confirmation executes. Tool-call replays are idempotent.
- Record open rails_tool_views integration findings DEP-008..012.
- Add opt-in admin review Surfaces on the host-owned rails_tool_views runtime:
  `config.surfaces`, `operation ..., surface: true`, admin-owned endpoints with an
  explicit `raa:` Scope and a constant `raa_operation_review` component. A
  Surface confirms the same native intent once through the shared Runner;
  completed reviews need the receipt grant. Host settings are never changed.
- Add index table settings: declared columns, a default sort applied only while
  granted, page sizes of 1..100 and exact counts bounded at 10,000 (no
  tenant-global estimates). Cells no longer split words and compact values stay
  on one line, so wide tables scroll (resource_index revision 5).
- Add gemspec homepage and source/changelog/bug-tracker metadata.
- Add typed list filters: `filterable:` fields with eq/gte/lte by scalar type, a
  separate default-deny `:filter` field grant (Pundit `filterable_fields`),
  contract-coerced Arel-bound values, canonical nested filter list hints and a
  native filter form (resource_index revision 4). Doctor reviews unindexed
  filterable columns. **Breaking:** TestKit field snapshots and
  `assert_field_grants` now require a `filter` group.
- Update rack to 3.2.8 for GHSA-2j8w-xcrc-x985, GHSA-5v64-555j-wjxm,
  GHSA-p8x9-v4hv-2w4g and GHSA-wvg4-6p58-3gh3.
- Add named list scopes: bounded index tabs with an optional default that are
  intersected with the policy relation by primary key, need an independent
  default-deny `named_scopes` grant (Pundit `permitted_named_scopes`), travel in
  list hints and render as current-grant tabs (resource_index revision 3).
- Require Ruby 4.0.9 or newer; development, RuboCop and every CI job use the
  `.ruby-version` pin (4.0.9) instead of a Ruby 3.4/4.0 matrix.
- Establish the implementation baseline from the reviewed v0.3 development plan.
- Add an isolated, default-deny Engine with explicit resources and scalar fields.
- Add synchronous CRUD intents with identity/input/version/expiry binding, current
  authorization, atomic receipts/audit, replay protection and callback outcome checks.
- Add conventional pages, bounded search/sort, readonly resource aliases, prebuilt
  Turbo/Stimulus assets and request-local log redaction.
- Add closed installation/resource generators, basic doctor/TestKit, a packaged
  session/SQLite consumer, database contracts and local public documentation.
- Add the optional explicit Pundit adapter, a distinct packaged Devise/PostgreSQL
  host, Propshaft and Sprockets/jsbundling variants, real development reload and
  process crash/response-loss recovery probes. Keep host product SDK settings intact.
- Add schema-only commented field suggestions, preserved default-deny install
  scaffolds and actual-route preflight checks. Expand doctor metadata diagnostics
  and host TestKit policy/field-grant assertions; run generated anonymous tests in
  both packaged consumers.
- Add registered member Operations with typed pure preflight, native human
  confirmation, independent input/receipt authority and guarded versioned writes.
- Add atomic outbox intents, fresh delivery authority, bounded leases/fencing,
  stable request fingerprints, explicit unknown outcomes and pending-work scans.
  Keep delivery outcomes separate from committed business receipts.

- Restrict scalar projection and record titles to model attributes before invoking
  getters, preventing accidental mutating-method calls during readonly display.
  Normal attribute getter overrides remain trusted host code.

- Add immutable fixed selections with independent default-deny grants, canonical
  target/version manifests, native capture/preview and fresh revalidation.
- Bind operation/selection identity to the physical table and primary-key contract,
  preventing stale references from changing meaning after a model remapping.

- Add asynchronous fixed-manifest collection operations with one parent approval,
  current collection/record grants, leased item transactions, fenced receipts,
  bounded recovery, partial cancellation and native job/result controls.
- Select rails_tool_views 1.0.2, close DEP-001/DEP-006 and verify the released
  installer preserves an existing custom mount without route restoration.

- Add a reloadable scalar field-type registry with pure normalization/validation,
  intersected JSON Schemas, plain-text formatting and trusted field partials.
  Bind plugin versions/schema to operation, selection and Work fingerprints.
- Add fixed Select labels, a readonly scalar shorthand and disabled placeholders
  for unavailable selections. Respect per-record field denial before rendering.
- Accept typed Date/Time operation proposals during confirmation/replay without
  freezing caller-owned temporal values; preserve timestamp microseconds in hooks
  and native forms, and reject nonfinite decimals.
- Exercise custom fields in both packaged consumers and initialize domain fixture
  schema before transactional request tests so fresh databases are deterministic.

- Add bounded readonly computed fields with declared dependency graphs, recursive
  read grants, immutable scalar snapshots and fresh versioned host computations.
- Share cached row projections and formatted titles across pages, selections and
  jobs; block physical-getter writes and reject fabricated virtual previews.
- Verify graph/size/time bounds, dependency denial, current result projection,
  query counts, stale contracts and actual computation reload in packaged hosts.

- Add individual template overrides with a public catalog, deterministic source/
  context headers, exclusive Unicode-preserving copies and non-destructive reruns.
- Add bounded doctor diagnostics for stale/manual/invalid override metadata without
  evaluating ERB. Keep host-body review separate from source metadata agreement.
- Add independent new/edit wrappers for GET/validation/conflict and default field
  display partials; verify standard host view precedence and live template reload.

- Add per-view resource presentation masks, global hidden fields, plain help text
  and authorized readonly context in bounded tab/panel form plans. Keep write-only
  prefills blank and enforce fresh create/edit masks in the shared Runner.
- Add progressive keyboard tabs, native invalid-control revelation, error-summary
  focus/links and collision-free help/error IDs. Preserve hidden-panel FormData.
- Add the field-row override and advance changed form context revisions to 2.


- Preserve open generic forms on explicitly marked session/CSRF failures and add
  manual reauthentication recovery with a fresh CSRF form, current editable fields
  and the same unconsumed intent. Bound recovery to one hour and require Save.
- Keep snapshots in the open DOM only; preserve edits while recovery waits and
  reject stale/completed/foreign intents without reissuing or replaying a write.
- Add the recovery partial/host login-path setting, private response handshake and
  revision 3 new/edit/shared-form contracts. Verify actual Devise timeout recovery.

- Preserve structured resource list hints through CRUD, member review, selections
  and collection job controls without accepting arbitrary redirect URLs.
- Add authorized sortable headers, stable pagination/return links and bounded
  same-filter empty-page recovery. Revalidate stale settings with a visible fallback.
- Carry Unicode list hints through open-tab recovery using a bounded ASCII codec;
  retain the original business intent and fresh hidden security fields.
- Reject malformed search/page encodings and control searches before database
  serialization. Declare the already-resolved base64 codec as a direct dependency.

- Add public host CustomController entry points for current Context, scoped Access,
  shared Runner, mounted routes and layout CSP nonce without replacing host helpers.
- Add eight fixed minimal status kinds with HTML/Turbo reload, anti-enumeration,
  status-template plain fallback and two individual override catalog entries.
- Add packaged Order CRUD and a host-owned review workbench sharing the native
  operation/intent, plus real controller/operation reload and browser recovery proof.
- Return CONFLICT for unique-index rejection with full transaction rollback. Isolate
  temporary mounted-route probes so randomized tests use the real host prefix.

- Add static resource menu groups, plain labels, fixed decorative icons, ordering
  and `navigation false`, built per request from current index grants. Hiding a
  menu entry grants or revokes nothing and leaves approval/Selection identity intact.
- Add the resource_navigation partial (catalog now 27 entries) and advance the
  layout/dashboard contracts to revisions 3/2; legacy visible_resources is kept.
- Reject an unusable fallback menu label at registration instead of making every
  admin page unavailable at render time.
