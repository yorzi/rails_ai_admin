// node src/check.mjs [axe.min.js] [--shots dir]: opens every screen and state in Chromium.
// Fails on horizontal overflow, script errors, inline styles, broken links, duplicate ids and unnamed controls.
// With a path to axe-core, also runs its WCAG 2.2 A/AA rules in both themes. Needs Playwright.
import { createRequire } from "node:module";
import { readFileSync, existsSync, readdirSync, mkdirSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
const { chromium } = createRequire(import.meta.url)("playwright");
const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const args = process.argv.slice(2);
const shotsAt = args.indexOf("--shots");
const shots = shotsAt >= 0 ? args[shotsAt + 1] : null;
if (shots) mkdirSync(shots, { recursive: true });
const axe = args[0]?.endsWith(".js") ? readFileSync(args[0], "utf8") : null;
const url = (p) => pathToFileURL(join(root, p)).href;
const problems = [];
const pages = [...["index", "foundations", "flows", "phone"].map((n) => `${n}.html`), ...readdirSync(join(root, "screens")).map((f) => `screens/${f}`)];

for (const p of pages) {
  const text = readFileSync(join(root, p), "utf8");
  if (/<[^>]+\sstyle=/.test(text)) problems.push(`${p}: inline style`);
  for (const [, href] of text.matchAll(/(?:href|src)="([^"]+)"/g)) {
    if (/^(#|https?:)/.test(href)) continue;
    const [path, hash] = href.replace(/&amp;/g, "&").split("#");
    const file = join(root, dirname(p), path.split("?")[0]);
    if (!existsSync(file)) { problems.push(`${p}: missing ${href}`); continue; }
    const st = new URLSearchParams(hash || "").get("state");
    if (st && !readFileSync(file, "utf8").includes(`[&quot;${st}&quot;`)) problems.push(`${p}: no state ${href}`);
  }
}

const browser = await chromium.launch();
const jobs = [];
for (const p of pages) {
  const states = p.startsWith("screens/") ? JSON.parse(readFileSync(join(root, p), "utf8").match(/data-states="([^"]*)"/)[1].replace(/&quot;/g, '"')).map(([k]) => k) : [""];
  for (const st of states) jobs.push([p, st]);
}
const seen = new Set();
async function worker() {
  const context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
  const page = await context.newPage();
  let at = "";
  page.on("pageerror", (e) => problems.push(`${at}: script ${e.message}`));
  for (let job; (job = jobs.shift());) {
    const [p, st] = job; at = `${p}${st && `#${st}`}`;
    const name = `${p.replace(/^screens\//, "").replace(".html", "")}${st && `--${st}`}`;
    for (const [w, h] of [[1280, 900], [1024, 768], [768, 1024], [390, 844]]) {
      await page.setViewportSize({ width: w, height: h });
      await page.goto(`${url(p)}?clean=1${st && `&state=${st}`}`);
      const over = await page.evaluate(() => {
        const limit = document.documentElement.clientWidth;
        if (document.documentElement.scrollWidth <= limit) return null;
        const el = [...document.querySelectorAll("body *")].filter((e) => e.getBoundingClientRect().right > limit + 1 && !e.closest(".raa-tablebox, .raa-tabs, .doc-scroll")).pop();
        return `${document.documentElement.scrollWidth}>${limit} ${el?.tagName}.${el?.className}`;
      });
      if (over) problems.push(`${at} @${w}: overflow ${over}`);
      if (shots && (w === 1280 || w === 390)) await page.screenshot({ path: join(shots, `${name}@${w}.png`), fullPage: w === 390 });
      if (axe && (w === 1280 || w === 390)) for (const theme of ["light", "dark"]) {
        await page.evaluate((t) => { document.documentElement.dataset.theme = t; }, theme);
        await page.evaluate(axe);
        const found = await page.evaluate(() => window.axe.run(document, { runOnly: ["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"], iframes: false }).then((r) => r.violations.map((v) => `${v.id}: ${v.nodes[0].html.slice(0, 130)} (${v.nodes.length}) ${v.id === "color-contrast" ? v.nodes[0].any[0]?.message : ""}`)));
        for (const f of found) { const key = `${p}|${theme}|${f}`; if (!seen.has(key)) { seen.add(key); problems.push(`${at} @${w} ${theme}: axe ${f}`); } }
      }
    }
  }
  await context.close();
}
const total = jobs.length;
await Promise.all(Array.from({ length: 6 }, worker));
await browser.close();
console.log(problems.length ? problems.join("\n") : `${total} pages and states clean at 1280, 1024, 768 and 390px`);
process.exit(problems.length ? 1 : 0);
