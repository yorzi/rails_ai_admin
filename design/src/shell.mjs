// Shared pieces of every screen: the product shell, small components and the review harness.
// Each helper returns an HTML string. No helper writes a style attribute (the engine's CSP blocks them).

// Icon paths: the eleven existing glyphs from NavigationHelper, plus five in the same drawing style.
const ICONS = {
  users: ["M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8Z", "M2 21v-3a6 6 0 0 1 12 0v3M17 4a4 4 0 0 1 0 8M18 15a5 5 0 0 1 4 5v1"],
  bag: ["M4 7h16l1 14H3L4 7ZM8 8V6a4 4 0 0 1 8 0v2"],
  document: ["M5 2h9l5 5v15H5V2ZM14 2v6h5M8 12h8M8 16h8"],
  grid: ["M3 3h7v7H3V3Zm11 0h7v7h-7V3ZM3 14h7v7H3v-7Zm11 0h7v7h-7v-7Z"],
  overview: ["M3 11 12 3l9 8M5 9.5V21h5v-6h4v6h5V9.5"],
  assistant: ["M4 4h16v12H9l-5 4V4Z", "M8 8.5h8M8 12h5"],
  reviews: ["M4 4h16v16H4V4Z", "m8 12 3 3 5-6"],
  activity: ["M12 21a9 9 0 1 0-8.5-6M3 20v-5h5", "M12 7v5l3 2"],
  connections: ["M9 3v5M15 3v5M6 8h12v3a6 6 0 0 1-12 0V8ZM12 17v4"],
  search: ["M10.5 17a6.5 6.5 0 1 0 0-13 6.5 6.5 0 0 0 0 13ZM15.5 15.5 21 21"],
  menu: ["M4 7h16M4 12h16M4 17h16"],
  chevron: ["m8 10 4 4 4-4"],
};
export const icon = (name) => `<svg class="raa-i" viewBox="0 0 24 24" aria-hidden="true" focusable="false">${ICONS[name].map((d) => `<path d="${d}"/>`).join("")}</svg>`;
const MARK = `<svg class="raa-mark" viewBox="0 0 16 16" aria-hidden="true" focusable="false" fill="currentColor"><path d="M3 0h4v7H0V3a3 3 0 0 1 3-3Zm6 0h4a3 3 0 0 1 3 3v4H9V0ZM0 9h7v7H3a3 3 0 0 1-3-3V9Zm9 0h7v4a3 3 0 0 1-3 3H9V9Z"/></svg>`;

export const esc = (text) => String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
export const pin = (n) => `<a class="kit-pin" href="#note-${n}" title="Design note ${n}">${n}</a>`;
export const state = (tone, text) => `<span class="raa-state" data-tone="${tone}">${text}</span>`;
export const tag = (text) => `<span class="raa-tag">${text}</span>`;
export const change = (before, after) => `<span class="raa-change"><span class="raa-vh">from </span><span class="raa-was">${before}</span><span class="raa-arrow" aria-hidden="true">→</span><span class="raa-vh"> to </span><span class="raa-new">${after}</span></span>`;
export const facts = (rows, cls = "") => `<dl class="raa-facts ${cls}">${rows.map(([k, v]) => `<dt>${k}</dt><dd>${v}</dd>`).join("")}</dl>`;
export const btn = (text, { commit, danger, quiet, small, go, href, disabled, type = "button", attrs = "" } = {}) => {
  const cls = ["raa-btn", commit && "is-commit", danger && "is-danger", quiet && "is-quiet", small && "is-small"].filter(Boolean).join(" ");
  if (href) return `<a class="${cls}" href="${href}"${go ? ` data-go="${go}"` : ""} ${attrs}>${text}</a>`;
  return `<button class="${cls}" type="${type}"${go ? ` data-go="${go}"` : ""}${disabled ? " disabled" : ""} ${attrs}>${text}</button>`;
};
// One anatomy for every change: what state it is in, what it changes, who decides, what happens next.
export const slip = ({ kind = "proposed", label, meta = "", title, level = 2, body, foot = "", attrs = "" }) => {
  const cls = { proposed: "", recorded: "is-recorded", void: "is-void", stopped: "is-stopped" }[kind];
  const tone = { proposed: "proposed", recorded: "recorded", void: "closed", stopped: "failed" }[kind];
  return `<section class="raa-slip ${cls}" ${attrs}>
  <header class="raa-slip-head">${state(tone, label)}${meta ? `<span class="raa-meta">${meta}</span>` : ""}</header>
  <div class="raa-slip-main">${title ? `<h${level}>${title}</h${level}>` : ""}${body}</div>
  ${foot ? `<footer class="raa-slip-foot">${foot}</footer>` : ""}
</section>`;
};
export const menu = (label, items, { start, small, quiet } = {}) => `<details class="raa-menu"><summary class="raa-btn${small ? " is-small" : ""}${quiet ? " is-quiet" : ""}">${label}</summary><div class="raa-pop${start ? " is-start" : ""}">${items}</div></details>`;
export const field = (id, label, control, { help, error, required, cls = "", note } = {}) => `<div class="raa-field ${cls}"><label for="${id}">${label}${required ? ' <span class="raa-req" aria-hidden="true">*</span>' : ""}</label>${control}${note ? `<p class="is-note" id="${id}-note">${note}</p>` : ""}${help ? `<p class="raa-meta" id="${id}-help">${help}</p>` : ""}${error ? `<p class="is-error" id="${id}-error">${error}</p>` : ""}</div>`;

