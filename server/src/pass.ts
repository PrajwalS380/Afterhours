// Night Pass: the season reward track (PRG-005, D-1077). Lead-owned.
//
//   pass_get              → {season: {id, name, end} | null, xp, tier, tier_xp, tiers, premium, premium_on_sale: false,
//                            free: [{tier, reward, unlocked, claimed}], premium_track: [{tier, reward, unlocked, claimed}],
//                            granted: [{tier, reward}]}   (granted: last season's unclaimed free rewards, just given)
//   pass_claim {tier, track: "free" | "premium"} → {ok, reward, balance}
//
// Rules:
//   • Pass XP = the XP you earned from matches this season (progress.season_xp, B-25). Rooms and bot practice
//     don't count toward a season (they don't stamp it). 30 tiers, 1,000 XP each (remote config `pass.tier_xp`).
//   • Every reward is cosmetic: soft coins (free track only, small) or a cosmetic item (only id, type, name; a
//     cosmetic type). The whole track is visible before anyone could buy anything (AC3).
//   • The premium track is shown but NOT on sale (AC4: only after gate G4). There is no buy endpoint. `premium` is
//     only ever set by a future, verified Google Play purchase.
//   • Season ends: on the next pass_get, unclaimed free rewards you had unlocked last season are given automatically.
//   • No random rewards, no trading, nothing that changes gameplay, matchmaking or visibility (D-93, ECO-006).

const PASS_TIERS = 30;
const PASS_TIER_XP_DEFAULT = 1000;
const PASS_ITEM_TYPES = ["outfit", "hair", "accessory", "weapon_skin", "emote", "frame"];

// Night Pass cosmetics (fictional names, D-16). Only these fields; the cosmetic guard below checks every one.
const PASS_ITEMS: { [id: string]: { [key: string]: any } } = {
  np_frame_streetlight: { id: "np_frame_streetlight", type: "frame", name: "Streetlight Frame" },
  np_emote_coin_flip: { id: "np_emote_coin_flip", type: "emote", name: "Coin Flip" },
  np_outfit_late_shift: { id: "np_outfit_late_shift", type: "outfit", name: "Late Shift Jacket" },
  np_acc_night_visor: { id: "np_acc_night_visor", type: "accessory", name: "Night Visor" },
  np_skin_breaker_wet_neon: { id: "np_skin_breaker_wet_neon", type: "weapon_skin", name: "Breaker — Wet Neon" },
  np_hair_rain_slick: { id: "np_hair_rain_slick", type: "hair", name: "Rain-Slick Undercut" },
  np_emote_umbrella_bow: { id: "np_emote_umbrella_bow", type: "emote", name: "Umbrella Bow" },
  np_outfit_harbour_coat: { id: "np_outfit_harbour_coat", type: "outfit", name: "Harbour Long Coat" },
  np_frame_tail_lights: { id: "np_frame_tail_lights", type: "frame", name: "Tail-Light Frame" },
  np_skin_kestrel_midnight: { id: "np_skin_kestrel_midnight", type: "weapon_skin", name: "Kestrel AR — Midnight Tape" },
  np_acc_earpiece: { id: "np_acc_earpiece", type: "accessory", name: "Chrome Earpiece" },
  np_emote_last_call: { id: "np_emote_last_call", type: "emote", name: "Last Call Toast" },
  np_outfit_rooftop_bomber: { id: "np_outfit_rooftop_bomber", type: "outfit", name: "Rooftop Bomber" },
  np_skin_longshot_harbour: { id: "np_skin_longshot_harbour", type: "weapon_skin", name: "Longshot — Harbour Fog" },
  np_hair_silver_fade: { id: "np_hair_silver_fade", type: "hair", name: "Silver Fade" },
  np_frame_4am: { id: "np_frame_4am", type: "frame", name: "4:00 AM Frame" },
  np_outfit_night_legend: { id: "np_outfit_night_legend", type: "outfit", name: "Night Shift Suit" },
  np_emote_skyline_salute: { id: "np_emote_skyline_salute", type: "emote", name: "Skyline Salute" },
};

