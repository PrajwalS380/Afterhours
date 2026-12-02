// Daily and weekly challenges (Agent B task B-22, PRG-003). Decision D-132.
//
//   challenges_get                 → {daily: [C], weekly: [C], rerolls: {daily, weekly}, resets: {daily_at, weekly_at},
//                                     coins_today, coins_cap}
//       C = {id, period, title, stat, target, progress, done, claimed, coins}
//   challenge_claim  {id}          → {ok, added, balance}      coins through the B-15 ledger ("challenge")
//   challenge_reroll {id}          → the same as challenges_get   one reroll a day (daily) and one a week (weekly)
//
// Rules:
//   • 3 daily and 5 weekly challenges per player, picked from a pool (code defaults or remote config `challenges`).
//   • Progress comes ONLY from match reports: matches, extractions, wins, top-2 finishes, eliminations, revives,
//     minutes alive, Cash carried out, vaults and payphone rescues. Never social actions (CON-009): nothing about
//     requests, chats, vouches, dates or connections can ever be a challenge stat.
//   • Days and weeks reset at midnight India time (IST); weeks start on Monday.
//   • Coins from challenges: at most 200 a day (remote config `challenge_coins_per_day`, 0…500). Once the limit is
//     reached, claims wait until tomorrow (the challenge stays unclaimed, so a weekly one isn't lost).

const CH_STATS = ["matches", "extractions", "wins", "top2", "eliminations", "revives", "alive_min", "cash", "vaults", "rescues"];
const CH_DAILY = 3;
const CH_WEEKLY = 5;
const CH_IST_MS = 5.5 * 60 * 60 * 1000;
const CH_COINS_PER_DAY = 200;

const CH_POOL: { [key: string]: any }[] = [
  { id: "d_play3", period: "daily", stat: "matches", target: 3, coins: 20, title: "Play 3 matches" },
  { id: "d_extract1", period: "daily", stat: "extractions", target: 1, coins: 25, title: "Extract once" },
  { id: "d_revive2", period: "daily", stat: "revives", target: 2, coins: 25, title: "Revive your partner 2 times" },
  { id: "d_elim5", period: "daily", stat: "eliminations", target: 5, coins: 25, title: "Eliminate 5 players" },
  { id: "d_alive20", period: "daily", stat: "alive_min", target: 20, coins: 20, title: "Stay alive for 20 minutes in total" },
  { id: "d_cash500", period: "daily", stat: "cash", target: 500, coins: 25, title: "Carry out 500 Cash" },
  { id: "d_top2", period: "daily", stat: "top2", target: 1, coins: 30, title: "Finish 1st or 2nd" },
  { id: "w_play15", period: "weekly", stat: "matches", target: 15, coins: 60, title: "Play 15 matches" },
  { id: "w_extract8", period: "weekly", stat: "extractions", target: 8, coins: 80, title: "Extract 8 times" },
  { id: "w_revive10", period: "weekly", stat: "revives", target: 10, coins: 70, title: "Revive your partner 10 times" },
  { id: "w_elim30", period: "weekly", stat: "eliminations", target: 30, coins: 70, title: "Eliminate 30 players" },
  { id: "w_vault3", period: "weekly", stat: "vaults", target: 3, coins: 80, title: "Open 3 vaults with your partner" },
  { id: "w_rescue2", period: "weekly", stat: "rescues", target: 2, coins: 70, title: "Rescue your partner from a payphone twice" },
  { id: "w_win3", period: "weekly", stat: "wins", target: 3, coins: 100, title: "Win 3 matches" },
  { id: "w_cash5000", period: "weekly", stat: "cash", target: 5000, coins: 80, title: "Carry out 5,000 Cash" },
];

// The pool: remote config `challenges` (each checked; anything with an unknown stat is dropped), else the defaults.
function socChallengePool(tuning: { [key: string]: any }): { [key: string]: any }[] {
  const raw = tuning.challenges;
  if (!socIsArray(raw)) {
    return CH_POOL;
  }
  const out: { [key: string]: any }[] = [];
  for (let i = 0; i < raw.length && out.length < 100; i++) {
    const c = raw[i];
    if (!c || typeof c !== "object" || CH_STATS.indexOf(String(c.stat)) < 0 || (c.period !== "daily" && c.period !== "weekly") ||
        !/^[a-z0-9_]{1,40}$/.test(String(c.id))) {
      continue;
    }
    out.push({ id: String(c.id), period: c.period, stat: String(c.stat), target: socTuneNum(c.target, 1, 1, 100000),
      coins: socTuneNum(c.coins, 0, 0, 200), title: String(c.title || "").substring(0, 80) || String(c.id) });
  }
  const daily = out.filter(function (c) { return c.period === "daily"; }).length;
  const weekly = out.length - daily;
  return daily >= CH_DAILY && weekly >= CH_WEEKLY ? out : CH_POOL;   // never fewer than the player needs
}

