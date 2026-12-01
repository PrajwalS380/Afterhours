// Vouches and Chemistry v1 (Agent B task B-4: TRU-001, TRU-003). Decisions D-107 (vouches), D-108 (Chemistry).
//
// Vouches (positive only, real players only):
//   vouch_give {target, match_id, category} → {ok}
//   vouch_summary {user_id?}                → {found, vouches: {great_teammate: n, …}}   n = different people
// Chemistry (how well two teammates play together; only the two of them ever see it):
//   chemistry_get {with}                    → {found, percent, matches, extractions, since}
//   Computed by the server from the end-of-match report (match_roster, see recent.ts). Never sold, never ranked.
//
// Storage (collection "social", server-only, per player):
//   vouches        {by: {category: [last 200 giver ids]}, count: {category: n}}   who vouched (private) and the badge count
//   vouches_given  {items: [{to, match, at}], ever: [ids]}  "one per person per match", the daily cap, and who I
//                                                            ever vouched for (anonymised if I delete my account)
//   chemistry      {pairs: {otherId: {pts, at, matches, extractions, since, seen: [match ids]}}}  same on both sides

const VOUCH_CATEGORIES = ["great_teammate", "clutch", "respectful", "good_comms", "funny"];
const VOUCH_WINDOW_MS = 24 * 60 * 60 * 1000;     // D-107: vouch within 24 hours of the match
const VOUCHES_PER_DAY = 20;
const VOUCH_GIVERS_KEPT = 200;                    // per category, for "same person can't count twice"; oldest dropped
// The badge number itself is a running count (vouches.count), so a popular player's object stays small (~40 KB max).

// D-108: Chemistry points for one match as teammates (per-event caps stop farming one action).
const CHEM_POINTS: { [what: string]: number[] } = {   // [points each, max times per match]
  match: [5, 1],             // played a match on the same team
  extracted: [10, 1],        // both got out
  revive: [6, 3],
  rescue: [12, 1],           // payphone rescue
  vault: [8, 2],             // opened a Two-Key Vault together
  trade_kill: [5, 3],        // avenged each other
  ping_followed: [1, 5],
  near_2min: [1, 5],         // +1 per 2 minutes spent close together
};
const CHEM_HALF_LIFE_MS = 30 * SOC_DAY_MS;        // points lose half their weight every 30 days without playing
const CHEM_SCALE = 60;                            // percent = 100 × (1 − e^(−points / 60))
const CHEM_MAX_PAIRS = 200;
const CHEM_EVENT_TYPES = ["revive", "rescue", "vault", "trade_kill", "ping_followed"];

// ---------------------------------------------------------------- vouches (TRU-001)

function rpcVouchGive(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);
  socRequireReady(nk, me);   // B-0: account gate
  const req = parseJson(payload);
  const target = targetFrom(payload, me);
  const matchId = String(req.match_id || "");
  const category = String(req.category || "");
  if (VOUCH_CATEGORIES.indexOf(category) < 0) {
    throw socError("Pick a vouch.", 3);
  }
  socRequireNoBan(nk, me, "connections");   // B-11
  const now = socNow();
  if (isBlocked(nk, me, target) || !socPlayedMatch(nk, me, target, matchId, now)) {
    // Same answer whether blocked, never played together, or too late: nothing to learn from it.
    throw socError("You can only vouch for players from a recent match.", 7);
  }
  const given = socItems(socRead(nk, me, "vouches_given")).filter(function (v: any) { return now - Number(v.at) < SOC_DAY_MS * 2; });
  for (let i = 0; i < given.length; i++) {
    if (given[i].to === target && given[i].match === matchId) {
      throw socError("You already vouched for this player in this match.", 7);
    }
  }
  if (given.filter(function (v: any) { return now - Number(v.at) < SOC_DAY_MS; }).length >= VOUCHES_PER_DAY) {
    throw socError("You've given a lot of vouches today. Try again tomorrow.", 8);
  }
  socUpdate(nk, [
    { userId: me, key: "vouches_given", edit: function (v) {
      v.items = given.concat([{ to: target, match: matchId, at: now }]);
      // Everyone I ever vouched for (so deleting my account can make those vouches anonymous, B-5).
      const ever: string[] = socIsArray(v.ever) ? v.ever : [];
      if (ever.indexOf(target) < 0) {
        ever.push(target);
      }
      v.ever = ever.slice(-VOUCH_GIVERS_KEPT);
    } },
    { userId: target, key: "vouches", edit: function (v) {
      v.by = v.by || {};
      const givers: string[] = socIsArray(v.by[category]) ? v.by[category] : [];
      if (givers.indexOf(me) < 0) {            // a badge counts different people, so friends can't farm it
        v.count = v.count || {};
        v.count[category] = Number(v.count[category] === undefined ? givers.length : v.count[category]) + 1;
        givers.push(me);
        while (givers.length > VOUCH_GIVERS_KEPT) {
          givers.shift();
        }
      }
      v.by[category] = givers;
    } },
  ]);
  socNotify(nk, target, "vouch_received", "", { category: category });   // B-7: anonymous
  socCheckVouch(nk, me, target);   // B-29: rings and same-device vouches stop counting toward Trust Level
  return JSON.stringify({ ok: true });
}

