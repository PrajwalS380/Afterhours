// World service (SYS-W1, Stage B code at ₹0 per D-203: built and tested; nothing always-on runs until the owner
// approves the priced plan, SYS-W1 AC1 / D-02). Decision D-169.
//
// A World is a record; its state lives in per-World objects; every change is an EVENT first, then applied:
//   worlds/<system>/<worldId>              {worldId, name, seed, opened, phase, population, settings, frozen, seq, applied}
//   world_events/<system>/<worldId>_<seq>  {seq, type, at, night, by, data, undo?, rolled_back?}    (SYS-W14 reads these)
//   world_state/<system>/<worldId>_districts {lastSeq, districts: {id: {owner: crewId | "", control: 0…100}}}
//   world_state/<system>/<worldId>_clues     {lastSeq, clues: {clueId: {holder: crewId | "", at}}}
//   world_state/<system>/<worldId>_crews     {lastSeq, crews: {crewId: {heat: 0…100, bank: n}}}
//   world_state/<system>/<worldId>_points    {lastSeq, points: {pointId: {owner, since, held, …}}}   SYS-W7 turf
// Writes are versioned (socUpdate): two matches reporting at once never overwrite each other (AC2). Events are written
// in one versioned step with the World's sequence number; then each state object applies the events above its own
// `lastSeq`, so applying twice changes nothing and a crash between the two steps is replayed later (AC4, step 7).
//
//   match_result {…, world: {world_id, at, turf: [{district, crew, delta}], clues: [{clue_id, crew}], heat: [{crew, delta}],
//                 points: [{point, crew}]}}
//                                           (game servers; the block is optional; a match's events are stamped with the
//                                            night of `at`, never the next one: edge case "late report")
//   world_tick {world_id}                  game servers / cron only (http key): hourly slow rules (Heat −5, control
//                                           drifts 2 toward neutral when nobody holds it). Not scheduled until approved.
//   world_get {world_id}                   a snapshot for a player: districts, how many clues each crew holds, YOUR
//                                           crew's Heat and bank, the night. Never truths, hidden factions or other
//                                           crews' private data (AC3).
//   world_create {world_id, name, settings?}          admins
//   world_freeze {world_id, on}                       admins: while frozen, events are logged but not applied (AC7)
//   world_rollback {world_id, last?: n, user_id?}     admins: reverts the last n applied events, or every event by one
//                                                     player (a cheater), newest first; logged (AC7)

const WORLDS = "worlds";
const WORLD_EVENTS = "world_events";
const WORLD_STATE = "world_state";
const WORLD_EVENTS_PER_REPORT = 100;
const WORLD_PARTS = ["districts", "clues", "crews", "points"];   // points: SYS-W7 turf (turf.ts)

function wldIdOk(id: string): boolean {
  return /^[a-z0-9_-]{1,40}$/.test(String(id));
}

