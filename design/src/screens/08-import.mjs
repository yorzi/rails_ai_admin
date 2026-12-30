import { top, btn, only, pin, field, state, slip, facts } from "../shell.mjs";
const states = [["upload", "1 Choose a file"], ["check", "2 Check"], ["suggested", "2 Check, AI suggested columns"], ["ready", "2 Check, ready"], ["running", "3 Running in the background"], ["finished", "3 Finished, some rows failed"]];
const s = only(states);
const steps = (now) => `<ol class="raa-steps" aria-label="Progress">${["Choose a file", "Check columns and rows", "Create"].map((l, i) => `<li${i === now ? ' aria-current="step"' : i < now ? ' class="is-done"' : ""}>${l}</li>`).join("")}</ol>`;
const cols = [["Title", "Release notes, Quotes, commas and “escapes”"], ["Views", "12, 3, many"], ["Contact", "releases@example.test"], ["Website", "https://example.test/releases"], ["Opens at", "10:00"]];
const opts = (cur) => ["Leave out", "Title", "Views", "Contact", "Website", "Opens at", "Body", "Settings"].map((o) => `<option${o === cur ? " selected" : ""}>${o}</option>`).join("");
const cells = (r) => r.map((v, i) => `<td${i === 1 ? ' class="is-num"' : ""}>${v || '<span class="raa-muted">Empty</span>'}</td>`).join("");
const headRow = `<thead><tr><th scope="col" class="is-num is-fit">Row</th><th scope="col">Title</th><th scope="col" class="is-num">Views</th><th scope="col">Contact</th><th scope="col">Website</th><th scope="col">Opens at</th><th scope="col" class="is-fit">Import</th></tr></thead>`;
const bad = (ready) => `<tr><th scope="row" class="is-num">4</th><td>Imported: Bad views</td><td class="is-num"><strong class="raa-req">many</strong><br><span class="raa-meta">Must be a whole number</span></td><td><span class="raa-muted">Empty</span></td><td><span class="raa-muted">Empty</span></td><td><span class="raa-muted">Empty</span></td><td><label class="raa-tick"><input type="checkbox"${ready ? "" : " checked"} aria-label="Import row 4"></label></td></tr>`;
const table = (ready) => `<div class="raa-tablebox" role="region" aria-label="Rows to import" tabindex="0"><table class="raa-table is-included"><caption>3 rows in articles-import.csv ${pin(4)}</caption>${headRow}<tbody>
<tr><th scope="row" class="is-num">2</th>${cells(["Imported: Release notes", "12", "releases@example.test", "https://example.test/releases", "10:00"])}<td><label class="raa-tick"><input type="checkbox" checked aria-label="Import row 2"></label></td></tr>
<tr><th scope="row" class="is-num">3</th>${cells(["Imported: Quotes, commas and “escapes”", "3", "", "https://example.test/csv", ""])}<td><label class="raa-tick"><input type="checkbox" checked aria-label="Import row 3"></label></td></tr>${bad(ready)}</tbody></table></div>`;
export default {
  file: "08-import.html", title: "CSV import", nav: "articles", who: "Admin", states,
  purpose: "Three steps with one decision each. Rows appear as a table with the resource’s own columns, so an error sits in the cell that caused it instead of in a sentence of joined values.",
  replaces: ["imports/new", "imports/show", "surfaces/_import_preview"],
  main: `${top({ crumb: `<a href="#">Articles</a>`, title: "Import articles" })}
<div class="raa-body">
  <div ${s("upload")}>${steps(0)}</div><div ${s("check suggested ready")}>${steps(1)}</div><div ${s("running finished")}>${steps(2)}</div>
  <form class="raa-stack" ${s("upload")}>
    ${field("csv", "CSV file", `<div class="raa-file"><input id="csv" type="file" accept=".csv,text/csv"></div>`, { help: "UTF-8, with a header row. Up to 500 rows and 2 MB." })}
    <div class="raa-actions">${btn("Check the file", { go: "check" })}${btn("Download a template", { quiet: true, href: "#" })} ${pin(1)}</div>
    <p class="raa-meta raa-prose">Columns you can fill: Title, Views, Contact, Website, Opens at, Body, Settings. Checking a file creates nothing.</p>
  </form>
  <div class="raa-stack" ${s("check suggested ready")}>
    <section class="raa-section" aria-labelledby="map"><div class="raa-section-head"><h2 id="map">Columns ${pin(2)}</h2><span ${s("check ready")}>${btn("Suggest matches with AI", { quiet: true, small: true, go: "suggested" })}</span></div>
      <div class="raa-notice is-proposed" role="status" ${s("suggested")}><p><strong>5 suggested matches, not applied.</strong> Check the selections, then update the preview. Only column headers and field names were sent to the provider. ${pin(3)}</p></div>
      <table class="raa-table is-plain is-short"><caption class="raa-vh">Match CSV columns to fields</caption><thead><tr><th scope="col">In your file</th><th scope="col">Goes to</th></tr></thead><tbody>${cols.map(([c, e], i) => `<tr><th scope="row">${c}<p class="raa-meta">${e}</p></th><td><div class="raa-field raa-map"><span ${s("check ready")}><select aria-label="Field for the column ${c}">${opts(c)}</select></span><span class="is-pencil" ${s("suggested")}><select aria-label="Suggested field for the column ${c}">${opts(c)}</select></span></div></td></tr>`).join("")}</tbody></table></section>
    <section class="raa-filterbox" aria-label="Duplicates"><div><label for="dup">Look for duplicates by</label><select id="dup"><option>Do not check</option><option>Title</option><option>Contact</option></select></div><div><label for="dupa">If one exists</label><select id="dupa"><option>Skip the row</option><option>Create it anyway</option></select></div></section>
    <div ${s("check suggested")}>${table(false)}</div><div ${s("ready")}>${table(true)}</div>
  </div>
  <section class="raa-stack is-tight" ${s("running")}><div class="raa-title"><h2>Creating 125 articles</h2>${state("running", "Running")}</div><progress max="125" value="84" aria-label="84 of 125 rows done"></progress><p class="raa-num"><strong>84 created.</strong> 41 waiting, none failed. You can leave this page; progress is also in <a href="06-reviews.html#state=running">Reviews</a>.</p><div class="raa-actions">${btn("Stop the remaining 41", { danger: true })}</div></section>
  <section class="raa-stack" ${s("finished")}>${slip({ kind: "recorded", label: "Recorded 14:05 by you", title: "123 of 125 articles created", body: `<p>2 rows failed. Fix them in the file below and import that file, or retry them as they are.</p>`, foot: `${btn("Open articles", { href: "#" })}${btn("Download the 2 failed rows", {})}${btn("Retry 2 rows", { quiet: true })}` })}
    <table class="raa-table is-plain"><caption>Why rows failed ${pin(6)}</caption><thead><tr><th scope="col" class="is-num is-fit">Row</th><th scope="col">Reason</th></tr></thead><tbody><tr><th scope="row" class="is-num">17</th><td>Title is required <span class="raa-code">VALIDATION_FAILED</span></td></tr><tr><th scope="row" class="is-num">88</th><td>Took too long and was stopped <span class="raa-code">TIMEOUT</span></td></tr></tbody></table></section>
</div>
<form class="raa-decide" aria-label="Decision" ${s("check suggested ready")}>
  <p class="raa-meta" id="why"><span ${s("check")}><strong>2 of 3 rows are ready.</strong> Untick row 4, or correct it in the file and check the file again. ${pin(5)}</span><span ${s("suggested")}><strong>Matches changed.</strong> Update the preview to check the rows with them.</span><span ${s("ready")}><strong>2 of 3 rows will be imported.</strong> Row 4 is left out.</span></p>
  ${btn("Cancel", { quiet: true, href: "#" })}${btn("Update preview", { go: "ready", attrs: s("check suggested") })}
  ${btn("Create 2 articles", { commit: true, disabled: true, attrs: `aria-describedby="why" ${s("check suggested")}` })}${btn("Create 2 articles", { commit: true, go: "finished", attrs: s("ready") })}
</form>`,
  notes: [
    { t: "One way forward", d: "Check file and Review CSV import merge into one step, because the review already includes the check. The template link stays beside it." },
    { t: "Matching is a table", d: "File column with real examples, then the target field. Five columns take 335px, against 621px today. A column left out is dimmed and says so." },
    { t: "AI help is second to the person’s own work", d: "Today the AI button is the first filled button on the page, and pressing it looks required. It becomes a quiet action. Suggestions are pencil: dashed selects, applied only by Update preview. The notice states exactly what left the server." },
    { t: "Errors live in their cell", d: "Row, column, value, reason. Import is a tick to include, not a tick to exclude, so the row state reads the same as in every other table. Rows with problems sort first when there are more than 25. Cells that start with a formula character are marked." },
    { t: "The final button is always there and says why it waits", d: "Today it is missing until every selected row is valid, with no explanation. Here it is disabled, described by the sentence next to it, and that sentence names the row and the two ways to fix it." },
    { t: "Finish with the file that needs work", d: "The failed rows download as a CSV with a reason column, ready to correct and import again. Batches over 100 rows run in the background and appear in Reviews; smaller ones finish on this page." },
  ],
};