// Tables that stack on a phone lose their implicit roles there, so the roles are written out.
export const stacked = (table) => table.replace("<table ", '<table role="table" ').replace(/<(thead|tbody)>/g, '<$1 role="rowgroup">').replace(/<tr>/g, '<tr role="row">').replace(/<th scope="col"/g, '<th role="columnheader" scope="col"').replace(/<th scope="row"/g, '<th role="rowheader" scope="row"').replace(/<td(?=[ >])/g, '<td role="cell"');
// Show an element only in the named states. The first state is what the page shows without script.
export const only = (states) => (names) => `data-in="${names}"${names.split(" ").includes(states[0][0]) ? "" : " hidden"}`;

const link = (href, glyph, label, current, extra = "") => `<li><a href="${href}"${current ? ' aria-current="page"' : ""}>${icon(glyph)}<span>${label}</span>${extra}</a></li>`;
const count = (n) => `<span class="raa-count"><span class="raa-vh">, </span>${n}<span class="raa-vh"> waiting for you</span></span>`;

const rail = ({ nav, who }) => {
  const staff = who !== "Viewer";
  const waiting = who === "Reviewer" ? count(2) : "";
  return `<div class="raa-rail" id="raa-rail">
  <div class="raa-brand"><a href="01-overview.html">${MARK}<span>Rails AI Admin</span></a><span class="raa-env">Demo</span><a class="raa-rail-close" href="#" aria-label="Close menu">×</a></div>
  <form class="raa-find" role="search" action="15-search.html"><label class="raa-vh" for="raa-find">Search all records</label>${icon("search")}<input id="raa-find" name="q" type="search" maxlength="200" placeholder="Search records"><kbd aria-hidden="true">/</kbd></form>
  <nav class="raa-nav" aria-label="Admin">
    <ul>${link("01-overview.html", "overview", "Overview", nav === "overview")}${staff ? link("06-reviews.html", "reviews", "Reviews", nav === "reviews", waiting) : ""}</ul>
    <div role="group" aria-labelledby="nav-content"><h2 id="nav-content">Content</h2><ul>${link("#", "document", "Articles", nav === "articles")}${link("#", "grid", "Tags")}${link("#", "grid", "Summaries")}</ul></div>
    <div role="group" aria-labelledby="nav-people"><h2 id="nav-people">People</h2><ul>${link("#", "users", "Customers", nav === "customers")}</ul></div>
    <div role="group" aria-labelledby="nav-commerce"><h2 id="nav-commerce">Commerce</h2><ul>${link("02-list.html", "bag", "Orders", nav === "orders")}</ul></div>
    ${staff ? `<div role="group" aria-labelledby="nav-tools"><h2 id="nav-tools">Tools</h2><ul>${link("11-assistant.html", "assistant", "Assistant", nav === "assistant")}${link("12-activity.html", "activity", "Activity", nav === "activity")}${link("13-connections.html", "connections", "Connections", nav === "connections")}</ul></div>` : ""}
  </nav>
  <details class="raa-account raa-menu-up"><summary><span><strong>${who}</strong>${who.toLowerCase()}@example.test</span>${icon("chevron")}</summary>${btn("Sign out", { small: true })}</details>
</div>`;
};
const phonebar = `<div class="raa-phonebar"><div class="raa-brand"><a href="01-overview.html">${MARK}<span>Rails AI Admin</span></a><span class="raa-env">Demo</span></div><a href="15-search.html" aria-label="Search all records">${icon("search")}</a></div>`;
const tabbar = ({ nav, who }) => {
  const item = (href, glyph, label, on, extra = "") => `<a href="${href}"${on ? ' aria-current="page"' : ""}>${icon(glyph)}<span>${label}</span>${extra}</a>`;
  const staff = who !== "Viewer";
  return `<nav class="raa-tabbar" aria-label="Main">${item("01-overview.html", "overview", "Overview", nav === "overview")}${staff ? item("06-reviews.html", "reviews", "Reviews", nav === "reviews", who === "Reviewer" ? count(2) : "") : ""}${staff ? item("11-assistant.html", "assistant", "Assistant", nav === "assistant") : ""}${item("#raa-rail", "menu", "Menu", false)}</nav>`;
};