function wldRecord(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } | null {
  if (!wldIdOk(worldId)) {
    return null;
  }
  const got = nk.storageRead([{ collection: WORLDS, key: worldId, userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

// Night numbers come from the World's night clock (DR-050, night.ts): one source for every system.

function wldSeqKey(worldId: string, seq: number): string {
  return worldId + "_" + ("000000000" + seq).slice(-10);
}

// Step 1: the events get the next sequence numbers, in one versioned write together with the World record.
// `once`: a key (the match id) that makes a retried report count once: a marker written in the same step.
function wldAppend(nk: nkruntime.Nakama, worldId: string, events: { type: string; at: number; by: string; data: { [key: string]: any };
  visibility?: string; actors?: string[] }[], once?: string): number[] {
  const seqs: number[] = [];
  for (let attempt = 0; attempt < 10; attempt++) {
    if (once && nk.storageRead([{ collection: WORLD_EVENTS, key: worldId + "_m_" + once, userId: SYSTEM_USER }]).length > 0) {
      return [];                                  // this match was already counted (the game server retried)
    }
    const got = nk.storageRead([{ collection: WORLDS, key: worldId, userId: SYSTEM_USER }]);
    if (got.length === 0) {
      throw socError("No such World.", 5);
    }
    const w = socPlain(got[0].value);
    if (w.legend) {
      throw socError(LEGEND_READ_ONLY, 9);         // DR-048: a Legend World's gameplay state never changes
    }
    const first = Number(w.seq || 0) + 1;
    w.seq = first + events.length - 1;
    const writes: nkruntime.StorageWriteRequest[] = [{ collection: WORLDS, key: worldId, userId: SYSTEM_USER, value: w,
      version: got[0].version, permissionRead: 0, permissionWrite: 0 }];
    seqs.length = 0;
    if (once) {
      writes.push({ collection: WORLD_EVENTS, key: worldId + "_m_" + once, userId: SYSTEM_USER, version: "*", permissionRead: 0,
        permissionWrite: 0, value: { at: socNow() } });
    }
    for (let i = 0; i < events.length; i++) {
      const e = events[i];
      seqs.push(first + i);
      writes.push({ collection: WORLD_EVENTS, key: wldSeqKey(worldId, first + i), userId: SYSTEM_USER, version: "*",
        permissionRead: 0, permissionWrite: 0,
        value: { seq: first + i, eventId: wldSeqKey(worldId, first + i), worldId: worldId, type: e.type, at: e.at, night: nightAt(w, e.at).night,
          by: e.by, data: e.data, visibility: e.visibility || "staff", actors: e.actors || [] } });   // SYS-W14 shape
    }
    try {
      nk.storageWrite(writes);
      return seqs.slice();
    } catch (err) {
      // another report took these numbers first: read again and retry
    }
  }
  throw socError("Busy right now. Try again.", 8);
}

function wldClamp(n: number, lo: number, hi: number): number {
  return Math.max(lo, Math.min(hi, n));
}

// Applies one event to one part of the state; returns the undo info (the values before) or null if it doesn't touch it.
function wldApplyOne(part: string, s: { [key: string]: any }, e: { [key: string]: any }): any {
  const d = e.data || {};
  if (part === "points") {
    return turfApplyOne(s, e);
  }
  if (part === "districts" && e.type === "turf") {
    s.districts = s.districts || {};
    const cur = s.districts[d.district] || { owner: "", control: 0 };
    const undo = { district: d.district, before: { owner: cur.owner, control: cur.control } };
    // Control belongs to the owner: another crew's gains first wear it down, then take it over.
    let owner = String(cur.owner || "");
    let control = Number(cur.control || 0);
    const delta = Number(d.delta || 0);
    if (owner === "" || owner === d.crew) {
      control = control + delta;
      owner = control > 0 ? String(d.crew) : "";
    } else {
      control = control - delta;
      if (control < 0) { owner = String(d.crew); control = -control; }
    }
    s.districts[d.district] = { owner: control > 0 ? owner : "", control: wldClamp(control, 0, 100) };
    return undo;
  }
  if (part === "clues" && e.type === "clue") {
    s.clues = s.clues || {};
    const cur = s.clues[d.clue_id] || null;
    s.clues[d.clue_id] = { holder: String(d.crew || ""), at: e.at };
    return { clue_id: d.clue_id, before: cur };
  }
  if (part === "crews" && (e.type === "heat" || e.type === "tick")) {
    s.crews = s.crews || {};
    if (e.type === "heat") {
      const cur = s.crews[d.crew] || { heat: 0, bank: 0 };
      const undo = { crew: d.crew, before: { heat: cur.heat, bank: cur.bank } };
      s.crews[d.crew] = { heat: wldClamp(Number(cur.heat || 0) + Number(d.delta || 0), 0, 100), bank: Number(cur.bank || 0) };
      return undo;
    }
    const before: { [crew: string]: any } = {};
    for (const c in s.crews) {
      before[c] = { heat: s.crews[c].heat, bank: s.crews[c].bank };
      s.crews[c].heat = wldClamp(Number(s.crews[c].heat || 0) - Number(d.heat_decay || 0), 0, 100);
    }
    return { crews: before };
  }
  if (part === "districts" && e.type === "tick") {
    s.districts = s.districts || {};
    const before: { [id: string]: any } = {};
    for (const id in s.districts) {
      const cur = s.districts[id];
      before[id] = { owner: cur.owner, control: cur.control };
      if (!cur.owner) {
        cur.control = Math.max(0, Number(cur.control || 0) - Number(d.control_drift || 0));
      }
    }
    return { districts: before };
  }
  return null;
}

// Step 2: every part applies the events above its own lastSeq, in order (idempotent; replays after a crash).
function wldApplyPending(nk: nkruntime.Nakama, worldId: string): number {
  const w = wldRecord(nk, worldId);
  if (!w || w.frozen === true) {
    return 0;                                     // frozen: events wait in the log (AC7)
  }
  const top = Number(w.seq || 0);
  let applied = 0;
  for (let p = 0; p < WORLD_PARTS.length; p++) {
    const part = WORLD_PARTS[p];
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_" + part, edit: function (s) {
      const from = Number(s.lastSeq || 0) + 1;
      if (from > top) {
        return;
      }
      const keys: nkruntime.StorageReadRequest[] = [];
      for (let q = from; q <= top; q++) {
        keys.push({ collection: WORLD_EVENTS, key: wldSeqKey(worldId, q), userId: SYSTEM_USER });
      }
      const events: any[] = [];
      for (let i = 0; i < keys.length; i += 100) {
        nk.storageRead(keys.slice(i, i + 100)).forEach(function (o) { events.push(socPlain(o.value)); });
      }
      events.sort(function (a, b) { return a.seq - b.seq; });
      s.undo = s.undo || {};
      for (let i = 0; i < events.length; i++) {
        if (events[i].rolled_back === true) {
          continue;
        }
        const u = wldApplyOne(part, s, events[i]);
        if (u !== null) {
          s.undo[String(events[i].seq)] = u;
          applied++;
        }
      }
      // keep undo info for the last 500 events per part (enough for rollbacks of recent nights)
      const ks = Object.keys(s.undo).map(Number).sort(function (a, b) { return a - b; });
      ks.slice(0, Math.max(0, ks.length - 500)).forEach(function (k) { delete s.undo[String(k)]; });
      s.lastSeq = top;
    } }]);
  }
  return applied;
}

