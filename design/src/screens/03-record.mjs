import { top, tag, state, change, btn, only, pin, menu, icon, facts, slip } from "../shell.mjs";
const states = [["record", "Record"], ["ask", "Assistant docked"], ["proposed", "Change proposed"], ["recorded", "Change recorded"]];
const s = only(states);
const actor = (name) => `<strong>${name}</strong>`;
export default {
  file: "03-record.html", title: "Record", nav: "orders", who: "Admin", states, panelIn: "ask proposed recorded",
  purpose: "Everything about one record on one page: its facts in the groups the host declared, what happened to it, and the assistant beside it. Follow the states in order to see one change go from question to pencil to ink.",
  replaces: ["resources/show", "resources/_associations", "assistant/_drawer", "assistant/drawer", "surfaces/_operation_review", "surfaces/_execution_receipt"],
  main: `${top({ crumb: `<a href="02-list.html">Orders</a><span aria-hidden="true">/</span><a href="02-list.html">Drafts</a>`, title: "ORD-0024", beside: tag("Draft"), actions: `${btn("Review order", { href: "05-operation.html" })}${btn("Edit", { href: "04-form.html" })}${menu("More", `<a href="12-activity.html#state=record">Full history</a><hr><a class="is-danger" href="16-delete.html">Delete order…</a>`)}<span ${s("record")}>${btn(`${icon("assistant")}Ask`, { go: "ask" })}</span> ${pin(1)}` })}
<div class="raa-body">
  <div class="raa-notice" role="status" ${s("recorded")}><p><strong>Delivery on changed to 2 Jan 2027.</strong> Recorded with your name at 14:02.</p>${btn("Undo", { small: true, go: "record" })} ${pin(6)}</div>
  <div class="raa-cols">
    <div class="raa-stack">
      <section class="raa-section" aria-labelledby="g1"><h2 id="g1">Commercial details ${pin(2)}</h2>${facts([["Number", "ORD-0024"], ["Customer", `<a href="#">Ada Lovelace</a>`], ["Total", `<span class="raa-num">320.88</span>`]], "is-boxed")}</section>
      <section class="raa-section" aria-labelledby="g2"><h2 id="g2">Schedule</h2>${facts([["Delivery on", `<span ${s("record ask")}>25 Dec 2026</span><span ${s("proposed")}>${change("25 Dec 2026", "2 Jan 2027")} ${pin(3)}</span><span ${s("recorded")}>2 Jan 2027</span>`], ["Expedited", "Yes"]], "is-boxed")}</section>
      <section class="raa-section" aria-labelledby="g3"><h2 id="g3">Review</h2>${facts([["State", tag("Draft")], ["Review note", `<span class="raa-muted">Not set</span>`], ["Reviewed at", `<span class="raa-muted">Not set</span>`]], "is-boxed")}</section>
      <section class="raa-section" aria-labelledby="g4"><h2 id="g4">Context</h2>${facts([["Id", `<span class="raa-num">25</span>`], ["Review summary", "ORD-0024 · draft · 320.88"]], "is-boxed")}</section>
    </div>
    <aside class="raa-aside" aria-label="About this order">
      <section class="raa-section"><div class="raa-section-head"><h2>Activity ${pin(4)}</h2><a href="12-activity.html#state=record">Full history</a></div>
        <ol class="raa-log"><li ${s("recorded")}><time datetime="2026-12-30T14:02Z">14:02</time><p>${actor("Admin (you)")} changed Delivery on, from a review in Chat</p></li><li><time datetime="2026-12-22T09:14Z">22 Dec</time><p>${actor("Admin (you)")} changed Total, in a form</p></li><li><time datetime="2026-12-20T16:40Z">20 Dec</time><p>${actor("Reviewer")} created the order, in a form</p></li></ol>
        <p class="raa-meta">Field names are recorded. Their values are not.</p></section>
    </aside>
  </div>
</div>`,
  panel: `<aside class="raa-panel" aria-label="Assistant" ${s("ask proposed recorded")}>
  <header class="raa-panel-head"><h2>Assistant ${pin(5)}</h2>${btn("Full view", { quiet: true, small: true, href: "11-assistant.html" })}${btn("×", { quiet: true, small: true, go: "record", attrs: 'aria-label="Close assistant"' })}</header>
  <div class="raa-thread" tabindex="0" role="region" aria-label="Conversation">
    <div class="raa-stack is-tight" ${s("ask")}><p>Ask about this order, or say what should change. I can prepare a change. Only you can save it.</p><div class="raa-starters">${btn("Who changed this last?", { small: true })}${btn("Move delivery to 2 January", { small: true, go: "proposed" })}</div><h3>Recent</h3><ul class="raa-stack is-tight"><li><a href="11-assistant.html">Sum orders total by state</a><br><span class="raa-meta">Today 13:53</span></li></ul></div>
    <p class="raa-you" ${s("proposed recorded")}><span class="raa-vh">You: </span>Move delivery to 2 January</p>
    <div class="raa-reply" ${s("proposed")}><span class="raa-vh">Assistant:</span><p>I prepared the change. Check the date, then save it or dismiss it.</p><p class="raa-source"><span>Read this order</span><span>Prepared 1 change</span></p>
      ${slip({ label: "Proposed, not saved", meta: "Expires 14:16", title: "Update order ORD-0024", level: 3, body: facts([["Delivery on", change("25 Dec 2026", "2 Jan 2027")]], "is-tight"), foot: `${btn("Save this change", { commit: true, go: "recorded" })}${btn("Dismiss", { go: "ask" })}` })}</div>
    <div class="raa-reply" ${s("recorded")}><span class="raa-vh">Assistant:</span>
      ${slip({ kind: "recorded", label: "Recorded 14:02 by you", title: "Updated order ORD-0024", level: 3, body: `${facts([["Delivery on", change("25 Dec 2026", "2 Jan 2027")]], "is-tight")}<p class="raa-code">Run 7c41e0b2</p>`, foot: `<span class="raa-meta">Undo works while Delivery on is still 2 Jan 2027.</span>${btn("Undo", { go: "record", small: true })}` })}</div>
  </div>
  <form class="raa-ask"><div class="raa-askbox"><label class="raa-vh" for="ask-t">Message</label><textarea id="ask-t" rows="2" placeholder="Ask about this order"></textarea><div><span class="raa-chip">Order ORD-0024 <button type="button" aria-label="Remove this order from the message">×</button></span>${btn("Send", { small: true, type: "submit" })}</div></div><p class="raa-meta">Used today: 90 of 500,000 tokens</p></form>
</aside>`,
  notes: [
    { t: "Actions on one line, most specific first", d: "Business operations the person may start come first, then Edit, then More with history and delete. The separate Record actions panel is gone. With more than two operations, the third and later move into More." },
    { t: "Facts keep the form’s groups", d: "The host already declares tab and panel for each field. The record page uses the same groups in the same order, so a value is found in the same place when reading and editing. Fields without a panel form one unnamed group.", need: "build the show page from Forms::Plan, read-only, instead of a flat field list." },
    { t: "Pencil on the record itself", d: "While a proposal for this record is open, the field it touches shows the new value beside the current one, dashed. It is visible to the proposer and to people who may approve. After saving, the row returns to plain ink.", need: "look up open runs by resource and target for this viewer, then reuse the review’s recomputed changes." },
    { t: "The last three changes, in words", d: "Who, what, how. Full history is one press away. The note explains why old values are absent, which otherwise reads as a defect. The block needs the history grant; without it the page is one column." },
    { t: "The assistant sits beside the page, not on it", d: "Above 64rem it is a third column. Below that it is a dialog that closes when a link is followed. Today an open assistant covers every page a phone user opens next (measured at 390px). The chip in the message box shows what the assistant is told about." },
    { t: "Undo is offered where the change happened", d: "The saved message carries Undo when the run can be undone. Today it is only on the task’s page, under Tasks and its Completed tab. It opens the same undo review rather than undoing at once if other fields have changed since.", need: "none for the link: admin_task_for_run already finds the task." },
  ],
};
