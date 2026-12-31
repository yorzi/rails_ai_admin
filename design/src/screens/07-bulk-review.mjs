import { top, change, btn, only, pin, facts, slip, state } from "../shell.mjs";
const states = [["review", "Review 30 records"], ["edited", "Edited, needs a new preview"], ["large", "More than 100 records"], ["result", "Result"]];
const s = only(states);
const list = Array.from({ length: 30 }, (_, i) => i);
const nn = (i) => String(i).padStart(2, "0");
const rows = (edited) => list.map((i) => `<tr><td class="is-fit"><label class="raa-tick"><input type="checkbox"${edited && i === 3 ? "" : " checked"} aria-label="Include Bulk Customer ${nn(i)}"></label></td><th scope="row"><a href="#">Bulk Customer ${nn(i)}</a></th><td>${change(i, edited ? "40" : "50")}</td></tr>`).join("");
const table = (edited) => `<div class="raa-tablebox" role="region" aria-label="Customers in this change" tabindex="0"><table class="raa-table is-included is-pair"><caption>${edited ? "Preview is out of date" : "Ordered by name"}</caption><thead><tr><th scope="col" class="is-fit"><span class="raa-vh">Include</span></th><th scope="col">Customer</th><th scope="col">Points</th></tr></thead><tbody>${rows(edited)}</tbody></table></div>`;
export default {
  file: "07-bulk-review.html", title: "Bulk change review", nav: "customers", who: "Admin", states,
  purpose: "One change to many records, usually prepared by the assistant. The summary answers “is this what I meant?” before any row is read. The decision stays in view: today it sits 1773px down a page of 30 rows.",
  replaces: ["bulk_changes/show", "bulk_changes/result"],
  main: `${top({ crumb: `<a href="11-assistant.html">Conversation: Set Bulk customers to 50 points</a>`, title: `<span ${s("review edited")}>Update 30 customers</span><span ${s("large")}>Update 480 customers</span><span ${s("result")}>28 customers updated</span>` })}
<div class="raa-body">
  <div ${s("review large")}>${slip({ label: "Proposed by the assistant, not saved", meta: "Expires 14:16", title: `<span ${s("review")}>Set Points to 50 for 30 customers</span><span ${s("large")}>Set Points to 50 for 480 customers</span> ${pin(1)}`, body: facts([["Points now", `<span ${s("review")}>0 to 29, all different. All 30 go up.</span><span ${s("large")}>0 to 212 in the first 25. The rest are checked when the job runs.</span>`], ["Chosen by", `Name starts with “Bulk” ${pin(2)}`], ["Left out", "1 record you may not change"]], "is-tight") })}</div>
  <div ${s("edited")}>${slip({ label: "Your edits, not previewed", title: "Set Points to 40 for 29 customers", body: `<p>You changed the value and unticked Bulk Customer 03. Update the preview, then confirm what it shows. ${pin(4)}</p>` })}</div>
  <form class="raa-filterbox" aria-label="Change the values" ${s("review edited")}><div><label for="bv">New value for Points ${pin(3)}</label><span ${s("review")}><input id="bv" inputmode="numeric" value="50"></span><span ${s("edited")}><input inputmode="numeric" value="40" aria-label="New value for Points"></span></div><p class="raa-meta">Applies to every ticked row. Untick a row to leave that customer as it is.</p></form>
  <div ${s("review")}>${table(false)}</div><div ${s("edited")}>${table(true)}</div>
  <div ${s("large")}><div class="raa-notice"><p>This table shows the first 25 of 480. The job checks every record again before it changes it. ${pin(5)}</p></div><div class="raa-tablebox" role="region" aria-label="First 25 customers" tabindex="0"><table class="raa-table is-pair"><caption>First 25 of 480</caption><thead><tr><th scope="col">Customer</th><th scope="col">Points</th></tr></thead><tbody>${list.slice(0, 25).map((i) => `<tr><th scope="row"><a href="#">Bulk Customer ${nn(i)}</a></th><td>${change(i, "50")}</td></tr>`).join("")}</tbody></table></div></div>
  <div class="raa-stack" ${s("result")}>${slip({ kind: "recorded", label: "Recorded 14:03 by you", title: "Points set to 50 for 28 customers", body: `<p>2 customers were not updated. The 28 are saved and stay saved.</p>`, foot: `${btn("Open the 30 customers", { href: "#" })}${btn("See in Reviews", { quiet: true, href: "06-reviews.html#state=partial" })}` })}
    <table class="raa-table is-plain is-pair"><caption>Not updated ${pin(6)}</caption><thead><tr><th scope="col">Customer</th><th scope="col">Reason</th><th scope="col" class="is-fit"><span class="raa-vh">Actions</span></th></tr></thead><tbody><tr><th scope="row"><a href="#">Bulk Customer 07</a></th><td>Changed after this review was prepared <span class="raa-code">CONFLICT</span></td><td><a href="#">Open</a></td></tr><tr><th scope="row"><a href="#">Bulk Customer 19</a></th><td>Your access to this record changed <span class="raa-code">NOT_FOUND</span></td><td></td></tr></tbody></table></div>
</div>
<form class="raa-decide" aria-label="Decision" ${s("review edited large")}>
  <p class="raa-meta"><span ${s("review")}><strong>30 of 30 included.</strong> Each record is saved on its own. One that fails does not stop the others.</span><span ${s("edited")}><strong>29 of 30 included.</strong> The preview above still shows the first version.</span><span ${s("large")}><strong>480 included.</strong> Runs in the background. You can stop it, and records already done stay done.</span></p>
  ${btn("Dismiss", { quiet: true, href: "11-assistant.html" })}
  ${btn("Update preview", { go: "review", attrs: s("edited") })}
  ${btn("Update 30 customers", { commit: true, go: "result", attrs: s("review") })}${btn("Queue 480 updates", { commit: true, attrs: s("large") })}
</form>`,
  notes: [
    { t: "The change in one sentence", d: "Field, new value, number of records. With several fields, one line each. Then the spread of current values, so an unexpected value (one customer at 9,000) shows before the row is found.", need: "minimum, maximum and number of distinct current values over the loaded rows. No extra query under 100 records." },
    { t: "Say how the records were chosen", d: "The filter or search the assistant used, in words, linked to that list. A wrong filter is the most likely mistake in a bulk change, and today the page does not show it.", need: "keep the proposal’s query definition for display. It is already part of the tool call." },
    { t: "The value is edited where it is read", d: "Today the value sits in a closed panel below the table. Here it is one field above it, and rows are unticked in place." },
    { t: "What is confirmed is what is shown", d: "After an edit, Update preview replaces the confirm button. The server already refuses a confirmation that differs from the reviewed plan. The page now makes that visible instead of letting the person press and be refused." },
    { t: "Honest about samples", d: "Above 100 records the preview is a sample. The summary, the table caption and the button (“Queue”, not “Update”) all say so. Rows cannot be unticked here, because most are not on the page." },
    { t: "Partial results keep both numbers", d: "Updated and not updated, each with its reason. Records the person may still open link to the record. The result page stays reachable from Reviews." },
  ],
};
