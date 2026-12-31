import * as Turbo from "@hotwired/turbo";
import { Application, Controller } from "@hotwired/stimulus";
import railsToolViewsController from "./vendor/rails_tool_views_controller.js";

// Translated page text comes from the layout's data-raa-messages (en.yml
// rails_ai_admin.script). A host layout without it keeps the English text.
const FALLBACK_MESSAGES = {"leave_form": "Leave this form? Unsaved changes will be lost.", "session_attention": "Your session needs attention. Sign in in another tab, then resume here. Unsaved input stays only in this open tab.", "restored_partial": "Session restored. Some fields are no longer editable; their input was not restored. Review the form, then save explicitly.", "restored": "Session restored. Your input is ready for review. Nothing has been saved; submit explicitly when ready.", "return_changed": "Some list settings changed; return links use the current permitted list.", "recovery_failed": "Recovery was not completed. Sign in as the original user and tenant, then try again. Changed records, permissions, schema, time zone, expired recovery windows or completed requests require a fresh form. This tab still holds your input; nothing was submitted again."};
function message(key) {
  try {
    const translated = JSON.parse(document.body?.dataset.raaMessages || "{}")[key];
    if (typeof translated === "string" && translated !== "") return translated;
  } catch { /* fall back to English */ }
  return FALLBACK_MESSAGES[key];
}
const application = Application.start();
class DirtyFormController extends Controller {
  static values = { restored: Boolean };
  connect() {
    this.dirty = this.restoredValue;
    this.warnUnload = (event) => {
      if (this.dirty && !this.submitting) { event.preventDefault(); event.returnValue = ""; }
    };
    this.warnVisit = (event) => {
      if (this.dirty && !this.submitting && !window.confirm(message("leave_form"))) event.preventDefault();
    };
    window.addEventListener("beforeunload", this.warnUnload);
    document.addEventListener("turbo:before-visit", this.warnVisit);
  }
  change() { this.dirty = true; }
  submit() { this.submitting = true; }
  pause() { this.submitting = false; this.dirty = true; }
  finish(event) {
    this.submitting = false;
    if (event.detail.success) this.dirty = false;
  }
  disconnect() {
    window.removeEventListener("beforeunload", this.warnUnload);
    document.removeEventListener("turbo:before-visit", this.warnVisit);
  }
}
class FormRecoveryController extends Controller {
  static targets = ["notice", "message", "resume"];
  static values = { url: String, intent: String, timeZone: String, fields: Array, returnState: String };
  connect() {
    this.paused = false;
    this.pending = false;
    this.abortController = new AbortController();
    this.blockSubmit = (event) => {
      if (this.paused) { event.preventDefault(); event.stopImmediatePropagation(); }
    };
    this.element.addEventListener("submit", this.blockSubmit, true);
  }
  inspectResponse(event) {
    const response = event.detail.fetchResponse.response;
    const source = new URL(this.element.action, location.href);
    if (event.target !== this.element || source.origin !== location.origin ||
        response.url !== source.href || response.redirected ||
        response.headers.get("X-RailsAiAdmin-Form-Recovery") !== "session" ||
        ![401, 422].includes(response.status)) return;
    event.preventDefault();
    this.paused = true;
    this.pending = true;
    this.element.querySelectorAll('input[type=submit], button[type=submit]').forEach((button) => { button.disabled = true; });
    this.element.dispatchEvent(new CustomEvent("raa:form-paused", { bubbles: true }));
    this.show(message("session_attention"));
  }
  finished() {
    this.pending = false;
    if (this.paused) {
      this.resumeTarget.disabled = false;
      this.element.querySelectorAll('input[type=submit], button[type=submit]').forEach((button) => { button.disabled = true; });
    }
  }
  show(message) {
    this.messageTarget.textContent = message;
    this.noticeTarget.hidden = false;
    this.noticeTarget.focus();
  }
  snapshot() {
    const values = new Map();
    let bytes = 0;
    for (const [name, value] of new FormData(this.element)) {
      const match = /^record\[([a-z][a-z0-9_]*)\](\[\])?$/.exec(name);
      if (!match) continue;
      // A chosen file cannot be kept across sign-in; the person picks it again.
      if (typeof File !== "undefined" && value instanceof File) continue;
      if (typeof value !== "string") throw new Error("Unsupported form input");
      bytes += new TextEncoder().encode(name + value).byteLength;
      if (bytes > 1048576) throw new Error("Form input bound exceeded");
      if (match[2]) {
        const list = values.get(name) || [];
        if (value !== "") list.push(value);
        values.set(name, list);
      } else {
        values.set(name, value);
      }
      if (values.size > 128) throw new Error("Form input bound exceeded");
    }
    return values;
  }
  async resume() {
    if (!this.paused || this.pending) return;
    this.pending = true;
    this.resumeTarget.disabled = true;
    try {
      const url = new URL(this.urlValue, location.href);
      if (url.origin !== location.origin || url.search || url.hash) throw new Error("Invalid recovery path");
      const response = await fetch(url, { method: "GET", mode: "same-origin", credentials: "same-origin", redirect: "error", cache: "no-store", signal: this.abortController.signal,
        headers: { "Accept": "text/html", "X-RailsAiAdmin-Recovery-Intent": this.intentValue, "X-RailsAiAdmin-Return-State": this.returnStateValue } });
      if (!response.ok || response.redirected || response.url !== url.href || response.headers.get("X-RailsAiAdmin-Form-Recovery") !== "ready" ||
          !response.headers.get("Content-Type")?.startsWith("text/html")) throw new Error("Recovery was not authorized");
      const html = await response.text();
      if (new TextEncoder().encode(html).byteLength > 2097152) throw new Error("Form response bound exceeded");
      const doc = new DOMParser().parseFromString(html, "text/html");
      const form = doc.querySelector('form[data-controller~="raa-form-recovery"]');
      if (!form || form.querySelector('input[name="intent_ref"]')?.value !== this.intentValue ||
          form.querySelector('input[name="_method"]')?.value !== this.element.querySelector('input[name="_method"]')?.value ||
          form.dataset.raaFormRecoveryIntentValue !== this.intentValue || form.dataset.raaFormRecoveryTimeZoneValue !== this.timeZoneValue ||
          new URL(form.getAttribute("action"), url).href !== this.element.action || form.method !== this.element.method) throw new Error("Form binding changed");
      if (!this.element.isConnected) return;
      const values = this.snapshot();
      const allowed = JSON.parse(form.dataset.raaFormRecoveryFieldsValue);
      if (!Array.isArray(allowed) || allowed.some((name) => typeof name !== "string" || !/^[a-z][a-z0-9_]*$/.test(name))) throw new Error("Invalid form fields");
      const restored = new Set();
      for (const control of form.elements) {
        const isList = allowed.some((name) => control.name === `record[${name}][]`);
        const isScalar = !isList && allowed.some((name) => control.name === `record[${name}]`);
        if ((!isList && !isScalar) || !values.has(control.name) || control.disabled || control.readOnly || !["INPUT", "SELECT", "TEXTAREA"].includes(control.tagName)) continue;
        const value = values.get(control.name);
        const isTrixHidden = control.type === "hidden" && control.id && form.querySelector(`trix-editor[input="${CSS.escape(control.id)}"]`);
        if (["file", "submit", "button", "reset"].includes(control.type) || (control.type === "hidden" && !isTrixHidden)) continue;
        if (isList && Array.isArray(value)) {
          if (control.type === "checkbox") { control.checked = value.includes(control.value); restored.add(control.name); }
          continue;
        }
        if (["checkbox", "radio"].includes(control.type)) control.checked = control.value === value;
        else if (control.tagName === "SELECT" && ![...control.options].some((option) => option.value === value && !option.disabled)) continue;
        else control.value = value;
        restored.add(control.name);
      }
      form.dataset.raaDirtyFormRestoredValue = "true";
      const notice = form.querySelector('[data-raa-form-recovery-target="notice"]');
      notice.hidden = false;
      notice.querySelector('[data-raa-form-recovery-target="message"]').textContent =
        restored.size < values.size ? message("restored_partial") : message("restored");
      if (form.dataset.raaFormRecoveryReturnDiscardedValue === "true") {
        notice.querySelector('[data-raa-form-recovery-target="message"]').textContent += " " + message("return_changed");
      }
      form.querySelector('[data-raa-form-recovery-target="resume"]').hidden = true;
      const fresh = document.importNode(form, true);
      const meta = doc.querySelector('meta[name="csrf-token"]');
      if (meta && document.querySelector('meta[name="csrf-token"]')) document.querySelector('meta[name="csrf-token"]').content = meta.content;
      this.element.replaceWith(fresh);
      requestAnimationFrame(() => fresh.querySelector('[data-raa-form-recovery-target="notice"]').focus());
    } catch {
      if (this.element.isConnected) this.show(message("recovery_failed"));
    } finally {
      this.pending = false;
      if (this.element.isConnected) this.resumeTarget.disabled = false;
    }
  }
  disconnect() {
    this.abortController.abort();
    this.element.removeEventListener("submit", this.blockSubmit, true);
  }
}
class TabsController extends Controller {
  static targets = ["list", "tab", "panel"];
  connect() {
    if (!this.hasListTarget || this.tabTargets.length < 2) return;
    this.listTarget.setAttribute("role", "tablist");
    this.tabTargets.forEach((tab, index) => {
      tab.setAttribute("role", "tab");
      tab.setAttribute("aria-controls", this.panelTargets[index].id);
      this.panelTargets[index].setAttribute("role", "tabpanel");
      this.panelTargets[index].setAttribute("aria-labelledby", tab.id);
    });
    this.activate(Math.max(0, this.panelTargets.findIndex((panel) => panel.querySelector('[aria-invalid="true"]'))));
    this.form = this.element.closest("form");
    this.invalid = () => {
      const first = this.form.querySelector("input:invalid, select:invalid, textarea:invalid");
      if (first) this.showControl(first);
    };
    this.form?.addEventListener("invalid", this.invalid, true);
  }
  activate(index, focus = false) {
    this.tabTargets.forEach((tab, current) => {
      const selected = current === index;
      tab.setAttribute("aria-selected", String(selected));
      tab.tabIndex = selected ? 0 : -1;
      this.panelTargets[current].hidden = !selected;
    });
    if (focus) this.tabTargets[index].focus();
  }
  choose(event) {
    event.preventDefault();
    this.activate(this.tabTargets.indexOf(event.currentTarget));
  }
  keydown(event) {
    const current = this.tabTargets.indexOf(event.currentTarget);
    let next;
    if (event.key === "ArrowRight") next = (current + 1) % this.tabTargets.length;
    if (event.key === "ArrowLeft") next = (current + this.tabTargets.length - 1) % this.tabTargets.length;
    if (event.key === "Home") next = 0;
    if (event.key === "End") next = this.tabTargets.length - 1;
    if (event.key === " " || event.key === "Enter") next = current;
    if (next === undefined) return;
    event.preventDefault();
    this.activate(next, true);
  }
  showControl(control) {
    const index = this.panelTargets.findIndex((panel) => panel.contains(control));
    if (index >= 0 && this.hasListTarget) this.activate(index);
  }
  reveal(event) { this.showControl(event.target); }
  disconnect() {
    this.form?.removeEventListener("invalid", this.invalid, true);
    this.panelTargets.forEach((panel) => {
      panel.hidden = false;
      panel.removeAttribute("role");
      panel.removeAttribute("aria-labelledby");
    });
    this.tabTargets.forEach((tab) => {
      tab.removeAttribute("role");
      tab.removeAttribute("aria-controls");
      tab.removeAttribute("aria-selected");
      tab.removeAttribute("tabindex");
    });
    if (this.hasListTarget) this.listTarget.removeAttribute("role");
  }
}
class ErrorSummaryController extends Controller {
  connect() { this.element.focus(); }
  reveal(event) {
    const control = document.getElementById(event.currentTarget.dataset.raaTargetField);
    if (!control || !this.element.closest("form")?.contains(control)) return;
    event.preventDefault();
    control.dispatchEvent(new CustomEvent("raa:reveal", { bubbles: true }));
    control.focus();
  }
}
// Reloads the transcript frame while a turn is pending. Without JavaScript
// the transcript offers a plain Refresh link instead.
class ConversationController extends Controller {
  static targets = ["thread", "latest", "shortcut"];

