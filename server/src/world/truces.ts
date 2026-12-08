// Truces during Syndicate squad fights (DR-038, ₹0 code per D-203). Decision D-1007. Difficulty is world/difficulty.ts.
//
//   truce_open {world_id, encounter_id, crews: [crew ids]}   SERVERS ONLY: a squad engaged 2+ crews; each gets an offer
//   truce_answer {world_id, encounter_id, accept}            crew leader / officers; only accepting crews are in (edge)
//   truce_state {world_id, encounter_id}                     → {active, crews (accepted), expires_at}; the match server
//                                     turns friendly fire off between accepted crews from this (AC2): truceAllied()
//   truce_end {world_id, encounter_id}                       SERVERS ONLY: the squad is defeated (AC1)
//   truce_damage {world_id, encounter_id, attacker, victim, damage, kill}   SERVERS ONLY: damage between truce
//                                     partners. A kill, or more than 40 damage in the encounter, breaks the truce (AC3):
//                                     big Heat, a city bounty and a public "truce-breaker" mark until the season ends
//                                     (AC6), in one write; the breaker's crew leaves the truce.
// Truces last until the squad is defeated or 10 minutes (AC1).

const TRUCE_MS = 10 * 60 * 1000;
const TRUCE_ACCIDENT = 40;                 // edge case: small accidental damage is tolerated
const TRUCE_BREAK_HEAT = 120;
const TRUCE_BREAK_BOUNTY = 3000;

function truceKey(worldId: string, enc: string): string {
  return worldId + "_truce_" + enc;
}

function truceRead(nk: nkruntime.Nakama, worldId: string, enc: string): { [key: string]: any } | null {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: truceKey(worldId, enc), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function truceActive(t: { [key: string]: any } | null, now: number): boolean {
  return !!t && !t.ended && now < Number(t.expires);
}

// AC2: are these two crews allied in this encounter right now? (what the match server asks before applying damage)
function truceAllied(t: { [key: string]: any } | null, crewA: string, crewB: string, now: number): boolean {
  return truceActive(t, now) && crewA !== crewB && t!.accepted.indexOf(crewA) >= 0 && t!.accepted.indexOf(crewB) >= 0;
}

function rpcTruceOpen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const enc = String(req.encounter_id || "").replace(/[^A-Za-z0-9_-]/g, "").substring(0, 64);
  const crews: string[] = (socIsArray(req.crews) ? req.crews : []).map(function (c: any) { return String(c); })
    .filter(function (c: string, i: number, a: string[]) { return a.indexOf(c) === i && socCrew(nk, c) !== null; }).slice(0, 8);
  if (!wldRecord(nk, worldId) || enc === "" || crews.length < 2) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  let created = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: truceKey(worldId, enc), edit: function (v) {
    created = v.offered === undefined;
    if (!created) { return; }
    v.encounter = enc; v.offered = crews; v.accepted = []; v.declined = []; v.at = now; v.expires = now + TRUCE_MS; v.damage = {}; v.broken = [];
  } }]);
  if (created) {
    wldAppend(nk, worldId, [{ type: "truce_offer", at: now, by: "truce", visibility: "crew", actors: crews, data: { encounter: enc, crews: crews.length } }]);
  }
  return JSON.stringify({ ok: true, created: created, expires_at: now + TRUCE_MS });
}

function rpcTruceAnswer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const enc = String(req.encounter_id || "");
  const crew = socMyCrew(nk, me);
  if (!crew || !bankIsOfficer(crew, me)) {
    throw socError("Only the crew leader and officers can do that.", 7);
  }
  const now = socNow();
  let ok = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: truceKey(worldId, enc), edit: function (v) {
    ok = v.offered !== undefined && truceActive(v, now) && v.offered.indexOf(crew.id) >= 0 && v.broken.indexOf(crew.id) < 0
      && v.accepted.indexOf(crew.id) < 0 && v.declined.indexOf(crew.id) < 0;
    if (!ok) { return; }
    (req.accept === true ? v.accepted : v.declined).push(crew.id);
  } }]);
  if (!ok) {
    throw socError("This truce offer is over.", 9);
  }
  return JSON.stringify({ ok: true, accepted: req.accept === true });
}

