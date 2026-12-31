import { top, btn, only, pin, menu, field } from "../shell.mjs";
const states = [["list", "Saved reports"], ["save", "Save a new report"], ["empty", "No reports"]];
const s = only(states);
export default {
  file: "14-reports.html", title: "Saved reports", nav: "orders", who: "Admin", states,
  purpose: "Queries worth keeping, saved from a list or from an answer in the assistant. Deleting one is no longer a filled button under the chart.",
  replaces: ["saved_queries/index", "saved_queries/_report", "saved_queries/_save"],
  main: `${top({ crumb: `<a href="02-list.html">Orders</a>`, title: "Saved reports" })}
<div class="raa-body">
  <form class="raa-stack is-tight raa-verdict" aria-label="Save as report" ${s("save")}><h2>Save “Orders, total at least 300” as a report ${pin(1)}</h2>${field("rn", "Name", `<input id="rn" maxlength="80" required value="Large drafts">`, { required: true })}<label class="raa-check"><input type="checkbox" checked> Show on my Overview</label><label class="raa-check"><input type="checkbox"> Share with everyone in Tenant A</label><p class="raa-meta">Others see results under their own permissions.</p><div class="raa-actions">${btn("Save report", { commit: true, go: "list" })}${btn("Cancel", { quiet: true, go: "list" })}</div></form>
  <div class="raa-boards" ${s("list save")}>
    <section class="raa-board" aria-labelledby="r1"><div class="raa-section-head"><h2 id="r1">Orders by review state</h2>${menu("Manage", `<button type="button">Remove from Overview</button><button type="button">Rename</button><hr><button type="button" class="is-danger">Delete report…</button>`, { small: true, quiet: true })}</div><p><span class="raa-figure">45</span> <span class="raa-muted">orders</span></p><table class="raa-bars"><tbody><tr><th scope="row">Draft</th><td><meter min="0" max="23" value="23" aria-hidden="true"></meter></td><td>23</td></tr><tr><th scope="row">Approved</th><td><meter min="0" max="23" value="11" aria-hidden="true"></meter></td><td>11</td></tr><tr><th scope="row">Rejected</th><td><meter min="0" max="23" value="11" aria-hidden="true"></meter></td><td>11</td></tr></tbody></table><p class="raa-meta">Count of orders by State. On your Overview. Shared with Tenant A. Counted 13:57 UTC. ${pin(2)}</p></section>
    <section class="raa-board" aria-labelledby="r2"><div class="raa-section-head"><h2 id="r2">Large drafts</h2>${menu("Manage", `<button type="button">Show on Overview</button><button type="button">Rename</button><hr><button type="button" class="is-danger">Delete report…</button>`, { small: true, quiet: true })}</div><table class="raa-table is-plain"><tbody><tr><th scope="row"><a href="#">ORD-0044</a></th><td class="is-num">588.28</td></tr><tr><th scope="row"><a href="#">ORD-0041</a></th><td class="is-num">548.17</td></tr><tr><th scope="row"><a href="#">ORD-0040</a></th><td class="is-num">534.80</td></tr></tbody></table><p class="raa-meta">Drafts with a total of at least 300. First 3 of 11. <a href="02-list.html#state=filtered">Open the list</a></p></section>
  </div>
  <div class="raa-empty" ${s("empty")}><h2>No saved reports</h2><p>Save one from the order list, or from an answer in the assistant.</p>${btn("Open orders", { href: "02-list.html" })}</div>
</div>`,
  notes: [
    { t: "Say what is being saved", d: "The form repeats the query in words. Sharing appears only with the share grant and says what others will see." },
    { t: "The definition is a sentence", d: "It replaces the raw JSON behind Query definition. The JSON stays available under Manage, for support. The owner’s actions sit in one menu, and delete asks once.", need: "a formatter for the saved query definition: function, field, group, period, filters. Metric cards already format most of it." },
  ],
};
