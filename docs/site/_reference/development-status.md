---
layout: default
title: Development Status
nav_order: 5
guide: false
description: Published versions, tested workflows and validation limits.
---

# {{ page.title }}

{% if site.docs_unreleased %}These guides cover the development checkout ({{ site.version }}). The published package for installation is {{ site.install_version }}. {% endif %}Use [Release History]({% link _reference/release-history.md %}) for published versions and [What's New in 1.0]({% link _getting_started/whats-new-in-1-0.md %}) for the workflows introduced since 0.5.

The 1.0 line includes a contextual assistant, saved reports, staged CSV review, background collections, a Tasks inbox, opt-in verification and undo, and recipes with separate approval for proposed writes. New background workflows require host migrations, current identity resolution and explicit grants. [Upgrade guide]({% link _reference/upgrading.md %}).

## What has been tested

Both packaged hosts passed the direct 0.5.0 upgrade with an approved collection waiting, including retry and snapshot restore. The 100 deterministic assistant scenarios include 33 questions with stored OpenRouter replies. A SQLite benchmark exercises scoped lists and exports at 1,000, 100,000 and 1,000,000 rows. Atomic parent-and-child forms and polymorphic references remain P1 candidates. Hosts can require explicit association attach and detach grants on reference fields. The [roadmap](https://github.com/yorzi/rails_ai_admin/blob/main/ROADMAP.md) records the priorities and the [compatibility record](https://github.com/yorzi/rails_ai_admin/blob/main/COMPATIBILITY.md) identifies which versions and hosts were tested.

{% if site.awaiting_1_0 %}
## What still blocks 1.0.0

| Check | Evidence needed |
| --- | --- |
| Migrate three representative hosts | Record each host’s previous admin, workflows carried over, remaining gaps and rollback result. |
| Install independently | Have someone outside the implementation use the installation guide and record any steps that needed help. |
| Complete the operator flow with a screen reader | Record the browser, assistive technology and results for finding a record, editing it and reviewing an approval. |
| Exercise the native model APIs | With an approved budget, repeat the evaluation against OpenAI and Anthropic directly. Record the model, date, number of runs, failures, cost and latency. |

{% else %}
## What has not been verified

| Area | Current evidence |
| --- | --- |
| Independent installation | The maintainers and CI install the package into fresh hosts. Nobody outside the project has recorded an installation from the guide yet. |
| Screen readers | Automated checks cover labels, headings, contrast, keyboard order and focus. No screen-reader user has completed the full operator flow yet. |
| Native OpenAI and Anthropic APIs | Assistant behavior is tested with recorded OpenRouter replies. Run the [assistant evaluation]({% link _advanced/admin-assistant.md %}) with your own provider before rollout. |
| Migrations from other admins | The packaged test hosts and one synthetic host cover upgrades. Trial your own screens beside the existing admin first. |

{% endif %}

See [Getting Started]({% link _getting_started/getting-started.md %}) for the supported Rails versions and installation steps.