// The track: free gets small coin rewards with a cosmetic every 5 tiers; premium gets a cosmetic on 15 tiers.
function passFree(tier: number): { [key: string]: any } {
  const items: { [t: number]: string } = { 5: "np_frame_streetlight", 10: "np_emote_coin_flip", 15: "np_acc_night_visor",
    20: "np_hair_rain_slick", 25: "np_frame_tail_lights", 30: "np_outfit_late_shift" };
  if (items[tier]) {
    return passItemReward(items[tier]);
  }
  return { kind: "coins", coins: tier % 3 === 0 ? 40 : 20 };
}

function passPremium(tier: number): { [key: string]: any } | null {
  const items: { [t: number]: string } = { 1: "np_outfit_harbour_coat", 3: "np_emote_umbrella_bow", 5: "np_skin_breaker_wet_neon",
    7: "np_acc_earpiece", 9: "np_frame_4am", 11: "np_skin_kestrel_midnight", 13: "np_hair_silver_fade", 15: "np_emote_last_call",
    17: "np_outfit_rooftop_bomber", 19: "np_skin_longshot_harbour", 21: "np_emote_skyline_salute", 25: "np_frame_4am",
    30: "np_outfit_night_legend" };
  return items[tier] ? passItemReward(items[tier]) : null;
}

function passItemReward(id: string): { [key: string]: any } {
  const it = PASS_ITEMS[id];
  return { kind: "item", item: it.id, type: it.type, name: it.name };
}

// ECO-006 guard for pass items: only id/type/name and a cosmetic type.
function passItemIsCosmetic(it: { [key: string]: any }): boolean {
  for (const f in it) {
    if (["id", "type", "name"].indexOf(f) < 0) {
      return false;
    }
  }
  return PASS_ITEM_TYPES.indexOf(String(it.type)) >= 0;
}

function passTierXp(nk: nkruntime.Nakama): number {
  return socTuneNum(socTuneObj(socTuning(nk).pass).tier_xp, PASS_TIER_XP_DEFAULT, 100, 100000);
}

function passTierFor(xp: number, tierXp: number): number {
  return Math.max(0, Math.min(PASS_TIERS, Math.floor(xp / tierXp)));
}

// This season's pass XP (0 when the player hasn't played a match in it yet).
function passSeasonXp(nk: nkruntime.Nakama, me: string, seasonId: string): number {
  const p = socRead(nk, me, "progress");
  return p.season === seasonId ? Number(p.season_xp || 0) : 0;
}

function passGive(nk: nkruntime.Nakama, me: string, reward: { [key: string]: any }, source: string): void {
  if (reward.kind === "coins" && Number(reward.coins) > 0) {
    socCoins(nk, me, Math.min(100, Number(reward.coins)), "pass", source);
  } else if (reward.kind === "item" && PASS_ITEMS[reward.item] && passItemIsCosmetic(PASS_ITEMS[reward.item])) {
    socUpdate(nk, [{ userId: me, key: "cosmetics", edit: function (v) {
      const owned: string[] = socIsArray(v.owned) ? v.owned : [];
      if (owned.indexOf(reward.item) < 0) {
        owned.push(reward.item);
      }
      v.owned = owned;
    } }]);
  }
}

