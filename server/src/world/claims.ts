// The Al Sahra land rush: claims, holding and limits (DR-029, ₹0 code per D-203). Decision D-197.
//
//   alsahra_open {world_id}                SERVERS / admins: Al Sahra opens (the first arrivals after the Crossing)
//   claim_status {world_id}                → {waves: [{wave, opens_at, open}], points: [{id, district, slots, crew,
//                                           status, held_days, needs}], wild: [district]}
//   claim_plant {world_id, point, crew, at, ref}   SERVERS ONLY: a crew finished the 60 s flag plant (DR-028). One
//                                           versioned write decides ownership (AC1); a tie in the same second leaves the
//                                           point with whoever wrote first and gives the other crew 10 minutes'
//                                           protection elsewhere (edge case)
// Rules: districts open in waves (data: days 0 / 3 / 7 / 14 after Al Sahra opens, announced, AC5); wild districts are
// never claimable (AC6). Limits at claim time (AC4): 4 points per crew, 8 per alliance (crews allied in an open war,
// DR-054). A claim is "claimed"; each real day it isn't taken counts as held; after 3 held days (data) it is permanent
// and can't be planted over (wars and sieges, DR-052/053, decide those). A crew with at most half the members of the
// holder ("rebels") needs one day less (step 4). Upkeep 200 a real day per point from the crew bank (AC3): one missed
// day weakens it, two expire it. A disbanded crew's points go free after one city night. Every change is a World event
// (AC7).

const CLAIM_DISTRICTS: { id: string; name: string; wave: number; wild: boolean; points: string[] }[] = [
  { id: "gold_souk", name: "Gold Souk", wave: 1, wild: false, points: ["souk_gate", "spice_court"] },
  { id: "glass_towers", name: "Glass Towers", wave: 1, wild: false, points: ["tower_atrium", "sky_bridge"] },
  { id: "harbour_free_zone", name: "Free Zone Docks", wave: 2, wild: false, points: ["crane_row", "customs_lot"] },
  { id: "old_forts", name: "Old Forts", wave: 2, wild: false, points: ["north_fort", "well_fort"] },
  { id: "highway_nine", name: "Highway Nine", wave: 3, wild: false, points: ["fuel_stop", "flyover"] },
  { id: "oasis_quarter", name: "Oasis Quarter", wave: 4, wild: false, points: ["palm_market", "water_works"] },
  { id: "deep_dunes", name: "Deep Dunes", wave: 1, wild: true, points: [] },
  { id: "salt_flats", name: "Salt Flats", wave: 2, wild: true, points: [] },
];
const CLAIM_WAVE_DAYS = [0, 3, 7, 14];
const CLAIM_SLOTS = ["hq", "shop", "garage", "safehouse"];

function claimRules(nk: nkruntime.Nakama): { holdDays: number; crewMax: number; allianceMax: number; upkeep: number } {
  const t = socTuneObj(socTuning(nk).world_claims);
  return { holdDays: socTuneNum(t.hold_days, 3, 1, 14), crewMax: socTuneNum(t.crew_max, 4, 1, 20), allianceMax: socTuneNum(t.alliance_max, 8, 1, 40),
    upkeep: socTuneNum(t.upkeep, 200, 0, 100000) };
}

function claimKey(worldId: string): string {
  return worldId + "_claims";
}

function claimRead(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: claimKey(worldId), userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  v.points = v.points || {};
  return v;
}

function claimPointInfo(id: string): { district: string; wave: number } | null {
  for (let i = 0; i < CLAIM_DISTRICTS.length; i++) {
    if (CLAIM_DISTRICTS[i].points.indexOf(id) >= 0) { return { district: CLAIM_DISTRICTS[i].id, wave: CLAIM_DISTRICTS[i].wave }; }
  }
  return null;
}

function claimWaveOpen(st: { [key: string]: any }, wave: number, now: number): boolean {
  return Number(st.openedAt || 0) > 0 && now >= Number(st.openedAt) + CLAIM_WAVE_DAYS[wave - 1] * SOC_DAY_MS;
}

function claimLog(nk: nkruntime.Nakama, worldId: string, type: string, crew: string, data: { [key: string]: any }): void {
  wldAppend(nk, worldId, [{ type: type, at: socNow(), by: "claims", visibility: "public", actors: crew ? [crew] : [], data: data }]);
}