// True if `me` and `other` were both in match `matchId`, which ended less than 24 hours ago (B-3 data).
function socPlayedMatch(nk: nkruntime.Nakama, me: string, other: string, matchId: string, now: number): boolean {
  if (matchId === "") {
    return false;
  }
  const items = socItems(socRead(nk, me, "recent"));
  for (let i = 0; i < items.length; i++) {
    if (items[i].user === other && items[i].match === matchId && now - Number(items[i].at) < VOUCH_WINDOW_MS) {
      return true;
    }
  }
  return false;
}

// Vouch badges: how many different people gave each category. Never who.
function socVouchCounts(nk: nkruntime.Nakama, userId: string): { [category: string]: number } {
  const v = socRead(nk, userId, "vouches");
  const by = v.by || {};
  const count = v.count || {};
  const out: { [category: string]: number } = {};
  for (let i = 0; i < VOUCH_CATEGORIES.length; i++) {
    const c = VOUCH_CATEGORIES[i];
    out[c] = count[c] !== undefined ? Number(count[c]) : socIsArray(by[c]) ? by[c].length : 0;
  }
  return out;
}

function rpcVouchSummary(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);
  const target = socUserIdFrom(parseJson(payload), "user_id") || me;
  if (target !== me) {
    socRequireReady(nk, me);   // B-0
  }
  if (target !== me && isBlocked(nk, me, target)) {
    return JSON.stringify({ found: false });
  }
  return JSON.stringify({ found: true, vouches: socVouchCounts(nk, target) });
}

// ---------------------------------------------------------------- Chemistry (TRU-003)

interface SocRosterPlayer { user_id: string; team: number; extracted: boolean; near_s: number; }

// Points two teammates earn together in one match (D-108). `events` are already checked.
function socChemPoints(a: SocRosterPlayer, b: SocRosterPlayer, events: any[]): number {
  const used: { [what: string]: number } = {};
  let pts = 0;
  const add = function (what: string, times: number) {
    const rule = CHEM_POINTS[what];
    const n = Math.min(times, rule[1] - (used[what] || 0));
    if (n > 0) {
      used[what] = (used[what] || 0) + n;
      pts += n * rule[0];
    }
  };
  add("match", 1);
  if (a.extracted && b.extracted) {
    add("extracted", 1);
  }
  for (let i = 0; i < events.length; i++) {
    const e = events[i];
    if ((e.by === a.user_id && e.for === b.user_id) || (e.by === b.user_id && e.for === a.user_id)) {
      add(e.type, 1);
    }
  }
  add("near_2min", Math.floor(Math.min(a.near_s, b.near_s) / 120));
  return pts;
}

// Points fade with time: half the weight every 30 days without a new match together.
function socChemDecayed(pair: { [key: string]: any }, now: number): number {
  const age = Math.max(0, now - Number(pair.at || now));
  return Number(pair.pts || 0) * Math.pow(0.5, age / CHEM_HALF_LIFE_MS);
}

function socChemPercent(points: number): number {
  return Math.round(100 * (1 - Math.exp(-points / CHEM_SCALE)));
}

