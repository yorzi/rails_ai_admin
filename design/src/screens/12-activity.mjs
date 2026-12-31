import { top, btn, only, pin, tag, state } from "../shell.mjs";
const states = [["all", "All activity"], ["person", "One person"], ["record", "History of one record"], ["empty", "Nothing recorded"]];
const s = only(states);
const li = (t, who, what, how, extra = "") => `<li><time>${t}</time><div><p><strong>${who}</strong> ${what}</p><p class="raa-meta">${how}</p>${extra}</div></li>`;
const today = [
  li("14:02", `<a href="#state=person" data-go="person">Admin</a> <span class="raa-muted">(you)</span>`, `changed Delivery on of <a href="03-record.html">Order ORD-0024</a>`, "From a review in Chat"),
  li("13:56", `<a href="#state=person" data-go="person">Admin</a> <span class="raa-muted">(you)</span>`, `changed Points of <a href="#">Customer Zoë Müller</a>`, "Award points. Approved by Reviewer"),
  li("13:55", `<a href="#state=person" data-go="person">Admin</a> <span class="raa-muted">(you)</span>`, "exported 23 Orders to CSV", "In the list"),
  li("13:41", `<a href="#state=person" data-go="person">Admin</a> <span class="raa-muted">(you)</span>`, `tried to change Points of <a href="#">Customer Bulk Customer 07</a>`, "Background job", `<p>${state("failed", "Not saved")} <span class="raa-meta">The record changed after the review was prepared.</span> <span class="raa-code">CONFLICT</span></p>`),
];
export default {
  file: "12-activity.html", title: "Activity", nav: "activity", who: "Admin", states,
  purpose: "The audit log and a record’s history, as one component. Each entry is a sentence: who did what to which record, and how. Entries are grouped by day.",
  replaces: ["audit/index", "resources/history"],
  main: `<div ${s("all person empty")}>${top({ title: "Activity" })}</div><div ${s("record")}>${top({ crumb: `<a href="02-list.html">Orders</a><span aria-hidden="true">/</span><a href="03-record.html">ORD-0024</a>`, title: "History of ORD-0024" })}</div>
<div class="raa-body is-narrow">
  <form class="raa-query" aria-label="Narrow the activity" ${s("all person empty")}><select aria-label="Resource"><option>All resources</option><option>Articles</option><option>Customers</option><option>Orders</option></select><select aria-label="Kind of change"><option>All changes</option><option>Created</option><option>Updated</option><option>Deleted</option><option>Restored</option><option>Exported</option></select><select aria-label="Outcome"><option>Saved and not saved</option><option>Saved</option><option>Not saved</option></select>${btn("Show", { type: "submit" })}<span class="raa-chip" ${s("person")}>By Admin <a href="#state=all" data-go="all" aria-label="Remove filter: by Admin">×</a></span> ${pin(1)}</form>
  <section ${s("all person")}><h2 class="raa-day">Today, 30 December ${pin(2)}</h2><ol class="raa-log">${today.join("")}</ol><h2 class="raa-day">22 December</h2><ol class="raa-log">${li("09:14", `<a href="#">Admin</a> <span class="raa-muted">(you)</span>`, `changed Total of <a href="03-record.html">Order ORD-0024</a>`, "In a form")}</ol></section>
  <section ${s("record")}><h2 class="raa-day">Today, 30 December</h2><ol class="raa-log">${li("14:02", `Admin <span class="raa-muted">(you)</span>`, "changed Delivery on", "From a review in Chat")}</ol><h2 class="raa-day">22 December</h2><ol class="raa-log">${li("09:14", `Admin <span class="raa-muted">(you)</span>`, "changed Total and 1 field you cannot see", "In a form")}</ol><h2 class="raa-day">20 December</h2><ol class="raa-log">${li("16:40", "Reviewer", "created the order", "In a form")}</ol></section>
  <div class="raa-empty" ${s("empty")}><h2>Nothing recorded yet</h2><p>Saved, refused and exported changes made through this admin appear here.</p></div>
  <p class="raa-meta" ${s("all person record")}>Field names are recorded. Their values are not, so this page cannot show what a field contained. Times are in UTC. ${pin(4)}</p>
  <p ${s("all person")}>${btn("Show older")}</p>
</div>`,
  notes: [
    { t: "Filters on one line", d: "Same three filters as today, without labels above them because each starts with a readable default. Pressing a person’s name adds a removable chip, as in lists." },
    { t: "Sentences, grouped by day", d: "Today’s table repeats the date to the second on every row. Here the day is a heading and the row has the time; the full timestamp is in the time element and in its tooltip. The record is named by its title, which needs the read grant, and otherwise by its number.", need: "resolve record labels for one page of entries in a single scoped query per resource." },
    { t: "How it happened is always stated", d: "In a form, from a review in Chat, through a connection, by a recipe, by a background job. For two-person operations the approver is named. A refused change says “tried to” and gives the reason." },
    { t: "Say what is not kept", d: "People look for old values here. The page says why there are none, and the record’s Undo is the way back where one exists." },
  ],
};
