// Crew XP, crew level and weekly crew challenges (CRW-004, D-1184). Lead-owned; reads Agent B's crews (crews.ts)
// and match history (progress.ts, verified match reports only).
//   crew_progress_get → {crew_id, xp, level, level_xp, next_level_xp, max_level, week_ends,
//                        challenges: [{id, title, stat, target, progress, done, reward, contributors}], unlocked: [ids]}
//
// Rules:
//   • Crew XP comes ONLY from members' matches played while they were in the crew (AC1): each match adds the
//     player's own match XP (D-113), at most 300 per match and 600 per member per day (India time), so one
//     player grinding can't carry a crew. Private-room matches never count (MM-007).
//   • Crew XP raises a crew level (AC2): level 2 at 1,000, then each level needs 1,000 more than the last; max 30.
//   • 3 weekly challenges per crew, reset Monday midnight India time, picked from match stats only (AC4: nothing
//     about messages, requests, dates or connections can be a stat). Targets scale with the crew's size when the
//     week starts (a crew of 1 gets a 1-person target). Rewards are crew banner colours, looks only (AC3).
//   • A member who leaves keeps what they gave: XP already added stays (edge case). A match is counted once.
//   • Counting happens when any member opens the crew page (the last 50 matches of each member are read), so no
//     extra work runs after every match.
// Storage: crew_progress/<system>/<crewId> {xp, week, size, challenges, unlocked, members: {uid: {last, day, day_xp}}}

const CRP_COLLECTION = "crew_progress";
const CRP_MATCH_CAP = 300;
const CRP_DAY_CAP = 600;
const CRP_MAX_LEVEL = 30;
const CRP_WEEKLY = 3;
const CRP_STATS = ["matches", "extractions", "wins", "eliminations", "revives", "cash"];
const CRP_POOL: { [key: string]: any }[] = [
  { id: "c_play", stat: "matches", per: 5, title: "Play %d matches between you", reward: "banner_ember" },
  { id: "c_extract", stat: "extractions", per: 2, title: "Extract %d times between you", reward: "banner_tide" },
  { id: "c_revive", stat: "revives", per: 3, title: "Revive partners %d times between you", reward: "banner_jade" },
  { id: "c_elim", stat: "eliminations", per: 8, title: "Eliminate %d players between you", reward: "banner_violet" },
  { id: "c_cash", stat: "cash", per: 2000, title: "Carry out %d Cash between you", reward: "banner_gold" },
  { id: "c_win", stat: "wins", per: 0.5, title: "Win %d matches between you", reward: "banner_frost" },
];

// Total crew XP needed to reach `level` (level 1 = 0, 2 = 1,000, 3 = 3,000, 4 = 6,000 …).
function crpLevelXp(level: number): number {
  return 500 * level * (level - 1);
}

function crpLevel(xp: number): number {
  let level = 1;
  while (level < CRP_MAX_LEVEL && xp >= crpLevelXp(level + 1)) {
    level++;
  }
  return level;
}

function crpPick(crewId: string, week: string): { [key: string]: any }[] {
  let h = 0;
  const seed = crewId + "|" + week;
  for (let i = 0; i < seed.length; i++) {
    h = (h * 31 + seed.charCodeAt(i)) >>> 0;
  }
  const pool = CRP_POOL.slice();
  const out: { [key: string]: any }[] = [];
  while (out.length < CRP_WEEKLY && pool.length > 0) {
    h = (h * 1103515245 + 12345) >>> 0;
    out.push(pool.splice(h % pool.length, 1)[0]);
  }
  return out;
}

function crpTarget(def: { [key: string]: any }, size: number): number {
  return Math.max(1, Math.ceil(Number(def.per) * Math.min(Math.max(size, 1), 10)));
}

function crpMatchStats(e: { [key: string]: any }): { [stat: string]: number } {
  return { matches: 1, extractions: e.extracted ? 1 : 0, wins: Number(e.placement) === 1 ? 1 : 0,
    eliminations: Number(e.eliminations || 0), revives: Number(e.revives || 0), cash: Number(e.cash || 0) };
}

