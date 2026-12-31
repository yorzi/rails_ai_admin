import { top, btn, only, pin } from "../shell.mjs";
const states = [["list", "Deleted articles"], ["restored", "One restored"], ["empty", "Nothing deleted"]];
const s = only(states);
const row = (t, w, by, extra = "") => `<tr ${extra}><th scope="row">${t}</th><td>${w}</td><td>${by}</td><td>${btn("Restore", { small: true, go: "restored", attrs: `aria-label="Restore ${t}"` })}</td></tr>`;
export default {
  file: "17-deleted.html", title: "Deleted records", nav: "articles", who: "Admin", states,
  purpose: "Where soft-deleted records wait. Restoring is one press, because it changes nothing that cannot be reversed.",
  replaces: ["deleted_records/index"],
  main: `${top({ crumb: `<a href="#">Articles</a>`, title: "Deleted articles" })}
<div class="raa-body"><p class="raa-muted raa-prose" ${s("list restored")}>Deleted articles are hidden everywhere else. Restoring one puts it back in the list.</p>
  <div class="raa-notice" role="status" ${s("restored")}><p><strong>Article 10: Search is back in the list.</strong></p>${btn("Open it", { small: true, href: "#" })}</div>
  <div class="raa-tablebox" role="region" aria-label="Deleted articles" tabindex="0" ${s("list restored")}><table class="raa-table"><caption class="raa-vh">Deleted articles</caption><thead><tr><th scope="col">Article</th><th scope="col">Deleted</th><th scope="col">By ${pin(1)}</th><th scope="col" class="is-fit"><span class="raa-vh">Actions</span></th></tr></thead><tbody>${row("Article 9: Uploads", "Today 14:01", "Admin")}${row("Article 10: Search", "Today 14:01", "Admin", s("list"))}</tbody></table></div>
  <div class="raa-empty" ${s("empty")}><h2>Nothing has been deleted</h2><p>Deleted articles appear here and can be restored.</p></div></div>`,
  notes: [{ t: "Say who deleted it", d: "The first question about a missing record. Shown only with the history grant.", need: "latest destroy event per listed record, one query for the page." }],
};
