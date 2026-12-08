// Events and seasons (Agent B task B-25, LIVE-005/006). Decision D-135.
//
// Both live in remote config (B-10), so the owner can run them without a deploy:
//   season: {id, name, start, end}                      (ms; at most 180 days)
//   events: [{id, name, start, end, modifiers?: ["rain_night", …], challenges: [{id, title, stat, target,
//            coins?, item?}]}]                           (at most 10 events, 60 days each, 10 challenges each)
// Every value is checked; an invalid event or challenge is skipped, never half-used.
//
//   events_get                    → {season: {id, name, start, end} | null,
//                                    events: [{id, name, start, end, active, modifiers,
//                                              challenges: [{id, title, stat, target, progress, done, claimed,
//                                                            reward: {coins, item}}]}]}
//                                    (running events, and ones starting within 7 days without progress)
//                                    news: [{id, title, body, start}]   (HUB-006: newest first)
//   event_claim {event_id, id}    → {ok, coins, item, balance}
//
// HUB-006 (Lead, D-1024): `news: [{id, title, body, start?, end?}]` in remote config is the lobby news board: at most
// 5 shown, title 1–60 characters, body up to 400, plain text only (no links, so nobody can be sent off the app).
// Translations (HUB-006 AC3, D-1130): any of these text fields may come with a version per language, e.g.
// `title_hi`, `body_hinglish`, an event's or season's `name_hi`. The player gets their language's version when it is
// there and valid (same length and no-link rules), else the English one.
//
// Rules:
//   • Event challenges count only match-report stats (the same list as B-22: never social actions) and only while
//     the event runs. Rewards are cosmetic: soft coins (through the ledger, reason "event", at most 200 each) and/or
//     an item that must be a cosmetic from the store catalog (B-15). Nothing pay-to-win, nothing for sale.
//   • `modifiers` are names the game client reads (e.g. "rain_night"); the server never turns them into an advantage.
//   • Seasons: the current season id is stamped on every match in the history (B-8). The first match in a new season
//     softly resets the hidden skill rating halfway back to the start (1000), and season matches/XP start at 0.
//     A season pass is not built (it's a paid product: gate G4).

const EVENT_MAX = 10;
const EVENT_MAX_MS = 60 * SOC_DAY_MS;
const SEASON_MAX_MS = 180 * SOC_DAY_MS;
const EVENT_SOON_MS = 7 * SOC_DAY_MS;
const EVENT_KEEP_MS = 30 * SOC_DAY_MS;

function socSeason(tuning: { [key: string]: any }, now: number): { [key: string]: any } | null {
  const s = socTuneObj(tuning.season);
  const start = Number(s.start);
  const end = Number(s.end);
  if (!/^[a-z0-9_]{1,40}$/.test(String(s.id)) || !(start < end) || end - start > SEASON_MAX_MS || now < start || now >= end) {
    return null;
  }
  return { id: String(s.id), name: evLocal(s, "name", String(s.name || s.id).substring(0, 60), 60), start: start, end: end };
}