export const top = ({ crumb = "", title, beside = "", actions = "" }) => `<header class="raa-top">${crumb ? `<nav class="raa-crumb" aria-label="Breadcrumb">${crumb}</nav>` : ""}<div class="raa-title"><h1>${title}</h1>${beside}</div>${actions ? `<div class="raa-actions">${actions}</div>` : ""}</header>`;

const head = (title, base, body) => `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>${esc(title)}</title>
<link rel="stylesheet" href="${base}assets/tokens.css">
<link rel="stylesheet" href="${base}assets/raa.css">
<link rel="stylesheet" href="${base}assets/kit.css">
<script src="${base}assets/kit.js" defer></script>
</head>
${body}
</html>
`;
export const document = head;

const kitTheme = `<label>Theme <select id="kit-theme"><option value="auto">System</option><option value="light">Light</option><option value="dark">Dark</option></select></label>`;
export const kitbar = ({ base, title, states, prev, next, notes }) => `<div class="kit-bar" role="region" aria-label="Design review tools"><a href="${base}index.html">All screens</a><strong>${title}</strong>${states?.length > 1 ? `<label>State <select id="kit-state">${states.map(([k, l]) => `<option value="${k}">${l}</option>`).join("")}</select></label>` : ""}<span class="kit-end">${notes ? `<label><input type="checkbox" id="kit-pins" checked> Pins</label><a href="#design-notes">Notes (${notes})</a>` : ""}${kitTheme}${prev ? `<a href="${prev}">Previous</a>` : ""}${next ? `<a href="${next}">Next</a>` : ""}</span></div>`;

const noteList = (screen) => `<section class="kit-notes" id="design-notes" aria-label="Design notes">
<h2>${screen.title}: design notes</h2>
<p>${screen.purpose}</p>
<ol>${screen.notes.map((n, i) => `<li id="note-${i + 1}"><span class="kit-pin">${i + 1}</span><div><h3>${n.t}</h3><p>${n.d}</p>${n.need ? `<p class="kit-need">Needs backend work: ${n.need}</p>` : ""}</div></li>`).join("")}</ol>
<dl><dt>Replaces</dt><dd>${screen.replaces.map((r) => `<code>${r}</code>`).join(", ")}</dd><dt>States</dt><dd>${screen.states.map(([, l]) => l).join(", ")}</dd></dl>
</section>`;

export const screenPage = (screen, { prev, next }) => head(`${screen.title} · Rails AI Admin redesign`, "../", `<body data-states="${esc(JSON.stringify(screen.states))}" data-state="${screen.states[0][0]}">
${kitbar({ base: "../", title: screen.title, states: screen.states, prev, next, notes: screen.notes.length })}
<div class="raa">
${screen.bare ? screen.main : `<a class="raa-skip" href="#raa-main">Skip to content</a>
${phonebar}
<div class="raa-shell"${screen.panelIn ? ` data-panel-in="${screen.panelIn}"` : ""}>
${rail(screen)}
<main class="raa-sheet" id="raa-main" tabindex="-1">
${screen.main}
</main>
${screen.panel || ""}
</div>
${tabbar(screen)}`}
</div>
${noteList(screen)}
</body>`);
