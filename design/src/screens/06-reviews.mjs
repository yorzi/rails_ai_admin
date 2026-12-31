import { top, state, change, btn, only, pin, facts, slip, field } from "../shell.mjs";
const states = [["single", "Approve one change"], ["queue", "Queue, nothing open"], ["bulk", "Approve several records"], ["mine", "Waiting for someone else"], ["running", "Running"], ["partial", "Partly failed"], ["done", "Recorded, can undo"], ["undone", "Undone"], ["expired", "Expired"], ["empty", "Nothing waiting"]];
const s = only(states);
const row = (on, title, line, who, st) => `<li><a href="#state=${on}" data-go="${on}" __CUR_${on}__><strong>${title}</strong><span>${line}</span><span class="is-line raa-meta"><span>${who}</span>${st}</span></a></li>`;
// aria-current follows the state, so each queue is written once per selected row.
const queue = (selected, items, where) => `<ul class="raa-queue" aria-label="Reviews" ${s(where)}>${items.join("").replace(/__CUR_(\w+)__/g, (_, k) => (k === selected ? 'aria-current="true"' : ""))}</ul>`;
const P = (t) => state("proposed", t);
const needs = [row("single", "Reviewed points award for Zoë Müller", `Points ${change("20", "35")}`, "Admin, 13:53", "Expires 6 Jan"), row("bulk", "First award for 3 customers", `Points ${change("0", "10")} each`, "Recipe, 13:53", "Expires 6 Jan")];
const mine = [row("mine", "Merge two North Pier customers", `Points ${change("12", "20")}, 1 deactivated`, "You, 13:57", P("Needs someone else"))];
const running = [row("running", "Award 5 points to 480 customers", "214 of 480 done", "Admin, 13:50", state("running", "Running"))];
const done = [row("partial", "Award points to selected customers", "28 done, 2 failed", "You, 13:41", state("partial", "Partly failed")), row("done", "Updated Grace Hopper", "Points", "You, 13:53", state("recorded", "Recorded")), row("undone", "Updated O'Brien &amp; Sons", "Active", "You, 11:20", state("closed", "Undone")), row("expired", "Reviewed points award for 李雷", "Points", "Admin, 29 Dec", state("closed", "Expired"))];
const tabs = (cur, where) => `<nav class="raa-tabs" aria-label="Review lists" ${s(where)}>${[["single", "Needs you", `<span class="raa-count">2</span>`], ["running", "Running", ""], ["done", "Done", ""], ["mine", "Started by you", ""]].map(([go, l, x]) => `<a href="#state=${go}" data-go="${go}"${cur === go ? ' aria-current="true"' : ""}>${l}${where === "empty" ? "" : x}</a>`).join("")}</nav>`;
const names = ["Ada Lovelace", "New member", "Bulk Customer 00"];
const head = (title, badge) => `<div class="raa-title"><h2 class="raa-big">${title}</h2>${badge}</div>`;
const back = `<a class="raa-narrow-only" href="#state=queue">Back to the list</a>`;
const verdict = (label, note) => `<form class="raa-verdict" aria-label="Your decision"><h3>Your decision ${pin(3)}</h3>${facts([["Proposed by", "Admin"], ["How", note], ["Expires", `6 Jan 2027 ${pin(4)}`]], "is-tight")}${field("note", "Note for the record", `<textarea id="note" rows="2" maxlength="500"></textarea>`, { help: "Optional. Stored with the approval." })}<div class="raa-verdict-buttons">${btn(label, { commit: true, go: "done" })}${btn("Dismiss proposal", {})}</div></form>`;
export default {
  file: "06-reviews.html", title: "Reviews", nav: "reviews", who: "Reviewer", states,
  purpose: "One place for everything that waits, runs or just finished. It replaces Tasks and Collection jobs. The queue stays beside the open item, so approving five proposals is five decisions, not ten page changes.",
  replaces: ["tasks/index", "tasks/show", "collection_jobs/index", "collection_jobs/show", "surfaces/_task_progress"],
  main: `${top({ title: "Reviews", beside: "", actions: btn("Recipes", { href: "10-recipes.html" }) })}
<div class="raa-body raa-tabs-only">${tabs("single", "single queue bulk")}${tabs("mine", "mine")}${tabs("running", "running")}${tabs("done", "partial done undone expired")}${tabs("single", "empty")} ${pin(1)}</div>
<div class="raa-desk">
  ${queue("single", needs, "single")}${queue("", needs, "queue")}${queue("bulk", needs, "bulk")}${queue("mine", mine, "mine")}${queue("running", running, "running")}${["partial", "done", "undone", "expired"].map((k) => queue(k, done, k)).join("")}
  <div class="raa-queue raa-desk-only" ${s("empty")}><p class="raa-detail raa-muted">The list is empty.</p></div>
  <div class="raa-detail raa-desk-only" ${s("queue")}><p class="raa-muted">Choose a proposal to see exactly what it would change.</p></div>
  <div class="raa-detail" ${s("empty")}><h2>Nothing needs you</h2><p class="raa-muted raa-prose">When someone proposes a change that you may approve, it appears here. Your own proposals are under Started by you.</p></div>

  <article class="raa-detail" ${s("single")}>${back}${head("Reviewed points award for Zoë Müller", "")}
    <div class="raa-cols"><div class="raa-stack">${slip({ label: "Proposed, not saved", level: 3, body: `${facts([["Customer", `<a href="#">Zoë Müller</a>`], ["Requested", "Amount 15"], ["Points", change("20", "35")]])}<p class="raa-meta">Checked again at 14:02 against the current record and your permissions. ${pin(2)}</p>` })}
      <section class="raa-section"><h3>When you approve</h3><ol class="raa-next"><li>Points becomes 35 for this customer only.</li><li>Admin and you are both recorded.</li><li>It can be undone while Points is still 35.</li></ol></section>
      <section class="raa-section"><h3>Timeline</h3><ol class="raa-log"><li><time>13:53</time><p><strong>Admin</strong> proposed this in a form</p></li></ol></section></div>
      <aside class="raa-aside">${verdict("Approve and award 15 points", "In a form, 13:53")}</aside></div></article>

  <article class="raa-detail" ${s("bulk")}>${back}${head("First award for 3 customers", "")}
    <div class="raa-cols"><div class="raa-stack">${slip({ label: "Proposed, not saved", level: 3, body: `<p>Points ${change("0", "10")} for each of 3 customers. ${pin(5)}</p><table class="raa-table is-plain"><caption class="raa-vh">Customers in this proposal</caption><thead><tr><th scope="col">Customer</th><th scope="col">Points</th></tr></thead><tbody>${names.map((n) => `<tr><th scope="row"><a href="#">${n}</a></th><td>${change("0", "10")}</td></tr>`).join("")}</tbody></table><p class="raa-meta">These 3 records were fixed when the recipe ran. Customers who match later are not added.</p>` })}
      <section class="raa-section"><h3>Why it was proposed</h3><p>The recipe <a href="10-recipes.html">First customer award</a>, version 1, looks for active customers without points. Admin ran it at 13:53.</p></section></div>
      <aside class="raa-aside">${verdict("Approve 3 awards", "Recipe, 13:53")}</aside></div></article>

  <article class="raa-detail" ${s("mine")}>${back}${head("Merge two North Pier customers", P("Needs someone else"))}${slip({ label: "Proposed by you, not saved", meta: "Expires 6 Jan 2027", level: 3, body: facts([["Keep", `<a href="#">North Pier 40</a>`], ["Merge in", `<a href="#">North Pier 41</a>, then deactivate it`], ["Points", change("12", "20")]]), foot: `<span class="raa-meta">You proposed this, so another reviewer must decide. ${pin(6)}</span>${btn("Withdraw", { danger: true, quiet: true })}` })}</article>

  <article class="raa-detail" ${s("running")}>${back}${head("Award 5 points to 480 customers", state("running", "Running"))}<section class="raa-stack is-tight" aria-label="Progress"><progress max="480" value="214" aria-label="214 of 480 done"></progress><p class="raa-num"><strong>214 of 480 done.</strong> 266 waiting, none failed. Approved by Reviewer at 13:52. ${pin(7)}</p><p class="raa-meta">Each record is saved on its own. Stopping keeps the ones already done.</p><div class="raa-actions">${btn("Stop the remaining 266", { danger: true })}</div></section></article>

  <article class="raa-detail" ${s("partial")}>${back}${head("Award points to selected customers", state("partial", "Partly failed"))}<p><strong>28 customers were updated. 2 were not.</strong> The 28 are saved and stay saved.</p><table class="raa-table is-plain"><caption>Not updated</caption><thead><tr><th scope="col">Customer</th><th scope="col">Reason</th></tr></thead><tbody><tr><th scope="row"><a href="#">Bulk Customer 07</a></th><td>Changed while the job ran <span class="raa-code">CONFLICT</span></td></tr><tr><th scope="row"><a href="#">Bulk Customer 19</a></th><td>Points is out of range <span class="raa-code">VALIDATION_FAILED</span></td></tr></tbody></table><div class="raa-actions">${btn("Review the 2 again", { href: "18-selection.html#state=review" })}${btn("Show all 30", { quiet: true })}</div></article>

  <article class="raa-detail" ${s("done undone")}>${back}<div ${s("done")}>${head("Updated Grace Hopper", state("recorded", "Recorded"))}</div><div ${s("undone")}>${head("Updated O'Brien &amp; Sons", state("closed", "Undone"))}</div>
    <div class="raa-stack" ${s("done")}>${slip({ kind: "recorded", label: "Recorded 13:53 by you", level: 3, body: facts([["Customer", `<a href="#">Grace Hopper</a>`], ["Changed", "Points"], ["Run", `<code>9ac04f11</code>`]]) })}
      ${slip({ label: "Undo, not done yet", meta: "Works once, while Points is still 99", level: 3, title: `Put the old value back ${pin(8)}`, body: facts([["Points", change("99", "10")]], "is-tight"), foot: btn("Restore 10 points", { commit: true, go: "undone" }) })}</div>
    <div ${s("undone")}>${slip({ kind: "void", label: "Undone 11:24 by you", level: 3, body: facts([["Customer", `<a href="#">O'Brien &amp; Sons</a>`], ["Restored", "Active"]]) })}</div></article>

  <article class="raa-detail" ${s("expired")}>${back}${head("Reviewed points award for 李雷", state("closed", "Expired"))}${slip({ kind: "void", label: "Expired 29 Dec 16:10, nothing changed", level: 3, body: `<p>Nobody decided in time. Admin can propose it again from the customer.</p>`, foot: btn("Open 李雷", { href: "#" }) })}</article>
</div>`,
  notes: [
    { t: "Four lists, named by what they ask of you", d: "Needs you, Running, Done, Started by you. The number counts only what this person may approve. Collection jobs has no page of its own any more: every queued job already has a task. A person with job access but no Tasks grant keeps a Jobs entry in the rail.", need: "redirect /jobs and /jobs/:id to the matching task." },
    { t: "Evidence is recomputed for the approver", d: "Values come from the approver’s own permissions at the moment the page loads, as today. New here: the page says when it checked. If the record moved on, the slip turns into a refusal and the approve button is not offered." },
    { t: "The decision stays in view", d: "Today Approve sits at 838px for one record and 1140px for three, under the evidence. Here it is beside the evidence and sticks while the evidence scrolls. On a phone it follows the evidence and the buttons are full width. Dismiss is never styled as danger: it cancels a request and deletes nothing." },
    { t: "Expiry is long enough to act on", d: "A proposal for a second person waits seven days, set by config.approval_ttl. Until recently it lapsed after 15 minutes like every other review, which left the queue mostly empty or expired. If the context adapter reports a change to the proposer’s security version, the slip says so and only Dismiss is offered." },
    { t: "One table for several records", d: "Today each target gets its own heading and box. Shared changes are said once in a sentence, then listed per record. Above 25 records the page shows the first 25 and says that each one is checked again when the job runs." },
    { t: "A two-person proposal explains who can approve it", d: "A separate_actor proposal never appears under Needs you for its author. An any_reviewer proposal can appear there if the author has the approval grant. Withdraw cancels it and is written to Activity." },
    { t: "Progress in words and a bar", d: "Done, waiting and failed always add up to the total. If the oldest item has waited more than five minutes, a line says that no worker seems to process the queue and names it, as today." },
    { t: "Undo shows its effect first", d: "The change is shown in pencil again, from the current value to the old one. It works once and only while the record still holds the value this run left." },
  ],
};
