// Trust Level 0–5 and limits that scale with it (Agent B task B-12: TRU-002, SAF-007). Decision D-121.
//
//   trust_get → {level, gates: {...}, next: {level, needs: ["Play 4 more matches", …]} | null}   (your own only)
// Server code:
//   socTrustLevel(nk, userId) → 0…5
//   socLimit(nk, userId, name) (connections.ts) now scales with it
//   socContactsAllowed(nk, a, b) → contact details are shown only between two Level-5 players who both agreed to
//                                   share numbers (B-13). Until then the chat contact shield stays on.
//
// The level is worked out fresh every time from: days since joining, matches played, how many DIFFERENT people
// vouched for you, selfie verification (Stage 3; nobody has it yet), upheld reports and bans.

const TRUST_LEVELS: { [level: number]: { days: number; matches: number; vouchers: number; verified: boolean } } = {
  1: { days: 1, matches: 3, vouchers: 0, verified: false },
  2: { days: 7, matches: 10, vouchers: 3, verified: false },
  3: { days: 30, matches: 30, vouchers: 10, verified: false },
  4: { days: 30, matches: 30, vouchers: 10, verified: true },
  5: { days: 60, matches: 60, vouchers: 25, verified: true },
};
const UPHELD_WINDOW_MS = 90 * SOC_DAY_MS;       // an upheld report lowers your level for 90 days
// What each level opens (TRU-002). Used by later tasks (dates B-14, reveal B-13).
const TRUST_GATES: { [gate: string]: number } = { message_strangers: 2, dates: 2, real_video: 3, share_numbers: 5 };
// How much the D-105 limits grow per level (Level 0 = half, Level 1 = normal …).
const TRUST_LIMIT_SCALE = [0.5, 1, 1.5, 2, 3, 3];
const TRUST_SCALED_LIMITS = ["requests_per_day", "pending_out", "first_messages_per_day", "calls_per_hour"];   // pending_in protects the receiver: never scaled

interface SocTrustFacts { days: number; matches: number; vouchers: number; verified: boolean; upheld: number;
  banned: boolean; restricted: boolean; ready: boolean; away?: number;
  levels?: { [level: number]: { days: number; matches: number; vouchers: number; verified: boolean } }; }

function socTrustFacts(nk: nkruntime.Nakama, userId: string): SocTrustFacts {
  const now = socNow();
  const joined = Number(socRead(nk, userId, "profile").joinedAt || now);
  const by = socRead(nk, userId, "vouches").by || {};
  const flagged = socFlaggedGivers(nk, userId);   // B-29: suspicious vouches don't count
  const people: string[] = [];
  for (const cat in by) {
    const ids: string[] = socIsArray(by[cat]) ? by[cat] : [];
    for (let i = 0; i < ids.length; i++) {
      if (people.indexOf(ids[i]) < 0 && flagged.indexOf(ids[i]) < 0) {
        people.push(ids[i]);
      }
    }
  }
  const marks = socItems(socRead(nk, userId, "trust_marks")).filter(function (m: any) { return now - Number(m.at) < UPHELD_WINDOW_MS; });
  const bans = socItems(socRead(nk, userId, "bans")).filter(function (b: any) { return Number(b.until) === 0 || now < Number(b.until); });
  return {
    days: Math.floor((now - joined) / SOC_DAY_MS),
    matches: Number(socRead(nk, userId, "progress").matches || 0),
    vouchers: people.length,
    verified: socRead(nk, userId, "verification").selfie === true,   // SAF-008, Stage 3
    upheld: marks.length,
    banned: bans.some(function (b: any) { return b.pending !== true; }),
    restricted: bans.some(function (b: any) { return b.pending === true; }),
    ready: accountReady(nk, userId),   // B-0: not past the 18+ / terms gate → Level 0
    levels: socTrustLevels(socTuning(nk)),   // D-127: thresholds from remote config (defaults in TRUST_LEVELS)
    away: socTrustAwayPenalty(nk, userId),    // DR-035
  };
}

