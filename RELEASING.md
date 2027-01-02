# Releasing

The stable channel is [1.0.0 on RubyGems](https://rubygems.org/gems/rails_ai_admin/versions/1.0.0). Use three numeric components on main and in releases. Advance the patch number after each release, for example `1.0.1`, `1.0.2`, …, `1.0.20`. Keep the same number when publishing. Do not append `.dev`, `.rc` or other prerelease suffixes. The stable documentation follows the last three-part release tag. See the [release notes](docs/site/_getting_started/whats-new-in-1-0.md), [upgrade guide](docs/site/_reference/upgrading.md) and [open checks](ROADMAP.md#still-to-verify). Development packages use a blocked push host.

## Candidate checks

Verify the three Rails 7 packaged-host jobs and the Rails 7.2 engine suite for the release commit. [Local reproduction](CONTRIBUTING.md#rails-7-compatibility)

Run these against the candidate, using disposable PostgreSQL databases:

```sh
bundle exec rubocop --cache false
bundle exec rake test
RAA_TEST_DATABASE_URL=postgresql://…/raa_test bundle exec rake test
npm ci --prefix frontend
npm run check --prefix frontend
bundle exec rake build
bundle exec ruby script/packaged_quickstart_smoke.rb
bundle exec ruby script/packaged_smoke.rb
RAA_HOST_B_DATABASE_URL=postgresql://…/raa_host_b_test bundle exec ruby script/packaged_support_smoke.rb
RAA_HOST_B_DATABASE_URL=postgresql://…/raa_host_b_test RAA_ASSET_PIPELINE=sprockets bundle exec ruby script/packaged_support_smoke.rb
RAA_HOST_B_DATABASE_URL=postgresql://…/raa_host_b_test bundle exec ruby script/packaged_recovery_smoke.rb
RAA_HOST_B_DATABASE_URL=postgresql://…/raa_host_b_test bundle exec ruby script/packaged_collection_recovery_smoke.rb
docs/site/bin/build.sh
bundle exec rake release:check_candidate
```

CI also covers the engine on Ruby 3.3 and both databases, asset reproducibility,
Ruby dependency advisories and npm advisories. Record executed combinations in
`COMPATIBILITY.md`; local results do not establish that remote CI passed. The
candidate check accepts a closed publishing gate and never publishes.

Run the screenshot tour and the recipes Chromium tour against a freshly seeded offline demo as described in `CONTRIBUTING.md`. It covers chat chart refresh and persistence, separate-person approval of a collection, background CSV progress and account switching.

For 1.0, start with the published 0.5.0 gem. Set `RAA_PREVIOUS_GEM` to the local copy and run `bundle exec ruby script/packaged_upgrade_smoke.rb` after building the candidate. The script verifies the published checksum, uses the tagged fixture, queues a reviewed collection and resumes it under both the upgraded package and the restored old package. SQLite requires the sqlite3 CLI. For the Devise host, set `RAA_UPGRADE_DATABASE_URL` and `RAA_RESTORE_DATABASE_URL` to two distinct, empty PostgreSQL test databases and put the PostgreSQL client binaries on PATH. The PostgreSQL databases are disposable and keep their contents after the run. Both CI database jobs run this rehearsal. The PostgreSQL fixture downloads WebMock 3.41.0, its hashdiff 1.3.0 dependency and rails_tool_views 1.0.2 with curl, verifies their SHA-256 and unpacks them inside the temporary host. For an offline run set `RAA_UPGRADE_WEBMOCK_GEM`, `RAA_UPGRADE_HASHDIFF_GEM` and `RAA_UPGRADE_TOOL_VIEWS_GEM` to local copies of those packages. The development bundle keeps WebMock 5 and rails_tool_views 1.1.

With the packaged SQLite host installed, create a fresh disposable database, run the host migrations against it and run `script/support/list_benchmark.rb` via that host's `bin/rails runner`. Supply `RAILS_ENV=test` and the same absolute `DATABASE_URL` for migration and measurement. The benchmark checks results, records p95 latency, SQL statements and Ruby allocations, and rolls back its synthetic data.

Generate the candidate's CycloneDX JSON with `bundle exec ruby script/release_sbom.rb > pkg/rails_ai_admin.cdx.json` after the reproducible build and frontend asset check. It includes the package SHA-256, the Ruby runtime dependency graph resolved on the build platform, and the embedded browser libraries. Verify the JSON against the CycloneDX 1.6 schema. Generate a new inventory for the final tagged package.

Also rehearse the documented upgrade on an independent host with representative records and audit history. Verify the previous gem against its RubyGems SHA-256, record the migration count, run the installer twice and restore the previous package and database snapshot together. Record the result and the limits of the rehearsal in `COMPATIBILITY.md`.

Check both the development and documentation lockfiles against a current Ruby advisory database, and run `npm audit --prefix frontend --audit-level=high`. Build the versioned guides and API references, including links from the candidate release notes to installation, upgrade and workflow guides.

Before approval, review generated resource exposure, tenant policies and the upgrade guide. A human screen-reader pass, three representative migration trials, an independent installation, native OpenAI and Anthropic API checks and repeated live runs remain open.

Run `bundle exec ruby script/check_recorded_tools.rb` offline before treating the recorded suite as evidence for the current tool definitions. It checks every cassette and reports missing replays. Refresh affected recordings only with budget approval (see `test/support/recorded_provider.rb`). Replay cannot establish current native provider performance.

Nested child forms that save with the parent and polymorphic references remain P1 candidates. The 1.0 development line includes explicit association grants, reviewed background collections and opt-in undo.

## After owner approval

1. Synchronize the final version in `lib/rails_ai_admin/version.rb`, `Gemfile.lock`,
   both `spec_hosts/*/Gemfile` pins and `docs/site/_config.yml`. Set `released: true`,
   date the versioned changelog section and update release history and upgrade notes. Update the published-version pointers in README, SECURITY, roadmap, demo and support material. On `/next/` the install instructions use the latest stable tag and the source instructions use the checkout version. Verify both install paths with `ruby docs/site/bin/check_install_guides.rb`.
2. Open `allowed_push_host` to `https://rubygems.org` only in the approved release
   commit. Build and run `release:check`, then push for CI. Merge only after the
   exact commit passes. No publishing is performed by the ordinary CI workflow.
3. Create the signed version tag on the reviewed commit, wait for tag CI, and
   rebuild deterministically with `SOURCE_DATE_EPOCH` set to the commit timestamp.
   Record the SHA-256 of that exact package.
4. Dispatch **Publish gem** from `main`, supplying the tag, full tested commit
   SHA and package SHA-256. Its default `publish: false` verifies the package only.
   Enable publishing only with owner approval; the workflow uses RubyGems Trusted
   Publishing and the protected `release` environment.
5. Create the GitHub release with notes and the digest. Publish it as a stable release. Publishing a release leaves Pages unchanged.
6. Advance the patch number in the version file, lockfile, both host pins and docs. Set `published_version` to the version just published and `released: false` in the docs config. Start the changelog with `## Unreleased`, set `allowed_push_host` to `https://unreleased.invalid` and run `bundle exec rake build release:check_candidate`. Wait for the new main commit to pass CI.
7. Run `gh workflow run docs.yml --ref main` from the repository. The **Publish documentation** workflow accepts manual dispatch from `main` only. Keep the Pages environment restricted to that branch. Check the build and deployment for the intended commit with `gh run list --workflow docs.yml --branch main` and `gh run view RUN_ID`. Verify the root install command against the latest stable tag, the package and source instructions under `/next/`, both API references and the previous major archive when present. Prerelease tags must leave the stable site on the last three-part version.

Never publish from a dirty checkout, an unreviewed tag or a package whose digest
differs from the reviewed build. A green check is evidence, not owner approval.
