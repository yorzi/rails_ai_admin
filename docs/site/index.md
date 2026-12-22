---
layout: home
title: Rails AI Admin
description: A self-hosted Rails admin engine with default-deny policies, reviewed changes and an audit trail.
permalink: /
hero:
  name: Rails AI Admin
  text: The Rails admin that shows its work
  tagline: Give staff search, forms and dashboards over the models you choose. Your policy decides what each person can see and do, and every change made in the admin is recorded.
  align: left
  # _plugins/versioned_docs.rb replaces this with the command for the build.
  install: bundle add rails_ai_admin
  social: false
  actions:
    - theme: brand
      text: Start the quickstart
      link: /quickstart/
    - theme: alt
      text: Try the demo
      link: /demo/
---

<div class="raa-shot">
<img class="light" src="{{ '/assets/images/screenshots/list.png' | relative_url }}" width="1280" height="900" alt="The article list with scope tabs, search, filters and sortable columns">
<img class="dark" src="{{ '/assets/images/screenshots/list-dark.png' | relative_url }}" width="1280" height="900" alt="The article list with scope tabs, search, filters and sortable columns, in dark mode">
</div>

<section class="raa-step" markdown="1">
<div markdown="1">

## Declare what the admin may touch

A resource lists the fields, filters and actions you want. Your policy then grants them per person, and a new installation grants nothing. Saving detects a record that someone else changed in the meantime.

[Resources and fields]({% link _core_features/resources-and-fields.md %})
</div>
<div markdown="1">

```ruby
class CustomerAdmin < RailsAiAdmin::Resource
  model "Customer"
  key :customers
  title :name
  fields do
    id :id
    text :name, nullable: false, required: true
  end
end
```
</div>
</section>

<section class="raa-step" markdown="1">
<div markdown="1">

## Let the assistant propose, and a person confirm

The optional assistant reads with the signed-in person's permissions. It cannot save. A change it suggests appears as a review with the old and new values, and only a person's confirmation applies it. Sensitive operations can wait for a second person.

[Set up the assistant]({% link _advanced/admin-assistant.md %}) or [require a second approver]({% link _core_features/approvals-and-undo.md %})
</div>
<div class="raa-shot raa-shot-main">
<img class="light" src="{{ '/assets/images/screenshots/assistant.png' | relative_url }}" width="1280" height="900" loading="lazy" alt="A conversation in which the assistant proposes a new article title, with Confirm and Dismiss buttons">
<img class="dark" src="{{ '/assets/images/screenshots/assistant-dark.png' | relative_url }}" width="1280" height="900" loading="lazy" alt="A conversation in which the assistant proposes a new article title, with Confirm and Dismiss buttons, in dark mode">
</div>
</section>

<section class="raa-step" markdown="1">
<div markdown="1">

## See who changed what

Each record keeps a history of the changes made in the admin: when, which fields, by whom, and whether the change came from a form or from a review in chat. The record, its receipt and its audit entry are saved in one transaction.

[Record history and audit log]({% link _core_features/record-history.md %})
</div>
<div class="raa-shot raa-shot-main raa-shot-top">
<img class="light" src="{{ '/assets/images/screenshots/history.png' | relative_url }}" width="1280" height="900" loading="lazy" alt="The history of one article with the time, change, fields and person for each entry">
<img class="dark" src="{{ '/assets/images/screenshots/history-dark.png' | relative_url }}" width="1280" height="900" loading="lazy" alt="The history of one article with the time, change, fields and person for each entry, in dark mode">
</div>
</section>

## Install it in your app

{% if site.install_version == "1.0.0.rc2" %}
This is the second 1.0 release candidate. RubyGems still installs 0.5.0 when you leave out the version.
{% endif %}

Add the gem to your host Gemfile and run `bundle install`.

```ruby
gem "rails_ai_admin", "{{ site.install_version }}"
```

The [ten-minute quickstart]({% link _getting_started/quickstart.md %}) takes an app with sign-in to a working admin. The [installation guide]({% link _getting_started/getting-started.md %}) lists the supported Ruby, Rails and database versions and connects other sign-in systems. The admin stays closed until you supply both sign-in and a policy.

{% if site.docs_unreleased %}
To build the development checkout instead, run `bundle install`, `bundle exec rake test` and `bundle exec rake build` in a clone. The package is `pkg/rails_ai_admin-{{ site.version }}.gem`.
{% endif %}

## Where to go next

<ul class="raa-next">
<li><a href="{% link _getting_started/demo.md %}">Try the demo</a> One command starts a seeded admin with an offline assistant. No API key.</li>
<li><a href="{% link _getting_started/whats-new-in-1-0.md %}">What's new in 1.0</a> Tasks and approvals, saved reports, recipes and background imports.</li>
<li><a href="{% link _reference/upgrading.md %}">Upgrade an existing host</a> Migrations, template overrides and the new grants.</li>
<li><a href="{% link _advanced/mcp-server.md %}">Connect an MCP client</a> Give Claude Code or Cursor the same permission-checked tools.</li>
<li><a href="{% link _getting_started/comparison.md %}">Compare Rails admin gems</a> When this one fits, and when another fits better.</li>
<li><a href="{% link _reference/development-status.md %}">Development status</a> What has been tested, on which hosts, and the limits.</li>
</ul>