  connect() {
    if (!this.hasThreadTarget) return;
    this.following = true;
    this.shortcutTarget.hidden = false;
    this.follow();
  }

  // Keep streaming visible when reading the latest message. Leave the scroll
  // position alone when someone has gone back to read or act on an earlier one.
  track() {
    const thread = this.threadTarget;
    this.following = thread.scrollHeight - thread.scrollTop - thread.clientHeight <= 48;
    this.latestTarget.hidden = this.following;
  }

  follow() {
    if (this.following) this.threadTarget.scrollTop = this.threadTarget.scrollHeight;
  }

  jump() {
    this.following = true;
    this.follow();
    this.threadTarget.focus({ preventScroll: true });
    this.latestTarget.hidden = true;
  }

  submitOnEnter(event) {
    if (event.key !== "Enter" || event.shiftKey || event.altKey || event.ctrlKey || event.metaKey || event.isComposing || event.keyCode === 229) return;
    event.preventDefault();
    const input = event.target;
    if (!event.repeat && input.value.trim() && input.form.getAttribute("aria-busy") !== "true") input.form.requestSubmit();
  }
}
class PollController extends Controller {
  static values = { url: String, statusFrame: String, statusUrl: String };
  connect() {
    this.knownVersion = this.transcriptVersion();
    this.loaded = (event) => {
      const statusEl = this.statusElement();
      if (statusEl && event?.target === statusEl) {
        const nextVersion = this.transcriptVersion();
        if (this.knownVersion && nextVersion && nextVersion !== this.knownVersion) {
          this.knownVersion = nextVersion;
          if (this.element.getAttribute("src")) this.element.reload();
          else this.element.setAttribute("src", this.urlValue);
          return;
        }
        this.knownVersion = nextVersion || this.knownVersion;
      } else if (statusEl) {
        this.knownVersion = this.transcriptVersion() || this.knownVersion;
      }
      this.schedule();
    };
    this.changed = () => this.schedule(1000, true);
    this.element.addEventListener("turbo:frame-load", this.loaded);
    this.element.addEventListener("turbo:submit-end", this.changed);
    this.schedule();
  }
  transcriptVersion() {
    // Turbo replaces the frame contents and retains the frame element.
    return this.statusElement()?.querySelector("[data-transcript-version]")?.dataset.transcriptVersion || null;
  }
  statusElement() {
    return this.hasStatusFrameValue ? this.element.querySelector(`#${CSS.escape(this.statusFrameValue)}`) : null;
  }
  schedule(delay = null, force = false) {
    clearTimeout(this.timer);
    if (!force && !this.pending()) return;
    // A reply that is streaming refreshes faster than a queued one.
    if (delay === null) delay = this.element.querySelector("[data-raa-pending=streaming]") ? 700 : 2000;
    this.timer = setTimeout(() => {
      const statusEl = this.statusElement();
      if (statusEl && this.hasStatusUrlValue) {
        if (statusEl.getAttribute("src")) statusEl.reload();
        else statusEl.setAttribute("src", this.statusUrlValue);
      } else if (this.element.getAttribute("src")) {
        this.element.reload();
      } else {
        this.element.setAttribute("src", this.urlValue);
      }
    }, delay);
  }
  // Frame reloads replace children only, so the flag lives inside.
  pending() { return this.element.querySelector("[data-raa-pending]") !== null; }
  disconnect() {
    clearTimeout(this.timer);
    this.element.removeEventListener("turbo:frame-load", this.loaded);
    this.element.removeEventListener("turbo:submit-end", this.changed);
  }
}
// Enables the bulk action buttons once a row is ticked and says how many are
// ticked. The boxes live in the table and join the form through form="…".
// Without JavaScript the buttons stay enabled and an empty submit returns to
// the list with a notice.
class SelectionController extends Controller {
  static targets = ["submit", "count", "all", "actions"];
  static values = { counts: Object };
  connect() {
    this.all = document.querySelector("[data-raa-select-all]");
    if (this.all) this.all.hidden = false;
    this.update = (event) => {
      const boxes = [...document.querySelectorAll(`input[type="checkbox"][form="${this.element.id}"]`)];
      if (event?.target === this.all) boxes.forEach((box) => { box.checked = this.all.checked; });
      const ticked = boxes.filter((box) => box.checked).length;
      if (this.all) {
        this.all.checked = boxes.length > 0 && ticked === boxes.length;
        this.all.indeterminate = ticked > 0 && ticked < boxes.length;
      }
      // "All N matching" acts on every match, whatever is ticked on this page.
      const all = this.hasAllTarget && this.allTarget.checked;
      const checked = all ? Number(this.allTarget.dataset.count) : ticked;
      if (this.hasActionsTarget) this.actionsTarget.hidden = checked === 0;
      this.submitTargets.forEach((button) => { button.disabled = checked === 0; });
      if (this.hasCountTarget) {
        const text = all ? this.countsValue.all : (checked === 0 ? this.countsValue.none : (checked === 1 ? this.countsValue.one : this.countsValue.other));
        if (text) this.countTarget.textContent = text.replace("%{count}", checked);
      }
    };
    document.addEventListener("change", this.update);
    this.update();
  }
  disconnect() { document.removeEventListener("change", this.update); }
}
// Fills a typed reference key from the target resource's search. Results are
// written with textContent only; the key input stays the submitted value.
// A rich-text editor without uploads: the admin stores text, not files, in
// Action Text content. Edits count as unsaved changes.
class RichTextController extends Controller {
  refuse(event) { event.preventDefault(); }
  change() { this.element.dispatchEvent(new Event("input", { bubbles: true })); }
}

