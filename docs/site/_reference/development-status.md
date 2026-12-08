---
layout: default
title: Development Status
nav_order: 5
guide: false
description: Published versions, candidate capabilities and remaining validation before 1.0.
---

# {{ page.title }}

{% if site.docs_unreleased %}The latest 1.0 preview is 1.0.0.pre.1. The default RubyGems release is 0.5.0. The development documentation covers {{ site.version }}, including the 0.6 through 0.9 milestones. {% endif %}Use [Release History]({% link _reference/release-history.md %}) for published versions and [What's New in 1.0]({% link _getting_started/whats-new-in-1-0.md %}) for the workflows introduced since 0.5.

The 1.0 line includes a contextual assistant, saved reports, staged CSV review, background collections, a Tasks inbox, opt-in verification and undo, and recipes with separate approval for proposed writes. New background workflows require host migrations, current identity resolution and explicit grants. [Upgrade guide]({% link _reference/upgrading.md %}).

## Verified on the development line

Both packaged hosts passed the direct 0.5.0 upgrade with an approved collection waiting, including retry and snapshot restore. The 100 deterministic assistant scenarios include 33 questions with stored OpenRouter replies. A SQLite benchmark exercises scoped lists and exports at 1,000, 100,000 and 1,000,000 rows. Atomic parent-and-child forms and polymorphic references remain P1 candidates. Hosts can require explicit association attach and detach grants on reference fields. The [roadmap](https://github.com/yorzi/rails_ai_admin/blob/main/ROADMAP.md) records the priorities and the [compatibility record](https://github.com/yorzi/rails_ai_admin/blob/main/COMPATIBILITY.md) identifies which versions and hosts were tested.

## What still blocks 1.0.0

| Check | Evidence needed |
| --- | --- |
| Migrate three representative hosts | Record each host’s previous admin, workflows carried over, remaining gaps and rollback result. |
| Install independently | Have someone outside the implementation use the installation guide and record any steps that needed help. |
| Complete the operator flow with a screen reader | Record the browser, assistive technology and results for finding a record, editing it and reviewing an approval. |
| Exercise the native model APIs | With an approved budget, repeat the evaluation against OpenAI and Anthropic directly. Record the model, date, number of runs, failures, cost and latency. |

The public installation instructions apply to [0.5.0 on RubyGems](https://rubygems.org/gems/rails_ai_admin/versions/0.5.0). To evaluate Rails 7 support now, use the [development installation guide]({% link _getting_started/getting-started.md %}).
