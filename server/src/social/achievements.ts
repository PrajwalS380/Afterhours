// Achievements (PRG-004). Decision D-164.
//
//   achievements_get → {achievements: [{id, category, title, target, progress, unlocked, at}]}
//   achievement_revoke {user_id, id, reason} (moderators) → {ok}   for exploits; logged in the audit
//
// • Categories: combat, exploration, teamwork, single_player (AC1); defined as data below.
// • Only VERIFIED stats count (AC2): numbers the server itself received from a game server's signed match report
//   (B-8, T-35), secured clues (SYS-M6), accusations it checked (SYS-M6) and the tutorial checkpoints (DR-008).
//   Never anything social (AC4): no connections, chats, vouches, dates or emotes.
// • Each unlocked achievement gives an earned profile badge "badge_ach_<id>" (AC3, PRO-008). No coins: nothing here
//   can be bought or turned into an advantage.
// • Retroactive (edge case "computed on release"): the first time a player's achievements are read, the counters are
//   filled from their existing progress (total matches and the last 50 matches' history).
// Storage: social/<user>/achievements {stats: {...}, unlocked: [{id, at}], backfilled}

const ACH_STATS = ["eliminations", "downs", "extractions", "matches", "vaults", "clues_secured", "revives", "rescues",
  "wins", "cases_solved", "case_files_solved", "tutorial_done"];
const ACHIEVEMENTS: { id: string; category: string; stat: string; target: number; title: string }[] = [
  { id: "first_elimination", category: "combat", stat: "eliminations", target: 1, title: "First takedown" },
  { id: "eliminations_100", category: "combat", stat: "eliminations", target: 100, title: "Hundred down" },
  { id: "downs_survived_50", category: "combat", stat: "downs", target: 50, title: "Still standing" },
  { id: "first_extraction", category: "exploration", stat: "extractions", target: 1, title: "Out alive" },
  { id: "extractions_50", category: "exploration", stat: "extractions", target: 50, title: "Last boat regular" },
  { id: "vaults_10", category: "exploration", stat: "vaults", target: 10, title: "Safecracker" },
  { id: "clues_secured_10", category: "exploration", stat: "clues_secured", target: 10, title: "Evidence hunter" },
  { id: "revives_25", category: "teamwork", stat: "revives", target: 25, title: "Field medic" },
  { id: "rescues_5", category: "teamwork", stat: "rescues", target: 5, title: "Payphone hero" },
  { id: "wins_10", category: "teamwork", stat: "wins", target: 10, title: "Top of the night" },
  { id: "cases_solved_5", category: "teamwork", stat: "cases_solved", target: 5, title: "Crew detectives" },
  { id: "tutorial_done", category: "single_player", stat: "tutorial_done", target: 1, title: "The night it started" },
  { id: "case_files_10", category: "single_player", stat: "case_files_solved", target: 10, title: "Case closed" },
];

// Adds verified amounts to a player's counters and unlocks what they reach (badge included).
function socAchAdd(nk: nkruntime.Nakama, userId: string, add: { [stat: string]: number }): string[] {
  let fresh: string[] = [];
  socUpdate(nk, [{ userId: userId, key: "achievements", edit: function (v) {
    fresh = [];
    const stats = v.stats && typeof v.stats === "object" ? v.stats : {};
    for (const k in add) {
      if (ACH_STATS.indexOf(k) >= 0 && Number(add[k]) > 0) {
        stats[k] = Number(stats[k] || 0) + Math.floor(Number(add[k]));
      }
    }
    v.stats = stats;
    fresh = socAchUnlock(v);
  } }]);
  for (let i = 0; i < fresh.length; i++) {
    socBadgeGrant(nk, userId, "badge_ach_" + fresh[i]);
  }
  return fresh;
}

// Marks newly reached achievements in v (returns their ids).
function socAchUnlock(v: { [key: string]: any }): string[] {
  const unlocked: any[] = socIsArray(v.unlocked) ? v.unlocked : [];
  const revoked: string[] = socIsArray(v.revoked) ? v.revoked : [];
  const out: string[] = [];
  const stats = v.stats || {};
  ACHIEVEMENTS.forEach(function (a) {
    if (Number(stats[a.stat] || 0) >= a.target && revoked.indexOf(a.id) < 0 &&
        !unlocked.some(function (u: any) { return u.id === a.id; })) {
      unlocked.push({ id: a.id, at: socNow() });
      out.push(a.id);
    }
  });
  v.unlocked = unlocked;
  return out;
}

