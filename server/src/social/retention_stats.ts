// Retention numbers and the onboarding funnel for the owner's dashboard (LIVE-002). Decision D-165.
//
//   retention_dashboard {days?: 1…90} (admins) → {cohorts: [{day, installs, d1, d7, d30, d1_pct, d7_pct, d30_pct}],
//                                                 funnel: [{step, count, pct_of_installs}], small, consent, text}
// • D1 / D7 / D30 (AC1): per first-seen day ("cohort"), how many came back exactly 1, 7 and 30 days later. Counted
//   only for players who allowed analytics (the same consent as `track`), when the app sends its first event of the
//   day. So the numbers have a consent gap, shown as `consent` (edge case "consent gaps: noted").
// • Onboarding funnel (AC2): install → intro done → street name → tutorial checkpoints → dawn → first match →
//   5th match. Each step is an anonymous daily counter; each player is counted once per step.
// • Few players (edge case): under 20 in a cohort, the percentages are null and only counts are shown (`small`).
// • AC3: our own server, ₹0. AC4: `text` is a short plain summary that reads well on a phone; the admin screen
//   (Lead) can show it as is.
// Privacy: counters only. No ids, names or events per person are stored in these totals; the per-player marks
// (social/<user>/onboarding) only remember which steps were already counted.
// Storage: analytics/<system>/ret_<YYYY-MM-DD> {installs, d1, d7, d30}, analytics/<system>/funnel_<YYYY-MM-DD> {step: n}

const FUNNEL_STEPS = ["install", "intro_done", "street_name", "lane_done", "garage_done", "meera_met", "decoded", "dawn",
  "first_match", "fifth_match"];
const RET_SMALL = 20;

function socDayIndex(day: string): number {
  return Math.floor(Date.parse(day + "T00:00:00Z") / SOC_DAY_MS);
}

// Called from `track` on a consenting player's first event of the day (liveops.ts).
function socRetentionSeen(nk: nkruntime.Nakama, userId: string, now: number): void {
  const today = socDay(now);
  let cohort = "";
  let bump = "";
  socUpdate(nk, [{ userId: userId, key: "onboarding", edit: function (v) {
    cohort = "";
    bump = "";
    if (!v.first) {
      v.first = today;
      cohort = today;
      bump = "installs";
      return;
    }
    const diff = socDayIndex(today) - socDayIndex(String(v.first));
    const mark = diff === 1 ? "d1" : diff === 7 ? "d7" : diff === 30 ? "d30" : "";
    const done: string[] = socIsArray(v.ret) ? v.ret : [];
    if (mark !== "" && done.indexOf(mark) < 0) {
      v.ret = done.concat([mark]);
      cohort = String(v.first);
      bump = mark;
    }
  } }]);
  if (cohort !== "") {
    try {
      socUpdate(nk, [{ collection: ANALYTICS, userId: SYSTEM_USER, key: "ret_" + cohort, edit: function (c) {
        c[bump] = Number(c[bump] || 0) + 1;
      } }]);
    } catch (e) {
      // numbers are best effort
    }
  }
}

// An onboarding step reached for the first time (counted once per player, on the day it happens).
function socFunnelStep(nk: nkruntime.Nakama, userId: string, step: string): void {
  if (FUNNEL_STEPS.indexOf(step) < 0) {
    return;
  }
  try {
    let fresh = false;
    socUpdate(nk, [{ userId: userId, key: "onboarding", edit: function (v) {
      const steps: string[] = socIsArray(v.steps) ? v.steps : [];
      fresh = steps.indexOf(step) < 0;
      if (fresh) {
        v.steps = steps.concat([step]);
      }
    } }]);
    if (fresh) {
      socUpdate(nk, [{ collection: ANALYTICS, userId: SYSTEM_USER, key: "funnel_" + socDay(socNow()), edit: function (c) {
        c[step] = Number(c[step] || 0) + 1;
      } }]);
    }
  } catch (e) {
    // the funnel never breaks what the player was doing
  }
}

function rpcRetentionDashboard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const days = Math.max(1, Math.min(Math.floor(Number(parseJson(payload).days) || 30), 90));
  const today = socDayIndex(socDay(socNow()));
  const dayList: string[] = [];
  for (let i = days - 1; i >= 0; i--) {
    dayList.push(new Date((today - i) * SOC_DAY_MS).toISOString().substring(0, 10));
  }
  const keys: nkruntime.StorageReadRequest[] = [];
  dayList.forEach(function (d) {
    keys.push({ collection: ANALYTICS, key: "ret_" + d, userId: SYSTEM_USER });
    keys.push({ collection: ANALYTICS, key: "funnel_" + d, userId: SYSTEM_USER });
  });
  const got: { [key: string]: any } = {};
  for (let i = 0; i < keys.length; i += 100) {
    nk.storageRead(keys.slice(i, i + 100)).forEach(function (o) { got[o.key] = socPlain(o.value); });
  }
  let small = false;
  const pct = function (n: number, of: number): number | null { return of >= RET_SMALL ? Math.round((n / of) * 1000) / 10 : null; };
  const cohorts = dayList.map(function (d) {
    const c = got["ret_" + d] || {};
    const installs = Number(c.installs || 0);
    if (installs > 0 && installs < RET_SMALL) {
      small = true;
    }
    return { day: d, installs: installs, d1: Number(c.d1 || 0), d7: Number(c.d7 || 0), d30: Number(c.d30 || 0),
      d1_pct: pct(Number(c.d1 || 0), installs), d7_pct: pct(Number(c.d7 || 0), installs), d30_pct: pct(Number(c.d30 || 0), installs) };
  }).filter(function (c) { return c.installs > 0; });
  const totals: { [step: string]: number } = {};
  dayList.forEach(function (d) {
    const f = got["funnel_" + d] || {};
    FUNNEL_STEPS.forEach(function (s) { totals[s] = Number(totals[s] || 0) + Number(f[s] || 0); });
  });
  const installs = totals.install || 0;
  if (installs > 0 && installs < RET_SMALL) {
    small = true;
  }
  const funnel = FUNNEL_STEPS.map(function (s) { return { step: s, count: totals[s] || 0, pct_of_installs: pct(totals[s] || 0, installs) }; });
  const retInstalls = cohorts.reduce(function (n, c) { return n + c.installs; }, 0);
  const consent = { counted_in_retention: retInstalls, installs_in_funnel: installs,
    note: "Retention counts only players who allowed analytics; the funnel counts every install." };
  const lines: string[] = ["Last " + days + " days"];
  cohorts.slice(-7).forEach(function (c) {
    lines.push(c.day + ": " + c.installs + " new, D1 " + (c.d1_pct === null ? c.d1 : c.d1_pct + "%") + ", D7 " +
      (c.d7_pct === null ? c.d7 : c.d7_pct + "%") + ", D30 " + (c.d30_pct === null ? c.d30 : c.d30_pct + "%"));
  });
  lines.push("Funnel: " + funnel.map(function (f) { return f.step + " " + f.count; }).join(" → "));
  return JSON.stringify({ cohorts: cohorts, funnel: funnel, small: small, consent: consent, text: lines.join("\n") });
}