// A checked match report's `world` block (called from match_result with ticket-checked players).
function wldFromMatch(nk: nkruntime.Nakama, logger: nkruntime.Logger, req: { [key: string]: any }, now: number): void {
  const b = req.world;
  if (!b || typeof b !== "object") {
    return;
  }
  const worldId = String(b.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    logger.warn("match_result: unknown world");
    return;
  }
  if (w.legend) {
    logger.warn("match_result: a Legend World is read-only");   // DR-048 AC2
    return;
  }
  const at = Number(b.at) > 0 && Number(b.at) <= now ? Number(b.at) : now;   // the night it belongs to (edge case)
  const by = String(req.match_id || "");
  const idOk = function (x: any) { return /^[A-Za-z0-9_-]{1,64}$/.test(String(x)); };
  const events: { type: string; at: number; by: string; data: { [key: string]: any }; visibility?: string; actors?: string[] }[] = [];
  (socIsArray(b.turf) ? b.turf : []).forEach(function (t: any) {
    if (t && idOk(t.district) && idOk(t.crew)) {
      events.push({ type: "turf", at: at, by: by, visibility: "public", actors: [String(t.crew)],
        data: { district: String(t.district), crew: String(t.crew), delta: wldClamp(Math.round(Number(t.delta) || 0), -50, 50) } });
    }
  });
  (socIsArray(b.clues) ? b.clues : []).forEach(function (c: any) {
    // SYS-W13: a Great Mystery clue moves only once it has unlocked (no early spawns, no leaks).
    if (c && idOk(c.clue_id) && (c.crew === "" || idOk(c.crew)) && mysSeasonClueOk(nk, worldId, String(c.clue_id), at)) {
      events.push({ type: "clue", at: at, by: by, visibility: "crew", actors: c.crew ? [String(c.crew)] : [],
        data: { clue_id: String(c.clue_id), crew: String(c.crew || "") } });
    }
  });
  (socIsArray(b.heat) ? b.heat : []).forEach(function (h: any) {
    if (h && idOk(h.crew)) {
      events.push({ type: "heat", at: at, by: by, visibility: "crew", actors: [String(h.crew)],
        data: { crew: String(h.crew), delta: wldClamp(Math.round(Number(h.delta) || 0), -50, 50) } });
    }
  });
  turfEventsFromMatch(nk, b, at, by).forEach(function (e) { events.push(e); });   // SYS-W7 turf points
  warFromMatch(nk, worldId, b, by);                 // DR-053: war objectives
  // Who did it, for rollbacks of a cheater's events (AC7): the players of the report.
  const players: string[] = (socIsArray(req.players) ? req.players : []).map(function (p: any) { return String(p.user_id || ""); })
    .filter(function (u: string) { return SOC_UUID.test(u); });
  events.forEach(function (e) { e.data.players = players.slice(0, 20); });
  wldCharactersFromMatch(nk, logger, worldId, by, socIsArray(req.players) ? req.players : [], now);   // SYS-W5
  const crewsSeen: string[] = [];
  events.forEach(function (e) { (e.actors || []).forEach(function (c: string) { if (crewsSeen.indexOf(c) < 0) { crewsSeen.push(c); } }); });
  mysSeasonSeen(nk, worldId, crewsSeen, at);       // SYS-W13: when each crew last played
  if (events.length === 0) {
    return;
  }
  wldAppend(nk, worldId, events.slice(0, WORLD_EVENTS_PER_REPORT), by);
  wldApplyPending(nk, worldId);
}

