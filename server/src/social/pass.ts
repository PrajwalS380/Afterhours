// Night Pass, free track only (Agent B task B-32, Stage 4). Decision D-142.
//
//   pass_get              → {season, points, levels: [{level, at, item, unlocked, claimed}], paid_track: false}
//   pass_claim {level}    → {ok, item}                      the cosmetic is added to what you own
//
// Rules:
//   • Pass points per season: the XP from your matches (B-8) plus 50 for each challenge you claim (B-22).
//     A new season (B-25; "preseason" when none) starts from 0.
//   • Every level gives one fixed cosmetic from the store catalogue (B-15): no random rewards, nothing that helps you
//     win. A cosmetic you already own still counts as claimed (no duplicates, no refunds into coins).
//   • There is NO paid track. A paid track needs gate G4 and the owner's approval.
//   • The track can be replaced in remote config `night_pass` ([{at, item}], up to 30 levels); items that aren't
//     store cosmetics are dropped and points must go up.

const PASS_CHALLENGE_POINTS = 50;
const PASS_DEFAULT: any[][] = [
  [300, "acc_round_glasses"], [800, "emote_slow_clap"], [1500, "hair_braid_silver"], [2500, "frame_neon_border"],
  [3500, "outfit_night_market_tee"], [5000, "emote_umbrella_twirl"], [7000, "skin_vesper_chrome"], [9000, "outfit_rain_jacket_pink"],
];

function socPassTrack(nk: nkruntime.Nakama): { at: number; item: string }[] {
  const raw = socTuning(nk).night_pass;
  const catalog = socCatalog(nk).map(function (it) { return String(it.id); });
  const list = socIsArray(raw) ? raw.slice(0, 30).map(function (r: any) { return [r && r.at, r && r.item]; }) : PASS_DEFAULT;
  const out: { at: number; item: string }[] = [];
  let last = 0;
  for (let i = 0; i < list.length; i++) {
    const at = socTuneNum(list[i][0], -1, 1, 10000000);
    const item = String(list[i][1] || "");
    if (at > last && catalog.indexOf(item) >= 0) {
      out.push({ at: at, item: item });
      last = at;
    }
  }
  return out.length > 0 ? out : PASS_DEFAULT.map(function (r) { return { at: Number(r[0]), item: String(r[1]) }; });
}

function socPassAdd(nk: nkruntime.Nakama, userId: string, points: number): void {
  if (points <= 0) {
    return;
  }
  const season = socSeasonId(nk);
  socUpdate(nk, [{ userId: userId, key: "pass", edit: function (v) {
    if (v.season !== season) {
      v.season = season;
      v.points = 0;
      v.claimed = [];
    }
    v.points = Number(v.points || 0) + points;
  } }]);
}

// Called by match_result for each player seeing this match for the first time (B-8).
function socPassFromMatch(nk: nkruntime.Nakama, userId: string, xp: number): void {
  socPassAdd(nk, userId, Math.max(0, Math.floor(xp)));
}

// Called by challenge_claim (B-22).
function socPassFromChallenge(nk: nkruntime.Nakama, userId: string): void {
  socPassAdd(nk, userId, PASS_CHALLENGE_POINTS);
}

function socPassState(nk: nkruntime.Nakama, userId: string): { season: string; points: number; claimed: number[] } {
  const season = socSeasonId(nk);
  const v = socRead(nk, userId, "pass");
  if (v.season !== season) {
    return { season: season, points: 0, claimed: [] };
  }
  return { season: season, points: Number(v.points || 0), claimed: socIsArray(v.claimed) ? v.claimed : [] };
}

function rpcPassGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const st = socPassState(nk, me);
  const track = socPassTrack(nk);
  return JSON.stringify({ season: st.season, points: st.points, paid_track: false,
    levels: track.map(function (l, i) {
      return { level: i + 1, at: l.at, item: l.item, unlocked: st.points >= l.at, claimed: st.claimed.indexOf(i + 1) >= 0 };
    }) });
}

function rpcPassClaim(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const level = Math.floor(Number(parseJson(payload).level));
  const track = socPassTrack(nk);
  if (!(level >= 1 && level <= track.length)) {
    throw socError("Pick a level of the Night Pass.", 3);
  }
  const season = socSeasonId(nk);
  const item = track[level - 1].item;
  let problem = "";
  socUpdate(nk, [{ userId: me, key: "pass", edit: function (v) {
    problem = "";
    if (v.season !== season || Number(v.points || 0) < track[level - 1].at) {
      problem = "Not unlocked yet. Play more matches to earn pass points.";
      return;
    }
    const claimed: number[] = socIsArray(v.claimed) ? v.claimed : [];
    if (claimed.indexOf(level) >= 0) {
      problem = "Already claimed.";
      return;
    }
    claimed.push(level);
    v.claimed = claimed;
  } }]);
  if (problem !== "") {
    throw socError(problem, problem === "Already claimed." ? 8 : 9);
  }
  socUpdate(nk, [{ userId: me, key: "cosmetics", edit: function (v) {
    const owned: string[] = socIsArray(v.owned) ? v.owned : [];
    if (owned.indexOf(item) < 0) {
      owned.push(item);
    }
    v.owned = owned;
  } }]);
  return JSON.stringify({ ok: true, item: item });
}
