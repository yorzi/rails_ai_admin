import { top, btn, only, pin, state, stacked } from "../shell.mjs";
const states = [["list", "Three recipes"], ["paused", "One paused by a failed check"]];
const s = only(states);
export default {
  file: "10-recipes.html", title: "Recipes", nav: "reviews", who: "Admin", states,
  purpose: "Standing instructions that watch data and propose work. The list answers three questions per recipe: when does it run, what did it do last, does it need me?",
  replaces: ["recipes/index"],
  main: `${top({ crumb: `<a href="06-reviews.html">Reviews</a>`, title: "Recipes" })}
<div class="raa-body"><p class="raa-muted raa-prose">A recipe looks for something and proposes a change or a report. It never changes records on its own. Recipes are set up in the host application. ${pin(1)}</p>
<div class="raa-tablebox" role="region" aria-label="Recipes" tabindex="0">${stacked(`<table class="raa-table is-stack raa-recipes"><caption class="raa-vh">Recipes</caption><thead><tr><th scope="col">Recipe</th><th scope="col">Runs</th><th scope="col">Last result</th><th scope="col" class="is-fit"><span class="raa-vh">Actions</span></th></tr></thead><tbody>
<tr><th scope="row"><div>First customer award<p class="raa-meta">Propose ten points for each active customer awaiting a first award.</p></div></th><td>When you start it</td><td><div>${state("proposed", "Waiting for a reviewer")}<br><a href="06-reviews.html#state=bulk">3 customers</a>, today 13:53</div></td><td>${btn("Run now", { small: true, attrs: 'aria-label="Run now: First customer award"' })} ${pin(3)}</td></tr>
<tr><th scope="row"><div>Daily order brief<p class="raa-meta">Open the order report for the morning review.</p></div></th><td><div>Every day at 09:00, Shanghai time ${pin(2)}<br><span class="raa-meta">Next: tomorrow 09:00 (01:00 UTC)</span></div></td><td><span ${s("list")}><span class="raa-muted">Has not run yet</span></span><span ${s("paused")}>${state("failed", "Paused")}<br>Its account lost access to Orders ${pin(4)}</span></td><td class="is-wide-only"></td></tr>
<tr><th scope="row"><div>Customer duplicate check<p class="raa-meta">Check active customers with the same name.</p></div></th><td>When a customer changes</td><td><div>${state("recorded", "Done")}<br><a href="09-quality.html#state=finding">1 group found</a>, today 13:51</div></td><td class="is-wide-only"></td></tr>
</tbody></table>`)}</div>
<details><summary>Earlier runs</summary><ul class="raa-log"><li><time>13:53</time><p>First customer award proposed 3 awards. Version 1.</p></li><li><time>13:51</time><p>Customer duplicate check found 1 group. Version 1.</p></li></ul></details></div>`,
  notes: [
    { t: "State the limit once, at the top", d: "People who meet automation in an admin ask first whether it can change data. The page answers before the list." },
    { t: "Triggers in words", d: "“Every day at 09:00, Shanghai time” replaces “v1 · Schedule · Enabled” and an ISO timestamp. The next run is shown in the recipe’s zone and in the viewer’s zone when they differ.", need: "a small formatter for the daily, weekday, weekly and hourly cron shapes. Anything else shows the cron text." },
    { t: "Run now only where it works", d: "Only manual recipes can be started by hand, so only they have the button. It is outlined, because it creates a proposal and changes no record. After pressing, the row shows the new proposal." },
    { t: "Problems replace the result", d: "A recipe paused by a failed authority check says why. The person who can fix it is usually the host’s maintainer, so the text names the missing access, not an error code." },
  ],
};