function rpcWorldTick(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const worldId = String(parseJson(payload).world_id || "");
  const tw = wldRecord(nk, worldId);
  if (!tw) {
    throw socError("No such World.", 5);
  }
  if (tw.legend) {
    return JSON.stringify({ ok: true, applied: 0, legend: true });   // DR-048: nothing runs in a Legend World
  }
  const now = socNow();
  const t0 = Date.now();
  const o = socTuneObj(socTuning(nk).world_tick);
  wldApplyPending(nk, worldId);
  turfTick(nk, worldId, now);                      // SYS-W7: disbanded crews and upkeep, before the hold timer
  mysSeasonTick(nk, logger, worldId, now);          // SYS-W13: clues of inactive or disbanded crews drop back
  wldWarsTick(nk, worldId, now);                    // DR-053: war timers, upkeep, endings
  wldSiegeTick(nk, worldId, now);                   // DR-021: the weekly siege rolls on (unopposed holds, crash resumes)
  wldMercsTick(nk, worldId, now);                   // DR-054: mercenary day pay, no-shows, refunds
  wldTrialsTick(nk, worldId, now);                  // DR-060: verdicts for trials nobody is watching
  wldBusinessTick(nk, worldId, now);                // DR-071: upkeep, inactive and banned owners, stale shifts
  wldEconTick(nk, worldId, now);                    // DR-072: the hourly economy numbers, snapshots and alerts
  wldCatchupTick(nk, worldId, now);                 // DR-035: the World's average life XP for catch-up
  driftAdvance(nk, worldId, now);                   // SYS-C1: a Drift never waits for a client to ask
  wldClaimsTick(nk, worldId, now);                  // DR-029: waves, holding days, upkeep, disbanded crews
  wldElectionsTick(nk, worldId, now);               // DR-032: cycles, counts, results at night start, deputies, recalls
  wldCalendarTick(nk, worldId, now);
  wldAccuseTick(nk, worldId, now);
  wldSyndicateTick(nk, worldId, now);               // DR-080: idle Cell Leaders hand over                  // DR-066: accusations whose 24 h are up                // DR-068: events start and end, district states, rebuild rights
  wldAppend(nk, worldId, [{ type: "tick", at: now, by: "tick", visibility: "staff", actors: [], data: { heat_decay: socTuneNum(o.heat_decay, 5, 0, 50),
    control_drift: socTuneNum(o.control_drift, 2, 0, 50) } }]);
  const applied = wldApplyPending(nk, worldId);
  wldTimesWake(nk, logger, ctx.env || null, worldId, now);   // DR-012: the wake-up push in the Prime Night's first hour
  logger.info("world tick ms=" + (Date.now() - t0));   // telemetry: tick duration
  return JSON.stringify({ ok: true, applied: applied });
}

function wldPart(nk: nkruntime.Nakama, worldId: string, part: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_" + part, userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : {};
}

function rpcWorldGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  wldApplyPending(nk, worldId);                   // replay anything left by a crash before reading (AC4)
  const districts = wldPart(nk, worldId, "districts").districts || {};
  const clues = wldPart(nk, worldId, "clues").clues || {};
  const crews = wldPart(nk, worldId, "crews").crews || {};
  const myCrew = socMyCrew(nk, me);
  const held: { [crew: string]: number } = {};
  for (const c in clues) {
    if (clues[c].holder) { held[clues[c].holder] = Number(held[clues[c].holder] || 0) + 1; }
  }
  const out: { [key: string]: any } = {
    world: { world_id: w.worldId, name: w.name, phase: w.phase || "open", night: nightAt(w, socNow()).night, population: Number(w.population || 0),
      frozen: w.frozen === true, legend: w.legend ? true : false },
    districts: Object.keys(districts).sort().map(function (id) { return { district: id, owner: districts[id].owner, control: districts[id].control }; }),
    clues_held: held,                             // how many, never which clue or what it says
    my_crew: myCrew && crews[myCrew.id] ? { crew_id: myCrew.id, heat: crews[myCrew.id].heat, bank: crews[myCrew.id].bank } : null,
  };
  return JSON.stringify(out);
}

