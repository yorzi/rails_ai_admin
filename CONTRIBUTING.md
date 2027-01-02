# Contributing

Start with ARCHITECTURE.md, COMPATIBILITY.md and docs/reference/public-contract.md.
Keep changes focused. Add a failing regression test before changing an authority,
transaction or persistence boundary. Document public API changes with the code.

Use synthetic data. Never include credentials, production records, provider
transcripts of real data or private files. Report vulnerabilities privately under
SECURITY.md.

The OpenRouter cassettes in `test/cassettes/openrouter` use synthetic data. Offline replay compares the complete tool definitions, including parameters and descriptions, and rejects unused interactions. Run `bundle exec ruby script/check_recorded_tools.rb` to verify that every cassette replays against the current tools.

To refresh model responses after changing instructions, tools or a question, first obtain budget approval. Follow `test/support/recorded_provider.rb` with the provider key loaded from a protected environment file. Review the resulting diff for synthetic data only. After changing just the grader, use `RAA_REGRADE=1` for offline grading. Regrading cannot refresh a model response.

Contributions are provided under the project's MIT license; no CLA is required.

Local research, issue/PR drafts and one-off reports belong in ignored `drafts/`.
Do not stage that directory. Commit coherent, verified milestones using your Git
identity. Stop all task-owned services before finishing.

## Rails 7 compatibility

Set `RAA_RAILS_VERSION` to 7.0.10, 7.1.6 or 7.2.4 and `BUNDLE_GEMFILE` to the absolute path of `gemfiles/rails_7.gemfile`. Run `bundle install`, `bundle exec rake build` and `bundle exec ruby script/rails_7_smoke.rb`. The smoke test installs the package in an isolated host and defaults to temporary SQLite storage. Set `RAA_HOST_DATABASE_URL` to a new disposable PostgreSQL database ending in `_test` to run the same checks there. For the full Rails 7.2 suite, use `gemfiles/rails_72.gemfile` and run `bundle install` then `bundle exec rake test`.

## Refresh the demo screenshots

From the repository root, install Playwright in the ignored `tmp` directory. It is only needed to run the browser tour and does not change the gem's dependencies.

```sh
npm install --prefix tmp/demo-browser --no-save --no-package-lock playwright@1.65.1
tmp/demo-browser/node_modules/.bin/playwright install chromium
bin/demo --port 3957
```

In a second terminal run `node script/demo/screenshots.cjs 3957`. The script writes to `tmp/demo-screenshots` only after the tour passes. It edits sample records, so restart the offline demo before each run. Inspect the images, then copy the nine PNGs to `docs/site/assets/images/screenshots/`. The `-dark` ones show on the home page in dark mode. For the recipes workflow, start a fresh demo and run `node script/demo/recipe_tour.cjs 3957`. It creates a report from chat, approves a recipe with a second account, follows a 125-row import through Tasks and merges two duplicate customers. Press Ctrl-C in the first terminal to stop both demo servers.