class ReferencePickerController extends Controller {
  static targets = ["panel", "query", "status", "results", "current"];
  static values = { url: String, key: String, messages: Object };
  connect() {
    this.key = document.getElementById(this.keyValue);
    if (!this.key) return;
    this.panelTarget.hidden = false;
    this.sequence = 0;
  }
  disconnect() { clearTimeout(this.timer); this.abort?.abort(); }
  keydown(event) {
    // Enter in the search box must never submit the surrounding form.
    if (event.key === "Enter") {
      event.preventDefault();
      this.resultsTarget.querySelector("button")?.focus();
    } else if (event.key === "Escape") { this.clear(); }
  }
  search(event) {
    event.stopPropagation();
    clearTimeout(this.timer);
    this.timer = setTimeout(() => this.fetch(this.queryTarget.value.trim()), 250);
  }
  async fetch(term) {
    this.abort?.abort();
    if (term === "") { this.clear(); return; }
    const sequence = ++this.sequence;
    this.abort = new AbortController();
    this.statusTarget.textContent = this.messagesValue.searching;
    try {
      const url = new URL(this.urlValue, location.href);
      if (url.origin !== location.origin) throw new Error("search failed");
      url.searchParams.set("q", term);
      const response = await fetch(url, { headers: { Accept: "application/json" }, credentials: "same-origin", signal: this.abort.signal });
      if (!response.ok) throw new Error("search failed");
      const body = await response.json();
      if (sequence === this.sequence) this.render(Array.isArray(body.results) ? body.results : []);
    } catch (error) {
      if (error.name !== "AbortError" && sequence === this.sequence) {
        this.resultsTarget.replaceChildren();
        this.statusTarget.textContent = this.messagesValue.failed;
      }
    }
  }
  render(results) {
    const items = results.filter((result) => typeof result.id === "string" && typeof result.label === "string").map((result) => {
      const item = document.createElement("li");
      const button = document.createElement("button");
      button.type = "button";
      button.textContent = result.label;
      button.addEventListener("click", () => this.choose(result));
      item.append(button);
      return item;
    });
    this.resultsTarget.replaceChildren(...items);
    const template = items.length === 0 ? this.messagesValue.none : (items.length === 1 ? this.messagesValue.one : this.messagesValue.other);
    this.statusTarget.textContent = template.replace("%{count}", String(items.length));
  }
  choose(result) {
    this.key.value = result.id;
    this.key.dispatchEvent(new Event("input", { bubbles: true }));
    this.key.dispatchEvent(new Event("change", { bubbles: true }));
    this.currentTarget.textContent = this.messagesValue.chosen.replace("%{label}", () => result.label);
    this.currentTarget.hidden = false;
    this.clear();
    this.key.focus();
  }
  clear() {
    clearTimeout(this.timer);
    this.queryTarget.value = "";
    this.resultsTarget.replaceChildren();
    this.statusTarget.textContent = "";
  }
}
// Narrow screens: the resource menu folds behind a button. The layout renders
// the menu open and the button hidden, so a page without script keeps it.
class MenuController extends Controller {
  static targets = ["toggle", "menu"];
  connect() {
    this.toggleTarget.hidden = false;
    this.element.classList.add("raa-menu-collapsible");
  }
  toggle() {
    const open = this.element.toggleAttribute("data-raa-menu-open");
    this.toggleTarget.setAttribute("aria-expanded", String(open));
  }
}
// Contextual assistant drawer: follows Turbo navigation with server-signed
// PageContext tokens unless pinned or cleared by the operator. Stores only UI
// state (open, pinned, chatRef, and opaque signed context when pinned) in
// sessionStorage; the server re-verifies authority on every request.
class DrawerController extends Controller {
  static targets = ["toggle", "panel", "frame", "contextBar", "chipLabel", "mode", "pin", "close", "fullLink", "contextInput"];
  static STORAGE_KEY = "raa_assistant_drawer_v1";

