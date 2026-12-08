// Tuning through remote config (Lead round-2 answers, D-127). The numbers in the code are the defaults; an admin can
// override them with config_set {values: {...}} (B-10) without a deploy. Every value is checked and clamped here, so a
// typo in the config can never break a feature or remove a safety rule:
//
//   xp:             {played, extracted, placement_step, per_100_cash, elimination, down, revive, rescue, vault,
//                    per_10s_alive}                 each 0…500 (D-113)
//   xp_level:       {first: 50…5000, step: 0…2000}  XP from level 1 to 2, and how much more each level after that
//   trust_levels:   {"1": {days, matches, vouchers}, … "5": …}   days 0…365, matches 0…1000, vouchers 0…100 (D-121).
//                   A level never needs less than the one below it. Selfie verification for Levels 4–5 stays in code.
//   trust_gates:    {message_strangers: 1…5, dates: 1…5}   real_video (3) and share_numbers (5) stay in code.
//   date_cards_off: ["card_id", …]                  cards nobody is shown (D-123)
//   prices:         {"item_id": 1…100000}            store prices in coins (test mode, D-124)
//   match_coins:    {play, extract, first, second}  each 0…100; the 150-a-day cap from matches stays in code
//   leaver:         {fade_days: 1…30, forgive_after: 1…20, cooldowns_min: [0…240, …] (1–8 steps)}  (B-18, D-128)
//                   + ranked_factor 1…10, ranked_min_min 0…240 (MM-011, D-1076)
//   rank:           {placement_max, placement_min, extract, per_elim} (B-31) + min_level 1…100, max_party_gap 100…5000,
//                   ranked_only true/false (MM-011, D-1076)
//
// Levels (XP) only show progress and unlock looks: nothing here can unlock social features or matchmaking advantages.

function socTuning(nk: nkruntime.Nakama): { [key: string]: any } {
  const v = socConfig(nk).values;
  return v && typeof v === "object" && !socIsArray(v) ? v : {};
}

// A whole number from config, clamped to [min, max]; `def` if missing or not a number.
function socTuneNum(v: any, def: number, min: number, max: number): number {
  if (v === undefined || v === null || v === "" || typeof v === "boolean") {
    return def;
  }
  const n = Number(v);
  if (!isFinite(n)) {
    return def;
  }
  return Math.max(min, Math.min(max, Math.floor(n)));
}

function socTuneObj(v: any): { [key: string]: any } {
  return v && typeof v === "object" && !socIsArray(v) ? v : {};
}

function socXpTable(tuning: { [key: string]: any }): { [what: string]: number } {
  const over = socTuneObj(tuning.xp);
  const out: { [what: string]: number } = {};
  for (const k in XP_TABLE) {
    out[k] = socTuneNum(over[k], XP_TABLE[k], 0, 500);
  }
  return out;
}

function socXpCurve(tuning: { [key: string]: any }): { first: number; step: number } {
  const over = socTuneObj(tuning.xp_level);
  return { first: socTuneNum(over.first, XP_LEVEL_FIRST, 50, 5000), step: socTuneNum(over.step, XP_LEVEL_STEP, 0, 2000) };
}

function socTrustLevels(tuning: { [key: string]: any }): { [level: number]: { days: number; matches: number; vouchers: number; verified: boolean } } {
  const over = socTuneObj(tuning.trust_levels);
  const out: { [level: number]: { days: number; matches: number; vouchers: number; verified: boolean } } = {};
  let prev = { days: 0, matches: 0, vouchers: 0 };
  for (let l = 1; l <= 5; l++) {
    const d = TRUST_LEVELS[l];
    const o = socTuneObj(over[String(l)]);
    const lvl = {
      days: Math.max(prev.days, socTuneNum(o.days, d.days, 0, 365)),
      matches: Math.max(prev.matches, socTuneNum(o.matches, d.matches, 0, 1000)),
      vouchers: Math.max(prev.vouchers, socTuneNum(o.vouchers, d.vouchers, 0, 100)),
      verified: d.verified,                      // never from config
    };
    out[l] = lvl;
    prev = lvl;
  }
  return out;
}

function socTrustGates(tuning: { [key: string]: any }): { [gate: string]: number } {
  const over = socTuneObj(tuning.trust_gates);
  const out: { [gate: string]: number } = {};
  for (const g in TRUST_GATES) {
    out[g] = (g === "message_strangers" || g === "dates") ? socTuneNum(over[g], TRUST_GATES[g], 1, 5) : TRUST_GATES[g];
  }
  return out;
}

function socDateCardsOff(tuning: { [key: string]: any }): string[] {
  const off = tuning.date_cards_off;
  return socIsArray(off) ? off.slice(0, 500).map(function (x: any) { return String(x); }) : [];
}

function socPrice(tuning: { [key: string]: any }, itemId: string, def: number): number {
  return socTuneNum(socTuneObj(tuning.prices)[itemId], def, 1, 100000);
}

// `day` (ECO-002 AC1, D-1131): the most coins matches can pay one player in a UTC day (default 150, 0–1000).
function socMatchCoinTable(tuning: { [key: string]: any }): { play: number; extract: number; first: number; second: number; day: number } {
  const o = socTuneObj(tuning.match_coins);
  return { play: socTuneNum(o.play, 10, 0, 100), extract: socTuneNum(o.extract, 15, 0, 100),
    first: socTuneNum(o.first, 10, 0, 100), second: socTuneNum(o.second, 5, 0, 100), day: socTuneNum(o.day, 150, 0, 1000) };
}

// AH_ADMIN_IDS (Nakama runtime variable): comma-separated user ids of admins/moderators, set by the owner when the
// server is configured. Read together with the admin/admins storage list. Nobody is ever made an admin automatically.
function socEnvAdmins(ctx: nkruntime.Context | null): string[] {
  const raw = ctx && ctx.env ? String(ctx.env["AH_ADMIN_IDS"] || "") : "";
  return raw.split(",").map(function (s) { return s.replace(/^\s+|\s+$/g, "").toLowerCase(); })
    .filter(function (s) { return SOC_UUID.test(s); });
}
