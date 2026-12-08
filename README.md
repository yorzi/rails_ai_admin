# Rails AI Admin

Rails AI Admin is a self-hosted admin engine for Rails. Give your team an admin
for the models you choose, then add a RubyLLM-powered assistant that can answer
questions about records and prepare changes for review.

**0.5.0 Public Preview** · [Documentation](https://rails-ai-admin.wangyaodi.com/) ·
[Quickstart](https://rails-ai-admin.wangyaodi.com/quickstart/) ·
[RubyGems](https://rubygems.org/gems/rails_ai_admin)

**Try the 1.0 preview in your own app.** Pin `gem "rails_ai_admin", "1.0.0.pre.2"` and run `bundle install`. The screenshots and demo below show the preview. [Preview on RubyGems](https://rubygems.org/gems/rails_ai_admin/versions/1.0.0.pre.2) · [Installation](https://rails-ai-admin.wangyaodi.com/next/getting-started/). [What's new in 1.0](docs/site/_getting_started/whats-new-in-1-0.md) · [Upgrade from 0.5.0](docs/site/_reference/upgrading.md) · [Roadmap](ROADMAP.md)

![The development article list with search, filters and list tools](docs/site/assets/images/screenshots/list.png)

| Edit records through typed forms | Review a change the assistant proposes |
| --- | --- |
| ![The edit form for an article](docs/site/assets/images/screenshots/form.png) | ![An assistant conversation with a change to confirm or dismiss](docs/site/assets/images/screenshots/assistant.png) |

## What you can do in the published 0.5 preview

- **Manage records.** Configure forms, associations, searchable and filterable
  lists with saved views and bulk actions, soft delete with restore, dashboards,
  and CSV import and export for explicitly registered resources.
- **Keep access in your app.** Use the host's authentication, tenant scoping, and
  policies to decide who can see records, fields, and actions. Track changes
  with record history and an audit log.
- **Ask questions and review changes in chat.** The optional assistant searches
  records and calculates totals using the signed-in admin's permissions. When it
  proposes a change, for one record or up to 100 at once, a review shows the
  details before a person confirms it. Per-person token and cost limits and a
  retention period keep it in check, and an optional MCP endpoint exposes the
  same permission-checked tools. Its tests replay conversations recorded with
  real OpenAI, Anthropic and Google models through OpenRouter.

The **1.0 candidate** adds a contextual assistant, saved reports, separate-person approvals, recipes and resumable CSV imports. It can propose a fixed query-based change beyond 100 records, up to the host's configured limit. [1.0 candidate notes](docs/site/_getting_started/whats-new-in-1-0.md).

## How it compares

Choose Rails AI Admin when your application needs default-deny resource policies, an audit trail and human-reviewed changes from forms, chat and MCP. The conventional admin works without model credentials. For nested forms, compare ActiveAdmin. For AI chat and per-connection MCP grants, compare Avo. For generated Rails dashboards and views, compare Administrate. The [comparison guide](docs/site/_getting_started/comparison.md) links to each project's documentation.

## Install in a Rails app

Add the gem to your Gemfile and run `bundle install`:

```ruby
gem "rails_ai_admin", "~> 0.5.0"
```

The published 0.5.0 gem requires Ruby 3.3+ and Rails 8.1.4.1+ within 8.1. For Rails 7, pin the 1.0 preview as shown above and follow the [preview installation guide](https://rails-ai-admin.wangyaodi.com/next/getting-started/). It supports Rails 7.0.10+, 7.1.6+ and 7.2.4+ within their respective series. Pin JSON to `>= 2.13, < 3` on Rails 7. Use existing host authentication or Devise. The [quickstart](https://rails-ai-admin.wangyaodi.com/quickstart/)
walks through connecting sign-in and policies, then registering your first
resource. Conventional admin pages work without a model provider or API key.
If you already use the engine, follow the [upgrade guide](https://rails-ai-admin.wangyaodi.com/upgrading/) to copy and run the new migration.

For an app with Rails authentication or Devise already migrated:

```sh
bin/rails generate rails_ai_admin:install --full-access
bin/rails db:migrate
bin/rails generate rails_ai_admin:resource --all
bin/rails rails_ai_admin:doctor
```

Review the generated files before use. The opt-in full-access preset grants all
rows and declared capabilities to people admitted by `AdminContext`; add tenant
scoping for account-based apps. Omit `--full-access` to keep policy access closed.
The assistant remains off until explicitly enabled.

## Try the local demo

From a clone of this repository:

```sh
bundle install
bin/demo
```

Open `http://127.0.0.1:3917/login` and choose **Sign in as Admin**. Explore the dashboard and Articles, then ask the offline **Assistant** `set articles 1 title to Hello`. Review and confirm the change, then find it in **Audit log**. No API key is needed. Follow the [demo walkthrough](https://rails-ai-admin.wangyaodi.com/next/demo/) to save a chat chart to Overview, review a recipe as a second operator, track a 125-row import, and try MCP.

[MIT License](LICENSE) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md)
