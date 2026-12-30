import { top, state, change, btn, only, pin } from "../shell.mjs";
const states = [["waiting", "Two proposals waiting"], ["clear", "Nothing waiting"], ["viewer", "Viewer without Reviews"]];
const s = only(states);
const days = [["01 Dec",0],["02 Dec",0],["03 Dec",1],["04 Dec",0],["05 Dec",0],["06 Dec",0],["07 Dec",1],["08 Dec",0],["09 Dec",0],["10 Dec",0],["11 Dec",2],["12 Dec",1],["13 Dec",0],["14 Dec",0],["15 Dec",1],["16 Dec",0],["17 Dec",1],["18 Dec",0],["19 Dec",0],["20 Dec",2],["21 Dec",0],["22 Dec",1],["23 Dec",0],["24 Dec",1],["25 Dec",0],["26 Dec",3],["27 Dec",0],["28 Dec",1],["29 Dec",2],["30 Dec",1]];
const plot = `<svg class="raa-plot" viewBox="0 0 300 96" preserveAspectRatio="none" role="img" aria-label="Articles written per day, 1 to 30 December. Highest: 3 on 26 December.">${days.map(([, n], i) => n ? `<rect x="${i * 10 + 1.5}" y="${94 - n * 30}" width="7" height="${n * 30}"/>` : "").join("")}<line x1="0" y1="95" x2="300" y2="95"/></svg>`;
export default {
  file: "01-overview.html", title: "Overview", nav: "overview", who: "Reviewer", states,
  purpose: "The first page after sign-in. It answers one question before any other: is something waiting for me? Resource cards are gone on wide screens because the rail already lists the same links beside them.",
  replaces: ["dashboard/index", "saved_queries/_report"],
  main: `${top({ title: "Overview", beside: `<span class="raa-meta">Tenant A · UTC</span>` })}
<div class="raa-body">
  <section class="raa-section" aria-labelledby="ov-wait" ${s("waiting")}>
    <div class="raa-section-head"><h2 id="ov-wait">2 proposals wait for you ${pin(1)}</h2><a href="06-reviews.html">Open Reviews</a></div>
    <div class="raa-stack is-tight">
      <article class="raa-slip raa-slip-row"><div><h3><a href="06-reviews.html#state=single">Reviewed points award for Zoë Müller</a></h3><p>Points ${change("20", "35")} ${pin(2)}</p><p class="raa-meta">Proposed by Admin in a form at 13:53. Expires 6 Jan.</p></div>${btn("Review", { href: "06-reviews.html#state=single", attrs: 'aria-label="Review the points award for Zoë Müller"' })}</article>
      <article class="raa-slip raa-slip-row"><div><h3><a href="06-reviews.html#state=bulk">First award for 3 customers</a></h3><p>Points ${change("0", "10")} each</p><p class="raa-meta">Proposed by the recipe First customer award at 13:53. Expires 6 Jan.</p></div>${btn("Review", { href: "06-reviews.html#state=bulk", attrs: 'aria-label="Review the first award for 3 customers"' })}</article>
    </div>
  </section>
  <section class="raa-section" ${s("clear")}><h2>Nothing waits for you</h2><p class="raa-muted raa-prose">Proposals that need your approval appear here and in <a href="06-reviews.html">Reviews</a>. ${pin(1)}</p></section>
  <section class="raa-section" aria-labelledby="ov-run" ${s("waiting clear")}>
    <div class="raa-section-head"><h2 id="ov-run">Running now ${pin(3)}</h2></div>
    <ul class="raa-rows"><li><div class="is-main"><a href="08-import.html#state=running">Import articles-batch.csv</a><progress max="125" value="84" aria-label="84 of 125 rows done"></progress><span class="raa-meta">84 of 125 articles created. Started by Admin, 13:55.</span></div>${state("running", "Running")}</li></ul>
  </section>
  <div class="raa-boards">
    <section class="raa-board" aria-labelledby="b1"><div class="raa-section-head"><h2 id="b1">Orders by review state ${pin(4)}</h2><a href="14-reports.html">Report</a></div>
      <p><span class="raa-figure">45</span> <span class="raa-muted">orders</span></p>
      <table class="raa-bars"><caption class="raa-vh">Orders by review state</caption><tbody><tr><th scope="row"><a href="02-list.html">Draft</a></th><td><meter min="0" max="23" value="23" aria-hidden="true"></meter></td><td>23</td></tr><tr><th scope="row"><a href="#">Approved</a></th><td><meter min="0" max="23" value="11" aria-hidden="true"></meter></td><td>11</td></tr><tr><th scope="row"><a href="#">Rejected</a></th><td><meter min="0" max="23" value="11" aria-hidden="true"></meter></td><td>11</td></tr></tbody></table>
      <p class="raa-meta">Counted at 13:57 UTC under your permissions. ${pin(5)}</p></section>
    <section class="raa-board" aria-labelledby="b3"><div class="raa-section-head"><h2 id="b3">Articles</h2><a href="#">Open list</a></div>
      <div class="raa-figure-row"><a href="#"><b class="raa-figure">18</b><span class="raa-muted">Articles</span></a><a href="#"><b class="raa-figure">9</b><span class="raa-muted">Popular</span></a><a href="#"><b class="raa-figure">8</b><span class="raa-muted">Written this week</span></a></div>
      <figure>${plot}<div class="raa-axis" aria-hidden="true"><span>1 Dec</span><span>30 Dec</span></div><figcaption class="raa-meta">18 written in the last 30 days</figcaption></figure>
      <details><summary class="raa-meta">Show the numbers</summary><table class="raa-table is-plain"><thead><tr><th scope="col">Day</th><th scope="col" class="is-num">Articles</th></tr></thead><tbody>${days.filter(([, n]) => n).reverse().map(([d, n]) => `<tr><td>${d}</td><td class="is-num">${n}</td></tr>`).join("")}</tbody></table></details></section>
    <section class="raa-board" aria-labelledby="b2"><div class="raa-section-head"><h2 id="b2">Orders</h2><a href="02-list.html">Open list</a></div>
      <div class="raa-figure-row"><a href="02-list.html"><b class="raa-figure">23</b><span class="raa-muted">Waiting for review</span></a><a href="#"><b class="raa-figure">15</b><span class="raa-muted">Expedited</span></a><a href="#"><b class="raa-figure">38</b><span class="raa-muted">Deliveries in 30 days</span></a></div></section>
  </div>
  <section class="raa-section raa-phone-only" aria-labelledby="ov-res"><h2 id="ov-res">Records ${pin(6)}</h2><ul class="raa-rows"><li><a href="#">Articles</a><span class="raa-num raa-muted">18</span></li><li><a href="#">Customers</a></li><li><a href="02-list.html">Orders</a><span class="raa-num raa-muted">23 drafts</span></li><li><a href="#">Summaries</a></li><li><a href="#">Tags</a></li></ul></section>
</div>`,
  notes: [
    { t: "Waiting work comes first", d: "Shown only to people who may approve something. When the queue is empty it shrinks to one sentence, so the page never opens with a blank card. Hosts without Tasks skip the section and start with reports." },
    { t: "The change is readable without opening it", d: "One field shows old and new. More than one field reads “4 fields change”. If the viewer cannot see the field, the row says “Changes a value you cannot see”. The dashed edge means nothing is saved, everywhere in the product.", need: "compute the change per visible row with Tasks::Review under the viewer’s grants, at most 5 rows here and 25 in Reviews. Storing it would break the rule that history holds no values. “Expires 6 Jan” also assumes a longer approval lifetime; see decision 1 in the README." },
    { t: "Running work, from one source", d: "Imports, bulk changes and recipe runs look the same here: name, progress bar, a sentence with the numbers. The section is absent when nothing runs. It refreshes with the existing poll controller; without script the numbers are as of page load." },
    { t: "A board is a heading rule, not a card", d: "Reports, metrics and trends share one shape: 2px ink rule, title, figure, detail. Nothing sits in a tile inside a card inside a grid. Bars are native meter elements because the CSP blocks inline widths." },
    { t: "Say when and as whom it was counted", d: "Counts follow the viewer’s permissions, so two people can see different totals. The line under each report says so, and the raw query JSON moves to the report’s own page." },
    { t: "Records on a phone", d: "The rail is behind Menu on a phone, so the list of resources appears at the end of Overview there. On wide screens it would only repeat the rail." },
  ],
};