// Starts a new week when needed (keeps XP and unlocked banners).
function crpWeek(v: { [key: string]: any }, crewId: string, size: number, now: number): void {
  const week = socChWeek(now);
  if (v.week === week && Array.isArray(v.challenges)) {
    return;
  }
  v.week = week;
  v.size = size;
  v.challenges = crpPick(crewId, week).map(function (d) {
    return { id: d.id, target: crpTarget(d, size), progress: 0, done: false, who: [] };
  });
}

// Adds every member match not counted yet. Returns nothing; edits v.
function crpSync(nk: nkruntime.Nakama, v: { [key: string]: any }, crew: { [key: string]: any }, now: number): void {
  const members: { [key: string]: any }[] = crew.members || [];
  crpWeek(v, String(crew.id), members.length, now);
  v.xp = Number(v.xp || 0);
  v.members = v.members || {};
  v.unlocked = v.unlocked || [];
  const weekStart = socChResets(now).weekly_at - 7 * SOC_DAY_MS;
  const defs: { [id: string]: any } = {};
  for (const d of CRP_POOL) { defs[d.id] = d; }
  for (const m of members) {
    const uid = String(m.id);
    const rec = v.members[uid] || { last: 0, day: "", day_xp: 0 };
    const since = Math.max(Number(m.at || 0), Number(rec.last || 0));
    const history: any[] = socRead(nk, uid, "progress").history || [];
    for (const e of history) {
      const at = Number(e.at || 0);
      if (at <= since || at > now || e.room) {
        continue;
      }
      const day = socChDay(at);
      if (rec.day !== day) {
        rec.day = day;
        rec.day_xp = 0;
      }
      const add = Math.max(0, Math.min(Number(e.xp || 0), CRP_MATCH_CAP, CRP_DAY_CAP - Number(rec.day_xp)));
      rec.day_xp = Number(rec.day_xp) + add;
      v.xp += add;
      if (at >= weekStart) {
        const s = crpMatchStats(e);
        for (const c of v.challenges) {
          const stat = String((defs[c.id] || {}).stat || "");
          const n = Number(s[stat] || 0);
          if (c.done || n <= 0) { continue; }
          c.progress = Math.min(c.target, Number(c.progress) + n);
          if ((c.who || []).indexOf(uid) < 0) { c.who = (c.who || []).concat([uid]); }
          if (c.progress >= c.target) {
            c.done = true;
            const reward = String((defs[c.id] || {}).reward || "");
            if (reward !== "" && v.unlocked.indexOf(reward) < 0) { v.unlocked.push(reward); }
          }
        }
      }
      rec.last = Math.max(Number(rec.last || 0), at);
    }
    v.members[uid] = rec;
  }
}

function crpView(crewId: string, v: { [key: string]: any }, now: number): { [key: string]: any } {
  const xp = Number(v.xp || 0);
  const level = crpLevel(xp);
  const defs: { [id: string]: any } = {};
  for (const d of CRP_POOL) { defs[d.id] = d; }
  return {
    crew_id: crewId, xp: xp, level: level, max_level: CRP_MAX_LEVEL, level_xp: crpLevelXp(level),
    next_level_xp: level >= CRP_MAX_LEVEL ? crpLevelXp(level) : crpLevelXp(level + 1),
    week_ends: socChResets(now).weekly_at, unlocked: (v.unlocked || []).slice(),
    challenges: (v.challenges || []).map(function (c: any) {
      const d = defs[c.id] || {};
      return { id: c.id, title: String(d.title || ""), stat: String(d.stat || ""), target: Number(c.target),
        progress: Number(c.progress || 0), done: c.done === true, reward: String(d.reward || ""),
        contributors: (c.who || []).length };
    }),
  };
}

function rpcCrewProgressGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const crew = socMyCrew(nk, me);
  if (!crew) {
    return JSON.stringify({ crew_id: "" });
  }
  const now = socNow();
  let out: { [key: string]: any } = {};
  socUpdate(nk, [{ collection: CRP_COLLECTION, userId: SYSTEM_USER, key: String(crew.id), edit: function (v) {
    crpSync(nk, v, crew, now);
    out = crpView(String(crew.id), v, now);
  } }]);
  return JSON.stringify(out);
}