// Adds one match to every pair of human teammates in it (called from match_roster). Safe to repeat: each pair
// remembers the last match ids it counted.
function socChemistryFromMatch(nk: nkruntime.Nakama, players: SocRosterPlayer[], rawEvents: any, matchId: string, now: number): number {
  const ids = players.map(function (p) { return p.user_id; });
  const events = (socIsArray(rawEvents) ? rawEvents : []).slice(0, 500).filter(function (e: any) {
    return e && CHEM_EVENT_TYPES.indexOf(String(e.type)) >= 0 && ids.indexOf(String(e.by)) >= 0 &&
      ids.indexOf(String(e.for)) >= 0 && e.by !== e.for;
  });
  let pairs = 0;
  for (let i = 0; i < players.length; i++) {
    for (let j = i + 1; j < players.length; j++) {
      const a = players[i];
      const b = players[j];
      if (a.team !== b.team) {
        continue;   // Chemistry is about playing together, not against each other
      }
      if (socSameDevice(nk, a.user_id, b.user_id)) {
        continue;   // B-29: two accounts on one phone earn no Chemistry
      }
      const pts = socChemPoints(a, b, events);
      const both = a.extracted && b.extracted;
      let before: { [key: string]: number } | null = null;   // B-21: milestones for the Memory Book
      let after: { [key: string]: number } | null = null;
      const edit = function (other: string, record: boolean) {
        return function (v: { [key: string]: any }) {
          v.pairs = v.pairs || {};
          const p = v.pairs[other] || { pts: 0, at: now, matches: 0, extractions: 0, since: now, seen: [] };
          const seen: string[] = socIsArray(p.seen) ? p.seen : [];
          if (seen.indexOf(matchId) >= 0) {
            return;   // already counted (the game server retried)
          }
          if (record) {
            before = { percent: socChemPercent(socChemDecayed(p, now)), matches: Number(p.matches || 0), extractions: Number(p.extractions || 0) };
          }
          p.pts = socChemDecayed(p, now) + pts;
          p.at = now;
          p.matches = Number(p.matches || 0) + 1;
          p.extractions = Number(p.extractions || 0) + (both ? 1 : 0);
          seen.push(matchId);
          p.seen = seen.slice(-5);
          v.pairs[other] = p;
          socTrimPairs(v);
          if (record) {
            after = { percent: socChemPercent(p.pts), matches: p.matches, extractions: p.extractions };
          }
        };
      };
      socUpdate(nk, [
        { userId: a.user_id, key: "chemistry", edit: edit(b.user_id, true) },
        { userId: b.user_id, key: "chemistry", edit: edit(a.user_id, false) },
      ]);
      if (before && after) {
        socMemoryMilestones(nk, a.user_id, b.user_id, before, after);
      }
      pairs++;
    }
  }
  return pairs;
}

// Keeps the CHEM_MAX_PAIRS most recent partners.
function socTrimPairs(v: { [key: string]: any }): void {
  const keys: string[] = [];
  for (const k in v.pairs) {
    keys.push(k);
  }
  if (keys.length <= CHEM_MAX_PAIRS) {
    return;
  }
  keys.sort(function (x, y) { return Number(v.pairs[x].at) - Number(v.pairs[y].at); });
  for (let i = 0; i < keys.length - CHEM_MAX_PAIRS; i++) {
    delete v.pairs[keys[i]];
  }
}

// Chemistry between `me` and `other` as the pair sees it, or null if they never played together.
function socChemistryWith(nk: nkruntime.Nakama, me: string, other: string): { [key: string]: any } | null {
  const pairs = socRead(nk, me, "chemistry").pairs || {};
  const p = pairs[other];
  if (!p) {
    return null;
  }
  return { percent: socChemPercent(socChemDecayed(p, socNow())), matches: Number(p.matches || 0),
    extractions: Number(p.extractions || 0), since: Number(p.since || 0) };
}

function rpcChemistryGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);
  socRequireReady(nk, me);   // B-0: account gate
  const other = socUserIdFrom(parseJson(payload), "with");
  if (other === "" || other === me) {
    throw socError("Unknown player.", 3);
  }
  // Only the two players themselves can ask (it's read from the caller's own data), and never across a block.
  const chem = isBlocked(nk, me, other) ? null : socChemistryWith(nk, me, other);
  if (!chem) {
    return JSON.stringify({ found: false });
  }
  chem.found = true;
  return JSON.stringify(chem);
}
