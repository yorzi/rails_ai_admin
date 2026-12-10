# Architecture

The 1.0 preview connects conventional Rails admin screens and an optional assistant to the same host policies and audited operation runner. The host defines what a person can see and change. A model can prepare a proposal, and a person approves its targets and inputs before execution. [Public contract](docs/reference/public-contract.md) · [Release status](ROADMAP.md)

The isolated `RailsAiAdmin::Engine` owns admin routes and execution evidence.
The host owns authentication, SQL policy scopes, domain models and services.
Resources explicitly declare exposed scalar fields. Field declarations never
widen a policy decision. Readonly virtual fields compute from declared scalar
snapshots only when their own and all recursive dependency grants survive. A
bounded acyclic graph and per-projection cache preserve the read boundary; model
getters/computations prevent ordinary AR writes, without sandboxing trusted Ruby.
No arbitrary constant, SQL or template comes from input.

A host context adapter returns a fresh `Context` for each request. References
include the `raa:` namespace, object type and key. There is no mutable global
Current context. Configuration stores host class names and freezes after boot;
Rails `to_prepare` replaces resource, Operation and Work registries after reload.

Conventional host presentation uses normal Rails view precedence and an explicit
single-template override catalog. Source/context headers and bounded doctor checks
identify upgrade drift without executing ERB or certifying host edits. Templates
remain trusted Ruby; authority stays in the Context/Access/Runner boundary.

All business writes use the operation runner. Domain records, intents, audit and
outbox rows share one Active Record connection pool. Default CRUD and explicitly
registered member Operations use that boundary, typed inputs, current grants,
human intent evidence and a record version (`lock_version`, or a supported `updated_at` timestamp). Intents bind stable model/table/primary-key
identity; remapping those IDs invalidates old intents rather than redirecting them. Custom writes that change the target
must advance its version. Host Ruby and callbacks are trusted code; declaration
checks and ordinary AR guards do not create a plugin sandbox.

Custom input-bound preflight feeds a native confirmation page. Independent
receipt authority permits a successful replay after the command's business
precondition stops being true, while current read/scope rules still constrain
output. Invalid committed replays disclose no input schema details.

Outbox delivery follows commit. Every attempt reconstructs job identity and uses
independent delivery authority. Finite leases, owner/generation fencing and stable
keys protect the framework's receipts. One explicit effect per item binds a plain
JSON request fingerprint; ordinary AR business writes are prevented in delivery.
Idempotent replay still requires downstream cooperation. Non-idempotent unknown
outcomes and incompatible queued work remain for reconciliation. Host-scheduled
pending scans close the after-commit/queue-loss window. Delivery is distinct from
the already committed business result. See ADR 0006 and the operation contract.

Fixed Selections store distinct canonical IDs and record versions. Interactive capture defaults to 100 targets. Background collections can use the host's `async_bulk_limit` (default 1,000, maximum 10,000).
Immutable manifest rows retain owner/tenant/security epoch, stable model/table/key
identity, digest and expiry; they retain neither a query to expand later nor labels.
Current scope/show/field and independent selection authority apply on every view.
Joined scopes are deduplicated by authorized primary keys inside SQL before the
outer bound. Selection capture creates no approval, business run, audit or work.
Collection admission binds that exact digest, typed inputs and operation version.
One parent OperationRun consumes human approval atomically with child intents and
BatchItems. It stores one bounded wire payload and the approved fixed manifest;
children carry no independent human approval. Workers resolve current authority
and recheck collection-level and per-record command/input grants. Public member
execution refuses parent/child collection intents.

Each item holds the parent/item locks, uses the existing Runner domain/audit/
receipt/outbox transaction, then performs a final lease/deadline check after safe
projection and completion metadata. Failure receipts/audits are fenced too. A
parent has one live in-flight item; cancellation serializes on that parent and
retains already committed items and Work. Approval TTL constrains admission,
while an independent deadline constrains execution. Pending scans recover lost
queues and expired leases. These entry points must own their transaction.
Native collection review, explicit queueing and current-authority job views use
these same boundaries; they do not provide a separate business executor.

Cross-pool atomicity and external calls inside domain transactions are unsupported. Hosts use the transactional outbox for external effects. [Durable outbox](docs/site/_advanced/durable-outbox.md)

RubyLLM and rails_tool_views are optional host dependencies. Conventional boot requires neither AI tables nor provider credentials. An opted-in review Surface runs on the host-owned rails_tool_views runtime with an explicit `raa:` scope and a request-bound context. Human confirmation runs the reviewed intent through the shared Runner inside the Surface lock. In-app chat and MCP can prepare proposals using the operator’s current grants. Chat supports streamed replies and per-person usage budgets. [Assistant](docs/site/_advanced/admin-assistant.md) · [Architecture decisions](docs/adr)
