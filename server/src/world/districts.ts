// District states and rebuild rights (DR-068, ₹0 code per D-203). Decision D-1000.
//
// States: normal → flooded / burnt (a disaster, applied with its outcome in ONE write, AC5) → contested (when the
// disaster ends) → rebuilding (a crew with rebuild rights starts and pays) → rebuilt (2 days later; the crew's name on it)
// → normal (7 days later). Every change is versioned and a public World event (AC2).
//   district_states {world_id}               → {districts: [{id, state, since, rights_crew?, rights_until?, rebuilt_by?}]}
//   rebuild_rights {world_id, district, crew, at, ref}   SERVERS ONLY: a crew won the district's control-point contest;
//                                            DR-029's rules: one versioned write, the first wins a same-second tie, 2
//                                            rights per crew at a time (AC3)
//   rebuild_start {world_id, district}       the rights crew's leader or officer; costs 5,000 from the crew bank
// Rights expire after 7 days if building hasn't started, and return to contest; a crew that disbands loses them.

const DIST_REBUILD_COST = 5000;
const DIST_RIGHTS_DAYS = 7;
const DIST_BUILD_DAYS = 2;

function distKey(worldId: string): string {
  return worldId + "_district_states";
}

function distRead(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: distKey(worldId), userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  v.districts = v.districts || {};
  return v;
}

function distSet(nk: nkruntime.Nakama, worldId: string, changes: { [d: string]: { [key: string]: any } }, reason: string): void {
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: distKey(worldId), edit: function (v) {
    v.districts = v.districts || {};
    Object.keys(changes).forEach(function (d) { v.districts[d] = Object.assign({ since: socNow() }, changes[d]); });
  } }]);
  wldAppend(nk, worldId, Object.keys(changes).map(function (d) {
    return { type: "district_state", at: socNow(), by: "districts", visibility: "public", actors: changes[d].crew ? [changes[d].crew] : [],
      data: { district: d, state: changes[d].state, reason: reason, crew: changes[d].crew || "" } };
  }));
}

// A disaster starts: its districts change state, the outcome (closed shops, safe-zone off) in the same write (AC5).
function distOnEventStart(nk: nkruntime.Nakama, worldId: string, e: { kind: string; districts: string[]; id: string }): void {
  wldAppend(nk, worldId, [{ type: "calendar_event", at: socNow(), by: "calendar", visibility: "public", actors: [], data: { id: e.id, kind: e.kind, stage: "start" } }]);
  if (e.kind !== "flood" && e.kind !== "fire") { return; }
  const ch: { [d: string]: any } = {};
  e.districts.forEach(function (d) { ch[d] = { state: e.kind === "flood" ? "flooded" : "burnt", event: e.id, shops_closed: true }; });
  distSet(nk, worldId, ch, e.kind);
}

function distOnEventEnd(nk: nkruntime.Nakama, worldId: string, e: { kind: string; districts: string[]; id: string }): void {
  wldAppend(nk, worldId, [{ type: "calendar_event", at: socNow(), by: "calendar", visibility: "public", actors: [], data: { id: e.id, kind: e.kind, stage: "end" } }]);
  if (e.kind !== "flood" && e.kind !== "fire") { return; }
  const ch: { [d: string]: any } = {};
  e.districts.forEach(function (d) { ch[d] = { state: "contested", event: e.id, shops_closed: true }; });
  distSet(nk, worldId, ch, "aftermath");
}

function rpcDistrictStates(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const now = socNow();
  calAdvance(nk, worldId, now);
  distTick(nk, worldId, now);
  const v = distRead(nk, worldId);
  const names: { [id: string]: string } = {};
  return JSON.stringify({ districts: CAL_DISTRICTS.map(function (d) {
    const s = v.districts[d] || { state: "normal", since: 0 };
    const row: { [key: string]: any } = { id: d, state: s.state, since: s.since, shops_closed: s.shops_closed === true };
    if (s.rights) { row.rights_crew = wldCrewName(nk, s.rights.crew, names); row.rights_until = s.rights.until; }
    if (s.rebuiltBy) { row.rebuilt_by = wldCrewName(nk, s.rebuiltBy, names); }
    return row;
  }) });
}