function socChDay(now: number): string {
  return socDay(now + CH_IST_MS);
}

function socChWeek(now: number): string {
  const days = Math.floor((now + CH_IST_MS) / SOC_DAY_MS);   // 1970-01-01 was a Thursday
  return "w" + Math.floor((days + 3) / 7);
}

function socChResets(now: number): { daily_at: number; weekly_at: number } {
  const days = Math.floor((now + CH_IST_MS) / SOC_DAY_MS);
  const nextDay = (days + 1) * SOC_DAY_MS - CH_IST_MS;
  const weekStart = (Math.floor((days + 3) / 7) * 7 - 3) * SOC_DAY_MS - CH_IST_MS;
  return { daily_at: nextDay, weekly_at: weekStart + 7 * SOC_DAY_MS };
}

// Picks `count` challenges of `period` for a player (stable for that day/week), skipping `avoid` ids.
function socChPick(pool: { [key: string]: any }[], period: string, count: number, salt: string, avoid: string[]): any[] {
  const list = pool.filter(function (c) { return c.period === period && avoid.indexOf(c.id) < 0; });
  list.sort(function (x, y) { return socHash(salt + x.id, 1000003) - socHash(salt + y.id, 1000003); });
  return list.slice(0, count).map(function (c) { return { id: c.id, progress: 0, claimed: false }; });
}

// Fresh state for the current day/week (keeps what's still current).
function socChCurrent(v: { [key: string]: any }, userId: string, now: number, pool: { [key: string]: any }[]): void {
  const day = socChDay(now);
  const week = socChWeek(now);
  if (v.day !== day || !socIsArray(v.daily)) {
    v.day = day;
    v.daily = socChPick(pool, "daily", CH_DAILY, userId + ":" + day, []);
    v.reroll_daily = 0;
    v.coins_day = day;
    v.coins = 0;
  }
  if (v.week !== week || !socIsArray(v.weekly)) {
    v.week = week;
    v.weekly = socChPick(pool, "weekly", CH_WEEKLY, userId + ":" + week, []);
    v.reroll_weekly = 0;
  }
}

function socChView(v: { [key: string]: any }, pool: { [key: string]: any }[], coinsCap: number, now: number): { [key: string]: any } {
  const byId: { [id: string]: any } = {};
  for (let i = 0; i < pool.length; i++) {
    byId[pool[i].id] = pool[i];
  }
  const show = function (period: string) {
    return function (c: any) {
      const t = byId[c.id] || { title: c.id, stat: "matches", target: 1, coins: 0 };
      const progress = Math.min(Number(c.progress || 0), Number(t.target));
      return { id: c.id, period: period, title: t.title, stat: t.stat, target: t.target, progress: progress,
        done: progress >= Number(t.target), claimed: c.claimed === true, coins: t.coins };
    };
  };
  return {
    daily: (v.daily || []).map(show("daily")), weekly: (v.weekly || []).map(show("weekly")),
    rerolls: { daily: Math.max(0, 1 - Number(v.reroll_daily || 0)), weekly: Math.max(0, 1 - Number(v.reroll_weekly || 0)) },
    resets: socChResets(now), coins_today: Number(v.coins || 0), coins_cap: coinsCap,
  };
}

// What one match adds to each challenge stat for this player (also used by events, B-25).
function socChStats(r: SocResult, events: any[]): { [stat: string]: number } {
  return {
    matches: 1, extractions: r.extracted ? 1 : 0, wins: r.placement === 1 ? 1 : 0, top2: r.placement <= 2 ? 1 : 0,
    eliminations: r.eliminations, revives: r.revives, alive_min: Math.floor(r.alive_s / 60), cash: r.cash,
    vaults: events.filter(function (e: any) { return e && e.type === "vault" && e.by === r.user_id; }).length,
    rescues: events.filter(function (e: any) { return e && e.type === "rescue" && e.by === r.user_id; }).length,
  };
}

