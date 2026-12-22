---
layout: default
title: What's New in 1.0
nav_order: 6
description: See how an operator can investigate a record, save a live report and hand a fixed change to a reviewer.
---

# {{ page.title }}

The 1.0 line combines the internal 0.6 through 0.9 milestones in a direct upgrade from 0.5.0. Use `gem "rails_ai_admin", "{{ site.install_version }}"` in your host Gemfile. See [Getting Started]({% link _getting_started/getting-started.md %}) for installation requirements.

{% if site.install_version == "1.0.0.rc2" %}
**Second release candidate.** If you already run RC1, [update the gem and run the host checks]({% link _reference/upgrading.md %}#upgrade-from-100rc1-to-100rc2). RC2 makes the admin interface more consistent and adds no migrations or template contract revisions. For a useful trial, run a familiar workflow with both an operator and a reviewer, restart a worker during a test import and check the resulting audit entries. [Remaining checks for 1.0]({% link _reference/development-status.md %}#what-still-blocks-100)
{% endif %}

After reading this guide, you will know:

* Where to open a record-scoped conversation and save its results.
* When a CSV review becomes a background import.
* How to find a proposal waiting for a second operator.

## Investigate without losing your place

Start on a resource list or record. Open the assistant drawer to ask about that page, its filters or selected records. Use the full chat page for a longer conversation. Save a returned table or metric as a report and pin it to Overview. Each viewer runs the report under current permissions. Sharing it with a tenant requires a separate grant. [Assistant guide]({% link _advanced/admin-assistant.md %}) · [Saved reports]({% link _core_features/dashboard.md %}#save-and-share-reports).

## Review work before changing records

The list keeps search and creation close at hand and groups secondary actions under **List tools**. Use a declared data quality rule to inspect records, or review a CSV to map columns and exclude rows. A finished import lists why its first 50 failed rows were refused. A background-capable host can queue more than 100 selected rows, track progress, stop remaining rows and retry failures on a completed batch. An operator can download a filtered CSV immediately or queue it for private delivery when the host has configured a destination. The assistant can also propose a change to a fixed query result. The reviewer sees the target count before confirming it. [CSV review]({% link _core_features/csv-export.md %}) · [Data quality]({% link _core_features/data-quality.md %}) · [Collections]({% link _core_features/collection-operations.md %}).

## Hand a proposal to a second operator

Open **Tasks** to find work awaiting your review. Operations can require a different person to approve them, verify results after commit and offer an explicitly configured undo. A host can schedule a recipe, trigger it from an event or run it manually. A recipe that proposes a write sends it to a separate reviewer. [Tasks]({% link _core_features/tasks.md %}) · [Approvals and undo]({% link _core_features/approvals-and-undo.md %}) · [Recipes]({% link _advanced/recipes.md %}).

## Find your way around the admin

Every menu entry has an icon, and the menu stays beside a long list. On a phone it opens from the header. Lists show their match count, reset link and saved views on one line. Empty lists say whether a filter hides the records or none exist yet. A proposed change looks the same on every review page, with the old value first and the new value marked. Jobs, tasks and tokens show their status as a word with a color. On long forms **Save** stays in reach. [Index tables]({% link _core_features/index-tables.md %}) · [Resource navigation]({% link _core_features/resource-navigation.md %}).

## Rails 7 hosts

The conventional engine runs on Rails 7.0, 7.1 and 7.2 at the supported patch levels. Hosts can keep their existing authentication and choose SQLite or PostgreSQL. For optional Chat and Surfaces, use Rails 7.2 or 8.1. [Installation requirements]({% link _getting_started/getting-started.md %})

## Try it or upgrade

Use the [offline demo]({% link _getting_started/demo.md %}) to try both operator roles without a provider key. Existing hosts should follow the [0.5.0 upgrade steps]({% link _reference/upgrading.md %}), including eight core migrations, the additional token migration for MCP hosts, copied template review and worker setup. See [development status]({% link _reference/development-status.md %}) for tested workflows and limits.