function rpcRebuildRights(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const district = String(req.district || "");
  const crew = socCrew(nk, String(req.crew || ""));
  const ref = String(req.ref || "");
  const now = socNow();
  if (CAL_DISTRICTS.indexOf(district) < 0 || !crew || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref)) {
    throw socError("Bad request.", 3);
  }
  let result = "";
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: distKey(worldId), edit: function (v) {
    result = "";
    v.districts = v.districts || {};
    v.refs = socIsArray(v.refs) ? v.refs : [];
    if (v.refs.indexOf(ref) >= 0) { result = "repeat"; return; }
    v.refs = v.refs.concat([ref]).slice(-300);
    const s = v.districts[district];
    if (!s || s.state !== "contested") { result = "not_contested"; return; }
    if (s.rights && s.rights.until > now) { result = "taken"; return; }              // the first write wins (AC3)
    const held = Object.keys(v.districts).filter(function (d) { return v.districts[d].rights && v.districts[d].rights.crew === crew.id && v.districts[d].rights.until > now; }).length;
    if (held >= 2) { result = "limit"; return; }
    s.rights = { crew: crew.id, until: now + DIST_RIGHTS_DAYS * SOC_DAY_MS, at: now };
    result = "granted";
  } }]);
  if (result === "granted") {
    wldAppend(nk, worldId, [{ type: "district_state", at: now, by: "districts", visibility: "public", actors: [crew.id], data: { district: district, state: "contested", reason: "rights", crew: crew.id } }]);
  }
  return JSON.stringify({ ok: result === "granted", result: result });
}

function rpcRebuildStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const district = String(req.district || "");
  const crew = socMyCrew(nk, me);
  const s = distRead(nk, worldId).districts[district];
  const now = socNow();
  if (!crew || !bankIsOfficer(crew, me) || !s || !s.rights || s.rights.crew !== crew.id || s.rights.until <= now || s.state !== "contested") {
    throw socError("Your crew doesn't hold the rebuild rights here.", 7);
  }
  let paid = false;
  bankEdit(nk, worldId, crew.id, function (b) {
    paid = Number(b.clean) >= DIST_REBUILD_COST;
    if (paid) { b.clean = Number(b.clean) - DIST_REBUILD_COST; bankEntry(b, "rebuild", me, "", -DIST_REBUILD_COST, 0, district); }
  });
  if (!paid) {
    throw socError("The crew bank doesn't have that much.", 8);
  }
  const ch: { [d: string]: any } = {};
  ch[district] = { state: "rebuilding", crew: crew.id, doneAt: now + DIST_BUILD_DAYS * SOC_DAY_MS, shops_closed: true };
  distSet(nk, worldId, ch, "rebuild");
  return JSON.stringify({ ok: true, done_at: now + DIST_BUILD_DAYS * SOC_DAY_MS });
}

// Time-based changes (from the World tick): rights expiry or a disbanded crew, building done, back to normal.
function distTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  const v = distRead(nk, worldId);
  const ch: { [d: string]: any } = {};
  const reasons: { [d: string]: string } = {};
  Object.keys(v.districts).forEach(function (d) {
    const s = v.districts[d];
    if (s.state === "contested" && s.rights && (s.rights.until <= now || !socCrew(nk, s.rights.crew))) {
      ch[d] = { state: "contested", event: s.event, shops_closed: true }; reasons[d] = "rights_expired";   // back to contest
    } else if (s.state === "rebuilding" && now >= Number(s.doneAt)) {
      ch[d] = { state: "rebuilt", rebuiltBy: s.crew, crew: s.crew, normalAt: now + 7 * SOC_DAY_MS }; reasons[d] = "rebuilt";
    } else if (s.state === "rebuilt" && now >= Number(s.normalAt)) {
      ch[d] = { state: "normal", rebuiltBy: s.rebuiltBy }; reasons[d] = "normal";
    }
  });
  Object.keys(ch).forEach(function (d) { const one: { [k: string]: any } = {}; one[d] = ch[d]; distSet(nk, worldId, one, reasons[d]); });
}

// From the World tick.
function wldCalendarTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  calAdvance(nk, worldId, now);
  distTick(nk, worldId, now);
}
