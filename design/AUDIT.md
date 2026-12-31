# What is wrong today

Checked on 30 December 2026 against commit 79ec685, by running `bin/demo` as Admin and Reviewer in Chromium and reading the templates. Positions are pixels from the top of the page at 1280×900, or 390×844 on a phone. This is one reviewer’s pass, not user research. Findings 1, 2, 10 and 11 did not need the redesign and were fixed on this branch after the audit; each says how. The rest of the text describes the admin as it was.

## Blocks a task

**1. Two-person approvals expire before a second person can act. Fixed.**
`Runner` and `Collections::Runner` set `expires_at` from `intent_ttl` for every proposal, whatever its approval mode. The default is 15 minutes (`lib/rails_ai_admin/configuration.rb:90`) and the maximum is 60 (`:139`). A task copies that time (`tasks/coordinator.rb`). In the demo, a proposal made at 13:53 expired at 14:08. Recipes have the same limit, so work proposed at night has expired by morning.
Fixed: such proposals wait for the new `config.approval_ttl`, seven days by default. The fixed selection and the merge ticket inside a proposal had the same short deadline and now follow the proposal. Because the wait is long, approval also checks that the proposer still has access. [ADR 0026](../docs/adr/0026-multi-actor-approvals.md) → [Reviews, note 4](screens/06-reviews.html#note-4)

**2. On a phone, an open assistant covers every next page. Fixed.**
The drawer’s open state is kept in `sessionStorage` and restored on each page (`frontend/application.js:509`). At 64rem and below it is restored with `showModal()` (`:521`). Opening the assistant on Orders and then going to Customers showed only the assistant. [Picture](shots/before/phone-assistant-covers-next-page.png). Fixed: only a docked drawer is restored. → [Record, note 5](screens/03-record.html#note-5)

**3. The decision sits below the evidence.**
Approve is at 838px for one record and at 1140px for three. Confirming a change to 30 records is at 1773px. [Three records](shots/before/task-approve-three.png), [30 records](shots/before/bulk-review.png). → [Reviews, note 3](screens/06-reviews.html#note-3), [Bulk change](screens/07-bulk-review.html)

**4. A bulk review does not say how its records were chosen.**
The page lists records and values. The filter behind them is not shown, although a wrong filter is the likeliest mistake. → [Bulk change, note 2](screens/07-bulk-review.html#note-2)

## Slows every visit

**5. Lists start late.** The first order is at 420px on a desktop, with 7 rows visible, and at 635px on a phone. Tabs, toolbar, count, saved views, selection help and table head each take a line. A computed text column wraps and grows rows to 68px. [Desktop](shots/before/list-selected.png), [phone](shots/before/phone-list.png). → [Record list](screens/02-list.html)

**6. Three pages for one question.** Waiting, running and finished work is spread over Tasks, Collection jobs and Recipes. A bulk job has both a task page and a job page. → [Reviews, note 1](screens/06-reviews.html#note-1)

**7. Four ways to ask the assistant.** The header, a panel on each record, a panel inside List tools, and the selection bar. They differ in what they tell the assistant about the page. → One Ask button in the page heading.

**8. Undo is hard to find.** After saving a form, the message has no undo. It is on the task’s page, under Tasks and Completed. [Picture](shots/before/task-undo.png). → [Record, note 6](screens/03-record.html#note-6)

**9. Overview repeats the navigation.** Resource cards list the links that the sidebar shows beside them. Nothing says that two proposals wait. [Picture](shots/before/overview.png). → [Overview](screens/01-overview.html)

## Misleads

**10. Delete report is a filled primary button. Fixed.** So is Remove from Overview, directly above it (`saved_queries/index.html.erb:8-9`). [Picture](shots/before/reports.png). Fixed: both are outlined, and deleting is red. → [Saved reports](screens/14-reports.html)

**11. Import hides its last step. Fixed.** The confirm button is absent until every selected row is valid, and nothing says so. The first filled button on the page is Suggest column mapping with AI. Row values are joined with dots and empty ones are dropped, so a value cannot be matched to its column. [Picture](shots/before/import-review.png). Fixed: the button is always there and says what it waits for, the AI button is secondary, and each value names its field. Errors inside their own cell are left to the redesign. → [CSV import](screens/08-import.html)

**12. A merge shows one side.** The review shows the kept record’s new points. That the other customer drops to zero points and becomes inactive appears only in the operation’s description. → [Data quality, note 4](screens/09-quality.html#note-4)

**13. Awaiting approval and partial failure share a color.** Both use the warning tone (`navigation_helper.rb`, `STATE_TONES`), though one is normal and the other is a problem. → [Foundations, State](foundations.html)

## Speaks the engine’s language

**14.** “This selection does not approve or execute an operation”, “Continue in an interactive review”, “v1 · Event · Enabled”, `2026-12-31T09:00:00+08:00`, raw query JSON on Overview, “View ready.” and “Saved revision 1” under review buttons. Conversations are all named “Conversation from 30 Dec 13:53”. The audit log names records as “Customer #2”. → Copy rules in [SPEC](SPEC.md#copy)

## Fails a guideline

**15.** Control borders (`#8991a4`) measure 2.97:1 on the page background and 2.82:1 on subtle blocks in the light theme. WCAG 1.4.11 asks for 3:1. The proposed `#767e93` measures 3.50 and 3.73. The change is one token and could ship at once.

## What works and stays

Changes are always reviewed with old and new values. Refusals keep the person’s input and name a reason. Everything works without script. Failure copy says what was kept. The mark, the brand color, the icons and the system fonts stay as they are.
