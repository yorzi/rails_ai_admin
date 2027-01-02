---
layout: default
title: Upgrading
nav_order: 2
guide: false
description: Apply migrations, update host template overrides and configure grants for new features.
---

# {{ page.title }}

{{ page.description }}
{: .fs-6 .fw-300 }

## Upgrade from 0.5.0 to 1.0

Rails 7 hosts installing the engine for the first time should start with the [Rails 7 installation requirements]({% link _getting_started/getting-started.md %}). Existing hosts can keep migrations they have already applied.

### Before changing the Gemfile

Rehearse these checks on a copy of the host. Check the registered resource keys, including keys inferred from model names. The inbox reserves `tasks`. A resource using `key :tasks` prevents the new engine from booting. While still on 0.5.0, finish or cancel pending work and switch to a distinct key such as `key :project_tasks`. Keep the Task model and table. Update policy, association and integration references, links and any saved configuration. Recreate saved views and selections under the new key. If the host has reports or recipes that refer to `tasks`, update those references too. Historical receipts and audit events keep their original key.

Review writable `references` backed by a direct `has_many` with `dependent: :destroy`, `:destroy_async` or `:delete_all`. Replace that editor with the child's `belongs_to` field before upgrading. Add `membership_policy: :explicit` to require separate attach and detach grants on sensitive relationships. Other reference fields preserve their earlier grants. [Association guide]({% link _core_features/associations.md %}#grant-attaching-and-detaching-separately).

### Install and migrate

1. Keep the previous application revision, lockfile, database snapshot and the keys needed to read encrypted rows. For a deployment, drain work and pause writes and recurring scans before taking the restore point.
2. Pin `gem "rails_ai_admin", "{{ site.install_version }}"` in the host Gemfile and run `bundle update rails_ai_admin`. Check the resolved gem and Rack versions in `Gemfile.lock` before running migrations. For an existing Rack lock, use a patched release on the host’s supported line (2.2.26+, 3.1.24+ or 3.2.9+ within the respective minor). Run `bundle update rack --patch --conservative` if needed and audit the host bundle.
3. Run the commands below. The installer copies eight core migrations since 0.5.0. MCP hosts must also copy the assistant migration with `bin/rails generate rails_ai_admin:assistant --skip` before running `db:migrate`. They cover approval and undo, larger fixed selections, Tasks, import drafts, saved queries, recipes and import rows. Repeating the installer preserves existing host files. The gem adds `fugit` for five-field cron schedules.

```sh
bin/rails generate rails_ai_admin:install --skip
bin/rails db:migrate
bin/rails rails_ai_admin:doctor
```

