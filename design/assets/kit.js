// Review harness and just enough behavior to click through the screens.
// Product behavior described in SPEC.md would live in frontend/application.js.
(() => {
  const root = document.documentElement;
  const body = document.body;
  const params = new URLSearchParams(location.search);
  const hash = () => new URLSearchParams(location.hash.slice(1));
  const states = JSON.parse(body.dataset.states || "[]");

  const setState = (name, push = true) => {
    if (!states.some(([key]) => key === name)) return;
    body.dataset.state = name;
    document.querySelectorAll("[data-in]").forEach((el) => { el.hidden = !el.dataset.in.split(" ").includes(name); });
    const shell = document.querySelector(".raa-shell");
    if (shell?.dataset.panelIn) shell.classList.toggle("has-panel", shell.dataset.panelIn.split(" ").includes(name));
    const select = document.querySelector("#kit-state");
    if (select) select.value = name;
    if (push) history.replaceState(null, "", `${location.pathname}${location.search}#state=${name}`);
  };

  const setTheme = (value) => {
    if (value === "auto") root.removeAttribute("data-theme"); else root.dataset.theme = value;
    try { localStorage.setItem("kit-theme", value); } catch { /* file: may refuse storage */ }
  };
  const read = (key) => { try { return localStorage.getItem(key); } catch { return null; } };

  if (params.has("clean")) { root.dataset.clean = ""; root.dataset.pins = "off"; }
  else if (read("kit-pins") === "off") root.dataset.pins = "off";
  setTheme(params.get("theme") || read("kit-theme") || "auto");

  const theme = document.querySelector("#kit-theme");
  if (theme) { theme.value = root.dataset.theme || "auto"; theme.addEventListener("change", () => setTheme(theme.value)); }
  const pins = document.querySelector("#kit-pins");
  if (pins) {
    pins.checked = root.dataset.pins !== "off";
    pins.addEventListener("change", () => { root.dataset.pins = pins.checked ? "on" : "off"; try { localStorage.setItem("kit-pins", root.dataset.pins); } catch { /* ignore */ } });
  }
  document.querySelector("#kit-state")?.addEventListener("change", (event) => setState(event.target.value));
  if (states.length) setState(hash().get("state") || params.get("state") || states[0][0], false);
  addEventListener("hashchange", () => { const next = hash().get("state"); if (next) setState(next, false); });

  document.addEventListener("click", (event) => {
    const go = event.target.closest("[data-go]");
    if (go) { event.preventDefault(); setState(go.dataset.go); scrollTo(0, 0); return; }
    const link = event.target.closest('.raa a[href="#"], .raa button[type=button]:not([data-go])');
    if (link && !link.closest(".raa-rail-close")) event.preventDefault();
  });
  document.addEventListener("submit", (event) => event.preventDefault());

  // Tick rows: the bar counts them and appears only when there is something to count.
  const bar = document.querySelector("[data-selectbar]");
  if (bar) {
    const boxes = [...document.querySelectorAll("[data-tick]")];
    const all = document.querySelector("[data-tick-all]");
    const update = () => {
      const count = boxes.filter((box) => box.checked).length;
      if (all) { all.checked = count === boxes.length; all.indeterminate = count > 0 && count < boxes.length; }
      if (count && body.dataset.state !== "selected") setState("selected");
      else if (!count && body.dataset.state === "selected") setState("drafts");
      bar.querySelectorAll("[data-count]").forEach((el) => { el.textContent = count === 1 ? el.dataset.one : el.dataset.other.replace("#", count); });
    };
    const sync = () => { if (body.dataset.state === "selected" && !boxes.some((box) => box.checked)) { boxes.slice(0, 2).forEach((box) => { box.checked = true; }); } update(); };
    boxes.forEach((box) => box.addEventListener("change", update));
    all?.addEventListener("change", () => { boxes.forEach((box) => { box.checked = all.checked; }); update(); });
    document.querySelector("#kit-state")?.addEventListener("change", (event) => { if (event.target.value === "selected") sync(); else boxes.forEach((box) => { box.checked = false; }); });
    if (body.dataset.state === "selected") sync();
  }
  document.addEventListener("keydown", (event) => {
    if (event.key === "/" && !event.target.closest("input, textarea, select")) { event.preventDefault(); document.querySelector("#raa-find")?.focus(); }
    if (event.key === "Escape") document.querySelectorAll("details.raa-menu[open]").forEach((menu) => { menu.open = false; menu.querySelector("summary").focus(); });
  });
})();