function rpcAlsahraOpen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    socRequireAdmin(ctx, nk);
  }
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w || w.phase !== "after_drift") {
    throw socError("Bad request.", 3);
  }
  let fresh = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: claimKey(worldId), edit: function (v) {
    fresh = !v.openedAt;
    if (fresh) { v.openedAt = socNow(); v.points = v.points || {}; v.wavesAnnounced = [1]; }
  } }]);
  if (fresh) {
    claimLog(nk, worldId, "claim_wave", "", { wave: 1 });
  }
  return JSON.stringify({ ok: true });
}

// Crews allied with this one in any open war (DR-054), the crew included.
function claimAlliance(nk: nkruntime.Nakama, worldId: string, crew: string): string[] {
  const out = [crew];
  (warIndex(nk, worldId).open || []).forEach(function (id: string) {
    const w = warRead(nk, worldId, id);
    const side = w && w.state !== "ended" ? warSideOf(w, crew) : "";
    if (w && side !== "") { mercSideCrews(w, side).forEach(function (c: string) { if (out.indexOf(c) < 0) { out.push(c); } }); }
  });
  return out;
}

function rpcClaimPlant(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);           // server-authoritative timers (edge case: ping disputes)
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const point = String(req.point || "");
  const crew = socCrew(nk, String(req.crew || ""));
  const ref = String(req.ref || "");
  const now = socNow();
  const at = Number(req.at) > 0 && Number(req.at) <= now ? Number(req.at) : now;
  const info = claimPointInfo(point);
  if (!info || !crew || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref)) {
    throw socError("Bad request.", 3);             // AC6: wild districts have no points at all
  }
  const rules = claimRules(nk);
  const alliance = claimAlliance(nk, worldId, crew.id);
  let result = "";
  let from = "";
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: claimKey(worldId), edit: function (v) {
    result = "";
    v.points = v.points || {};
    v.refs = socIsArray(v.refs) ? v.refs : [];
    if (v.refs.indexOf(ref) >= 0) { result = "repeat"; return; }
    v.refs = v.refs.concat([ref]).slice(-500);
    if (!claimWaveOpen(v, info.wave, now)) { result = "closed"; return; }        // AC5
    const p = v.points[point] || { crew: "" };
    if (p.crew === crew.id) { result = "already"; return; }
    if (p.status === "permanent") { result = "permanent"; return; }
    if (p.crew && Math.floor(Number(p.since) / 1000) === Math.floor(at / 1000)) {
      // Edge case: two plants in the same second: the first write keeps it; the other crew gets protection elsewhere.
      v.protect = v.protect || {};
      v.protect[crew.id] = now + 10 * 60000;
      result = "tie";
      return;
    }
    const owned = Object.keys(v.points).filter(function (k) { return v.points[k].crew === crew.id; }).length;
    const allied = Object.keys(v.points).filter(function (k) { return alliance.indexOf(v.points[k].crew) >= 0; }).length;
    if (owned >= rules.crewMax || allied >= rules.allianceMax) { result = "limit"; return; }   // AC4
    if (p.crew && (v.protect || {})[p.crew] > now) { result = "protected"; return; }
    from = String(p.crew || "");
    // Step 4: rebels (a crew with at most half the holder's members) need one day less to make it permanent.
    const holder = from ? socCrew(nk, from) : null;
    const rebel = !!holder && (crew.members || []).length * 2 <= (holder.members || []).length;
    v.points[point] = { crew: crew.id, since: at, status: "claimed", held: 0, lastCount: socDay(now), needs: Math.max(1, rules.holdDays - (rebel ? 1 : 0)),
      missed: 0, district: info.district };
    result = "claimed";
  } }]);
  if (result === "claimed") {
    claimLog(nk, worldId, "claim_taken", crew.id, { point: point, crew: crew.id, from: from });   // AC7
  }
  return JSON.stringify({ ok: result === "claimed", result: result });
}

function rpcClaimStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const v = claimRead(nk, worldId);
  const now = socNow();
  const names: { [id: string]: string } = {};
  const points: any[] = [];
  CLAIM_DISTRICTS.forEach(function (d) {
    d.points.forEach(function (id) {
      const p = v.points[id] || {};
      points.push({ id: id, district: d.id, slots: CLAIM_SLOTS, open: claimWaveOpen(v, d.wave, now), crew: p.crew ? wldCrewName(nk, p.crew, names) : "",
        status: p.crew ? p.status : "free", held_days: Number(p.held || 0), needs: Number(p.needs || 0) });
    });
  });
  return JSON.stringify({ opened: Number(v.openedAt || 0) > 0,
    waves: CLAIM_WAVE_DAYS.map(function (d, i) { return { wave: i + 1, opens_at: v.openedAt ? Number(v.openedAt) + d * SOC_DAY_MS : 0, open: claimWaveOpen(v, i + 1, now) }; }),
    points: points, wild: CLAIM_DISTRICTS.filter(function (d) { return d.wild; }).map(function (d) { return d.id; }) });
}

// Hourly (from world_tick; the day-based rules act once per real day): waves, holding, upkeep, disbanded crews.
function wldClaimsTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  const v0 = claimRead(nk, worldId);
  if (!v0.openedAt) {
    return;
  }
  const rules = claimRules(nk);
  const today = socDay(now);
  const w = wldRecord(nk, worldId);
  const night = w ? nightAt(w, now).night : 0;
  const logs: any[] = [];
  const charges: { point: string; crew: string }[] = [];
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: claimKey(worldId), edit: function (v) {
    logs.length = 0;
    charges.length = 0;
    v.wavesAnnounced = socIsArray(v.wavesAnnounced) ? v.wavesAnnounced : [];
    for (let wave = 1; wave <= CLAIM_WAVE_DAYS.length; wave++) {
      if (claimWaveOpen(v, wave, now) && v.wavesAnnounced.indexOf(wave) < 0) { v.wavesAnnounced.push(wave); logs.push(["claim_wave", "", { wave: wave }]); }
    }
    Object.keys(v.points).forEach(function (id) {
      const p = v.points[id];
      if (!p.crew) { return; }
      if (!socCrew(nk, p.crew)) {                    // edge case: a disbanded crew's points go free after one night
        if (p.goneNight === undefined) { p.goneNight = night; }
        else if (night > Number(p.goneNight)) { logs.push(["claim_lost", p.crew, { point: id, reason: "disbanded" }]); v.points[id] = { crew: "" }; }
        return;
      }
      if (p.lastCount !== today) {                   // once per real day
        p.lastCount = today;
        p.held = Number(p.held || 0) + 1;            // AC2: a day without a successful attack (those change the owner)
        if (p.status === "claimed" && p.held >= Number(p.needs)) { p.status = "permanent"; logs.push(["claim_permanent", p.crew, { point: id }]); }
        charges.push({ point: id, crew: p.crew });
      }
    });
  } }]);
  // AC3: upkeep from the crew bank, once a day per point; missing it weakens, twice expires.
  charges.forEach(function (c) {
    let paid = false;
    bankEdit(nk, worldId, c.crew, function (b) {
      const ref = "claim:" + c.point + ":" + today;
      const refs: string[] = socIsArray(b.refs) ? b.refs : [];
      paid = refs.indexOf(ref) >= 0;
      if (paid || Number(b.clean) < rules.upkeep) { return; }
      b.clean = Number(b.clean) - rules.upkeep;
      b.refs = refs.concat([ref]).slice(-200);
      bankEntry(b, "upkeep", "server", "", -rules.upkeep, 0, "claim " + c.point);
      paid = true;
    });
    if (!paid) {
      let expired = false;
      socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: claimKey(worldId), edit: function (v) {
        const p = v.points[c.point];
        expired = false;
        if (!p || p.crew !== c.crew) { return; }
        p.missed = Number(p.missed || 0) + 1;
        if (p.missed >= 2) { v.points[c.point] = { crew: "" }; expired = true; }
      } }]);
      logs.push([expired ? "claim_lost" : "claim_weakened", c.crew, { point: c.point, reason: "upkeep" }]);
    }
  });
  logs.forEach(function (l) { claimLog(nk, worldId, l[0], l[1], l[2]); });
}