// Last season's unclaimed free rewards (from progress.last_season, kept by socSeasonOnMatch) → given now, once.
function passSettleOldSeason(nk: nkruntime.Nakama, me: string, tierXp: number): { tier: number; reward: any }[] {
  const last = socRead(nk, me, "progress").last_season;
  if (!last || typeof last !== "object" || !last.id) {
    return [];
  }
  const lastId = String(last.id);
  const unlocked = passTierFor(Number(last.xp || 0), tierXp);
  const give: { tier: number; reward: any }[] = [];
  socUpdate(nk, [{ userId: me, key: "pass", edit: function (v) {
    give.length = 0;
    const settled: string[] = socIsArray(v.settled) ? v.settled : [];
    if (settled.indexOf(lastId) >= 0) {
      return;
    }
    const claimed: number[] = v.season === lastId && socIsArray(v.free) ? v.free : [];
    for (let t = 1; t <= unlocked; t++) {
      if (claimed.indexOf(t) < 0) {
        give.push({ tier: t, reward: passFree(t) });
      }
    }
    v.settled = settled.concat([lastId]).slice(-10);
  } }]);
  for (const g of give) {
    passGive(nk, me, g.reward, lastId + ":free:" + g.tier);
  }
  if (give.length > 0) {
    socNotify(nk, me, "pass_settled", "", { season: lastId, rewards: give.length });
  }
  return give;
}

function passState(nk: nkruntime.Nakama, me: string, seasonId: string): { free: number[]; premium: number[]; premiumOwned: boolean } {
  const v = socRead(nk, me, "pass");
  if (v.season !== seasonId) {
    return { free: [], premium: [], premiumOwned: false };
  }
  return { free: socIsArray(v.free) ? v.free : [], premium: socIsArray(v.prem) ? v.prem : [], premiumOwned: v.premium === true };
}

function rpcPassGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const now = socNow();
  const tierXp = passTierXp(nk);
  const granted = passSettleOldSeason(nk, me, tierXp);
  const season = socSeason(socTuning(nk), now);
  const sid = season ? String(season.id) : "";
  const xp = season ? passSeasonXp(nk, me, sid) : 0;
  const tier = passTierFor(xp, tierXp);
  const st = passState(nk, me, sid);
  const free: any[] = [];
  const prem: any[] = [];
  for (let t = 1; t <= PASS_TIERS; t++) {
    free.push({ tier: t, reward: passFree(t), unlocked: season !== null && t <= tier, claimed: st.free.indexOf(t) >= 0 });
    const p = passPremium(t);
    if (p) {
      prem.push({ tier: t, reward: p, unlocked: season !== null && t <= tier && st.premiumOwned, claimed: st.premium.indexOf(t) >= 0 });
    }
  }
  return JSON.stringify({ season: season ? { id: sid, name: season.name, end: season.end } : null, xp: xp, tier: tier,
    tier_xp: tierXp, tiers: PASS_TIERS, premium: st.premiumOwned, premium_on_sale: false, free: free, premium_track: prem,
    granted: granted });
}

function rpcPassClaim(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload || "{}");
  const t = Math.floor(Number(req.tier));
  const track = String(req.track || "free");
  const season = socSeason(socTuning(nk), socNow());
  if (!season) {
    throw socError("The Night Pass opens with the next season.", 9);
  }
  if (!(t >= 1 && t <= PASS_TIERS) || (track !== "free" && track !== "premium")) {
    throw socError("Unknown reward.", 3);
  }
  const sid = String(season.id);
  const reward = track === "free" ? passFree(t) : passPremium(t);
  if (!reward) {
    throw socError("Unknown reward.", 3);
  }
  if (t > passTierFor(passSeasonXp(nk, me, sid), passTierXp(nk))) {
    throw socError("Reach that tier first.", 9);
  }
  let problem = "";
  socUpdate(nk, [{ userId: me, key: "pass", edit: function (v) {
    problem = "";
    if (v.season !== sid) {
      v.season = sid;
      v.free = [];
      v.prem = [];
      v.premium = false;
    }
    if (track === "premium" && v.premium !== true) {
      problem = "The premium track isn't on sale yet.";
      return;
    }
    const list: number[] = track === "free" ? v.free : v.prem;
    if (list.indexOf(t) >= 0) {
      problem = "Already claimed.";
      return;
    }
    list.push(t);
  } }]);
  if (problem !== "") {
    throw socError(problem, problem === "Already claimed." ? 8 : 9);
  }
  passGive(nk, me, reward, sid + ":" + track + ":" + t);
  return JSON.stringify({ ok: true, reward: reward, balance: socBalance(nk, me) });
}
