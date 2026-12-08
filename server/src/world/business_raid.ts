// Raids and attacks on a business (DR-070 part 3, Lead, D-1126). A police officer with a business's address, or a
// rival crew, calls a raid. Inside the owner's defence hours (D-1124) it is FOUGHT: a match on the business map with
// the fortifications as props (the game server reports the result). Outside them, or when the owner set no hours, the
// police get a SEARCH with no fight (the edge case) and a rival crew gets nothing (attacks happen only in defence
// hours).
//   business_raid_call {world_id, property_id, kind: police|rival}   → {raid_id, fight: true} or {search: {...}}
//   business_raids {world_id, property_id}           owner → {raids: [...], repair_due}
//   business_raid_report (servers only) {world_id, raid_id, result: held|lost, evidence_moved, damage, match_id}
//   business_repair {world_id, property_id}          owner → pays the damage (World money, sink "repair")
// What a raid can take (AC5):
//   evidence   laundering in the last 7 days is evidence; found by the police unless it was moved into the hidden
//              room (in a fight) or the hidden room exists (in a search). Found → laundering Heat for the owner.
//   dirty cash police who find evidence seize 25 % of the owner's dirty money; rivals who win take 20 % — unless a
//              safe is built (the safe protects against robbery, not against a warrant).
//   damage     0–100 from the fight; repair costs damage % of 10 % of the property's value. Loops can't start while
//              repairs are due.
// Limits: one raid per property per 24 h; police need the police life active; rivals need a crew that isn't the owner's.

const RAID_COOLDOWN_MS = 24 * 3600000;
const RAID_EVIDENCE_DAYS = 7;
const RAID_SEIZE_POLICE = 0.25;
const RAID_ROB_RIVAL = 0.2;
const RAID_TZ_MIN = 330;                 // defence hours are in Indian time (UTC+5:30)
const RAID_REPORT_WINDOW_MS = 3 * 3600000;

function raidHourNow(now: number): number {
  return Math.floor(((now / 60000 + RAID_TZ_MIN) % 1440) / 60);
}

function raidInHours(d: any, now: number): boolean {
  if (!d || typeof d !== "object") { return false; }
  const h = raidHourNow(now);
  const from = Number(d.from_h);
  const to = Number(d.to_h);
  return from < to ? (h >= from && h < to) : (h >= from || h < to);
}

function raidHasEvidence(b: any, now: number): boolean {
  const since = socDay(now - RAID_EVIDENCE_DAYS * SOC_DAY_MS);
  const l = b.laundered || {};
  return Object.keys(l).some(function (day) { return day >= since && Number(l[day]) > 0; });
}

// Takes a share of the owner's dirty money; returns how much.
function raidTakeDirty(nk: nkruntime.Nakama, owner: string, worldId: string, share: number, why: string): number {
  let took = 0;
  socCharEdit(nk, owner, worldId, function (v) {
    const dirty = Number(v.dirty || 0);
    took = Math.floor(dirty * share);
    v.dirty = dirty - took;
  });
  if (took > 0) {
    wldAppend(nk, worldId, [{ type: "dirty_taken", at: socNow(), by: "raid", visibility: "private", actors: [owner], data: { amount: took, why: why } }]);
  }
  return took;
}

// Evidence found: laundering Heat for the owner, and the public sees a raid that found something.
function raidEvidenceFound(nk: nkruntime.Nakama, worldId: string, owner: string, propertyId: string): void {
  const w = wldRecord(nk, worldId);
  const now = socNow();
  socCharEdit(nk, owner, worldId, function (v) { heatApply(nk, w, v, HEAT_CRIMES.laundering, "laundering", now, true); });
  heatLog(nk, worldId, "raid_evidence", "public", [owner], { property: propertyId });
}

function rpcBusinessRaidCall(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  socRateLimit(nk, me, "raid_call", 6, 3600000, "Too many raids called. Try later.");
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.property_id || "");
  const kind = String(req.kind || "");
  const p = bizProperty(id);
  if (!p || !wldRecord(nk, worldId) || !wldChar(nk, me, worldId) || (kind !== "police" && kind !== "rival")) {
    throw socError("Bad request.", 3);
  }
  const b = bizState(nk, worldId).props[id];
  if (!b || !b.owner) {
    throw socError("Nobody owns that.", 9);
  }
  if (b.owner === me) {
    throw socError("That's your own business.", 9);
  }
  if (isBlocked(nk, b.owner, me)) {
    throw socError("You can't do that.", 7);
  }
  if (kind === "police" && !caseIsPolice(nk, me, worldId)) {
    throw socError("Only the police can raid with a warrant.", 7);
  }
  let crewId = "";
  if (kind === "rival") {
    const mine = socMyCrew(nk, me);
    const theirs = socMyCrew(nk, b.owner);
    if (!mine || (theirs && String(theirs.id) === String(mine.id))) {
      throw socError("Only a rival crew can attack it.", 7);
    }
    crewId = String(mine.id);
  }
  const now = socNow();
  if (b.lastRaidAt && now - Number(b.lastRaidAt) < RAID_COOLDOWN_MS) {
    throw socError("It was raided in the last day. Try tomorrow.", 8);
  }
  const fight = raidInHours(b.defence, now);
  if (!fight && kind === "rival") {
    throw socError("It's shut and barred. Attacks only happen in the owner's defence hours.", 9);
  }
  const raidId = nk.uuidv4();
  let search: any = null;
  bizEdit(nk, worldId, id, function (v) {
    v.lastRaidAt = now;
    v.raids = (v.raids || []).slice(-19);
    if (fight) {
      v.raids.push({ id: raidId, kind: kind, by: me, crew: crewId, at: now, status: "fight" });
      return;
    }
    // A search with no fight (the edge case): evidence is found if present, unless the hidden room exists.
    const has = raidHasEvidence(v, now);
    const hidden = !!(v.fortify || {}).hidden_room;
    search = { evidence: has && !hidden, hidden: has && hidden };
    v.raids.push({ id: raidId, kind: kind, by: me, at: now, status: "searched", evidence: search.evidence });
  });
  if (fight) {
    wldAppend(nk, worldId, [{ type: "business_raid", at: now, by: "raid", visibility: "private", actors: [b.owner], data: { property: id, kind: kind, raid: raidId } }]);
    return JSON.stringify({ raid_id: raidId, fight: true });
  }
  let seized = 0;
  if (search.evidence) {
    raidEvidenceFound(nk, worldId, b.owner, id);
    seized = raidTakeDirty(nk, b.owner, worldId, RAID_SEIZE_POLICE, "seized");
  }
  wldAppend(nk, worldId, [{ type: "business_searched", at: now, by: "raid", visibility: "private", actors: [b.owner], data: { property: id, evidence: search.evidence, seized: seized } }]);
  return JSON.stringify({ raid_id: raidId, fight: false, search: { evidence: search.evidence, seized: seized } });
}

