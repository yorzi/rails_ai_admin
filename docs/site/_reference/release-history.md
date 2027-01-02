---
layout: default
title: Release History
nav_order: 3
guide: false
description: Find release notes and installation instructions for each documentation version.
---

# {{ page.title }}

{{ page.description }}
{: .fs-6 .fw-300 }

{% if site.docs_unreleased %}
The [1.0 line]({% link _getting_started/whats-new-in-1-0.md %}) includes the 0.6 through 0.9 internal milestones. See [Getting Started]({% link _getting_started/getting-started.md %}) for package and source installation. The table lists published releases.
{% endif %}

| Version | Notes |
| --- | --- |
| [1.0.0](https://rubygems.org/gems/rails_ai_admin/versions/1.0.0) (2027-01-02) | First stable release. [What's New in 1.0]({% link _getting_started/whats-new-in-1-0.md %}): second-person approval, undo, saved reports, staged imports, data quality checks, recipes and Rails 7 support. [Upgrade from 0.5.0]({% link _reference/upgrading.md %}#upgrade-from-050-to-10) · [Upgrade from RC2]({% link _reference/upgrading.md %}#upgrade-from-100rc2-to-100) · [Release notes](https://github.com/yorzi/rails_ai_admin/releases/tag/v1.0.0) |
| [1.0.0.rc2](https://rubygems.org/gems/rails_ai_admin/versions/1.0.0.rc2) (2026-12-22) | Second release candidate. Consistent lists, reviews and menus, fixes for recipes and CSV import reporting, and support for rails_tool_views 1.1. [Upgrade from RC1]({% link _reference/upgrading.md %}#upgrade-from-100rc1-to-100rc2) · [Release notes](https://github.com/yorzi/rails_ai_admin/releases/tag/v1.0.0.rc2) |
| [1.0.0.rc1](https://rubygems.org/gems/rails_ai_admin/versions/1.0.0.rc1) (2026-12-12) | First release candidate. The engine behaves as in pre.3. Both supported databases now have automated 0.5.0 upgrade and restore checks. [Upgrade from pre.3]({% link _reference/upgrading.md %}#upgrade-from-100pre3-to-100rc1) · [Release notes](https://github.com/yorzi/rails_ai_admin/releases/tag/v1.0.0.rc1) |
| [1.0.0.pre.3](https://rubygems.org/gems/rails_ai_admin/versions/1.0.0.pre.3) (2026-12-10) | Read-only MCP tokens, assistant list context, Pundit workflow grants and business resources first in navigation. Review the reserved `tasks` key and optional MCP migration. [Upgrade from the second preview]({% link _reference/upgrading.md %}#upgrade-from-100pre2-to-100pre3). |
| [1.0.0.pre.2](https://rubygems.org/gems/rails_ai_admin/versions/1.0.0.pre.2) (2026-12-08) | Per-resource CSV import review and clearer custom mount diagnostics. [Upgrade from the first preview]({% link _reference/upgrading.md %}#upgrade-from-100pre1-to-100pre2). |
| [1.0.0.pre.1](https://rubygems.org/gems/rails_ai_admin/versions/1.0.0.pre.1) (2026-12-05) | First 1.0 host trial. [Preview features]({% link _getting_started/whats-new-in-1-0.md %}) · [Upgrade from 0.5.0]({% link _reference/upgrading.md %}). |
| 0.5.0 (Public Preview, 2026-11-22) | [What's New in 0.5]({% link _reference/whats-new-in-0-5.md %}). Operator notes, fallback models, prompt caching, calendar-period totals and host evaluations. [Apply the 0.5 index migration and check template overrides]({% link _reference/upgrading.md %}#upgrade-to-050). |
| 0.4.1 (Public Preview, 2026-11-18) | [Release notes](https://github.com/yorzi/rails_ai_admin/releases/tag/v0.4.1). Single-use bulk reviews, distinct list counts, stricter CSV imports and cleanup for rejected uploads. [0.4.1 upgrade guide](https://github.com/yorzi/rails_ai_admin/blob/v0.4.1/docs/site/_reference/upgrading.md). |
| 0.4.0 (Public Preview, 2026-11-15) | [What's New in 0.4]({% link _reference/whats-new-in-0-4.md %}): assistant totals, one reviewed change for many records, spending limits, conversation retention and tests recorded with real models. |
| 0.3.0 (Public Preview, 2026-11-14) | [What's New in 0.3]({% link _reference/whats-new-in-0-3.md %}): richer list filters, reference sorting, saved views, bulk actions and soft delete with restore. |
| 0.2.0 (Public Preview) | [What's New in 0.2]({% link _reference/whats-new-in-0-2.md %}): Rails 8.1+; generated authentication, opt-in full access, multi-model registration and compact navigation. |
| 0.1.1 (Public Preview) | Clearer navigation, typography, and introductory documentation. |
| 0.1.0 (Public Preview) | [What's New in 0.1]({% link _reference/whats-new-in-0-1.md %}) |
