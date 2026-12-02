// Seasons and visible ranks (Agent B task B-31, Stage 4). Decision D-141.
//
//   rank_get {user_id?}   → {season, rp, tier, matches}            your own, or another player's badge (tier + rp)
//   leaderboard_get       → {season, top: [{position, user_id, username, rp, tier}], me: {position, rp, tier} | null}
//
// Rules:
//   • Rank points (RP) are visible and per season; the hidden skill rating (D-114) is separate and never shown.
//   • RP change ONLY from match results (B-8): placement from +30 (1st) to −10 (last), +10 for extracting, +2 per
//     elimination (5 counted). Never below 0. Nothing can buy RP: no RPC except match_result changes them.
//   • Tiers: Bronze 0, Silver 300, Gold 700, Platinum 1200, Diamond 1800, Night Legend 2600.
//   • Soft reset: the first match of a new season starts from half of last season's RP. The season comes from remote
//     config (B-25); with none configured it's "preseason".
//   • Leaderboard: the top 100 of the season and your own position (Nakama's leaderboard, one per season). Players can
//     hide themselves (privacy "leaderboard": "hidden"); blocked players don't appear for each other.
//   • Numbers are tunable in remote config `rank` {placement_max, placement_min, extract, per_elim}.

// Nakama's leaderboard functions (kept here so the shared nakama.d.ts stays the Lead's).
declare namespace nkruntime {
  interface Nakama {
    leaderboardCreate(id: string, authoritative: boolean, sortOrder?: string, operator?: string, resetSchedule?: string | null,
      metadata?: { [key: string]: any } | null, enableRanks?: boolean): void;
    leaderboardRecordWrite(id: string, ownerId: string, username?: string, score?: number, subscore?: number,
      metadata?: { [key: string]: any }): any;
    leaderboardRecordDelete(id: string, ownerId: string): void;
    leaderboardRecordsList(id: string, ownerIds?: string[], limit?: number, cursor?: string, overrideExpiry?: number): any;
  }
}

const RANK_TIERS: any[][] = [[0, "Bronze"], [300, "Silver"], [700, "Gold"], [1200, "Platinum"], [1800, "Diamond"], [2600, "Night Legend"]];
const RANK_TOP = 100;

function socRankTier(rp: number): string {
  let t = "Bronze";
  for (let i = 0; i < RANK_TIERS.length; i++) {
    if (rp >= Number(RANK_TIERS[i][0])) {
      t = String(RANK_TIERS[i][1]);
    }
  }
  return t;
}

function socSeasonId(nk: nkruntime.Nakama): string {
  const s = socSeason(socTuning(nk), socNow());
  return s ? String(s.id) : "preseason";
}

function socRankBoard(season: string): string {
  return "rank_" + season;
}

// RP change for one match result.
function socRankDelta(tuning: { [key: string]: any }, r: SocResult, teams: number): number {
  const o = socTuneObj(tuning.rank);
  const top = socTuneNum(o.placement_max, 30, 0, 100);
  const bottom = socTuneNum(o.placement_min, -10, -100, 0);
  const place = teams > 1 ? Math.round(top - (top - bottom) * (r.placement - 1) / (teams - 1)) : 0;
  return place + (r.extracted ? socTuneNum(o.extract, 10, 0, 50) : 0) + Math.min(r.eliminations, 5) * socTuneNum(o.per_elim, 2, 0, 10);
}

// The player's rank for the current season (soft reset from the last one, not stored until they play).
function socRankNow(nk: nkruntime.Nakama, userId: string, season: string): { rp: number; matches: number } {
  const v = socRead(nk, userId, "rank");
  if (v.season === season) {
    return { rp: Number(v.rp || 0), matches: Number(v.matches || 0) };
  }
  return { rp: v.season ? Math.floor(Number(v.rp || 0) / 2) : 0, matches: 0 };
}

function socHiddenFromBoard(nk: nkruntime.Nakama, userId: string): boolean {
  return socPrivacy(nk, userId).leaderboard === "hidden";
}

function socBoardWrite(nk: nkruntime.Nakama, season: string, userId: string, rp: number): void {
  try {
    try {
      nk.leaderboardCreate(socRankBoard(season), true, "descending", "set", null, { season: season }, true);   // ranks on
    } catch (e) {
      // already there
    }
    const name = String(socRead(nk, userId, "profile").username || "");
    if (socHiddenFromBoard(nk, userId) || name === "") {
      nk.leaderboardRecordDelete(socRankBoard(season), userId);   // hidden, or no username yet: not listed
      return;
    }
    nk.leaderboardRecordWrite(socRankBoard(season), userId, name, rp, 0, {});
  } catch (e) {
    // the leaderboard is a view; the RP in storage are what count
  }
}

// Called by match_result for each player seeing this match for the first time (B-8).
function socRankFromMatch(nk: nkruntime.Nakama, r: SocResult, teams: number): void {
  const season = socSeasonId(nk);
  const delta = socRankDelta(socTuning(nk), r, teams);
  let rp = 0;
  socUpdate(nk, [{ userId: r.user_id, key: "rank", edit: function (v) {
    const start = v.season === season ? Number(v.rp || 0) : v.season ? Math.floor(Number(v.rp || 0) / 2) : 0;
    if (v.season !== season) {
      v.matches = 0;
      v.season = season;
    }
    rp = Math.max(0, start + delta);
    v.rp = rp;
    v.matches = Number(v.matches || 0) + 1;
  } }]);
  socBoardWrite(nk, season, r.user_id, rp);
  socRankBadge(nk, r.user_id, season, socRankTier(rp));   // PRO-008: an earned season badge from Silver up
}

function rpcRankGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const other = socUserIdFrom(parseJson(payload), "user_id");
  const who = other === "" ? me : other;
  if (who !== me) {
    socRequireReady(nk, me);
    if (isBlocked(nk, me, who)) {
      throw socError("Not found.", 5);
    }
  }
  const season = socSeasonId(nk);
  const r = socRankNow(nk, who, season);
  const out: { [key: string]: any } = { season: season, rp: r.rp, tier: socRankTier(r.rp) };
  if (who === me) {
    out.matches = r.matches;
  }
  return JSON.stringify(out);
}

function rpcLeaderboardGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  socRateLimit(nk, me, "leaderboard", 30, 60 * 60 * 1000, "Too many checks. Wait a little and try again.");
  const season = socSeasonId(nk);
  let top: any[] = [];
  let mine: any = null;
  try {
    const list: any = nk.leaderboardRecordsList(socRankBoard(season), [me], RANK_TOP + 20, undefined, 0);
    const records: any[] = (list && list.records) || [];
    let position = 0;
    for (let i = 0; i < records.length && top.length < RANK_TOP; i++) {
      const rec = records[i];
      const id = String(rec.ownerId);
      if (id !== me && isBlocked(nk, me, id)) {
        continue;                                   // blocked players don't appear for each other
      }
      position++;
      top.push({ position: position, user_id: id, username: String(rec.username || ""), rp: Number(rec.score), tier: socRankTier(Number(rec.score)) });
    }
    const own: any[] = (list && list.ownerRecords) || [];
    if (own.length > 0) {
      mine = { position: Number(own[0].rank), rp: Number(own[0].score), tier: socRankTier(Number(own[0].score)) };
    }
  } catch (e) {
    top = [];                                     // no leaderboard yet this season
  }
  return JSON.stringify({ season: season, top: top, me: mine });
}