// Valid events from config (running or starting soon).
function socEvents(nk: nkruntime.Nakama, tuning: { [key: string]: any }, now: number): { [key: string]: any }[] {
  const raw = socIsArray(tuning.events) ? tuning.events.slice(0, EVENT_MAX) : [];
  const catalog = socCatalog(nk).map(function (it) { return it.id; });
  const out: { [key: string]: any }[] = [];
  for (let i = 0; i < raw.length; i++) {
    const e = raw[i];
    if (!e || typeof e !== "object" || !/^[a-z0-9_]{1,40}$/.test(String(e.id))) {
      continue;
    }
    const start = Number(e.start);
    const end = Number(e.end);
    if (!(start < end) || end - start > EVENT_MAX_MS || now >= end || start - now > EVENT_SOON_MS) {
      continue;
    }
    const challenges: { [key: string]: any }[] = [];
    const list = socIsArray(e.challenges) ? e.challenges.slice(0, 10) : [];
    for (let j = 0; j < list.length; j++) {
      const c = list[j];
      if (!c || typeof c !== "object" || !/^[a-z0-9_]{1,40}$/.test(String(c.id)) || CH_STATS.indexOf(String(c.stat)) < 0) {
        continue;
      }
      const item = c.item === undefined || c.item === null || c.item === "" ? "" : String(c.item);
      if (item !== "" && catalog.indexOf(item) < 0) {
        continue;                                // rewards must be store cosmetics
      }
      challenges.push({ id: String(c.id), title: String(c.title || c.id).substring(0, 80), stat: String(c.stat),
        target: socTuneNum(c.target, 1, 1, 100000), coins: socTuneNum(c.coins, 0, 0, 200), item: item });
    }
    const modifiers = (socIsArray(e.modifiers) ? e.modifiers : []).slice(0, 5).map(function (m: any) { return String(m); })
      .filter(function (m: string) { return /^[a-z0-9_]{1,30}$/.test(m); });
    out.push({ id: String(e.id), name: evLocal(e, "name", String(e.name || e.id).substring(0, 60), 60), start: start, end: end,
      active: now >= start, modifiers: modifiers, challenges: challenges });
  }
  return out;
}

// Called by match_result for each player seeing this match for the first time (B-8).
function socEventsFromMatch(nk: nkruntime.Nakama, r: SocResult, matchEvents: any[], now: number): void {
  const running = socEvents(nk, socTuning(nk), now).filter(function (e) { return e.active && e.challenges.length > 0; });
  if (running.length === 0) {
    return;
  }
  const add = socChStats(r, matchEvents);
  socUpdate(nk, [{ userId: r.user_id, key: "events", edit: function (v) {
    for (let i = 0; i < running.length; i++) {
      const e = running[i];
      const mine = v[e.id] && typeof v[e.id] === "object" ? v[e.id] : { ends: e.end, c: {} };
      mine.ends = e.end;
      for (let j = 0; j < e.challenges.length; j++) {
        const c = e.challenges[j];
        const st = mine.c[c.id] || { progress: 0, claimed: false };
        st.progress = Number(st.progress || 0) + Number(add[c.stat] || 0);
        mine.c[c.id] = st;
      }
      v[e.id] = mine;
    }
    for (const id in v) {
      if (v[id] && typeof v[id] === "object" && now - Number(v[id].ends || 0) > EVENT_KEEP_MS) {
        delete v[id];                            // old events are forgotten after 30 days
      }
    }
  } }]);
}

const NEWS_MAX = 5;
const EV_LINK = /https?:|www\.|\.(com|in|net|org|gg|io)\b/i;

// The player's language version of o[field] (`<field>_<lang>`) when it's valid, else `fallback` (D-1130).
function evLocal(o: { [key: string]: any }, field: string, fallback: string, max: number): string {
  const lang = socLang();
  if (lang === "en") {
    return fallback;
  }
  const v = o[field + "_" + lang];
  const t = typeof v === "string" ? v.trim() : "";
  return t.length >= 1 && t.length <= max && !EV_LINK.test(t) ? t : fallback;
}

function socNews(tuning: { [key: string]: any }, now: number): { [key: string]: any }[] {
  const list: any[] = socIsArray(tuning.news) ? tuning.news.slice(0, 20) : [];
  const out: { [key: string]: any }[] = [];
  list.forEach(function (raw: any) {
    const n = socTuneObj(raw);
    const title = typeof n.title === "string" ? n.title.trim() : "";
    const body = typeof n.body === "string" ? n.body.trim() : "";
    const start = n.start === undefined ? 0 : Number(n.start);
    const end = n.end === undefined ? Infinity : Number(n.end);
    if (!/^[a-z0-9_]{1,40}$/.test(String(n.id)) || title.length < 1 || title.length > 60 || body.length > 400 ||
        /https?:|www\.|\.(com|in|net|org|gg|io)\b/i.test(title + " " + body) || !(start <= now) || !(now < end)) {
      return;                                    // invalid, a link, or not showing now: skipped whole
    }
    out.push({ id: String(n.id), title: evLocal(n, "title", title, 60), body: body === "" ? "" : evLocal(n, "body", body, 400),
      start: start });
  });
  out.sort(function (a, b) { return b.start - a.start; });
  return out.slice(0, NEWS_MAX);
}

function rpcEventsGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const now = socNow();
  const tuning = socTuning(nk);
  const mine = socRead(nk, me, "events");
  return JSON.stringify({
    season: socSeason(tuning, now),
    news: socNews(tuning, now),
    events: socEvents(nk, tuning, now).map(function (e) {
      const st = (mine[e.id] && mine[e.id].c) || {};
      return { id: e.id, name: e.name, start: e.start, end: e.end, active: e.active, modifiers: e.modifiers,
        challenges: e.challenges.map(function (c: any) {
          const p = Math.min(Number((st[c.id] || {}).progress || 0), c.target);
          return { id: c.id, title: c.title, stat: c.stat, target: c.target, progress: e.active ? p : 0, done: e.active && p >= c.target,
            claimed: (st[c.id] || {}).claimed === true, reward: { coins: c.coins, item: c.item } };
        }) };
    }),
  });
}

function rpcEventClaim(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const now = socNow();
  const e = socEvents(nk, socTuning(nk), now).filter(function (x) { return x.active && x.id === String(req.event_id || ""); })[0];
  const c = e ? e.challenges.filter(function (x: any) { return x.id === String(req.id || ""); })[0] : null;
  if (!e || !c) {
    throw socError("That event challenge isn't running.", 5);
  }
  let problem = "";
  socUpdate(nk, [{ userId: me, key: "events", edit: function (v) {
    problem = "";
    const st = v[e.id] && v[e.id].c ? v[e.id].c[c.id] : null;
    if (!st || Number(st.progress || 0) < c.target) {
      problem = "Not finished yet.";
      return;
    }
    if (st.claimed === true) {
      problem = "Already claimed.";
      return;
    }
    st.claimed = true;
  } }]);
  if (problem !== "") {
    throw socError(problem, problem === "Already claimed." ? 8 : 3);
  }
  if (c.coins > 0) {
    socCoins(nk, me, c.coins, "event", e.id + ":" + c.id);
  }
  if (c.item !== "") {
    socUpdate(nk, [{ userId: me, key: "cosmetics", edit: function (v) {
      const owned: string[] = socIsArray(v.owned) ? v.owned : [];
      if (owned.indexOf(c.item) < 0) {
        owned.push(c.item);
      }
      v.owned = owned;
    } }]);
  }
  return JSON.stringify({ ok: true, coins: c.coins, item: c.item, balance: socBalance(nk, me) });
}

// Season bookkeeping inside the B-8 progress edit: soft-reset the hidden rating at the first match of a new season.
function socSeasonOnMatch(v: { [key: string]: any }, season: { [key: string]: any } | null, xp: number): string {
  if (!season) {
    return "";
  }
  if (v.season !== season.id) {
    if (v.season !== undefined) {
      v.last_season = { id: v.season, xp: Number(v.season_xp || 0) };   // PRG-005 (Lead): Night Pass settles it later
    }
    if (v.season !== undefined && v.mmr !== undefined) {
      v.mmr = MMR_START + (Number(v.mmr) - MMR_START) / 2;    // soft reset: halfway back to the start
    }
    v.season = season.id;
    v.season_matches = 0;
    v.season_xp = 0;
  }
  v.season_matches = Number(v.season_matches || 0) + 1;
  v.season_xp = Number(v.season_xp || 0) + xp;
  return season.id;
}
