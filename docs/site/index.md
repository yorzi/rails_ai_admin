---
layout: home
title: Rails AI Admin
description: Build authorized admin pages with explicit resources and atomic operations.
permalink: /
hero:
  name: Rails AI Admin
  text: A self-hosted admin for Rails
  tagline: Manage records with default-deny policies and one audited write path. Enable AI when your team needs it.
  actions:
    - theme: brand
      text: Get started
      link: /quickstart/
    - theme: alt
      text: Try the demo
      link: /demo/
features:
  - title: An admin for your Rails app
    details: Manage records with forms, associations, search, dashboards, CSV import and export, and an audit trail.
    link: /resources-and-fields/
    link_text: Configure resources
  - title: Your users and permissions
    details: Connect your existing authentication and policies. Control which records, fields, and actions each administrator can access.
    link: /configuration/
    link_text: Connect your app
  - title: AI with human approval
    details: Ask questions about authorized records. Review proposed changes in chat before confirming them.
    link: /admin-assistant/
    link_text: Set up the assistant

---

## Install Rails AI Admin

{% if site.install_version == "1.0.0.rc1" %}
Try the first 1.0 release candidate. [Read the release notes]({% link _getting_started/whats-new-in-1-0.md %}) or [upgrade an existing host]({% link _reference/upgrading.md %}). The default RubyGems release remains 0.5.0.
{% endif %}

Add the following line to your host Gemfile and run `bundle install`.

```ruby
gem "rails_ai_admin", "{{ site.install_version }}"
```

{% if site.docs_unreleased %}
To build the development checkout instead:

```sh
bundle install
bundle exec rake test
bundle exec rake build
```

The package is `pkg/rails_ai_admin-{{ site.version }}.gem`.
{% endif %}

The [ten-minute quickstart]({% link _getting_started/quickstart.md %}) takes an app with
Rails 8 sign-in to a working Users admin; the
[installation guide]({% link _getting_started/getting-started.md %}) connects other
hosts. It remains closed until you supply authentication and policies.

## A First Look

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

The declaration narrows exposure; it grants no permission. The host owns the model,
its tenant scope and every action/field decision. Writes detect concurrent edits
through `lock_version` or `updated_at` and share the domain's connection pool.

## See It Running

![A searchable list of articles with scope tabs, search, filters and list tools]({{ '/assets/images/screenshots/list.png' | relative_url }})

Records are edited through typed forms. When the assistant proposes a change,
a person reviews and confirms it in the conversation:

![The edit form for an article]({{ '/assets/images/screenshots/form.png' | relative_url }})

![An assistant conversation with a change to confirm or dismiss]({{ '/assets/images/screenshots/assistant.png' | relative_url }})

The pictures come from `bin/demo`, a single local admin with seeded data, an offline assistant and MCP access. Open `http://127.0.0.1:3917/login`, choose **Sign in as Admin**, and follow [Try the Demo]({% link _getting_started/demo.md %}).

## Choose Your Next Step

* [Configure resources and fields]({% link _core_features/resources-and-fields.md %}) to build forms and record lists.
* [Set up the assistant]({% link _advanced/admin-assistant.md %}) to connect RubyLLM and your model provider.
* [Add review cards]({% link _advanced/review-surfaces.md %}) to confirm changes inside chat with rails_tool_views.
* [Connect an MCP client]({% link _advanced/mcp-server.md %}) to use the same permission-checked tools from an external agent.
* [Verify your host integration]({% link _advanced/host-verification.md %}) before enabling access for your team.
* [Compare Rails admin gems]({% link _getting_started/comparison.md %}) to see when Rails AI Admin fits and when another gem fits better.

## Version {{ site.version }}

{% if site.docs_unreleased %}This is the development candidate. {% endif %}Read [what’s new in 1.0]({% link _getting_started/whats-new-in-1-0.md %}), the [upgrade guide]({% link _reference/upgrading.md %}) and the [current limitations]({% link _reference/development-status.md %}).
