import { top, btn, only, pin, icon } from "../shell.mjs";
const states = [["results", "Results"], ["none", "No match"], ["start", "Before searching"]];
const s = only(states);
const box = (id, v) => `<form class="raa-query" role="search"><div class="raa-find"><label class="raa-vh" for="${id}">Search all records</label>${icon("search")}<input id="${id}" type="search" value="${v}" maxlength="200"></div>${btn("Search", { type: "submit" })}</form>`;
export default {
  file: "15-search.html", title: "Search", nav: "", who: "Admin", states,
  purpose: "Search across every resource that allows it, opened with / from any page. Results name the resource first, because the same word can match a customer and an article.",
  replaces: ["search/index", "references/search (JSON)"],
  main: `${top({ title: "Search" })}
<div class="raa-body is-narrow"><div ${s("results")}>${box("q1", "upgrading")}</div><div ${s("none")}>${box("q2", "upgrdaing")}</div><div ${s("start")}>${box("q3", "")}</div>
  <p class="raa-meta" role="status"><span ${s("results")}>4 matches in Articles. Customers, Orders, Summaries and Tags have none. ${pin(1)}</span><span ${s("none")}>Nothing matches “upgrdaing”.</span></p>
  <section class="raa-section" ${s("results")}><div class="raa-section-head"><h2>Articles</h2><a href="#">Open these in the list</a></div><ul class="raa-rows"><li><div class="is-main"><a href="#">Article 2: <mark>Upgrading</mark></a><span class="raa-meta">Title</span></div></li><li><div class="is-main"><a href="#">Article 7: <mark>Upgrading</mark></a><span class="raa-meta">Title</span></div></li><li><div class="is-main"><a href="#">Article 12: <mark>Upgrading</mark></a><span class="raa-meta">Title</span></div></li><li><div class="is-main"><a href="#">Article 17: <mark>Upgrading</mark></a><span class="raa-meta">Title</span></div></li></ul></section>
  <div class="raa-empty" ${s("none")}><p>Search looks at names and numbers you may search, and some fields match only from their first letter. Check the spelling, or describe what you are looking for. ${pin(2)}</p>${btn("Ask the assistant", { href: "11-assistant.html" })}</div>
  <p class="raa-muted" ${s("start")}>Searches Articles, Customers, Orders, Summaries and Tags. ${pin(3)}</p></div>`,
  notes: [
    { t: "Say where it looked", d: "The status line names resources without a match, so silence is not mistaken for a missing permission. Matches are marked in the title.", need: "none for the list. Highlighting needs the matched field’s name, which the query already knows." },
    { t: "Help after no result", d: "Prefix-only fields are a common reason for finding nothing. The page says so instead of repeating the query. The assistant link appears only where it is enabled." },
    { t: "Script adds suggestions, not a different page", d: "With script, typing in the rail’s box lists up to 5 records per resource and pages by name, moved through with the arrow keys. Enter without a choice opens this page, which also works without script." },
  ],
};