function socLevelFromFacts(f: SocTrustFacts): number {
  if (f.restricted || !f.ready) {
    return 0;                                  // under review (e.g. SAF-013) or not past the account gate: lowest level
  }
  let level = 0;
  for (let l = 1; l <= 5; l++) {
    const need = (f.levels || TRUST_LEVELS)[l];
    if (f.days >= need.days && f.matches >= need.matches && f.vouchers >= need.vouchers && (!need.verified || f.verified)) {
      level = l;
    }
  }
  level = Math.max(0, level - f.upheld);        // each upheld report in the last 90 days: one level down
  level = Math.max(0, level - Number(f.away || 0));   // DR-035 AC7: a long absence, until a few matches are played
  if (f.banned) {
    level = Math.min(level, 1);                 // while any ban is active: at most Level 1
  }
  return level;
}

function socTrustLevel(nk: nkruntime.Nakama, userId: string): number {
  return socLevelFromFacts(socTrustFacts(nk, userId));
}

// What's still missing for the next level, in plain words (TRU-002: "how to raise it").
function socTrustNeeds(f: SocTrustFacts, level: number): { level: number; needs: string[] } | null {
  if (level >= 5) {
    return null;
  }
  const next = level + 1;
  const need = (f.levels || TRUST_LEVELS)[next];
  const needs: string[] = [];
  if (!f.ready) {
    needs.push("Confirm your age and accept the terms");
  }
  if (f.restricted) {
    needs.push("Wait for our team to review your account");
  }
  if (f.banned) {
    needs.push("Wait until your restriction ends");
  }
  if (f.upheld > 0) {
    needs.push("Keep a clean record: reports against you count for 90 days");
  }
  if (f.days < need.days) {
    needs.push("Be a member for " + (need.days - f.days) + " more day" + (need.days - f.days === 1 ? "" : "s"));
  }
  if (f.matches < need.matches) {
    needs.push("Play " + (need.matches - f.matches) + " more match" + (need.matches - f.matches === 1 ? "" : "es"));
  }
  if (f.vouchers < need.vouchers) {
    needs.push("Get vouches from " + (need.vouchers - f.vouchers) + " more player" + (need.vouchers - f.vouchers === 1 ? "" : "s"));
  }
  if (need.verified && !f.verified) {
    needs.push("Verify with a selfie (coming soon)");
  }
  return { level: next, needs: needs };
}

function rpcTrustGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const f = socTrustFacts(nk, me);
  const level = socLevelFromFacts(f);
  const gates: { [gate: string]: boolean } = {};
  const need = socTrustGates(socTuning(nk));
  for (const g in need) {
    gates[g] = level >= need[g];
  }
  return JSON.stringify({ level: level, gates: gates, next: socTrustNeeds(f, level) });
}

// Records that a report against `userId` was upheld (called by mod_report_resolve with outcome action_taken).
function socTrustMark(nk: nkruntime.Nakama, userId: string, reportId: string): void {
  if (!SOC_UUID.test(userId)) {
    return;
  }
  const now = socNow();
  socUpdate(nk, [{ userId: userId, key: "trust_marks", edit: function (v) {
    v.items = socItems(v).filter(function (m: any) { return now - Number(m.at) < UPHELD_WINDOW_MS; })
      .concat([{ at: now, report: reportId }]).slice(-50);
  } }]);
}

// Contact details (numbers, handles, emails) are shown in chat only between two Level-5 players who BOTH agreed to
// share numbers (B-13, PHN-007). Everyone else sees "[contact info hidden]".
function socContactsAllowed(nk: nkruntime.Nakama, a: string, b: string): boolean {
  // Cheapest test first (B-39): number sharing is rarely agreed, and the Trust Levels cost ~10 reads each.
  if (!socNumbersShared(nk, a, b) || isBlocked(nk, a, b) || socMentorPair(nk, a, b)) {
    return false;                                  // DR-036 AC5: never between a mentor and mentee
  }
  return socTrustLevel(nk, a) >= 5 && socTrustLevel(nk, b) >= 5;
}
