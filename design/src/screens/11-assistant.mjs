import { top, change, btn, only, pin, facts, slip } from "../shell.mjs";
const states = [["answer", "Answer with a result"], ["empty", "New conversation"], ["working", "Working"], ["review", "Change to review"], ["recorded", "Change recorded"], ["bulk", "Bulk change to review"], ["failed", "Provider failed"], ["limit", "Daily limit reached"]];
const s = only(states);
const you = (t, where) => `<p class="raa-you" ${where ? s(where) : ""}><span class="raa-vh">You: </span>${t}</p>`;
export default {
  file: "11-assistant.html", title: "Assistant", nav: "assistant", who: "Admin", states,
  purpose: "The full page for longer work. The same thread opens in the panel beside any page. An answer always shows what was read, and a change is always a slip with the person’s button on it.",
  replaces: ["assistant/index", "assistant/show", "assistant/_transcript", "assistant/_turn_status", "surfaces/_metric_card", "surfaces/_record_table", "surfaces/_record_card"],
  main: `<div ${s("answer working review recorded bulk failed limit")}>${top({ title: "Order totals and an article title", actions: `${btn("New conversation", { go: "empty" })}${btn("Archive", { quiet: true })}` })}</div><div ${s("empty")}>${top({ title: "New conversation" })}</div>
<div class="raa-talk">
  <nav aria-label="Your conversations"><h2 class="raa-vh">Your conversations</h2><ul><li><a href="#" aria-current="true"><span ${s("answer working review recorded bulk failed limit")}>Order totals and an article title</span><span ${s("empty")}>New conversation</span><span class="raa-meta">Today 13:53</span></a></li><li><a href="#">Who changed Grace Hopper last<span class="raa-meta">Yesterday</span></a></li><li><a href="#">Articles about upgrading<span class="raa-meta">22 Dec, archived</span></a></li></ul> ${pin(1)}</nav>
  <div class="raa-talk-main">
    <div class="raa-thread" role="region" aria-label="Conversation" tabindex="0">
      <div class="raa-stack" ${s("empty")}><div><h2 class="raa-big">Ask about your records</h2><p class="raa-muted raa-prose">I read with your permissions. I can prepare a change, and only you can save it. ${pin(2)}</p></div><div class="raa-starters">${btn("Sum orders total by state", { go: "answer" })}${btn("Articles about upgrading")}${btn("What changed today?")}</div></div>
      ${you("sum orders total by state", "answer working review recorded bulk failed limit")}
      <div class="raa-reply" ${s("answer review recorded bulk failed limit")}><span class="raa-vh">Assistant:</span><p>Draft orders add up to 6,618.15. Approved and rejected orders are about half of that each.</p>
        <section class="raa-card" aria-label="Sum of Total by State"><h3>Sum of Total by State</h3><table class="raa-bars"><tbody><tr><th scope="row">Draft</th><td><meter min="0" max="6618" value="6618" aria-hidden="true"></meter></td><td>6,618.15</td></tr><tr><th scope="row">Approved</th><td><meter min="0" max="6618" value="3235" aria-hidden="true"></meter></td><td>3,235.54</td></tr><tr><th scope="row">Rejected</th><td><meter min="0" max="6618" value="3382" aria-hidden="true"></meter></td><td>3,382.61</td></tr></tbody></table><p class="raa-source"><span>45 orders you can see</span><span>Live</span><a href="02-list.html">Open the list</a><a href="14-reports.html">Save as report</a> ${pin(3)}</p></section></div>
      <div class="raa-reply" ${s("working")}><p role="status"><strong>Reading Orders</strong></p><p class="raa-source"><span>Read the fields of Orders</span></p>${btn("Stop", { small: true, go: "answer" })} ${pin(4)}</div>
      ${you("set articles 1 title to Hello", "review recorded failed")}
      <div class="raa-reply" ${s("review")}><span class="raa-vh">Assistant:</span><p>I prepared the change. Check it, then save or dismiss it.</p>${slip({ label: "Proposed, not saved", meta: "Expires 14:16", title: `Update article <a href="#">Article 1: Getting started</a>`, level: 3, body: facts([["Title", change("Article 1: Getting started", "Hello")]], "is-tight"), foot: `${btn("Save this change", { commit: true, go: "recorded" })}${btn("Dismiss", { go: "answer" })} ${pin(5)}` })}</div>
      <div class="raa-reply" ${s("recorded")}><span class="raa-vh">Assistant:</span>${slip({ kind: "recorded", label: "Recorded 14:02 by you", title: `Updated article <a href="#">Hello</a>`, level: 3, body: facts([["Title", change("Article 1: Getting started", "Hello")]], "is-tight"), foot: `<span class="raa-meta">Undo works while Title is still Hello.</span>${btn("Undo", { small: true, go: "answer" })}` })}<p>Saved. The article’s title is now Hello.</p></div>
      ${you("set customers points to 50 for Bulk", "bulk")}
      <div class="raa-reply" ${s("bulk")}><span class="raa-vh">Assistant:</span><p>This touches 30 customers, so please review it on its own page.</p>${slip({ label: "Proposed, not saved", meta: "Expires 14:16", title: "Set Points to 50 for 30 customers", level: 3, body: `<p class="raa-meta">Current values: 0 to 29. Name starts with “Bulk”.</p>`, foot: `${btn("Review 30 customers", { href: "07-bulk-review.html" })}${btn("Dismiss", { quiet: true, go: "answer" })}` })}</div>
      <div class="raa-notice is-error" role="status" ${s("failed")}><p><strong>The AI provider did not respond.</strong> Your message is saved.</p>${btn("Try again", { small: true, go: "review" })} ${pin(6)}</div>
      <div class="raa-notice" role="status" ${s("limit")}><p><strong>You have used today’s assistant limit.</strong> 500,000 of 500,000 tokens in the last 24 hours. The rest of the admin works as usual.</p></div>
    </div>
    <form class="raa-ask"><div class="raa-askbox"><label class="raa-vh" for="msg">Message</label><textarea id="msg" rows="2" placeholder="Ask, or describe a change"></textarea><div>${btn("Attach a record", { quiet: true, small: true })}<span class="raa-meta raa-desk-only">Enter sends, Shift+Enter adds a line</span>${btn("Send", { small: true, type: "submit" })}</div></div><p class="raa-meta">Used in the last 24 hours: 90 of 500,000 tokens ${pin(7)}</p></form>
  </div>
</div>`,
  notes: [
    { t: "Conversations have names", d: "Today every entry reads “Conversation from 30 Dec 13:53”. The title is the first message, cut at 60 characters, so it needs no model call and no new data leaves the server. Only the owner sees the list. On a phone the list is its own page.", need: "a title helper over the first user message. No migration." },
    { t: "A plain start", d: "What it can read, what it cannot do, and three starters that come from the resources open to the assistant. No greeting." },
    { t: "Every answer shows its source", d: "How many records, whether the numbers are live, and a link to the same list with the same filters. Figures are never only in prose. The report action reuses the exact query." },
    { t: "Say what it is doing", d: "The activity lines the engine already writes (“Read the fields of Orders”) replace a general “working” message. Stop is always present. No animation: the text changes, and a screen reader hears each step once." },
    { t: "The person’s button is on the slip", d: "Same anatomy as every review. The assistant’s sentence never contains the decision. “View ready” and “Saved revision 1”, which today sit under the buttons, are gone from view.", need: "rails_tool_views draws those two lines in its wrapper, so hiding them is a change there or an option upstream." },
    { t: "Failures keep the message", d: "What failed, what was kept, one button. The other causes use the same shape: rejected request, stopped after several attempts, access changed, no resources available." },
    { t: "Usage is calm until it matters", d: "One muted line. At 80% it states what remains. At the limit it moves into the thread and the message box is disabled with the reason." },
  ],
};
