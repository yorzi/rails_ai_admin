import { top, change, btn, only, pin, facts, field, slip } from "../shell.mjs";
const states = [["selection", "Fixed selection"], ["input", "Enter input"], ["review", "Review"], ["queued", "Queued"]];
const s = only(states);
const people = [["Ada Lovelace", 0], ["Zoë Müller", 20], ["李雷", 60]];
const steps = (now) => `<ol class="raa-steps" aria-label="Progress">${["Enter", "Review", "Run"].map((l, i) => `<li${i === now ? ' aria-current="step"' : i < now ? ' class="is-done"' : ""}>${l}</li>`).join("")}</ol>`;
export default {
  file: "18-selection.html", title: "Operation on a selection", nav: "customers", who: "Admin", states,
  purpose: "A host operation on several chosen records. Picking the operation in the list’s selection bar goes straight to Enter. The first state appears only when someone keeps a selection without choosing an action.",
  replaces: ["selections/show", "collection_operations/new", "collection_operations/confirmation", "collection_operations/failure"],
  main: `${top({ crumb: `<a href="#">Customers</a>`, title: `<span ${s("selection")}>3 selected customers</span><span ${s("input review queued")}>Award points to 3 customers</span>` })}
<div class="raa-body is-narrow">
  <div ${s("input")}>${steps(0)}</div><div ${s("review")}>${steps(1)}</div><div ${s("queued")}>${steps(2)}</div>
  <section class="raa-stack" ${s("selection")}><p>These 3 records are fixed until 14:16. Customers who match later are not added, and one that changes must be selected again. ${pin(1)}</p><ul class="raa-rows">${people.map(([n]) => `<li><a href="#">${n}</a></li>`).join("")}</ul><div class="raa-actions">${btn("Award points…", { go: "input" })}${btn("Ask", { href: "11-assistant.html#state=empty" })}${btn("Delete…", { danger: true, href: "16-delete.html#state=many" })}</div></section>
  <form class="raa-stack" ${s("input")}>${field("am", "Amount", `<input id="am" type="number" value="10" step="1" required>`, { required: true, cls: "is-short", help: "Whole points to add to each customer." })}<div class="raa-actions">${btn("Review", { go: "review" })}${btn("Cancel", { quiet: true, go: "selection" })}</div></form>
  <div ${s("review")}>${slip({ label: "Proposed, not saved", meta: "Expires 14:16", title: "Award 10 points to each of 3 customers", body: `<table class="raa-table is-plain"><caption class="raa-vh">Customers and their points</caption><thead><tr><th scope="col">Customer</th><th scope="col">Points</th></tr></thead><tbody>${people.map(([n, p]) => `<tr><th scope="row"><a href="#">${n}</a></th><td>${change(p, p + 10)}</td></tr>`).join("")}</tbody></table><p class="raa-meta">Runs in the background. Each customer is saved on its own. Stopping keeps the ones already done. ${pin(2)}</p>`, foot: `${btn("Queue 3 awards", { commit: true, go: "queued" })}${btn("Change the amount", { go: "input" })}` })}</div>
  <div ${s("queued")}>${slip({ label: "Queued, nothing changed yet", title: "3 awards are waiting for a worker", body: `<p>You can leave this page. The result appears in Reviews. ${pin(3)}</p>`, foot: `${btn("Follow in Reviews", { href: "06-reviews.html#state=running" })}${btn("Back to Customers", { quiet: true, href: "#" })}` })}</div>
</div>`,
  notes: [
    { t: "Explain a fixed selection by its effect", d: "“This selection does not approve or execute an operation” becomes three facts the person can use: how long it lasts, what is never added, and what happens when a record changes." },
    { t: "The table replaces one block per record", d: "Today each target has a heading, an ID line and its own box. Above 25 records, the first 25 are shown with the sentence used in bulk changes." },
    { t: "Queued is not done", d: "The slip stays dashed until records are saved. It turns solid in Reviews when the job finishes. If the outcome of queueing is unknown, the slip says so and links to the run instead of offering a second try." },
  ],
};