// From a checked match report (B-8), once per player and match.
function socAchFromMatch(nk: nkruntime.Nakama, r: SocResult, events: any[]): void {
  const mine = function (type: string) { return events.filter(function (e: any) { return e.by === r.user_id && e.type === type; }).length; };
  socAchAdd(nk, r.user_id, { matches: 1, eliminations: Math.min(Number(r.eliminations || 0), 11), downs: Math.min(Number(r.downs || 0), 30),
    revives: Math.min(Number(r.revives || 0), 30), extractions: r.extracted ? 1 : 0, wins: Number(r.placement) === 1 ? 1 : 0,
    vaults: mine("vault"), rescues: mine("rescue"), clues_secured: mine("clue_secured") });
}

// Retroactive: counters from the existing progress, once.
function socAchBackfill(nk: nkruntime.Nakama, userId: string): void {
  const prog = socRead(nk, userId, "progress");
  if (Number(prog.matches || 0) === 0) {
    socUpdate(nk, [{ userId: userId, key: "achievements", edit: function (v) { v.backfilled = true; } }]);
    return;
  }
  const history: any[] = prog.history || [];
  const sum = function (f: string) { return history.reduce(function (n: number, h: any) { return n + Number(h[f] || 0); }, 0); };
  let fresh: string[] = [];
  socUpdate(nk, [{ userId: userId, key: "achievements", edit: function (v) {
    fresh = [];
    if (v.backfilled === true) {
      return;
    }
    const s = v.stats && typeof v.stats === "object" ? v.stats : {};
    s.matches = Math.max(Number(s.matches || 0), Number(prog.matches || 0));
    s.eliminations = Math.max(Number(s.eliminations || 0), sum("eliminations"));
    s.downs = Math.max(Number(s.downs || 0), sum("downs"));
    s.revives = Math.max(Number(s.revives || 0), sum("revives"));
    s.extractions = Math.max(Number(s.extractions || 0), history.filter(function (h: any) { return h.extracted === true; }).length);
    s.wins = Math.max(Number(s.wins || 0), history.filter(function (h: any) { return Number(h.placement) === 1; }).length);
    v.stats = s;
    v.backfilled = true;
    fresh = socAchUnlock(v);
  } }]);
  fresh.forEach(function (id) { socBadgeGrant(nk, userId, "badge_ach_" + id); });
}

function rpcAchievementsGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  if (socRead(nk, me, "achievements").backfilled !== true) {
    socAchBackfill(nk, me);
  }
  const v = socRead(nk, me, "achievements");
  const stats = v.stats || {};
  const unlocked: any[] = v.unlocked || [];
  return JSON.stringify({ achievements: ACHIEVEMENTS.map(function (a) {
    const u = unlocked.filter(function (x: any) { return x.id === a.id; })[0];
    return { id: a.id, category: a.category, title: a.title, target: a.target, progress: Math.min(Number(stats[a.stat] || 0), a.target),
      unlocked: !!u, at: u ? Number(u.at) : 0 };
  }) });
}

function rpcAchievementRevoke(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const target = socUserIdFrom(req, "user_id");
  const id = String(req.id || "");
  const reason = String(req.reason || "").substring(0, 200);
  if (target === "" || !ACHIEVEMENTS.some(function (a) { return a.id === id; }) || reason.trim() === "") {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [{ userId: target, key: "achievements", edit: function (v) {
    v.unlocked = (socIsArray(v.unlocked) ? v.unlocked : []).filter(function (u: any) { return u.id !== id; });
    const revoked: string[] = socIsArray(v.revoked) ? v.revoked : [];
    if (revoked.indexOf(id) < 0) { revoked.push(id); }
    v.revoked = revoked;                          // an exploited achievement doesn't come back by itself
  } }]);
  socBadgeRevoke(nk, target, "badge_ach_" + id);
  socAudit(nk, admin, "achievement_revoke", { target: target, id: id, reason: reason });
  return JSON.stringify({ ok: true });
}