function rpcBusinessRaids(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = bizLifeCtx(ctx, nk, payload);
  const id = String(s.req.property_id || "");
  const b = bizMine(nk, s.me, s.worldId, id, true);
  return JSON.stringify({
    raids: (b.raids || []).slice(-10).reverse().map(function (r: any) {
      return { id: r.id, kind: r.kind, at: r.at, status: r.status, evidence: r.evidence === true, damage: Number(r.damage || 0),
        taken: Number(r.taken || 0) };
    }),
    repair_due: Number(b.repairDue || 0),
    in_hours: raidInHours(b.defence, socNow()),
  });
}

function rpcBusinessRaidReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const raidId = String(req.raid_id || "");
  const result = String(req.result || "");
  const damage = Math.max(0, Math.min(100, Math.floor(Number(req.damage) || 0)));
  if (!wldRecord(nk, worldId) || (result !== "held" && result !== "lost") || !/^[A-Za-z0-9:_-]{1,80}$/.test(String(req.match_id || ""))) {
    throw socError("Bad request.", 3);
  }
  const props = bizState(nk, worldId).props;
  const id = Object.keys(props).filter(function (k) { return (props[k].raids || []).some(function (r: any) { return r.id === raidId; }); })[0] || "";
  if (id === "") {
    throw socError("No such raid.", 5);
  }
  const now = socNow();
  let raid: any = null;
  let owner = "";
  let evidence = false;
  let safe = false;
  bizEdit(nk, worldId, id, function (v) {
    raid = null;
    const r = (v.raids || []).filter(function (x: any) { return x.id === raidId; })[0];
    if (!r || r.status !== "fight" || now - Number(r.at) > RAID_REPORT_WINDOW_MS) { return; }   // once, and soon after the call
    owner = String(v.owner);
    safe = !!(v.fortify || {}).safe;
    // The police find evidence when they win, unless the defenders got it into the hidden room first.
    evidence = r.kind === "police" && result === "lost" && raidHasEvidence(v, now) && !(req.evidence_moved === true && !!(v.fortify || {}).hidden_room);
    r.status = result;
    r.damage = damage;
    r.evidence = evidence;
    r.match = String(req.match_id);
    v.repairDue = Number(v.repairDue || 0) + Math.round(Number(v.value || 0) * 0.1 * damage / 100);
    raid = r;
  });
  if (!raid) {
    throw socError("That raid is already settled.", 9);
  }
  let taken = 0;
  if (evidence) {
    raidEvidenceFound(nk, worldId, owner, id);
    taken = raidTakeDirty(nk, owner, worldId, RAID_SEIZE_POLICE, "seized");
  } else if (raid.kind === "rival" && result === "lost" && !safe) {
    taken = raidTakeDirty(nk, owner, worldId, RAID_ROB_RIVAL, "robbed");
  }
  if (taken > 0) {
    bizEdit(nk, worldId, id, function (v) {
      (v.raids || []).forEach(function (r: any) { if (r.id === raidId) { r.taken = taken; } });
    });
  }
  wldAppend(nk, worldId, [{ type: "business_raid_over", at: now, by: "raid", visibility: "private", actors: [owner],
    data: { property: id, kind: raid.kind, result: result, evidence: evidence, damage: damage, taken: taken } }]);
  return JSON.stringify({ result: result, evidence: evidence, taken: taken, damage: damage });
}

function rpcBusinessRepair(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = bizLifeCtx(ctx, nk, payload);
  const id = String(s.req.property_id || "");
  const b = bizMine(nk, s.me, s.worldId, id, true);
  const due = Number(b.repairDue || 0);
  if (due <= 0) {
    throw socError("Nothing to repair.", 9);
  }
  wldSpend(nk, s.me, s.worldId, due, "repair", "business_repair:" + id);
  bizEdit(nk, s.worldId, id, function (v) { v.repairDue = 0; });
  return JSON.stringify({ paid: due });
}
