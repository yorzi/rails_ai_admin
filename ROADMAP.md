# Roadmap

**1.0.0** is the first stable release. Hosts on 0.5.0 can upgrade directly, because it includes the internal 0.6–0.9 milestones. [Installation](README.md) · [Upgrade guide](docs/site/_reference/upgrading.md) · [Release history](CHANGELOG.md)

## Still to verify

Version 1.0.0 was released with these checks open. Results will be added to the [compatibility record](COMPATIBILITY.md).

| Check | Evidence still needed |
| --- | --- |
| Migrate three representative hosts | Record the previous admin, associations, policies, overrides and workflows carried over, gaps encountered and rollback result for each host. |
| Independent installation and accessibility | Have an independent installer follow the guide. Have a screen-reader user find a record, edit it and review an approval. Record where they needed help. |
| Assistant reliability | Run representative host questions repeatedly against the native OpenAI and Anthropic APIs under an approved budget. Record model, date, denominator, missed tool choices or arguments, cost and latency. |
| Public contract | Review the public DSLs, policy hooks, template revisions and MCP tool schemas against Gates A–E. Until then, a needed correction follows the deprecation rule below. |

Both packaged fixture hosts have exercised the 0.5.0 upgrade and snapshot restore with approved work waiting. The deterministic assistant suite includes recorded model exchanges, and the SQLite list and export benchmark covers up to one million rows. The compatibility record identifies the versions, workloads and limits of those checks. [Compatibility](COMPATIBILITY.md) · [What has been verified](docs/site/_reference/development-status.md) · [Development plan, sections 15–16](docs/development-plan.md) · [Release procedure](RELEASING.md)

## After 1.0

- **Per-resource MCP connections.** Each connection is already either read-only or allowed to propose reviewed changes, and existing tokens migrate with proposal access. Next, limit a connection to chosen resources. That limit must also cover relation filters, reference titles and quality rules. Show each connection's effective permissions and recheck them against the operator's current grants.
- **Compare assistant evaluations.** Run two configurations on the same host questions and inspect failed tool choices, arguments, receipts and cost. Use recurring operator needs to decide whether a dashboard is warranted.
- **Host-driven extensions.** Use migration trials to decide whether to add atomic parent-and-child edits or polymorphic references. Use actual review workflows to prioritize conditional approval routing, additional policy adapters and locales.

The proposed cadence is quarterly prioritization and up to two planned minor releases per year, with security, integrity and compatibility fixes between them. Each minor should ship a complete workflow, a host example, upgrade instructions and a rollback rehearsal. New access requires explicit grants. A deprecated public hook gets a documented replacement before removal in a later major release.
