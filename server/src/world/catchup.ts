// Catch-up, newcomer protection and returning players (DR-035, ₹0 code per D-203). Decision D-192.
//
//   catchup_status {world_id}  → {xp_multiplier, protected, protected_until, returner, regear_available, free_move,
//                                  consent_needed}   the app calls it when it opens (it also records the visit)
//   regear_claim {world_id}    → {ok, items}   once per return (≥ 14 days away); capped per 90 days
//   return_recap {world_id}    → SYS-W14's recap (public / crew events only, AC6)
//   catchup_pvp {world_id, attacker, target}  SERVERS ONLY → {allowed}   free-city PvP against a protected newcomer
//                                  is off (matches are normal)
// Catch-up (AC1): life XP only, × (1 + up to 1.0 × how far below the World's average total life XP you are),
// tapering to ×1 at the average. Never items or money. The average is refreshed by the hourly World tick.
// Protection (AC2, AC3, AC5): the first 7 days of an account; ends early at MMR ≥ 1,500 (data), and never applies to
// an account that shares a device with an older account (B-29 alt signal). Used by DR-017 bounties and catchup_pvp.
// Trust (AC7): after 30+ days away Trust Level is one lower until 3 matches are played again (data).

const CATCHUP_AWAY_MS = 14 * SOC_DAY_MS;
const CATCHUP_REGEAR: string[] = ["kit_vesper9", "kit_light_vest", "kit_medkit", "kit_flashlight"];

function catchupRules(nk: nkruntime.Nakama): { maxBonus: number; mmr: number; protectDays: number; trustAwayDays: number; trustMatches: number } {
  const t = socTuneObj(socTuning(nk).world_catchup);
  return { maxBonus: socTuneNum(t.max_bonus_percent, 100, 0, 300) / 100, mmr: socTuneNum(t.protection_mmr, 1500, 0, 10000),
    protectDays: socTuneNum(t.protection_days, 7, 0, 30), trustAwayDays: socTuneNum(t.trust_away_days, 30, 1, 365),
    trustMatches: socTuneNum(t.trust_rematches, 3, 0, 100) };
}

function catchupTotalXp(ch: { [key: string]: any }): number {
  const xp = (ch.lives || {}).xp || {};
  return Object.keys(xp).reduce(function (s, k) { return s + Number(xp[k] || 0); }, 0);
}

// The XP multiplier for a character (AC1): from the cached World average.
function catchupMultFor(nk: nkruntime.Nakama, worldId: string, ch: { [key: string]: any }): number {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_catchup", userId: SYSTEM_USER }]);
  const avg = got.length > 0 ? Number(socPlain(got[0].value).avg || 0) : 0;
  const mine = catchupTotalXp(ch);
  if (avg <= 0 || mine >= avg) {
    return 1;
  }
  return Math.round((1 + catchupRules(nk).maxBonus * (1 - mine / avg)) * 100) / 100;
}

// Hourly (from world_tick): the World's average total life XP.
function wldCatchupTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  let n = 0;
  let sum = 0;
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 200; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(undefined as any, WORLD_CHARS, 100, cursor);
    (listed.objects || []).forEach(function (o) { if (o.key === worldId) { n++; sum += catchupTotalXp(socPlain(o.value)); } });
    if (!listed.cursor || (listed.objects || []).length === 0) { break; }
    cursor = listed.cursor;
  }
  nk.storageWrite([{ collection: WORLD_STATE, key: worldId + "_catchup", userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
    value: { avg: n > 0 ? Math.round(sum / n) : 0, players: n, at: now } }]);
}

// Newcomer protection (AC2, AC3, AC5).
function socProtected(nk: nkruntime.Nakama, user: string): boolean {
  const r = catchupRules(nk);
  const now = socNow();
  const joined = Number(socRead(nk, user, "profile").joinedAt || 0);
  if (joined === 0 || now - joined >= r.protectDays * SOC_DAY_MS) {
    return false;
  }
  if (Number(socRead(nk, user, "progress").mmr || 0) >= r.mmr) {
    return false;                                     // AC3: a strong player loses protection early
  }
  // AC5: a device shared with an older account is a smurf signal: no protection.
  const peers = catchupDevicePeers(nk, user);
  return !peers.some(function (o) { return Number(socRead(nk, o, "profile").joinedAt || now) < joined; });
}

// Accounts that used the same phone (B-29 signal). The index keys are keyed hashes of device ids (never the ids),
// like the DR-005 device lock; each new account adds itself when its protection is first checked.
function catchupDevicePeers(nk: nkruntime.Nakama, user: string): string[] {
  const peers: string[] = [];
  socDevicesOf(nk, user).slice(0, 5).forEach(function (d) {
    const key = socDeviceHash(nk, d);
    socUpdate(nk, [{ collection: "device_index", userId: SYSTEM_USER, key: key, edit: function (v) {
      const users: string[] = socIsArray(v.users) ? v.users : [];
      users.forEach(function (u) { if (u !== user && peers.indexOf(u) < 0) { peers.push(u); } });
      if (users.indexOf(user) < 0) { v.users = users.concat([user]).slice(-20); }
    } }]);
  });
  return peers;
}