// Called by match_result for each player seeing this match for the first time (B-8).
function socChallengesFromMatch(nk: nkruntime.Nakama, r: SocResult, events: any[], now: number): void {
  const add = socChStats(r, events);
  const pool = socChallengePool(socTuning(nk));
  const stat: { [id: string]: string } = {};
  for (let i = 0; i < pool.length; i++) {
    stat[pool[i].id] = pool[i].stat;
  }
  socUpdate(nk, [{ userId: r.user_id, key: "challenges", edit: function (v) {
    socChCurrent(v, r.user_id, now, pool);
    const bump = function (c: any) { c.progress = Number(c.progress || 0) + Number(add[stat[c.id]] || 0); };
    v.daily.forEach(bump);
    v.weekly.forEach(bump);
  } }]);
}

function rpcChallengesGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const tuning = socTuning(nk);
  const pool = socChallengePool(tuning);
  const now = socNow();
  const v = socRead(nk, me, "challenges");
  socChCurrent(v, me, now, pool);   // shown fresh; stored on the next match, claim or reroll
  return JSON.stringify(socChView(v, pool, socTuneNum(tuning.challenge_coins_per_day, CH_COINS_PER_DAY, 0, 500), now));
}

function rpcChallengeClaim(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const id = String(parseJson(payload).id || "");
  const tuning = socTuning(nk);
  const pool = socChallengePool(tuning);
  const cap = socTuneNum(tuning.challenge_coins_per_day, CH_COINS_PER_DAY, 0, 500);
  const now = socNow();
  let problem = "";
  let added = 0;
  socUpdate(nk, [{ userId: me, key: "challenges", edit: function (v) {
    problem = "";
    added = 0;
    socChCurrent(v, me, now, pool);
    const c = v.daily.concat(v.weekly).filter(function (x: any) { return x.id === id; })[0];
    const t = pool.filter(function (x) { return x.id === id; })[0];
    if (!c || !t) {
      problem = "That challenge isn't yours right now.";
      return;
    }
    if (c.claimed === true) {
      problem = "Already claimed.";
      return;
    }
    if (Number(c.progress || 0) < Number(t.target)) {
      problem = "Not finished yet.";
      return;
    }
    const left = cap - Number(v.coins || 0);
    if (left <= 0 && Number(t.coins) > 0) {
      problem = "You've reached today's coin limit from challenges. Claim this one tomorrow.";
      return;                                  // not marked claimed: a weekly one can still be claimed later
    }
    c.claimed = true;
    added = Math.max(0, Math.min(Number(t.coins), left));
    v.coins = Number(v.coins || 0) + added;
  } }]);
  if (problem !== "") {
    throw socError(problem, problem === "Already claimed." || problem.indexOf("coin limit") >= 0 ? 8 : problem === "Not finished yet." ? 3 : 5);
  }
  if (added > 0) {
    socCoins(nk, me, added, "challenge", id);
  }
  socPassFromChallenge(nk, me);   // B-32: a claimed challenge also moves the Night Pass
  return JSON.stringify({ ok: true, added: added, balance: socBalance(nk, me) });
}

function rpcChallengeReroll(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const id = String(parseJson(payload).id || "");
  const tuning = socTuning(nk);
  const pool = socChallengePool(tuning);
  const now = socNow();
  let problem = "";
  let view: { [key: string]: any } = {};
  socUpdate(nk, [{ userId: me, key: "challenges", edit: function (v) {
    problem = "";
    socChCurrent(v, me, now, pool);
    const period = v.daily.some(function (x: any) { return x.id === id; }) ? "daily" : v.weekly.some(function (x: any) { return x.id === id; }) ? "weekly" : "";
    if (period === "") {
      problem = "That challenge isn't yours right now.";
      return;
    }
    const used = Number(v["reroll_" + period] || 0);
    const list: any[] = v[period];
    const c = list.filter(function (x: any) { return x.id === id; })[0];
    if (used >= 1) {
      problem = period === "daily" ? "You've used today's reroll." : "You've used this week's reroll.";
      return;
    }
    if (c.claimed === true || Number(c.progress || 0) > 0) {
      problem = "You can only swap a challenge you haven't started.";
      return;
    }
    const fresh = socChPick(pool, period, 1, me + ":" + now, list.map(function (x: any) { return x.id; }));
    if (fresh.length === 0) {
      problem = "No other challenge is available.";
      return;
    }
    v[period] = list.map(function (x: any) { return x.id === id ? fresh[0] : x; });
    v["reroll_" + period] = used + 1;
    view = socChView(v, pool, socTuneNum(tuning.challenge_coins_per_day, CH_COINS_PER_DAY, 0, 500), now);
  } }]);
  if (problem !== "") {
    throw socError(problem, problem.indexOf("reroll") >= 0 ? 8 : problem.indexOf("isn't yours") >= 0 ? 5 : 3);
  }
  return JSON.stringify(view);
}
