# Support

The [1.0.0.rc1 release candidate](https://rubygems.org/gems/rails_ai_admin/versions/1.0.0.rc1) supports Ruby 3.3+ with Rails 7.0.10+, 7.1.6+, 7.2.4+ or 8.1.4.1+ within the corresponding minor series. Earlier Rails majors are unsupported. The default RubyGems release, 0.5.0, targets Rails 8.1. See the [compatibility matrix](COMPATIBILITY.md) for database adapters and optional AI coverage. Rails 7 installations are outside the upstream Rails security maintenance window. [Rails maintenance policy](https://rubyonrails.org/maintenance)


For development questions, include the exact Ruby, Rails, database and gem
versions, the relevant resource/policy configuration and a synthetic reproduction.
This project currently offers community support without an availability SLA.
Security reports follow SECURITY.md.


## Planned 1.x maintenance

Once 1.0 is released, compatible additions use a minor release and fixes use a patch release. New capabilities that expose data or perform writes need explicit host grants. Public DSLs, policy hooks and template contracts are documented in the [public contract](docs/reference/public-contract.md). A deprecated public hook gets a documented replacement before removal in a later major version. Fixes target the current 1.x minor. Older minors receive backports only when a maintainer announces one. [Roadmap](ROADMAP.md).
