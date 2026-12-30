# Specification

Rules that hold across screens. What belongs to one screen is in that screen’s design notes. Class names are proposals; behavior is not optional.

## Rules

1. **Dashed is not saved. Solid is recorded.** Applies to slips, changed form fields, suggested matches, counts of waiting work, and a field with an open proposal. Never decorate with a dashed edge.
2. **A filled button writes data:** it changes records, or creates the thing it names, such as a token. At most one per decision. Its label names the act and the number: “Update 30 customers”. Everything that opens, filters, previews, proposes or sends a message is outlined. Leaving is plain text.
3. **Word, then shape, then color.** Every state has a word and its own outline. Color never stands alone.
4. **Host values are tags.** A record’s own status, such as Draft, never takes a product state color.
5. **Say how it was counted and as whom,** wherever a number follows the viewer’s permissions.
6. **Do not reveal.** If a grant is missing, leave the part out. Where that would mislead, use the existing generic sentence. Never show a count of hidden records unless the current page already does.

## The slip

Order: state and expiry, the act, the change, what follows, the decision. The same partial renders in forms, chat, Reviews, imports and deletes.

| State | Edge | Buttons | From |
| --- | --- | --- | --- |
| Proposed, viewer may decide | dashed | one filled, one to decline | `proposed`, viewer passes the approval check |
| Proposed, someone else decides | dashed | follow, withdraw | `separate_actor`, viewer is the proposer |
| Queued | dashed | follow | `admitted`, no item done |
| Recorded | solid green | undo if possible | `succeeded` |
| Refused | solid red | start again from current values | conflict, revoked access, failed validation |
| Closed | solid gray | none, or propose again | expired, dismissed, undone |

“What follows” has at most four lines. Allowed sources: approval mode, declared effects, reversibility, soft delete, background execution. Never let a model write them.

The change markup must be read as “from 20 to 35”. Keep the visually hidden words around the values. A value the viewer may not see reads “Changes a value you cannot see”.

## Layout

| Width | Shell | Assistant | Reviews | Tables |
| --- | --- | --- | --- | --- |
| From 80rem | Rail 14.5rem, sheet, side column 20rem | Third column, 25rem | Queue beside detail, decision beside evidence | Full |
| 64 to 80rem | Rail, sheet, one column | Third column | Queue beside detail, decision below evidence | Full, scroll in their frame |
| 48 to 64rem | Rail, sheet | Dialog | Queue and detail are separate pages | Scroll in their frame |
| Under 48rem | Name bar on top, four tabs below | Full-screen dialog | Separate pages | Rows as two lines, or scroll |

- The page scrolls, not the sheet. The rail, the page heading and the decision bar are sticky.
- While a decision bar shows on a phone, the tab bar is hidden, so there is one bar.
- Menu on a phone is a link to `#raa-rail`, and `:target` shows it. It works without script.
- Two-line rows use the first column as title, the first numeric column at the end of the line, and the rest below. Columns of no value on a phone need a new index setting. Until then hide only the Edit link and computed text.

## Behavior

| Part | With script | Without script |
| --- | --- | --- |
| Filters | Panel opens in place, chips remove one filter | `details` around the same GET form; chips are links |
| Selecting rows | Bar appears with the first tick and counts | Bar is always shown under the table |
| Form | Marks changed fields, counts them in the bar, warns before leaving | Plain form, section index as anchors |
| Conflict | Same | Same page from the server |
| Reviews | Detail loads in a Turbo Frame, URL changes | `/tasks/:id` renders queue and detail |
| Running work | Existing `raa-poll`, every few seconds while visible | Numbers from page load and a Refresh link |
| Assistant | Panel or dialog, streams | Ask goes to the full page |
| Search | Suggestions under the box | Results page |
| Copy token | Copy button | Text can be selected |

- **The assistant panel** restores itself only while docked. In a dialog, following a link closes it.
- **After a decision in Reviews** focus moves to the slip’s heading and a polite status says what happened. The queue does not open the next item by itself: approving is never one key away from approving something unread.
- **Double submission** is prevented as today by the single-use intent. The button shows the running form of its label: “Updating…”.
- **No key writes data.** `/` focuses search and Escape closes the topmost menu or dialog. There are no shortcuts for approve, save or delete.

