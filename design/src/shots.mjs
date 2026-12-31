// node src/shots.mjs: refreshes shots/after. Needs Playwright.
import { createRequire } from "node:module";
import { readdirSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
const { chromium } = createRequire(import.meta.url)("playwright");
import { thumbs } from "./docs.mjs";
const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const more = [["02-list", "selected"], ["02-list", "filtered"], ["03-record", "proposed"], ["03-record", "recorded"], ["04-form", "errors"], ["06-reviews", "bulk"], ["06-reviews", "done"], ["08-import", "suggested"], ["11-assistant", "review"]];
const jobs = [
  ...readdirSync(join(root, "screens")).map((f) => f.replace(".html", "")).filter((f) => !thumbs[f]).map((f) => [f, "", "", 1280, 800]),
  ...Object.entries(thumbs).map(([f, s]) => [f, s, "", 1280, 800]),
  ...more.map(([f, s]) => [f, s, "", 1280, 800]),
  ...[["06-reviews", "single"], ["03-record", "recorded"]].map(([f, s]) => [f, s, "dark", 1280, 800]),
  ...[["01-overview", "waiting"], ["02-list", "drafts"], ["06-reviews", "single"], ["04-form", "changed"]].map(([f, s]) => [f, s, "phone", 390, 844]),
];
const browser = await chromium.launch();
await Promise.all(Array.from({ length: 6 }, async () => {
  const page = await browser.newPage();
  for (let job; (job = jobs.shift());) {
    const [f, s, kind, width, height] = job;
    await page.setViewportSize({ width, height });
    await page.goto(`${pathToFileURL(join(root, "screens", `${f}.html`)).href}?clean=1&theme=${kind === "dark" ? "dark" : "light"}${s && `&state=${s}`}`);
    await page.screenshot({ path: join(root, "shots/after", `${[f, s, kind].filter(Boolean).join("--")}.png`), fullPage: kind === "phone" && f === "06-reviews" });
  }
}));
await browser.close();
