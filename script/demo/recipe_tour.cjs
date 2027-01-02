// Run on a freshly seeded offline demo. This tour saves a report, approves awards, imports 125 articles, undoes an update and merges duplicates.
const assert = require("node:assert/strict");
const { resolve } = require("node:path");
const { chromium } = require("../../tmp/demo-browser/node_modules/playwright");

async function run() {
  const port = Number(process.argv[2] || 3917);
  assert(Number.isInteger(port) && port >= 1024 && port <= 65534);
  const base = `http://127.0.0.1:${port}`;
  const demo = port === 3917 ? "demo" : `demo-${port}`;
  const browser = await chromium.launch();
  try {
    const page = await browser.newPage();
    page.setDefaultTimeout(15000);
    const errors = [];
    page.on("pageerror", error => errors.push(error.message));
    const visit = async path => assert((await page.goto(base + path)).ok(), path);
    const button = name => page.getByRole("button", { name, exact: true });
    const heading = name => page.getByRole("heading", { name, exact: true });
    const signIn = async role => {
      await visit("/login");
      await button("Sign in as " + role).click();
      await heading("Overview").waitFor();
    };

    await signIn("Admin");
    const report = page.locator("section").filter({ has: heading("Orders by review state") });
    assert.equal(await report.locator(".raa-metric-value").innerText(), "45");
    assert.equal(await report.locator("tbody tr").count(), 3);

    await visit("/staff/assistant");
    await button("New conversation").click();
    await page.getByLabel("Message", { exact: true }).fill("sum orders total by state");
    await button("Send").click();
    const chart = page.locator(".raa-metric-card");
    await chart.locator("svg rect").first().waitFor();
    await chart.locator("summary").filter({ hasText: "Save report" }).click();
    await chart.getByLabel("Report name").fill("Order totals from chat");
    await chart.getByLabel("Pin to Overview").check();
    await chart.getByRole("button", { name: "Save report", exact: true }).click();
    await heading("Order totals from chat").waitFor();
    await visit("/staff");
    await heading("Order totals from chat").waitFor();

    await visit("/staff/tasks");
    await page.getByRole("link", { name: "Recipes", exact: true }).click();
    await heading("First customer award").waitFor();
    await heading("Daily order brief").waitFor();
    await heading("Customer duplicate check").waitFor();
    await Promise.all([
      page.waitForResponse(response => response.url().endsWith("/tasks/recipes/library") && response.ok()),
      button("Run for review").click()
    ]);
    await signIn("Reviewer");
    await visit("/staff/tasks");
    const proposal = page.getByRole("row").filter({ hasText: "Recipe run" }).getByRole("link").first();
    await proposal.click();
    await heading("Review and approve").waitFor();
    await button("Approve and execute").click();
    await page.getByText("Succeeded", { exact: true }).first().waitFor();

    await signIn("Admin");
    await visit("/staff/articles/imports/new");
    await page.getByLabel("CSV file", { exact: true }).setInputFiles(resolve(__dirname, "../../tmp", demo, "articles-batch.csv"));
    await button("Review CSV import").click();
    await button("Confirm creation of 125 records").click();
    const refresh = page.getByRole("link", { name: "Refresh progress" });
    await refresh.waitFor();
    const done = page.getByText("Created 125 of 125 records.", { exact: true });
    const deadline = Date.now() + 30000;
    while (!(await done.count()) && Date.now() < deadline) {
      await page.waitForTimeout(300);
      await page.reload();
    }
    assert.equal(await done.count(), 1, "The background worker must finish the admitted batch");
    await page.getByRole("main").getByRole("link", { name: "Tasks and approvals", exact: true }).click();
    await page.getByText("Succeeded", { exact: true }).first().waitFor();

    // Separate approval: the proposer saves a request; the reviewer applies it.
    await visit("/staff/customers/3/operations/reviewed_award");
    await page.getByLabel("Amount").fill("15");
    await button("Review operation").click();
    await page.getByText("Follow this proposal in Tasks").waitFor();
    await signIn("Reviewer");
    await visit("/staff/tasks");
    await page.getByRole("link", { name: "Request a reviewed points award — Customer #3", exact: true }).click();
    await button("Approve and execute").click();
    await page.getByText("Approval recorded.").waitFor();

    // A quality rule finds duplicates; the merge keeps one record after a second person approves it.
    const openRule = async (path, rule) => {
      await visit(path);
      await page.locator("summary").getByText("List tools", { exact: true }).click();
      await page.getByRole("link", { name: "Data quality", exact: true }).click();
      await page.getByRole("link", { name: rule }).click();
      await heading(rule).waitFor();
    };
    await signIn("Admin");
    await openRule("/staff/orders", "Orders missing a delivery date");
    assert.equal(await page.getByText("Missing value", { exact: true }).count(), 7);
    await openRule("/staff/customers", "Active customers with the same name");
    await page.getByRole("link", { name: "Keep this record" }).first().click();
    await page.getByRole("table", { name: "Compare records", exact: true }).waitFor();
    await button("Preview merge").click();
    await page.getByText("Follow this proposal in Tasks").waitFor();
    await signIn("Reviewer");
    await visit("/staff/tasks");
    await page.getByRole("link", { name: /^Transfer points to the selected customer/ }).first().click();
    await page.getByRole("table", { name: "Compare records", exact: true }).waitFor();
    await button("Approve and execute").click();
    await page.getByText("Approval recorded.").waitFor();
    await signIn("Admin");
    await openRule("/staff/customers", "Active customers with the same name");
    assert.equal(await page.getByRole("link", { name: "Keep this record" }).count(), 0);

    // Undo restores the value a form update replaced.
    await signIn("Admin");
    await visit("/staff/customers/2/edit");
    await page.getByLabel("Points").fill("99");
    await page.getByRole("button", { name: /^(Save|Update)/ }).first().click();
    await heading("Grace Hopper").waitFor();
    await visit("/staff/tasks?tab=completed");
    await page.getByRole("link", { name: "Update — Customer #2", exact: true }).click();
    await button("Undo operation").click();
    await page.getByText("Operation undone.").waitFor();
    await visit("/staff/customers/2");
    assert.match(await page.getByRole("main").innerText(), /Inactive · 10 points/);

    await visit("/staff/customers/1");
    const toggle = page.locator('[data-raa-drawer-target="toggle"]');
    const drawer = page.locator("#raa-assistant-drawer");
    await toggle.click();
    await page.waitForFunction(() => document.activeElement.matches("#raa-assistant-drawer textarea"));
    const chip = drawer.locator('[data-raa-drawer-target="chipLabel"]');
    const customerLabel = await chip.innerText();
    assert(customerLabel.length > 0);
    await drawer.getByRole("button", { name: "Pin context" }).click();
    await page.keyboard.press("Escape");
    assert(await toggle.evaluate(element => element === document.activeElement));
    await page.getByRole("navigation").getByRole("link", { name: "Articles", exact: true }).click();
    await toggle.click();
    assert.equal(await chip.innerText(), customerLabel);
    await signIn("Other tenant");
    await visit("/staff/articles");
    await toggle.click();
    assert.notEqual(await chip.innerText(), customerLabel);
    await drawer.getByRole("button", { name: "Remove page context" }).click();
    assert.equal(await chip.isVisible(), false);
    await page.keyboard.press("Escape");
    await visit("/staff");
    assert.equal(await heading("Orders by review state").count(), 0);
    assert.deepEqual(errors, []);
    console.log("Passed shared dashboard, saved chat chart, collection recipe approval, 125-row import task, separate approval, a duplicate merge, undo and tenant isolation.");
  } finally {
    await browser.close();
  }
}

run().catch(error => { console.error(error); process.exitCode = 1; });