4. Review the [six changed template contracts](#template-changes-since-050) below. Compare every override with the installed catalog, including source changes where the revision stayed the same. Use the [template review procedure]({% link _advanced/template-overrides.md %}). Smoke-test the original record list, a record edit and its history.
5. Enable only the workflows your operators use. Larger imports need `resolve_job` and an Active Job worker. To offer background CSV exports, configure the [private delivery callback]({% link _core_features/csv-export.md %}#deliver-a-csv-in-the-background). Reports need `share_reports?` to share across a tenant. Recipe owners and principals need assistant access and `run_recipe?`. Reviewers need the operation and approval grants. Test with an operator and a second reviewer, including a denied action. Schedule the applicable `rails_ai_admin:imports:scan`, `rails_ai_admin:recipes:scan` and `rails_ai_admin:collections:scan` tasks and retain the prune schedule. [Recipes]({% link _advanced/recipes.md %}).
6. If verification fails during the maintenance window, stop the new workers and restore the matching database snapshot, application revision and lockfile together. Verify a known record and receipt before reopening writes. After writes resume, account for records, jobs and external effects created after the snapshot before restoring it.

### Template changes since 0.5.0

| Override | 0.5.0 | 1.0 | Check in the host |
| --- | ---: | ---: | --- |
| `resource_index` | 9 | 11 | Open the quality checks and save a filtered list as a report when authorized. |
| `dashboard` | 4 | 5 | Check that pinned reports use the viewer's current scope. |
| `resource_import` | 1 | 4 | Use `@review.limit` and require confirmation when `@resource.import_review_required?` is true. |
| `layout` | 5 | 7 | Check the assistant drawer and the Tasks inbox link for authorized users. |
| `operation_confirmation` | 2 | 3 | Check the second-reviewer notice and the link to the pending task. |
| `collection_confirmation` | 2 | 3 | Check the reviewer notice, sample and total counts, and the failed-row retry notice. |

## Upgrade from 1.0.0.rc2 to 1.0.0

Pin `gem "rails_ai_admin", "1.0.0"` in the host Gemfile, then run the commands below. There are no new migrations, grants or template contract revisions.

```sh
bundle update rails_ai_admin --conservative
bin/rails rails_ai_admin:doctor
```

New `:separate_actor` and `:any_reviewer` proposals wait seven days by default, including proposals for collections, merges and recipes. The deadline for `:self` operations stays at `config.intent_ttl`. To keep the earlier window, set `config.approval_ttl = config.intent_ttl` after configuring `intent_ttl`.

Before allowing longer waits, check that your context adapter's `resolve_job` returns the current person, tenant and security version. Without this method the engine cannot recheck an absent proposer. Test with a second reviewer and a proposer whose access has changed. See [how long a proposal waits]({% link _core_features/approvals-and-undo.md %}#how-long-a-proposal-waits).

If your initializer uses the earlier example models, replace `gpt-4.1-mini`, which OpenAI retires on 2027-01-14, and the fallback `gpt-4.1-nano`, which RubyLLM 2.3 no longer lists. See [Enable it]({% link _advanced/admin-assistant.md %}#enable-it).

Existing proposals keep their stored deadlines. Before rolling back, dismiss outstanding proposals that should no longer be approved. The older runner does not perform the new proposer check. Remove the new setting when reverting the initializer.

## Upgrade from 1.0.0.rc1 to 1.0.0.rc2

Pin `gem "rails_ai_admin", "1.0.0.rc2"` in the host Gemfile, then run the commands below.

```sh
bundle update rails_ai_admin --conservative
bin/rails rails_ai_admin:doctor
```

There are no new migrations, grants or template contract revisions. Check these points:

* **Copied templates.** The default pages have a new layout for menu icons, list summaries, empty lists, statuses and proposed changes. A copied template keeps working and keeps its earlier look. `bin/rails rails_ai_admin:doctor` reports copies whose source changed. Compare them with the installed defaults using the [template review procedure]({% link _advanced/template-overrides.md %}).
* **Browser tests.** Tests that look for the old text of a link or an empty list may need an update. The History link on a record is now a button-styled link, and an empty list no longer renders a table.
* **rails_tool_views.** Hosts can now use 1.1.0. Versions from 1.0.2 remain supported.
* **Security updates in your bundle.** Rich text fields use the host's `action_text-trix`. Run `bundle update action_text-trix crass --conservative` to get at least 2.1.20 and 1.0.10, which fix published XSS and sanitizer advisories. Then run `bundle audit`.

## Upgrade from 1.0.0.pre.3 to 1.0.0.rc1

Pin `gem "rails_ai_admin", "1.0.0.rc1"` in the host Gemfile, then run the following commands.

```sh
bundle update rails_ai_admin --conservative
bin/rails rails_ai_admin:doctor
```

Check that the lockfile resolves to 1.0.0.rc1. Hosts already on pre.3 keep their existing migrations, template overrides and MCP token access modes. No additional generator or migration is required for this step. Test an operator's list, an edit and its audit entry under the host's own permissions.

If you skipped pre.3, first review the reserved `tasks` key below and the [MCP migration](#upgrade-mcp-connections-after-100pre2). Hosts on 0.5.0 can follow the direct upgrade at the top of this page.

## Upgrade from 1.0.0.pre.2 to 1.0.0.pre.3

Pin `gem "rails_ai_admin", "1.0.0.pre.3"` and run `bundle update rails_ai_admin --conservative`. The conventional admin has no new migrations. Hosts using MCP must apply the [token access-mode migration](#upgrade-mcp-connections-after-100pre2) before deploying the new code.

The engine reserves `tasks` for the task inbox and its detail pages. If your host registers `key :tasks`, change the declaration to a distinct key such as `key :project_tasks` before upgrading. Keep `model "Task"` and the existing database table. For a new host with a `Task` model, declare its resource by hand with the alternative key and add the class name to `config.resources`. The resource generator skips `Task` during automatic discovery.

Update resource references in host policies, associations, recipes, links and integrations. Saved views, reports, fixed selections and pending operation reviews retain the old key. Finish or cancel outstanding work before the switch, then recreate the saved views, reports and selections you still use and prepare any new reviews under the new key. Historical audit events and receipts retain their original resource key.

## Upgrade from 1.0.0.pre.1 to 1.0.0.pre.2

Pin `gem "rails_ai_admin", "1.0.0.pre.2"` in the host Gemfile and run `bundle update rails_ai_admin --conservative`. This upgrade adds no database migrations.

Update any `resource_import` upload form override to revision 4. When `@resource.import_review_required?` is true, offer **Check file** and, when draft storage is available, **Review CSV import**. The server routes a direct import submission for these resources to review. [CSV import guide]({% link _core_features/csv-export.md %}#require-confirmation-for-a-resource).

## Upgrade MCP connections after 1.0.0.pre.2

Hosts upgrading MCP from 1.0.0.pre.2 or earlier run `bin/rails generate rails_ai_admin:assistant --skip` after updating the gem and commit the copied access-mode migration with the gem update. Run `bin/rails db:migrate` before any instance of the new application serves MCP requests. The previous version keeps working against the migrated table, so the migration can run first during a deploy. Until the column exists, the new code answers MCP requests and token issuance with a server error, and `bin/rails rails_ai_admin:doctor` reports the missing migration. Existing tokens retain **Read and propose changes** and continue to check the owner's current grants. New tokens default to **Read only**. To narrow an existing connection, issue a read-only token, replace the client's credential and revoke the original. An earlier application version rejects read-only tokens during a rollback. [MCP server]({% link _advanced/mcp-server.md %})

During a rolling deploy, retry issuing a token after all instances have updated if the new form reaches an old instance. A code rollback can leave the additional column in place. Rolling back the database migration revokes read-only tokens before removing their mode. Issue replacements after reapplying the migration.

## Moving a screen from another Rails admin

Mount the engine alongside the existing admin in a staging host. Start with a read-only resource and two accounts from different tenants. Record which rows and fields each can see in the existing screen. Compare the same cases in Rails AI Admin, including direct record URLs, searches and exports. Keep the previous screen available during the trial.

| Existing screen | What to port first | What to exercise before switching |
| --- | --- | --- |
| ActiveAdmin resource registration | Translate the index, permitted attributes, filters and member actions into a resource and explicit policy grants. | Edit a parent and a child. A host that requires atomic nested edits should keep that screen on its current editor until a tested replacement supports the whole transaction. |
| Administrate dashboard | Map the list, show and form attributes independently. Move custom field rendering to the documented field or template extension point. | Check each view with a read-only operator, a writable record and a hidden field. Rehearse updating an overridden template. |
| Avo resource | Map field visibility, actions and policy scope. Introduce assistant access and external MCP access separately. | Compare the tools visible to two roles, revoke access and review a proposed write with a second operator. Record any dependency on per-connection resource limits. |

For each migrated screen, record the old and new resource, policy exceptions, unsupported workflows, acceptance results and how to switch the route back. [Resource declarations]({% link _core_features/resources-and-fields.md %}) · [Association editors]({% link _core_features/associations.md %}) · [Compare admin gems]({% link _getting_started/comparison.md %}).

## 0.8.0 milestone

The 0.6 through 0.9 milestones are included in 1.0.0.

**Import drafts.** For staged CSV review, run `bin/rails generate rails_ai_admin:install --skip` and `bin/rails db:migrate` to install the import-drafts table. If your host overrides `resource_import`, update its upload form to template revision 2 to expose **Review CSV import**. Schedule `bin/rails rails_ai_admin:prune` to delete expired drafts. The review uses the existing import and create grants. [CSV export and import]({% link _core_features/csv-export.md %}).

**Data quality rules.** No migration. Register rules in `config.quality_rules` and grant each one with `run_quality_rule?(context:, resource:, rule:)`; every preset, including `FullAccessAdapter`, denies it. If you copied `resources/index.html.erb`, add the **Data quality** link shown when `@quality_rules_available` is true, as in the default template, and merge the current default and review its source and contract headers. Revision 10 introduced the quality-rule link. A rule's evidence must name declared, visible scalar fields, or the check raises `ConfigurationError`. [Data Quality Rules]({% link _core_features/data-quality.md %}).

## 0.7.0 milestone
{: #upgrade-to-070 }

These changes are included in the 1.0 upgrade above. Use the current installed templates when merging an older host override.

The installer copies four migrations. They add approval, verification and undo
columns to `rails_ai_admin_operation_runs` and the proposer to
`rails_ai_admin_audit_events`, raise the selection and batch item limits from
100 to 10,000 rows (with `retry_of_run_id`), and create
`rails_ai_admin_tasks` and `rails_ai_admin_task_events`. Existing rows keep
their meaning: old runs are `:self` runs with no verification or undo. On
SQLite the limit migration rebuilds three tables. Until the migrations run,
operations that need a second approver raise `ConfigurationError` and the
Tasks page stays hidden; everything else works as before.

**Layout overrides.** The `layout` contract is revision 7 and adds the
**Tasks** link. If you copied `layouts/rails_ai_admin/application.html.erb`,
add `<% if tasks_available? %><%= link_to tasks_nav_label, admin_tasks_path %><% end %>`
to the header navigation, as in the default layout, and set the header's
`contract` to 7.

**Operation confirmation overrides.** `operation_confirmation` and
`collection_confirmation` are revision 3. The defaults hide Confirm from the
proposer of an operation that needs another approver and link to its task, and
the collection page states the full target count (`@proposal.total_count`) with
a notice when only a sample is previewed or a retry left records out. A copied
template still works, but it shows a Confirm button the server refuses for such
proposers and counts only the previewed records; copy the new defaults and set
the header's `contract` to 3.

**New grants, all denied until you add them.** `approve_operation?` to approve
another person's proposal, `undo_operation?` to undo, and `view_tasks?` for the
Tasks page. `FullAccessAdapter` grants `undo_operation?` and `view_tasks?`, but
never `approve_operation?`. See
[Approvals, Verification and Undo]({% link _core_features/approvals-and-undo.md %})
and [Tasks and Approvals]({% link _core_features/tasks.md %}).

**Background collection jobs.** A worker job now processes
`config.async_bulk_chunk_size` items (default 50, was 100) and enqueues the next
job itself after a full chunk. Keep the recurring
`rails_ai_admin:collections:scan` schedule as the recovery backstop. The inline
drain task still handles up to 100 items per run.

**Assistant bulk changes.** `propose_bulk_change` can now select up to
`config.async_bulk_limit` records by query or filters (1,000 by default).
Lower the limit if your reviewers should not confirm that many at once.

## 0.6.0 milestone
{: #upgrade-to-060 }

The 0.6 milestone is included in the 1.0 upgrade above.

There is no new migration. Install 0.5.0 and run its migration first if the
host is on 0.4.x or earlier.

**Layout overrides.** The `layout` contract is revision 6 and adds the
assistant drawer. If you copied `layouts/rails_ai_admin/application.html.erb`,
the doctor reports it as `STALE_CONTRACT`. Where `assistant_available?` is true
outside the assistant's own pages, add `data-controller="raa-drawer"` to
`<body>`, the header's `raa-drawer-toggle` button and
`<%= render "rails_ai_admin/assistant/drawer" %>` after `<main>`, as in the
default layout, and set the header's `contract` to 6. Without them the pages
work; they only lack the drawer. See
[Template Overrides]({% link _advanced/template-overrides.md %}).

**Relation filters.** The assistant and MCP can now filter one resource through
a declared `belongs_to` field or `has_many`/`has_one` panel. They use the
related resource's scope, soft delete, `assistant?` grant and filter grants, so
review the filter grants of resources reached that way.

**Bulk change review overrides.** The review page now holds the rows, the edited
values and the decisions in one form. A host copy of
`bulk_changes/show.html.erb` that submits no `target_ids[]` keeps confirming
every ready record; copy the new template to offer narrowing and editing.

## Upgrade to 0.5.0

Set `gem "rails_ai_admin", "~> 0.5.0"` in your Gemfile and run these commands
from the host application.

```sh
bundle update rails_ai_admin
bin/rails generate rails_ai_admin:install --skip
bin/rails db:migrate
bin/rails rails_ai_admin:doctor
```

The installer copies `add_missing_indexes_to_rails_ai_admin_tables`, which only adds indexes. Install 0.4.1 and run its migration first if the host is on 0.4.0 or earlier.

**Bulk delete overrides.** The `selection_destroy` contract is revision 3. The confirmation now submits a signed `review_signature` of the records it showed, and a submission without it is refused. If you copied `selections/confirm_destroy.html.erb`, the doctor reports it as `STALE_CONTRACT`. Add `<%= hidden_field_tag :review_signature, @review_signature, id: nil %>` to its form and set the header's `contract` to 3.

**Stricter checks.** These declarations worked before and now fail early or deny:

- A Pundit policy method must return exactly `true` to grant. One that returns another truthy value, such as a record or a string, now denies.
- `searchable:` is allowed on text, textarea, email, url, enum, select and belongs_to fields only, with `true`, `:prefix`, `:contains` or `:exact`. Remove it from other fields; loading the resource raises `ConfigurationError` until then.
- A Work handler's `lease_duration` must be longer than its `max_duration`.
- Restore runs the model's validations, so a record that no longer validates stays deleted.

**Assistant and MCP grants.** Review policies for resources reached through a
reference. Chat and MCP now require `assistant?` on the target resource to
resolve its label or search or sort through it. An MCP token stops working when
its owner loses the assistant grant on every resource.

**Layout overrides.** The `layout` contract is revision 5. If you copied
`layouts/rails_ai_admin/application.html.erb`, the doctor reports it as
`STALE_CONTRACT`. Add `<%= admin_rich_text_assets %>` to its head and set the
header's `contract` to 5; see
[Template Overrides]({% link _advanced/template-overrides.md %}). Until then,
Trix keeps loading beside each editor, and an editor opened by a Turbo visit
can show its link dialog open.

**Prompt caching.** The assistant sends cache hints to the provider by default.
If your adapter points the `openai` provider at a compatible server that rejects
fields it does not know, set `config.assistant_prompt_caching = false`.

**Optional additions.** These are all opt-in:

* `instructions(context:)` on the assistant adapter, for operator notes.
* `config.assistant_fallback_models`, for up to three fallback models.
* `period` grouping, available for any date or datetime field the person may
  filter by. It needs no setup beyond that filter grant.
* An evaluation file. `bin/rails generate rails_ai_admin:assistant` writes
  `config/rails_ai_admin/assistant_eval.yml` when it is missing, and keeps your
  adapter and migrations; then run `bin/rails rails_ai_admin:assistant:eval`.

See [What's New in 0.5]({% link _reference/whats-new-in-0-5.md %}) and the
[Admin Assistant]({% link _advanced/admin-assistant.md %}) guide.

If you are upgrading from an earlier version, see the
[0.4.1 upgrade guide](https://github.com/yorzi/rails_ai_admin/blob/v0.4.1/docs/site/_reference/upgrading.md).
For a new installation, follow the [Quickstart]({% link _getting_started/quickstart.md %}).