function rpcWorldCreate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const name = String(req.name || "").substring(0, 40);
  if (!wldIdOk(worldId) || name.trim() === "") {
    throw socError("Bad request.", 3);
  }
  const settings = req.settings && typeof req.settings === "object" ? req.settings : {};
  try {
    nk.storageWrite([{ collection: WORLDS, key: worldId, userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0,
      value: { worldId: worldId, name: name, seed: mysHash(mysSalt(nk) + "|world|" + worldId), opened: socNow(), phase: "open",
        population: 0, settings: settings, frozen: false, seq: 0 } }]);
  } catch (e) {
    throw socError("That World already exists.", 6);
  }
  socAudit(nk, admin, "world_create", { world: worldId });
  // SYS-W13: the World's Great Mystery is built when it opens (settings.season: a season template id, or "none").
  const tpl = String(settings.season || "tidewater");
  if (tpl !== "none") {
    const w = wldRecord(nk, worldId);
    mysSeasonCreate(nk, logger, worldId, Number(w ? w.seed : 0), tpl, socNow());
  }
  return JSON.stringify({ ok: true });
}

function rpcWorldFreeze(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  socUpdate(nk, [{ collection: WORLDS, userId: SYSTEM_USER, key: worldId, edit: function (v) { v.frozen = req.on === true; } }]);
  socAudit(nk, admin, "world_freeze", { world: worldId, on: req.on === true });
  const applied = req.on === true ? 0 : wldApplyPending(nk, worldId);
  return JSON.stringify({ ok: true, frozen: req.on === true, applied: applied });
}

// AC7: undo applied events newest first (the last n, or all by one player), then mark them rolled back so a replay
// skips them. District control is recomputed from what's left by applying the undo values in reverse.
function rpcWorldRollback(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const user = socUserIdFrom(req, "user_id");
  const last = Math.max(0, Math.min(Math.floor(Number(req.last) || 0), 500));
  if (user === "" && last === 0) {
    throw socError("Bad request.", 3);
  }
  wldApplyPending(nk, worldId);
  const top = Number(w.seq || 0);
  const keys: nkruntime.StorageReadRequest[] = [];
  for (let q = Math.max(1, top - 499); q <= top; q++) {
    keys.push({ collection: WORLD_EVENTS, key: wldSeqKey(worldId, q), userId: SYSTEM_USER });
  }
  const events: any[] = [];
  for (let i = 0; i < keys.length; i += 100) {
    nk.storageRead(keys.slice(i, i + 100)).forEach(function (o) { events.push(socPlain(o.value)); });
  }
  let chosen = events.filter(function (e) { return e.rolled_back !== true && e.type !== "tick"; }).sort(function (a, b) { return b.seq - a.seq; });
  chosen = user !== "" ? chosen.filter(function (e) { return (e.data.players || []).indexOf(user) >= 0; }) : chosen.slice(0, last);
  const seqs = chosen.map(function (e) { return e.seq; });
  if (seqs.length === 0) {
    return JSON.stringify({ ok: true, rolled_back: 0 });
  }
  // Recompute: undo EVERY applied event back to the earliest chosen one (newest first, from the recorded "before"
  // values), mark the chosen ones rolled back, then replay the rest. Later legitimate changes are kept.
  const from = Math.min.apply(null, seqs);
  for (let p = 0; p < WORLD_PARTS.length; p++) {
    const part = WORLD_PARTS[p];
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_" + part, edit: function (s) {
      const done = Object.keys(s.undo || {}).map(Number).filter(function (q) { return q >= from; }).sort(function (a, b) { return b - a; });
      for (let i = 0; i < done.length; i++) {
        const u = s.undo[String(done[i])];
        if (part === "districts" && u.district) {
          s.districts[u.district] = u.before;
        } else if (part === "districts" && u.districts) {
          for (const id in u.districts) { s.districts[id] = u.districts[id]; }
        } else if (part === "clues" && u.clue_id) {
          if (u.before) { s.clues[u.clue_id] = u.before; } else { delete s.clues[u.clue_id]; }
        } else if (part === "crews" && u.crew) {
          s.crews[u.crew] = { heat: Number(u.before.heat || 0), bank: Number(u.before.bank || 0) };
        } else if (part === "crews" && u.crews) {
          for (const c in u.crews) { s.crews[c] = u.crews[c]; }
        } else if (part === "points") {
          turfUndo(s, u);
        }
        delete s.undo[String(done[i])];
      }
      s.lastSeq = Math.min(Number(s.lastSeq || 0), from - 1);
    } }]);
  }
  chosen.forEach(function (e) {
    socUpdate(nk, [{ collection: WORLD_EVENTS, userId: SYSTEM_USER, key: wldSeqKey(worldId, e.seq), edit: function (v) {
      v.rolled_back = true;
      v.rolled_back_by = admin;
    } }]);
  });
  wldApplyPending(nk, worldId);
  socAudit(nk, admin, "world_rollback", { world: worldId, events: seqs.length, user: user, reason: String(req.reason || "").substring(0, 200) });
  return JSON.stringify({ ok: true, rolled_back: seqs.length });
}
