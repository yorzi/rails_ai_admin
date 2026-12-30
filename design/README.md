# Admin redesign

A static proposal for the whole admin: 19 screens, 89 states, foundations, flows and a spec. Nothing in `app/`, `lib/` or `frontend/` has changed, and this folder is not part of the gem (`spec.files` takes `app`, `config`, `db` and `lib` only).

**Open [`index.html`](index.html) in a browser.** No server or build is needed. The dark bar on top of every screen belongs to the review, not to the product: it switches states and themes and hides the numbered pins. Design notes follow under each screen.

| File | What it holds |
| --- | --- |
| [`index.html`](index.html) | The idea, measured differences, all screens and states |
| [`screens/`](screens) | One page per screen, clickable |
| [`foundations.html`](foundations.html), [`tokens.json`](tokens.json) | Colors with contrast, type, states, buttons, the slip, every field type |
| [`flows.html`](flows.html), [`phone.html`](phone.html) | Navigation, five flows, layouts, live phone screens |
| [`SPEC.md`](SPEC.md) | Behavior, accessibility, copy, rollout and acceptance checks |
| [`AUDIT.md`](AUDIT.md) | What is wrong today, with evidence |
| [`COVERAGE.md`](COVERAGE.md) | Every current template and where it went; what needs backend work |
| [`shots/`](shots) | Pictures of the current admin and of the proposal, for reviewers without a browser |
| [`assets/raa.css`](assets/raa.css) | The proposed product styles. `kit.*` and `doc.css` are for the review only |
| [`src/`](src) | Generator and checks. Edit here, not in the generated pages |

## The idea

Every change in this product is shown, decided by a person, recorded, and often undone. Today each of those moments has its own look on its own page. The redesign gives them one shape, the **slip**, and one visual rule: **dashed means not saved, solid means recorded**. The rule holds for a form field, a proposal in a chat, an approval and a bulk change. A **filled button appears only where pressing it writes data**.

## Decisions for the maintainer

1. **Is seven days the right wait for a two-person proposal?** They used to lapse with `intent_ttl`, after 15 minutes. This branch adds `config.approval_ttl` with a default of seven days, which the screens assume. Approval recomputes the change, checks the record version and the reviewer’s grants, and now also that the proposer still has access. That last check needs `resolve_job` in the host’s context adapter. Without it, a departed person’s proposal stays approvable until it expires. A shorter default is the alternative.
2. **Before or after 1.0?** The redesign touches most of the 37 cataloged templates. Doing it before 1.0 breaks no stable contract but invalidates evidence still being collected (host migrations, screen-reader pass). Doing it after means a contract revision for every host with overrides. Recommendation: ship the redesign in slices as 1.1 with new template revisions. The four defects that could not wait are already fixed on this branch.
3. **Reviews above the resources.** 1.0 deliberately lists resources before admin tools (CHANGELOG). This keeps that order with one exception: Reviews moves up because it is the person’s own queue, not a tool.
4. **Names.** Tasks → Reviews, Audit log → Activity, MCP access → Connections. Routes, grants and configuration keep their names.
5. **No filled button on lists.** “New order” becomes outlined so that filled always means “this writes”. It is quieter than convention.

## Brief for the reviewer (Codex)

Please review the design against the code. Look for places where it promises something the engine cannot do or should not do.

1. **Truth.** Does each screen match what its controllers and `lib/` supply? Start with `COVERAGE.md`. The notes under “Needs backend work” should be complete: name any that are missing or cheaper than stated.
2. **Security.** Does any screen reveal a value, a count, a record’s existence or an actor beyond the viewer’s grants? Check the change summaries in Reviews and Overview, pencil marks on a record, conflict details on the form, search counts and “Left out”.
3. **Contracts.** Which template revisions, assigns, locale keys and Stimulus controllers change? Is the rollout in `SPEC.md` in a workable order?
4. **Without script.** Follow each flow as plain links and forms.
5. **Accessibility.** Stacked table roles on phones, focus after a decision, live regions, the assistant dialog.
6. **The rule itself.** Find a screen where dashed and solid, or filled and outlined, are used against their definition.

Report findings as: severity, screen and state (for example `06-reviews.html#state=bulk`), note number, evidence in code with `file:line`, suggested change.

## What is real and what is not

Records, numbers, copy limits and failure codes come from `bin/demo` and `config/locales/en.yml`. Invented for illustration: the 480-customer job, records left out for lack of access, the history entries of ORD-0024, the times after 13:57, failed rows 17 and 88, the connection “Cursor”, and the token. People are shown as Admin and Reviewer, which needs the adapter’s `actor_labels`; the demo does not define it and shows “User #1”.

Not designed: other languages, right-to-left (logical properties are used throughout, but it was not looked at), and hosts’ own template overrides.

## Change and check

```sh
node design/src/build.mjs
```

```sh
node design/src/check.mjs path/to/axe.min.js
```

The build needs Node only. It fails if a template in `app/views` has no design. The check needs Playwright and opens every state at 1280, 1024, 768 and 390px. It fails on overflow, script errors, broken links and inline styles. With axe-core it also runs the WCAG 2.2 A and AA rules in both themes at 1280 and 390px. `src/shots.mjs` refreshes `shots/after`.
