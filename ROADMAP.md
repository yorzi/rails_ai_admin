# Roadmap

The 1.0 host trial uses [1.0.0.pre.1](https://rubygems.org/gems/rails_ai_admin/versions/1.0.0.pre.1). The default RubyGems release remains 0.5.0. The next stable target is **1.0.0**. Hosts upgrade directly from 0.5.0, including the internal 0.6–0.9 milestones. [Upgrade instructions](docs/site/_reference/upgrading.md) · [Tested configurations](COMPATIBILITY.md)

Conventional host support starts at Rails 7.0.10 in the 1.0 candidate. The tested lines, database adapters and optional integration boundaries are listed in [Compatibility](COMPATIBILITY.md).

## Preparing the first stable release

For **1.0**, an operator should be able to find a record, explain what will change, get the right approval and recover when a worker or model fails. The same task must still be possible through the conventional admin with the assistant disabled. The milestones below are proposed sequencing. The original P0 requirements and Gates A–E remain the acceptance criteria. [Development plan, sections 15–16](docs/development-plan.md)

| Order | Delivery | Evidence to review before moving on |
| --- | --- | --- |
| 1. Host migration and ordinary admin work | Exercise a migration from an existing Rails admin with real associations, policies and overrides. Test independent association attach and detach grants, safe unlinking and field visibility. Record atomic nested forms and polymorphic references as P1 migration gaps. | Three migration samples following the development plan. Show what survives a failed edit or a rollback. An independent installer completes the documented flow. A screen-reader user completes search, edit and approval. |
| 2. Assistant reliability | Extend host evaluations around an operator's actual questions. Include expected tools, arguments, refusal cases, revoked access, ambiguous targets, duplicate confirmation and provider fallback. Compare provider/model changes on the same inputs. | The candidate passes 100 deterministic scenarios, including 33 recorded exchanges. Record native OpenAI and Anthropic checks under an approved budget, plus repeated live runs. Publish per-provider results with date, denominator and known misses. Check cost and latency on the same workload. |
| 3. Release candidate and stable contract | Inventory public resource and operation DSLs, policy hooks, jobs, template revision rules and MCP tool schemas. Rehearse upgrading and restoring the candidate against both packaged hosts with queued work. Document supported versions, deprecations and migration paths. | Review Gates A–E, performance baselines, cross-tenant regressions, migration/restore results and the exact release artifact. A maintainer signs off on any scope changes and approves the stable release. |

The candidate implements independent attach/detach grants, cancellation of queued import rows and opt-in private background CSV delivery. The two packaged hosts passed direct upgrade and snapshot restore with approved work waiting. The SQLite list and export baseline covers three dataset sizes through one million rows. Independent host trials, a human screen-reader session and current live model checks still need participants or provider access. [Executed checks](COMPATIBILITY.md)

## What to borrow from other products

Primary-source review, 2026-12-03. These are product design references. The hypotheses in the last column need testing with host teams.

| Reference | What the other product documents | What to test in Rails AI Admin |
| --- | --- | --- |
| [ActiveAdmin forms](https://activeadmin.info/docs/5-forms.html) | A parent form can add and remove associated children. | During migration, time an order edit that changes two line items. Check field grants, child ownership, validation errors and atomic rollback before making a nested-write API stable. |
| [Avo MCP](https://docs.avohq.io/4.0/mcp-api.html) | A connection can be narrowed by capability and resource. Operators can inspect the resulting tool list. | After 1.0, try a read-only token for one resource and a separate proposal-only token. Intersect each token with the actor's live grants on every call. Existing tokens need an explicit upgrade path. |
| [Retool Agents](https://docs.retool.com/agents/concepts/intro) and [evals](https://docs.retool.com/agents/concepts/evals) | Datasets support tool-choice and parameter evaluations. Operators can inspect agent runs, usage and cost. | Start with a reproducible CLI comparison of two configurations on the same host dataset. Show the failed question and tool argument, redacted, alongside cost. Add a dashboard only if operators repeatedly need that comparison. |
| [Forest Admin actions](https://docs.forestadmin.com/cloud/ui-customization/actions) | Custom actions support permissions, execution conditions and approval workflows. | Observe a real two-person review in Tasks. If reviewers repeatedly need risk-based routing, prototype a host policy that requires approval above a threshold. Keep a fixed target, named reviewer and receipt across retries. |

## Maintaining 1.x

Proposed cadence after 1.0: review feature candidates quarterly and target at most two planned minor releases per year. Ship security, data-integrity and compatibility patches as needed between them. Each minor should deliver one complete operator workflow with an upgrade guide, an example host and a rollback rehearsal. Keep provider/model refreshes and evaluation data independently revisable when the public API can stay stable.

**First minor candidate.** narrower MCP connections, with a visible list of effective grants and an end-to-end revocation test. **Following candidate.** compare assistant evaluations and run receipts across configurations. Promote either only after a host demonstrates the problem and the maintainer can support the contract. Use host evidence to prioritize additional locales, policy adapters and conditional approval routing. Use the migration trials to decide whether atomic nested editing warrants a later minor. Revisit the cadence after two minor-release reviews.

Add capabilities behind explicit grants or opt-in configuration. Deprecate public hooks in a minor release with a documented replacement and migration example before removing them in a major release. Review model defaults against dated host evaluations independently of this cadence.

## 0.9 internal milestone — recipes and automation

Hosts can bind seven recipe templates to a resource, quality rule or saved report. A recipe runs manually, on a five-field cron schedule in its configured time zone, or from a declared host event. Runs record the definition version and execution principal. Deduplication, overlap controls, recovery scans and per-tenant model budgets apply to background work.

Recipes can open findings in Tasks or propose a host operation on one record or a fixed selection of up to 25. A different person must approve each proposed change. Confirmation rechecks the recipe version, grants and target versions. The offline demo includes a scheduled report, an event-driven duplicate check, a two-person award and a 125-row CSV import. [Recipes guide](docs/site/_advanced/recipes.md)

## 0.2.0: simpler setup (released)

- Rails 8.1.4.1+ within the 8.1 series, Ruby 3.3+, SQLite and PostgreSQL.
  The 0.2 release supported only Rails 8.1.
- Detect existing Rails authentication or Devise, with host files preserved on rerun.
- Opt-in trusted-staff policy; default installation continues to deny policy access.
- Multiple and namespaced model generation, schema-based fields and explicit registration.
- Compact record lists, identity/sign-out controls and a collapsible mobile menu.
- Packaged fresh-app setup checks alongside independent host and recovery tests.

These changes do not establish adoption or production suitability for every host.
An independent app trial and human screen-reader review remain open. A hosted
read-only demo is a future task, not part of this release's claim.

## 0.3.0: everyday list work (released)

- `contains`, `in` (any of) and `blank` filters, declared per field.
- Sorting and searching by a `belongs_to` reference, under the target's grants.
- Numbered pages for counted lists, and personal saved views.
- One-step bulk delete and collection operations from the list, including all
  matching records up to 100, still through their review pages.
- Soft delete with a Deleted records page and a separate restore grant.
- Editing children from the parent page, returning there after saving.
- A doctor summary line and a problems-only mode.

## 0.4.0: AI that earns the name (released)

- Per-person token and cost limits over any 24 hours, from RubyLLM's usage
  ledger, shown on the conversation page.
- Conversation retention with a prune task that keeps the spending record.
- Totals, averages, extremes and per-group results under field grants.
- One reviewed change across up to 100 records, applied record by record as the
  person; at most three single reviews per reply.
- Real conversations with OpenAI, Anthropic and Google models through
  OpenRouter, recorded and replayed in the test suite, and a 27-question
  evaluation set recorded the same way.
- `bin/demo --openrouter` for the demo on real models.

## 0.5.0: assistant configuration, evaluation and operational hardening (released)

- Operator notes from the adapter, read for every turn, that explain terms
  without granting anything.
- Fallback models for rate limits, overloads and outages, through RubyLLM.
- Prompt caching of the instructions and tools, with cache reads on the spend line.
- Totals per day, week, month or year in the person's time zone.
- `rails_ai_admin:assistant:eval` to check the assistant on a host's own
  questions before rollout.
- Rich text editors opened through Turbo navigation keep their styles.
- Security, PostgreSQL and index hardening: stricter Pundit `== true` and
  `assistant?` reference boundaries, signed bulk delete reviews, PostgreSQL
  `FOR UPDATE` and `timestamptz` fixes, upload/CSP/Trix/header redaction, and
  a new index migration.
- The OpenRouter recordings made again with caching on, including period groups
  and operator notes. Fallbacks and the evaluation task are tested against a
  scripted provider only.
- A nightly, non-blocking run against Rails main.

## 0.6.0 milestone on the 0.9 development line

Unreleased; see the Unreleased section of [CHANGELOG.md](CHANGELOG.md).

- Contextual assistant shell drawer with follow/pin/remove controls backed by
  server-signed, actor/tenant/epoch-bound `PageContext` tokens over records,
  canonical `ListState` and fixed `Selection` snapshots (`E01`).
- Per-resource and per-field `description` semantic metadata under current read
  grants, bounded `OR` filter groups (`any`), and single-hop `belongs_to` and
  `has_many`/`has_one` `IN`-subquery relation filters (`relation_filters`) that
  avoid aggregate row multiplication (`E02` Phase 1).
- Read-only `RailsToolViews` surfaces (`raa_record_card`, `raa_record_table`,
  `raa_metric_card`) with live re-authorization on every render and graceful
  fallback when `config.surfaces` is off (`E03` Phase 1).
- Subset-selectable and editable bulk change reviews that atomically supersede
  prior previews into a fresh immutable selection and token (`E06` Delta 1).

## 0.7.0: operations and the approval inbox (implemented in development)

Operators can review another person’s proposal, track large bulk changes in Tasks, inspect verification receipts and preview undo when the host supports it. See the [unreleased changelog](CHANGELOG.md#unreleased) for the migrations and upgrade details.

## 0.8.0 milestone on the 0.9 development line

- **Data quality (E07).** Operators can run host checks for duplicates, missing values and unavailable references, compare records, choose a survivor and confirm a host-defined merge. Each confirmation rechecks permissions and record versions. The native UI works offline. Chat can open a live comparison, and MCP exposes the read-only checks. [Data quality guide](docs/site/_core_features/data-quality.md)
- **CSV import (E08).** Operators can map rows, skip scoped duplicates and confirm one audited create per selected row. Up to 100 selected rows commit together. Larger imports use encrypted rows, a background worker and a progress task. Operators can download and retry the failed subset. Optional AI mapping suggestions use headers and writable field definitions. Chat can reopen the latest draft in a private review card.
- **Cross-resource queries (E02-P2).** Operators can search a related resource, include or exclude records with a matching relation, and break down an aggregate by category and calendar period. Each query uses the viewer’s current grants on both resources. [Assistant query guide](docs/site/_advanced/admin-assistant.md)
- **Saved queries and dashboards (E09).** Operators can save a list or chat query, share it with their tenant under a host grant, and pin the live report to Overview. Grouped metrics have inline charts and accessible data tables. Every render checks the viewer’s current grants.
