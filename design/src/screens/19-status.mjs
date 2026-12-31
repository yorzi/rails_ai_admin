import { btn, only, pin } from "../shell.mjs";
const states = [["signin", "401 Sign in"], ["forbidden", "403 No access"], ["missing", "404 Not found"], ["conflict", "409 Changed"], ["query", "400 List settings"], ["request", "422 Request not verified"], ["error", "500 Unknown outcome"], ["down", "503 Unavailable"]];
const s = only(states);
const page = (k, h, p, a) => `<section class="raa-status" ${s(k)}><h1>${h}</h1><p class="raa-muted">${p}</p><div class="raa-actions">${a}</div><p class="raa-code">${states.find(([x]) => x === k)[1].slice(0, 3)}</p></section>`;
const home = btn("Go to Overview", { href: "01-overview.html" });
export default {
  file: "19-status.html", title: "Status pages", nav: "", who: "Admin", states, bare: true,
  purpose: "Pages outside the shell, for when the shell cannot be trusted to render. Each says what is true and offers one way on. The HTTP number is there for support, small and last.",
  replaces: ["statuses/show"],
  main: `<main>${page("signin", "Sign in to continue", `This admin uses your application’s sign-in. You return to this page afterwards. ${pin(1)}`, btn("Sign in", { href: "#" }))}
${page("forbidden", "You do not have access to this page", "Your permissions may have changed. If you need it, ask the person who manages access.", home)}
${page("missing", `This record is not here ${pin(2)}`, "It may have been deleted, or it may belong to records you cannot see.", home)}
${page("conflict", "Something changed while you were working", "Nothing was saved. Open the record again and start from its current values.", btn("Open the record", { href: "03-record.html" }))}
${page("query", "That list link no longer works", "A filter or column in the link is not available to you.", btn("Open the list", { href: "02-list.html" }))}
${page("request", "We could not verify this request", "Your session may have ended. Nothing was saved. Sign in, then open a fresh form.", btn("Sign in", { href: "#" }))}
${page("error", `We do not know if this was saved ${pin(3)}`, "Check the record or Activity before you try again, so the change is not made twice.", `${btn("Open Activity", { href: "12-activity.html" })}${home}`)}
${page("down", "The admin is switched off", "Its configuration is not safe to use. The maintainer can run rails_ai_admin:doctor to see why.", btn("Try again", {}))}</main>`,
  notes: [
    { t: "One action each", d: "The return path is kept only when it was validated by the server, as today." },
    { t: "Same words for missing and hidden", d: "The page never tells a person that a record exists but is hidden from them." },
    { t: "Unknown is its own case", d: "After a server error the write may have been committed. The page says so before anything else and leads to the place where it can be checked." },
  ],
};
