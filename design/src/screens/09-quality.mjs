import { top, change, btn, only, pin, facts, state, slip, tag } from "../shell.mjs";
const states = [["rules", "Checks"], ["finding", "Findings of one check"], ["merge", "Merge two records"], ["handoff", "Merge proposed"]];
const s = only(states);
const crumb = `<a href="#">Customers</a>`;
export default {
  file: "09-quality.html", title: "Data quality", nav: "customers", who: "Admin", states,
  purpose: "Checks the host wrote for its own data. The list says what was found, not only that a check exists. A merge shows the record that will remain, before anyone proposes it.",
  replaces: ["quality_rules/index", "quality_rules/show", "quality_rules/merge", "quality_rules/confirm", "quality_rules/_comparison", "surfaces/_merge_review"],
  main: `<div ${s("rules")}>${top({ crumb, title: "Data quality" })}</div><div ${s("finding")}>${top({ crumb: `${crumb}<span aria-hidden="true">/</span><a href="#state=rules" data-go="rules">Data quality</a>`, title: "Active customers with the same name", beside: state("partial", "Warning") })}</div><div ${s("merge handoff")}>${top({ crumb: `${crumb}<span aria-hidden="true">/</span><a href="#state=finding" data-go="finding">Active customers with the same name</a>`, title: "Merge North Pier" })}</div>
<div class="raa-body">
  <ul class="raa-rows" ${s("rules")}><li><div class="is-main"><a href="#state=finding" data-go="finding">Active customers with the same name</a><span class="raa-meta">Finds groups of active customers with an identical name. You can merge them.</span></div><div>${btn("Run check", { go: "finding", small: true })} ${pin(1)}</div></li></ul>
  <p class="raa-meta" ${s("rules")}>Checks read only records you can see. They change nothing.</p>
  <section class="raa-stack" ${s("finding")}><p><strong>1 group found.</strong> <span class="raa-muted">Checked just now, up to 50 groups of 20 records.</span></p>
    <section class="raa-section" aria-labelledby="g-np"><div class="raa-section-head"><h2 id="g-np">North Pier, 2 customers ${pin(2)}</h2>${btn("Merge these", { go: "merge", small: true })}</div><table class="raa-table is-plain"><caption class="raa-vh">Customers named North Pier</caption><thead><tr><th scope="col">Customer</th><th scope="col">Name</th><th scope="col">Active</th><th scope="col" class="is-fit"><span class="raa-vh">Actions</span></th></tr></thead><tbody><tr><th scope="row"><a href="#">North Pier 40</a></th><td>North Pier</td><td>Yes</td><td><a href="#">Edit</a></td></tr><tr><th scope="row"><a href="#">North Pier 41</a></th><td>North Pier</td><td>Yes</td><td><a href="#">Edit</a></td></tr></tbody></table></section></section>
  <form class="raa-stack" ${s("merge")}>
    <div class="raa-tablebox" role="region" aria-label="Compare the two customers" tabindex="0"><table class="raa-table raa-compare"><caption>Choose the record to keep. The last column is the result. ${pin(3)}</caption><thead><tr><th scope="col">Field</th><th scope="col"><label class="raa-check"><input type="radio" name="keep" checked> Keep 40</label></th><th scope="col"><label class="raa-check"><input type="radio" name="keep"> Keep 41</label></th><th scope="col">After the merge</th></tr></thead><tbody>
      <tr><th scope="row">Name</th><td>North Pier</td><td>North Pier</td><td>North Pier</td></tr>
      <tr><th scope="row">Points</th><td class="raa-num">12</td><td class="raa-num">8</td><td>${change("12", "20")}</td></tr>
      <tr><th scope="row">Active</th><td>Yes</td><td>Yes</td><td>Yes</td></tr>
      <tr><th scope="row">Created at</th><td>30 Dec 2026 13:51</td><td>30 Dec 2026 13:51</td><td>30 Dec 2026 13:51</td></tr>
      <tr><th scope="row">Orders</th><td class="raa-num">0</td><td class="raa-num">0</td><td class="raa-num">0</td></tr></tbody></table></div>
    <section class="raa-section"><h2>What happens to customer 41</h2><p>Its 8 points move to customer 40. Then it has 0 points and is no longer active. The record itself is kept. ${pin(4)}</p></section>
  </form>
  <div ${s("handoff")}>${slip({ label: "Proposed, waiting for a reviewer", meta: "Expires 6 Jan 2027", title: "Merge customer 41 into customer 40", body: facts([["Keep", `<a href="#">North Pier 40</a>`], ["Merge in", `<a href="#">North Pier 41</a>`], ["Points", change("12", "20")]]), foot: `${btn("Follow in Reviews", { href: "06-reviews.html#state=mine" })}${btn("Back to the findings", { quiet: true, go: "finding" })}` })}</div>
</div>
<form class="raa-decide" ${s("merge")}><p class="raa-meta">A second person approves merges. Proposing changes nothing yet. ${pin(5)}</p>${btn("Cancel", { quiet: true, go: "finding" })}${btn("Propose this merge", { go: "handoff" })}</form>`,
  notes: [
    { t: "Checks run when asked", d: "A count on this page would mean running every check on each visit, up to 30 seconds each. The button makes the cost visible. Checks sort by severity: critical, warning, information." },
    { t: "A finding is a group with one action", d: "Today each record in a group carries its own Keep this record link, so the person must pick a survivor before comparing. Here one button opens the comparison and the choice is made there." },
    { t: "Compare by field, not by record", d: "Fields are rows, so equal and different values line up. Differences can be scanned down one column. The result column uses pencil only where the kept record changes. Changing the choice reloads the comparison for the other record." },
    { t: "Say what happens to the other record", d: "The current page shows only the kept record’s new points. That the other customer loses its points and is deactivated appears only in the operation’s description.", need: "let preview_merge also describe the source records, or take one sentence from the operation." },
    { t: "Propose, because you cannot confirm", d: "When a second person must approve, the button says Propose and is outlined, because no record changes yet. When the host lets one person merge, it says Merge, is filled, and is followed by the result slip." },
  ],
};
