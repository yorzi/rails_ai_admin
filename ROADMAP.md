# Roadmap

The next stable target is **1.0.0**. Host teams can try the current release candidate, **1.0.0.rc2**, or upgrade directly from 0.5.0. The intervening 0.6–0.9 milestones are included in that upgrade. [RC installation](README.md) · [Upgrade guide](docs/site/_reference/upgrading.md) · [Release history](CHANGELOG.md)

## Preparing the first stable release

An operator should be able to find a record, understand a proposed change, obtain the required approval and recover interrupted work. Conventional forms and operations must continue to work with the assistant disabled.

| Release check | Evidence still needed |
| --- | --- |
| Migrate three representative hosts | Record the previous admin, associations, policies, overrides and workflows carried over, gaps encountered and rollback result for each host. |
| Independent installation and accessibility | Have an independent installer follow the guide. Have a screen-reader user find a record, edit it and review an approval. Record where they needed help. |
| Assistant reliability | Run representative host questions repeatedly against the native OpenAI and Anthropic APIs under an approved budget. Record model, date, denominator, missed tool choices or arguments, cost and latency. |
| Stable contract and release decision | Review the public DSLs, policy hooks, template revisions and MCP tool schemas against Gates A–E. Review upgrade and restore, cross-tenant checks, performance and the exact package. Maintainer approval is required for a stable release. |

Both packaged fixture hosts have exercised the 0.5.0 upgrade and snapshot restore with approved work waiting. The deterministic assistant suite includes recorded model exchanges, and the SQLite list and export benchmark covers up to one million rows. The compatibility record identifies the versions, workloads and limits of those checks. [Compatibility](COMPATIBILITY.md) · [Acceptance status](docs/site/_reference/development-status.md#what-still-blocks-100) · [Development plan, sections 15–16](docs/development-plan.md) · [Release procedure](RELEASING.md)

## After 1.0

- **Per-resource MCP connections.** Each connection is already either read-only or allowed to propose reviewed changes, and existing tokens migrate with proposal access. Next, limit a connection to chosen resources. That limit must also cover relation filters, reference titles and quality rules. Show each connection's effective permissions and recheck them against the operator's current grants.
- **Compare assistant evaluations.** Run two configurations on the same host questions and inspect failed tool choices, arguments, receipts and cost. Use recurring operator needs to decide whether a dashboard is warranted.
- **Host-driven extensions.** Use migration trials to decide whether to add atomic parent-and-child edits or polymorphic references. Use actual review workflows to prioritize conditional approval routing, additional policy adapters and locales.

The proposed cadence is quarterly prioritization and up to two planned minor releases per year, with security, integrity and compatibility fixes between them. Each minor should ship a complete workflow, a host example, upgrade instructions and a rollback rehearsal. New access requires explicit grants. A deprecated public hook gets a documented replacement before removal in a later major release.
