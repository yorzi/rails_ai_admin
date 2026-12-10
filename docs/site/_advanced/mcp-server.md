---
layout: default
title: MCP Server
nav_order: 11
description: Let outside AI agents such as Claude Code or Cursor read the admin and propose reviewed changes, through the same grants as admin Chat.
---

# {{ page.title }}

{{ page.description }}
{: .fs-6 .fw-300 }

After reading this guide, you will know:

* How to turn on the Model Context Protocol endpoint and issue tokens.
* How to connect Claude Code, Cursor or another MCP client.
* What an agent can read and how its proposed changes are confirmed.
* How tokens fail closed.

## Turn It On

The MCP server builds on [Admin Assistant]({% link _advanced/admin-assistant.md %}):
it needs the assistant tables, ruby_llm and the context adapter's `resolve_job`.
The agent brings its own model, so no provider call is made by the admin.

```ruby
RailsAiAdmin.configure do |config|
  config.assistant = true          # and the rest of the assistant settings
  config.surfaces = true           # lets agents propose reviewed changes
  config.mcp = true
end
```

Run `bin/rails generate rails_ai_admin:assistant --skip` and `bin/rails db:migrate` to install the assistant and token tables. Hosts upgrading from 1.0.0.pre.2 also need the new access-mode column before serving MCP requests.
The endpoint is `POST <admin>/mcp`, for example
`https://example.com/admin/mcp`. Serve it over HTTPS only.

## Issue a Token

People who may use admin Chat can open **MCP access**, name a connection, choose a 30- or 90-day lifetime and copy the token once. The admin stores its SHA-256 digest. Each person can keep up to ten active tokens.

On the development line after 1.0.0.pre.2, new connections default to **Read only**. Choose **Read and propose changes** to let a client prepare reviews under your current grants. `tools/list` shows the tools available to that connection. A read-only connection can run authorized data quality checks when configured. The token list shows each connection's access. To change it, issue a replacement and revoke the old token.

Both modes can read all resources that the owner's current assistant policy exposes. The host policy controls resource, row and field visibility.

A token belongs to its owner, tenant and the owner's `security_version`. On
every request the endpoint asks your context adapter's `resolve_job` for that
owner again, so a disabled user, a changed role or a bumped security version
retires the token at once, exactly as it closes their chats. The owner must
still have `assistant?` on at least one resource to use the token.

## Connect a Client

Claude Code:

```sh
claude mcp add --transport http rails-admin https://example.com/admin/mcp \
  --header "Authorization: Bearer raa_mcp_…"
```

Cursor (`.cursor/mcp.json`) and other clients that take a URL and headers:

```json
{
  "mcpServers": {
    "rails-admin": {
      "url": "https://example.com/admin/mcp",
      "headers": { "Authorization": "Bearer raa_mcp_…" }
    }
  }
}
```

The server speaks MCP's Streamable HTTP transport with JSON responses
(protocol versions 2025-06-18, 2025-03-26 and 2024-11-05): `initialize`,
`ping`, `tools/list` and `tools/call`. It keeps no session and opens no
server-sent event stream; `GET` and `DELETE` return 405.

## Tools

Depending on token access, agents get the following tools bound to the token owner:
`list_resources`, `describe_resource`, `search_records`, `count_records`,
`aggregate_records`, `get_record`, `record_history`, with `config.surfaces`
`propose_change` and `propose_operation`, and `propose_bulk_change` when a
resource declares `assistant_changes :bulk_update`. Each call checks the resource's `assistant?` grant and
the owner's current index, show, field, history and operation grants, as the
pages do. Results are the same bounded, typed JSON; passwords and unreadable
fields never appear.

Agents cannot change data. `propose_change` and `propose_operation` save an
unconfirmed intent and return `review_url`; `propose_bulk_change` returns the
`review_url` of one review for up to 100 records, which expires with its
selection. The owner opens that link while
signed in to the admin, sees the review with before → after values, and only
their **Confirm and execute** writes it, through the Operation Runner with a
version check and an audit event. Give the link to the person, or ask the agent
to show it to you.

## Security Notes

* The endpoint reads no cookie or session, so cross-site requests from a browser
  carry no authority; it also refuses a request whose `Origin` header names
  another host (DNS rebinding).
* Unknown, malformed, revoked or expired tokens get `401` with
  `WWW-Authenticate: Bearer`. Bodies over 64 KB and JSON-RPC batches are refused.
* Reads are not audited; confirmed writes are, like every write. Tokens record
  when they were last used.
* `bin/rails rails_ai_admin:doctor` reports the endpoint and the number of
  active tokens. Rate limiting is left to your proxy or Rack middleware.