  connect() {
    if (!this.hasToggleTarget || !this.hasPanelTarget) return;
    this.toggleTarget.hidden = false;
    this.loaded = false;
    this.onKeydown = (event) => {
      if (event.key === "Escape" && !this.panelTarget.hidden && !this.panelTarget.matches(":modal")) this.close();
    };
    document.addEventListener("keydown", this.onKeydown);
    this.sheet = window.matchMedia("(max-width: 64rem)");
    this.resizePanel = () => {
      if (!this.panelTarget.hidden) this.presentPanel();
    };
    this.sheet.addEventListener("change", this.resizePanel);
    this.ownerDigest = this.panelTarget.dataset.ownerDigest || "";
    const rawSaved = this.readState();
    const sameOwner = this.ownerDigest && rawSaved.owner === this.ownerDigest;
    if (!sameOwner && Object.keys(rawSaved).length > 0) this.clearStorage();
    const saved = sameOwner ? rawSaved : {};
    this.pinned = saved.pinned === true;
    this.chatRef = typeof saved.chatRef === "string" && /^[0-9a-f-]{36}$/.test(saved.chatRef) ? saved.chatRef : null;
    const pageToken = this.panelTarget.dataset.pageContextToken || "";
    const pageLabel = this.panelTarget.dataset.pageContextLabel || "";
    const autoOpen = new URLSearchParams(location.search).get("open_assistant") === "1";
    if (autoOpen && pageToken) {
      this.pinned = false;
      this.contextToken = pageToken;
      this.contextLabel = pageLabel;
    } else if (this.pinned && saved.token && saved.label) {
      this.contextToken = saved.token;
      this.contextLabel = saved.label;
    } else {
      this.pinned = false;
      this.contextToken = pageToken;
      this.contextLabel = pageLabel;
    }
    this.renderContext();
    // As a sheet the drawer covers the page, so it opens only when asked for.
    if (autoOpen || saved.open === true && !this.sheet.matches) this.open(false);
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKeydown);
    this.sheet?.removeEventListener("change", this.resizePanel);
  }

  presentPanel() {
    const panel = this.panelTarget;
    if (!(panel instanceof HTMLDialogElement)) return;
    if (panel.open) panel.close();
    if (this.sheet.matches) panel.showModal();
    else panel.setAttribute("open", "");
  }

  cancel(event) {
    event.preventDefault();
    this.close();
  }

  toggle() {
    if (this.panelTarget.hidden) this.open(true);
    else this.close();
  }

  open(focus = true) {
    this.panelTarget.hidden = false;
    this.presentPanel();
    this.element.setAttribute("data-raa-drawer-open", "");
    this.toggleTarget.setAttribute("aria-expanded", "true");
    this.loadFrame();
    this.persistState(true);
    if (!focus) return;
    // The conversation loads into the frame after opening; until it has,
    // focus waits on Close and moves to the message box when it arrives.
    this.focusPending = !this.panelTarget.querySelector("textarea");
    requestAnimationFrame(() => (this.panelTarget.querySelector("textarea") || this.closeTarget)?.focus());
  }

  close() {
    this.focusPending = false;
    this.panelTarget.close?.();
    this.panelTarget.hidden = true;
    this.element.removeAttribute("data-raa-drawer-open");
    this.toggleTarget.setAttribute("aria-expanded", "false");
    this.persistState(false);
    this.toggleTarget.focus();
  }

  togglePin() {
    if (!this.contextToken) return;
    this.pinned = !this.pinned;
    this.renderContext();
    this.persistState(!this.panelTarget.hidden);
  }

  removeContext() {
    this.pinned = false;
    this.contextToken = "";
    this.contextLabel = "";
    this.renderContext();
    this.persistState(!this.panelTarget.hidden);
  }

  resetChat() {
    this.chatRef = null;
    this.persistState(!this.panelTarget.hidden);
  }

  // Turbo replaces only the frame's children, so the loaded page's state is
  // read from the element inside the frame, not from the frame itself.
  frameLoaded() {
    const state = this.frameTarget.querySelector("[data-raa-drawer-state]");
    if (!state) return;
    const ref = state.dataset.chatRef || "";
    this.chatRef = /^[0-9a-f-]{36}$/.test(ref) ? ref : null;
    const fullUrl = state.dataset.fullUrl;
    if (fullUrl && fullUrl.startsWith("/") && !fullUrl.startsWith("//") && this.hasFullLinkTarget) {
      this.fullLinkTarget.setAttribute("href", fullUrl);
    }
    if ("contextExpired" in state.dataset) this.removeContext();
    this.syncInputs();
    this.persistState(!this.panelTarget.hidden);
    if (this.focusPending && !this.panelTarget.hidden) {
      this.focusPending = false;
      const box = this.frameTarget.querySelector("textarea");
      if (box && (document.activeElement === this.closeTarget || !this.panelTarget.contains(document.activeElement))) box.focus();
    }
  }

  loadFrame() {
    if (this.loaded || !this.hasFrameTarget) return;
    const base = this.frameTarget.dataset.src;
    if (!base) return;
    const url = new URL(base, location.href);
    if (url.origin !== location.origin) return;
    if (this.chatRef) url.searchParams.set("chat_ref", this.chatRef);
    this.loaded = true;
    this.frameTarget.setAttribute("src", url.pathname + url.search);
  }

  frameMissing(event) {
    // A deleted/revoked pinned context or inaccessible chat returns 404/403
    // without the drawer frame; drop the stale state and reload cleanly.
    const status = event.detail?.response?.status;
    if (![403, 404].includes(status)) return;
    event.preventDefault();
    this.pinned = false;
    this.contextToken = "";
    this.contextLabel = "";
    this.chatRef = null;
    this.loaded = false;
    this.renderContext();
    this.persistState(!this.panelTarget.hidden);
    this.loadFrame();
  }

  renderContext() {
    const hasContext = Boolean(this.contextToken && this.contextLabel);
    if (this.hasContextBarTarget) this.contextBarTarget.hidden = !hasContext;
    if (this.hasChipLabelTarget) this.chipLabelTarget.textContent = this.contextLabel;
    if (this.hasModeTarget) {
      this.modeTarget.textContent = this.pinned ? this.panelTarget.dataset.pinnedLabel : this.panelTarget.dataset.followingLabel;
    }
    if (this.hasPinTarget) {
      this.pinTarget.hidden = !hasContext;
      this.pinTarget.setAttribute("aria-pressed", String(this.pinned));
      this.pinTarget.textContent = this.pinned ? this.panelTarget.dataset.unpinLabel : this.panelTarget.dataset.pinLabel;
    }
    this.syncInputs();
  }

  syncInputs() {
    this.contextInputTargets.forEach((input) => { input.value = this.contextToken || ""; });
  }

  readState() {
    try {
      const raw = sessionStorage.getItem(DrawerController.STORAGE_KEY);
      return raw ? JSON.parse(raw) : {};
    } catch { return {}; }
  }

  persistState(open) {
    try {
      // Only a docked drawer stays open from page to page.
      const state = { owner: this.ownerDigest, open: Boolean(open) && !this.sheet.matches, pinned: Boolean(this.pinned), chatRef: this.chatRef };
      if (this.pinned && this.contextToken && this.contextLabel) {
        state.token = this.contextToken;
        state.label = this.contextLabel;
      }
      sessionStorage.setItem(DrawerController.STORAGE_KEY, JSON.stringify(state));
    } catch { /* ignore storage restrictions */ }
  }

  clearStorage() {
    try { sessionStorage.removeItem(DrawerController.STORAGE_KEY); } catch { /* ignore */ }
  }
}
application.register("raa-drawer", DrawerController);
application.register("raa-menu", MenuController);
application.register("raa-selection", SelectionController);
application.register("raa-reference-picker", ReferencePickerController);
application.register("raa-rich-text", RichTextController);
// Review Surfaces carry data-controller="rails-tool-views" for saving and
// failure status text (RAA-019); the factory is rails_tool_views' own.
application.register("rails-tool-views", railsToolViewsController(Controller));
application.register("raa-poll", PollController);
application.register("raa-conversation", ConversationController);
application.register("raa-form-recovery", FormRecoveryController);
application.register("raa-dirty-form", DirtyFormController);
application.register("raa-tabs", TabsController);
application.register("raa-error-summary", ErrorSummaryController);
export { application, Turbo };
