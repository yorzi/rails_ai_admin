# Rails AI Admin

Rails AI Admin is a self-hosted Rails engine for managing records. Your team can search, edit and audit the models you expose. An optional assistant answers questions using the signed-in person's permissions and proposes changes for a person to review and confirm. The conventional admin works without a model or API key.

## Try the 1.0 release candidate in a Rails app

Pin the current release candidate in your host Gemfile. RubyGems selects 0.5.0 by default when you omit the version. [1.0.0.rc2 on RubyGems](https://rubygems.org/gems/rails_ai_admin/versions/1.0.0.rc2) · [0.5 documentation](https://rails-ai-admin.wangyaodi.com/)

```ruby
gem "rails_ai_admin", "1.0.0.rc2"
```

Upgrading from `1.0.0.rc1`? Run `bundle update rails_ai_admin --conservative` and `bin/rails rails_ai_admin:doctor`. RC2 adds no migrations. If your host uses rich text, also apply the [Trix security update](https://rails-ai-admin.wangyaodi.com/next/upgrading/#upgrade-from-100rc1-to-100rc2). For earlier versions, follow the [upgrade guide](https://rails-ai-admin.wangyaodi.com/next/upgrading/).

The release candidate requires Ruby 3.3+ and Rails 7.0.10+, 7.1.6+, 7.2.4+ or 8.1.4.1+ within those minor series. On Rails 7, add `gem "json", ">= 2.13", "< 3"` before installing. Optional assistant chat with review cards is supported on Rails 7.2 and 8.1. [Installation and database requirements](https://rails-ai-admin.wangyaodi.com/next/getting-started/)

For a local trial, use a development database, a migrated model and an existing staff sign-in. The opt-in `--full-access` preset grants admitted staff access to all rows of the registered model. Replace `Customer` with the model you want to try.

```sh
bundle install
bin/rails generate rails_ai_admin:install --full-access
bin/rails db:migrate
bin/rails generate rails_ai_admin:resource Customer
bin/rails rails_ai_admin:doctor
```

Review the generated fields in `app/rails_ai_admin/`, sign in as a staff account admitted by `AdminContext` and open `/admin`. The installer recognizes Rails authentication and Devise. For a tenant-scoped or role-based installation, omit `--full-access` and grant the appropriate rows, actions and fields in `AdminPolicyAdapter`. The default policy denies access until you grant it. [Quickstart](https://rails-ai-admin.wangyaodi.com/next/quickstart/) · [Upgrading from 0.5](https://rails-ai-admin.wangyaodi.com/next/upgrading/)

## Try a reviewed change locally

From a clone of this repository, run:

```sh
bundle install
bin/demo
```

Open `http://127.0.0.1:3917/login` and choose **Sign in as Admin**. In **Assistant → New conversation**, type `set articles 1 title to Hello`. The scripted local provider returns a review card showing the old and new titles. Choose **Confirm and execute**, then open **Audit log** to find the actor, record and outcome. Press Ctrl-C to stop the demo. [Demo walkthrough](https://rails-ai-admin.wangyaodi.com/next/demo/)

![An article list with search and filters](https://raw.githubusercontent.com/yorzi/rails_ai_admin/v1.0.0.rc2/docs/site/assets/images/screenshots/list.png)

| Edit an article | Review an assistant proposal |
| --- | --- |
| ![Typed fields in the article edit form](https://raw.githubusercontent.com/yorzi/rails_ai_admin/v1.0.0.rc2/docs/site/assets/images/screenshots/form.png) | ![An assistant conversation with a change to confirm or dismiss](https://raw.githubusercontent.com/yorzi/rails_ai_admin/v1.0.0.rc2/docs/site/assets/images/screenshots/assistant.png) |

## Workflows to test in RC2

- **Investigate records.** Filter a list, ask a question from the current page and save the result as a report. Each viewer sees results under their own permissions.
- **Review changes.** Inspect the proposed targets and inputs before confirming. An operation can require a second reviewer. Background imports and collection operations expose their progress and outcomes.
- **Connect an assistant.** Enable RubyLLM for in-app chat or expose the permission-checked tools over MCP. The engine rechecks the operator's grants when applying a reviewed change.

[What's new in 1.0](https://rails-ai-admin.wangyaodi.com/next/whats-new-in-1-0/) · [Comparison with other Rails admins](https://rails-ai-admin.wangyaodi.com/next/comparison/) · [Roadmap](https://github.com/yorzi/rails_ai_admin/blob/main/ROADMAP.md) · [Contributing](https://github.com/yorzi/rails_ai_admin/blob/main/CONTRIBUTING.md) · [Security](SECURITY.md) · [MIT License](LICENSE)
