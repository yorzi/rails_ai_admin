import { top, tag, btn, only, pin, facts, field } from "../shell.mjs";
const states = [["clean", "Unchanged"], ["changed", "Two unsaved changes"], ["errors", "Not saved: errors"], ["conflict", "Changed by someone else"], ["session", "Signed out while editing"]];
const s = only(states);
export default {
  file: "04-form.html", title: "Record form", nav: "orders", who: "Admin", states,
  purpose: "Create and edit share this page. Tabs become a section index, so every field and every error is on the page at once. Unsaved values are in pencil, like any other change that nobody has confirmed.",
  replaces: ["resources/form", "resources/new", "resources/edit", "resources/_errors", "resources/_recovery", "shared/_input_fields", "fields/_row", "fields/_reference_picker"],
  main: `${top({ crumb: `<a href="02-list.html">Orders</a><span aria-hidden="true">/</span><a href="03-record.html">ORD-0024</a>`, title: "Edit ORD-0024", beside: tag("Draft") })}
<form class="raa-body" novalidate aria-label="Edit ORD-0024">
  <section class="raa-notice is-error is-block" role="alert" tabindex="-1" ${s("errors")}><h2>Changes were not saved</h2><p>Two values need attention. Everything you typed is still here. ${pin(4)}</p><ul><li><a href="#o-total">Total must have at most 2 decimal places</a></li><li><a href="#o-date">Delivery on is not a valid date</a></li></ul></section>
  <section class="raa-notice is-error is-block" role="alert" ${s("conflict")}><h2>This order changed after you opened it</h2><p>Reviewer changed Delivery on at 13:58. To avoid overwriting that, this form cannot be saved. Your two changes are listed below so you can enter them again. ${pin(5)}</p>${facts([["Total", "320.88 → 345.00"], ["Delivery on", "25 Dec 2026 → 2 Jan 2027"]], "is-tight")}<div class="raa-actions">${btn("Open a fresh form", { go: "clean" })}${btn("See what changed", { quiet: true, href: "12-activity.html#state=record" })}</div></section>
  <section class="raa-notice is-block" role="status" ${s("session")}><h2>You are signed out</h2><p>Your unsaved input is still in this tab. Sign in in another tab, then come back and continue. Nothing is sent until you save. ${pin(6)}</p><div class="raa-actions">${btn("Sign in in another tab")}${btn("Continue here", { go: "changed" })}</div></section>
  <div class="raa-formgrid">
    <nav class="raa-index" aria-label="Form sections"><a href="#p1" aria-current="true">Commercial details <span class="raa-req" ${s("errors")}>1 error</span></a><a href="#p2">Schedule <span class="raa-req" ${s("errors")}>1 error</span></a><a href="#p3">Context</a> ${pin(1)}</nav>
    <div>
      <section class="raa-formpart" id="p1" aria-labelledby="p1h"><h2 id="p1h">Commercial details</h2><p class="raa-meta">Fields marked <span aria-hidden="true" class="raa-req">*</span><span class="raa-vh">with an asterisk</span> are required.</p>
        ${field("o-num", "Number", `<input id="o-num" value="ORD-0024" maxlength="32" required>`, { required: true })}
        ${field("o-cust", "Customer", `<select id="o-cust"><option>Ada Lovelace</option><option>Grace Hopper</option><option>Zoë Müller</option></select>`, { help: `Choose a customer in this account. ${pin(3)}` })}
        <div ${s("clean")}>${field("o-total0", "Total", `<input id="o-total0" value="320.88" inputmode="decimal" required>`, { required: true, cls: "is-short", help: "An exact amount of zero or more, with at most two decimals." })}</div>
        <div ${s("changed conflict session")}>${field("o-total1", "Total", `<input id="o-total1" value="345.00" inputmode="decimal" aria-describedby="o-total1-note">`, { required: true, cls: "is-short is-changed", note: `Was 320.88 ${pin(2)}`, help: "An exact amount of zero or more, with at most two decimals." })}</div>
        <div ${s("errors")}>${field("o-total", "Total", `<input id="o-total" value="345.005" inputmode="decimal" aria-invalid="true" aria-describedby="o-total-error">`, { required: true, cls: "is-short", help: "An exact amount of zero or more, with at most two decimals.", error: "Must have at most 2 decimal places." })}</div>
      </section>
      <section class="raa-formpart" id="p2" aria-labelledby="p2h"><h2 id="p2h">Schedule</h2>
        <div ${s("clean")}>${field("o-date0", "Delivery on", `<input id="o-date0" type="date" value="2026-12-25">`, { cls: "is-short" })}</div>
        <div ${s("changed conflict session")}>${field("o-date1", "Delivery on", `<input id="o-date1" type="date" value="2027-01-02" aria-describedby="o-date1-note">`, { cls: "is-short is-changed", note: "Was 25 Dec 2026" })}</div>
        <div ${s("errors")}>${field("o-date", "Delivery on", `<input id="o-date" type="date" aria-invalid="true" aria-describedby="o-date-error">`, { cls: "is-short", error: "Is not a valid date." })}</div>
        <div class="raa-field"><label class="raa-check"><input type="checkbox" checked> Expedited</label></div>
      </section>
      <section class="raa-formpart" id="p3" aria-labelledby="p3h"><h2 id="p3h">Context</h2><p class="raa-meta">For reference. These values are set by the system or by an operation.</p>${facts([["State", tag("Draft")], ["Review note", `<span class="raa-muted">Not set</span>`], ["Reviewed at", `<span class="raa-muted">Not set</span>`], ["Review summary", "ORD-0024 · draft · 320.88"]])}</section>
    </div>
  </div>
  <div class="raa-decide">
    <p class="raa-meta" role="status"><span ${s("clean")}>No changes yet.</span><span ${s("changed session")}><strong>2 unsaved changes:</strong> Total, Delivery on</span><span ${s("errors")}><strong>Not saved.</strong> 2 values need attention.</span><span ${s("conflict")}><strong>This form is out of date.</strong> Open a fresh form to continue.</span> ${pin(7)}</p>
    ${btn("Cancel", { quiet: true, href: "03-record.html" })}<span ${s("clean changed errors")}>${btn("Save changes", { commit: true, type: "submit" })}</span><span ${s("conflict session")}>${btn("Save changes", { disabled: true })}</span>
  </div>
</form>`,
  notes: [
    { t: "Sections instead of tabs", d: "Tab labels the host already declares become an index that stays in view and jumps to its section. A person can scan the whole form, search in the page, and see which section has an error. Without script these are plain anchors, which is today’s fallback. Forms with one section have no index." },
    { t: "Unsaved is pencil", d: "A changed field gets the dashed edge and a line with the saved value. The same marks are used for proposals, so “dashed means not saved” is learned once. Works with script; without it the field simply looks normal." },
    { t: "Reference fields", d: "Few choices: a select, as here. Many choices: the search field with results as a list, and the chosen record as a chip with a clear button. The raw ID field remains only without script." },
    { t: "Error summary, then the field", d: "The summary takes focus and links to each field. The message is repeated under the field. Input is never cleared, except passwords and files, and the field then says it must be entered again." },
    { t: "Conflict keeps the person’s work", d: "The version check still refuses to overwrite. New here: who changed what, and the list of values the person typed, so nothing has to be remembered.", need: "name the changed fields and actor from the latest history entry, if the viewer has the history grant. Otherwise say only that it changed." },
    { t: "Session recovery in plain steps", d: "Same mechanism as today: input stays in the tab’s memory, resume needs the same user and tenant, and saving is always a separate press." },
    { t: "The bar says what Save will do", d: "It stays at the bottom of the window and lists changed fields by name. Leaving with unsaved changes still asks first. Save is not disabled while the form is unchanged, because a disabled button gives no reason." },
  ],
};