## Accessibility

- Target: WCAG 2.2 AA. Text 4.5:1, control edges and state outlines 3:1, both computed from `tokens.json` on every build and listed in [Foundations](foundations.html).
- One `h1` per page. Reviews puts the open item in an `h2`. Slips take their level from the context.
- Tables that stack on phones carry explicit `role` attributes, because changing `display` removes table semantics in some browsers.
- Targets are 44px with a coarse pointer, at least 24px otherwise.
- `role="status"` for counts, saved messages and progress sentences. `role="alert"` only for refusals. The progress bar is not a live region.
- The error summary takes focus. Its links move focus into the field.
- There is no animation. In forced colors, state outlines keep their shapes.
- Still to do by a person: a screen-reader pass over list, edit and approval. It is also an open 1.0 gate.

## Copy

- Say what is true, then what the person can do: “Nothing was saved. Open the record again and start from its current values.”
- Name the thing: “3 customers”, not “3 targets” or “3 records”, wherever the resource is known.
- Words for people, codes for support: the sentence first, the code small and last.
- Times: “13:53” today, “22 Dec” this year, “6 Jan 2027” otherwise, with the full timestamp in `datetime`. A schedule names its own zone.
- Three dots on a button mean that a review follows.
- The assistant is “the assistant”. It “prepares” and “proposes”. It never “updates”.

| Today | Redesign |
| --- | --- |
| Tasks and approvals | Reviews |
| Collection jobs | Reviews, Running |
| Audit log | Activity |
| MCP access | Connections |
| Confirm and execute | The act: “Award 15 points” |
| Approve and execute | “Approve and award 15 points” |
| Continue in an interactive review | Keep this review for later |
| Confirm deletion | “Delete ORD-0024” |
| Not updated | “2 customers were not updated” |
| Query definition | A sentence; the JSON is under Manage |

## Constraints from the engine

- `style-src 'self' 'nonce-…'` blocks inline `style` attributes, so no screen uses one. Bars are `meter`, `progress` or SVG.
- No font file and no network request. Layouts were checked with Inter only; check them with the system face as well.
- Custom property names are unchanged. New ones: `proposed`, `proposed-line`, `proposed-bg`, `running`, `danger-bg`, and sizes.
- `:has()` is used for the phone bars, ticked rows and the Reviews panes. Decide the browser floor first. Where it is missing, the server can set a class for all but the ticked-row color.
- `color-mix()` tints rail hover. A plain fallback color is enough.

## Rollout

Each slice can ship alone, passes the suite and leaves the admin whole.

| Slice | Contents | Contract effect |
| --- | --- | --- |
| 0 | Audit items marked “fix now”, control border color | None, or one configuration key |
| 1 | Tokens, type, buttons, states, slip partial used by all reviews | CSS and partials. `field_*` untouched |
| 2 | Shell: rail, page heading, phone bars | `layout`, `resource_navigation`, `session_links` |
| 3 | Reviews with queue, jobs folded in, two-column decision | `job_*` redirect; task templates are not cataloged |
| 4 | List and record, activity block, undo in the saved message | `resource_index`, `resource_show`, `resource_associations` |
| 5 | Form index and unsaved marks, conflict details | `resource_form`, `input_fields`, `resource_errors` |
| 6 | Bulk, import, quality, reports, connections, activity | Their templates |
| 7 | Overview and assistant | `dashboard` |

The doctor already reports overrides made from an older revision. Release notes should list, per template, which assigns changed.

## Acceptance

1. An order list at 1280×900 shows at least 12 rows with no filter, and its first row starts above 260px.
2. For 1, 3 and 30 records, the button that decides is visible without scrolling at 1280×900.
3. On a phone, following a link never lands on a page covered by the assistant.
4. A two-person proposal made on Friday can be approved on Monday, and is refused if the record changed.
5. With script disabled, each flow in [Flows](flows.html) can be finished.
6. No person sees a value, title or count in Reviews, Overview or on a record that the current pages would not show them.
7. axe finds no WCAG 2.2 A or AA violations in either theme, and a screen-reader user completes find, edit and approve.