function rpcCatchupPvp(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const target = socUserIdFrom(req, "target");
  const attacker = socUserIdFrom(req, "attacker");
  if (target === "" || attacker === "") {
    throw socError("Bad request.", 3);
  }
  // Free-city PvP: a protected newcomer can't be attacked, and can't attack (no "protected" griefing either).
  return JSON.stringify({ allowed: !socProtected(nk, target) && !socProtected(nk, attacker) });
}

// Records the visit; opens the returner window when the previous visit was ≥ 14 days ago.
function catchupVisit(nk: nkruntime.Nakama, me: string, now: number): { [key: string]: any } {
  let out: any = {};
  socUpdate(nk, [{ userId: me, key: "catchup", edit: function (v) {
    const last = Number(v.lastActive || 0);
    if (last > 0 && now - last >= CATCHUP_AWAY_MS) {
      v.returnAt = now;                               // a new return
      v.matchesAtReturn = Number(socRead(nk, me, "progress").matches || 0);
      v.awayDays = Math.floor((now - last) / SOC_DAY_MS);
    }
    v.lastActive = now;
    out = JSON.parse(JSON.stringify(v));
  } }]);
  return out;
}

// AC7: trust facts get an "away" penalty (called by socTrustFacts).
function socTrustAwayPenalty(nk: nkruntime.Nakama, userId: string): number {
  const r = catchupRules(nk);
  const c = socRead(nk, userId, "catchup");
  if (!c.returnAt || Number(c.awayDays || 0) < r.trustAwayDays) {
    return 0;
  }
  const played = Number(socRead(nk, userId, "progress").matches || 0) - Number(c.matchesAtReturn || 0);
  return played < r.trustMatches ? 1 : 0;             // re-earned after a few matches
}

function rpcCatchupStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const now = socNow();
  const c = catchupVisit(nk, me, now);
  catchupDevicePeers(nk, me);                        // every account's phones go into the hashed index (AC5)
  const ch = wldChar(nk, me, worldId);
  const joined = Number(socRead(nk, me, "profile").joinedAt || 0);
  const returner = !!c.returnAt && c.regearFor !== c.returnAt;
  return JSON.stringify({ xp_multiplier: ch ? catchupMultFor(nk, worldId, ch) : 1, protected: socProtected(nk, me),
    protected_until: socProtected(nk, me) ? joined + catchupRules(nk).protectDays * SOC_DAY_MS : 0,
    returner: !!c.returnAt && now - Number(c.returnAt) < 7 * SOC_DAY_MS, regear_available: returner && !!ch,
    free_move: returner, consent_needed: !accountReady(nk, me) });      // step 5: the consent re-check on return
}

function rpcRegearClaim(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  const now = socNow();
  let given: string[] = [];
  let problem = "";
  socUpdate(nk, [{ userId: me, key: "catchup", edit: function (v) {
    problem = "";
    if (!v.returnAt || v.regearFor === v.returnAt) { problem = "none"; return; }   // AC4: once per return
    v.regearFor = v.returnAt;
    // Edge case: coming back every 14 days to farm: at most one full package per 90 days; later ones are empty.
    v.claims = (socIsArray(v.claims) ? v.claims : []).filter(function (t: number) { return now - t < 90 * SOC_DAY_MS; });
    if (v.claims.length >= 1) { problem = "cap"; return; }
    v.claims.push(now);
  } }]);
  if (problem === "none") {
    throw socError("There's no re-gear package for you right now.", 7);
  }
  if (problem === "cap") {
    return JSON.stringify({ ok: true, items: [], capped: true });
  }
  socCharEdit(nk, me, worldId, function (v) {
    const gear: string[] = socIsArray(v.gear) ? v.gear : [];
    given = CATCHUP_REGEAR.filter(function (g) { return gear.indexOf(g) < 0; });   // the basics, only what's missing
    v.gear = gear.concat(given);
    v.freeMove = true;                                 // one free hideout move
  });
  return JSON.stringify({ ok: true, items: given });
}

function rpcReturnRecap(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  return rpcWorldRecap(ctx, logger, nk, payload);    // AC6: public and crew-visible events only (SYS-W14)
}

// Account deletion: the player leaves the device index.
function socCatchupForget(nk: nkruntime.Nakama, me: string): void {
  socDevicesOf(nk, me).slice(0, 5).forEach(function (d) {
    const key = socDeviceHash(nk, d);
    if (nk.storageRead([{ collection: "device_index", key: key, userId: SYSTEM_USER }]).length > 0) {
      socUpdate(nk, [{ collection: "device_index", userId: SYSTEM_USER, key: key, edit: function (v) {
        v.users = (socIsArray(v.users) ? v.users : []).filter(function (u: string) { return u !== me; });
      } }]);
    }
  });
}