function rpcTruceState(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const t = truceRead(nk, worldId, String(req.encounter_id || ""));
  if (ctx.userId) {
    const crew = socMyCrew(nk, ctx.userId);
    if (!t || !crew || t.offered.indexOf(crew.id) < 0) {
      throw socError("Bad request.", 3);
    }
  }
  const now = socNow();
  const active = truceActive(t, now);
  const allied = active && t!.accepted.length >= 2 ? t!.accepted : [];
  return JSON.stringify({ active: active && allied.length >= 2, crews: allied, expires_at: t ? t.expires : 0 });
}

function rpcTruceEnd(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: truceKey(worldId, String(req.encounter_id || "")), edit: function (v) {
    if (v.offered !== undefined && !v.ended) { v.ended = socNow(); }
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcTruceDamage(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const enc = String(req.encounter_id || "");
  const attacker = socUserIdFrom(req, "attacker");
  const victim = socUserIdFrom(req, "victim");
  const damage = Math.max(0, Math.min(1000, Math.floor(Number(req.damage) || 0)));
  const kill = req.kill === true;
  const w = wldRecord(nk, worldId);
  const now = socNow();
  const t = truceRead(nk, worldId, enc);
  const ca = socMyCrew(nk, attacker);
  const cv = socMyCrew(nk, victim);
  if (!w || !ca || !cv || !truceAllied(t, ca.id, cv.id, now) || !wldChar(nk, attacker, worldId)) {
    return JSON.stringify({ ok: true, broken: false });   // not truce partners: ordinary damage
  }
  const until = crewAccMarkUntil(nk, worldId, now);
  let broken = false;
  // AC3: detection and every penalty in one write.
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: truceKey(worldId, enc), edit: function (v) {
    broken = false;
    if (!truceAllied(v, ca.id, cv.id, now)) { return; }
    v.damage[attacker] = Number(v.damage[attacker] || 0) + damage;
    broken = kill || v.damage[attacker] > TRUCE_ACCIDENT;
    if (broken) {
      v.accepted = v.accepted.filter(function (c: string) { return c !== ca.id; });
      v.broken.push(ca.id);
      v.breakers = (v.breakers || []).concat([{ user: attacker, crew: ca.id, at: now, kill: kill }]);
    }
  } }, { collection: WORLD_CHARS, userId: attacker, key: worldId, edit: function (v) {
    if (broken) { heatApply(nk, w, v, TRUCE_BREAK_HEAT, "truce_break", now, true); }
  } }, { collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_bounties", edit: function (b) {
    if (broken) {
      b.items = (b.items || []).concat([{ id: "truce_" + enc + "_" + attacker, target: attacker, placer: "city", amount: TRUCE_BREAK_BOUNTY,
        at: now, expires: now + BOUNTY_DAYS * SOC_DAY_MS, status: "open" }]);
    }
  } }, { userId: attacker, key: "profile", edit: function (v) {
    if (broken) { v.truceBreaker = { world: worldId, until: until }; }   // AC6: fades at season end
  } }]);
  if (broken) {
    wldAppend(nk, worldId, [{ type: "truce_broken", at: now, by: "truce", visibility: "public", actors: [attacker, ca.id],
      data: { encounter: enc, crew: ca.id, user: attacker, kill: kill } }], "truce_broken_" + enc + "_" + attacker);
    heatLog(nk, worldId, "bounty_placed", "public", [attacker], { bounty: "truce_" + enc + "_" + attacker, amount: TRUCE_BREAK_BOUNTY, city: true });
  }
  return JSON.stringify({ ok: true, broken: broken });
}
