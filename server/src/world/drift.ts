// The crash-safe Drift event (SYS-C1, ₹0 code per D-203; DR-022 is the set piece). Decision D-194.
//
// The Drift is a SCRIPT of numbered steps (data, versioned). An orchestrator moves through them on the World clock:
// for each step it first writes the step to the World log as an intent (SYS-W14, once per run and step), then applies
// it to the Drift state. Applying is idempotent (a step at or below the last applied one is skipped), so a crash at
// any point resumes from the last completed step and reaches the same final state (AC1).
//   drift_state {world_id}     → {status, step, step_id, kind, started_at, next_at, last_call_at, collapsed, phase,
//                                 server_time}   one read: a client that reconnects jumps to the current step (AC2)
//   drift_tick {world_id}      SERVERS ONLY (match servers / a short cron during the night) → advance what's due
//   drift_presence {world_id, user_id, x, y}   SERVERS ONLY: who is in Kalapur during the cataclysm, and where
//   drift_recap {world_id}     → {steps: [...], i_was_there, where?}   for players who missed it (AC4)
//   drift_dry_run {}  (admins) → runs the whole script, with a crash-and-resume at every step, on a throwaway state;
//                                the result is logged; a live Drift starts only after a passing dry run of the same
//                                script version in the last 14 days (AC3)
//   drift_pause {world_id, on, reason}  (admins): pause; on resume the rest of the script moves later (edge case)
// The start time is DR-023's Drift date (announced days ahead). When the script ends, the World switches to its
// "after the Drift" state (DR-033) and the season is closed; offline players get the arrival flag.

interface DriftStep { id: string; at: number; kind: string; district?: string }

const DRIFT_SCRIPT_VERSION = 1;
const DRIFT_SCRIPT: DriftStep[] = [
  { id: "warning", at: 0, kind: "warning" },
  { id: "tremor_1", at: 60, kind: "tremor" },
  { id: "tremor_2", at: 120, kind: "tremor" },
  { id: "final_last_call", at: 180, kind: "last_call" },      // every district's match server starts LAST CALL now
  { id: "quake", at: 1140, kind: "quake" },
  { id: "sea_pulls_back", at: 1170, kind: "sea" },
  { id: "collapse_docks", at: 1200, kind: "collapse", district: "docks" },
  { id: "collapse_old_port", at: 1230, kind: "collapse", district: "old_port" },
  { id: "cliffs_split", at: 1260, kind: "cliffs" },
  { id: "range_rises", at: 1290, kind: "range" },
  { id: "dawn", at: 1440, kind: "dawn" },
  { id: "crossing_opens", at: 1500, kind: "end" },
];
const DRIFT_CATACLYSM = ["quake", "sea", "collapse", "cliffs", "range"];
const DRIFT_DRY_RUN_DAYS = 14;

function driftKey(worldId: string): string {
  return worldId + "_drift";
}

function driftRead(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: driftKey(worldId), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : { status: "none", step: -1 };
}

// Applying step i to a Drift state (pure, idempotent). Used live and by the dry run.
function driftApplyStep(st: { [key: string]: any }, i: number, startAt: number): void {
  if (Number(st.step) >= i) {
    return;                                         // already applied (a retry after a crash)
  }
  const s = DRIFT_SCRIPT[i];
  st.collapsed = socIsArray(st.collapsed) ? st.collapsed : [];
  if (s.kind === "last_call") { st.lastCallAt = startAt + s.at * 1000; }
  if (s.kind === "collapse" && s.district && st.collapsed.indexOf(s.district) < 0) { st.collapsed.push(s.district); }
  if (DRIFT_CATACLYSM.indexOf(s.kind) >= 0 || s.kind === "dawn" || s.kind === "warning" || s.kind === "tremor") { st.phase = s.kind; }
  if (s.kind === "end") { st.status = "done"; st.phase = "after"; }
  st.step = i;
}

function driftDryRunOk(nk: nkruntime.Nakama, now: number): boolean {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: "drift_dry_runs", userId: SYSTEM_USER }]);
  const r = got.length > 0 ? (socPlain(got[0].value).runs || {})[String(DRIFT_SCRIPT_VERSION)] : null;
  return !!r && r.ok === true && now - Number(r.at) < DRIFT_DRY_RUN_DAYS * SOC_DAY_MS;
}

// The orchestrator: starts the Drift when its time has come, then applies every due step: intent, then apply.
function driftAdvance(nk: nkruntime.Nakama, worldId: string, now: number): { [key: string]: any } {
  let st = driftRead(nk, worldId);
  const season = mysSeasonLoad(nk, worldId);
  const sched = season && season.drift && season.drift.status === "scheduled" ? Number(season.drift.at) : 0;
  if ((st.status === "none" || st.status === "waiting") && sched > 0 && now >= sched) {
    const ok = driftDryRunOk(nk, now);
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: driftKey(worldId), edit: function (v) {
      if (v.status === "running" || v.status === "done" || v.status === "paused") { return; }
      if (!ok) { v.status = "waiting"; v.reason = "dry_run_needed"; return; }   // AC3
      v.status = "running"; v.run = worldId + "_" + sched; v.startAt = sched; v.step = -1; v.version = DRIFT_SCRIPT_VERSION;
      v.collapsed = []; v.phase = ""; v.attendees = {}; v.shift = 0;
    } }]);
    st = driftRead(nk, worldId);
  }
  if (st.status === "done") {
    driftFollowUps(nk, worldId, st, now);           // a crash after the last step: finish the follow-ups now
    return driftRead(nk, worldId);
  }
  if (st.status !== "running") {
    return st;
  }
  for (let i = Number(st.step) + 1; i < DRIFT_SCRIPT.length; i++) {
    const s = DRIFT_SCRIPT[i];
    const due = Number(st.startAt) + Number(st.shift || 0) + s.at * 1000;
    if (now < due) { break; }
    // 1. intent (once per run and step: a resumed orchestrator doesn't write it twice)
    wldAppend(nk, worldId, [{ type: "drift_step", at: due, by: "drift", visibility: "public", actors: [],
      data: { run: st.run, step: i, id: s.id, kind: s.kind, district: s.district || "" } }], "drift_" + st.run + "_" + i);
    // 2. apply
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: driftKey(worldId), edit: function (v) {
      driftApplyStep(v, i, Number(v.startAt) + Number(v.shift || 0));
      v.stepAt = v.stepAt || {};
      v.stepAt[String(i)] = v.stepAt[String(i)] || due;
    } }]);
    st = driftRead(nk, worldId);
    driftFollowUps(nk, worldId, st, now);
  }
  return driftRead(nk, worldId);
}

// Work that follows a step (memories at dawn, the World switch at the end). Each is idempotent and marked done
// afterwards, so a crash between a step and its follow-up is finished by the next call (AC1).
function driftFollowUps(nk: nkruntime.Nakama, worldId: string, st: { [key: string]: any }, now: number): void {
  const dawn = DRIFT_SCRIPT.map(function (s) { return s.kind; }).indexOf("dawn");
  if (Number(st.step) >= dawn && st.memoriesDone !== true) {
    driftMemories(nk, worldId, st);
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: driftKey(worldId), edit: function (v) { v.memoriesDone = true; } }]);
  }
  if (st.status === "done" && st.finished !== true) {
    driftFinish(nk, worldId, st, now);
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: driftKey(worldId), edit: function (v) { v.finished = true; } }]);
  }
}

// Dawn: everyone who was in Kalapur during the cataclysm gets their personal "I was there" entry (DR-022 AC7).
function driftMemories(nk: nkruntime.Nakama, worldId: string, st: { [key: string]: any }): void {
  Object.keys(st.attendees || {}).forEach(function (u) {
    socUpdate(nk, [{ userId: u, key: "drift_memory", edit: function (v) {
      v.items = socIsArray(v.items) ? v.items : [];
      if (v.items.some(function (x: any) { return x.run === st.run; })) { return; }
      v.items.push({ run: st.run, world: worldId, at: socNow(), where: st.attendees[u] });
    } }]);
  });
}

// The end: the World switches to "after the Drift" (DR-033), the season closes, the Crossing can open (DR-026).
function driftFinish(nk: nkruntime.Nakama, worldId: string, st: { [key: string]: any }, now: number): void {
  socUpdate(nk, [{ collection: WORLDS, userId: SYSTEM_USER, key: worldId, edit: function (v) {
    if (v.phase !== "after_drift") { v.phase = "after_drift"; v.driftAt = now; v.driftRun = st.run; }
  } }]);
  socUpdate(nk, [{ collection: MYS_SEASONS, userId: SYSTEM_USER, key: worldId, edit: function (v) {
    if (v.drift) { v.drift.status = "done"; }
    v.state = v.state === "solved" ? "drifted" : v.state;
  } }]);
}

function rpcDriftState(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const now = socNow();
  const st = driftAdvance(nk, worldId, now);        // a read also moves things along: nothing waits for a cron
  const i = Number(st.step);
  const cur = i >= 0 ? DRIFT_SCRIPT[i] : null;
  const next = i + 1 < DRIFT_SCRIPT.length && st.startAt ? Number(st.startAt) + Number(st.shift || 0) + DRIFT_SCRIPT[i + 1].at * 1000 : 0;
  const season = mysSeasonLoad(nk, worldId);
  return JSON.stringify({ status: st.status, reason: st.reason || "", step: i, step_id: cur ? cur.id : "", kind: cur ? cur.kind : "",
    started_at: Number(st.startAt || (season && season.drift ? season.drift.at : 0)), step_at: cur && st.stepAt ? Number(st.stepAt[String(i)]) : 0,
    next_at: st.status === "running" ? next : 0, last_call_at: Number(st.lastCallAt || 0), collapsed: st.collapsed || [], phase: st.phase || "",
    server_time: now });
}

function rpcDriftTick(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const worldId = String(parseJson(payload).world_id || "");
  const t0 = Date.now();
  const st = driftAdvance(nk, worldId, socNow());
  logger.info("drift tick step=" + st.step + " ms=" + (Date.now() - t0));   // telemetry: resume events show as jumps
  return JSON.stringify({ ok: true, status: st.status, step: st.step });
}

function rpcDriftPresence(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user_id");
  const st = driftAdvance(nk, worldId, socNow());
  const cur = Number(st.step) >= 0 ? DRIFT_SCRIPT[Number(st.step)] : null;
  if (user === "" || st.status !== "running" || !cur || (DRIFT_CATACLYSM.indexOf(cur.kind) < 0 && cur.kind !== "last_call")) {
    return JSON.stringify({ ok: true, counted: false });
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: driftKey(worldId), edit: function (v) {
    v.attendees = v.attendees || {};
    if (Object.keys(v.attendees).length < 20000) {
      v.attendees[user] = { x: Math.round(Number(req.x) || 0), y: Math.round(Number(req.y) || 0), step: cur.id };
    }
  } }]);
  return JSON.stringify({ ok: true, counted: true });
}

function rpcDriftRecap(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const st = driftRead(nk, worldId);
  const mine = (socRead(nk, me, "drift_memory").items || []).filter(function (x: any) { return x.run === st.run; })[0];
  // The arrival scene flag: shown once on the next login after the Drift (DR-022 AC6).
  let first = false;
  if (st.status === "done") {
    socUpdate(nk, [{ userId: me, key: "drift_memory", edit: function (v) {
      v.seen = socIsArray(v.seen) ? v.seen : [];
      first = v.seen.indexOf(st.run) < 0;
      if (first) { v.seen.push(st.run); }
    } }]);
  }
  return JSON.stringify({ status: st.status, steps: DRIFT_SCRIPT.filter(function (s, i) { return i <= Number(st.step); }).map(function (s) {
    return { id: s.id, kind: s.kind, district: s.district || "", at: st.stepAt ? Number(st.stepAt[String(DRIFT_SCRIPT.indexOf(s))] || 0) : 0 };
  }), collapsed: st.collapsed || [], i_was_there: !!mine, where: mine ? mine.where : null, arrival_scene: first && !mine });
}

// AC3: the whole script on a throwaway state, with a crash-and-resume after every step; the result is logged.
function driftDryRun(): { ok: boolean; problems: string[] } {
  const problems: string[] = [];
  for (let i = 1; i < DRIFT_SCRIPT.length; i++) {
    if (DRIFT_SCRIPT[i].at <= DRIFT_SCRIPT[i - 1].at) { problems.push("step " + i + " is not after step " + (i - 1)); }
  }
  if (DRIFT_SCRIPT[DRIFT_SCRIPT.length - 1].kind !== "end") { problems.push("the script must end with the end step"); }
  const run = function (crashAfter: number): string {
    const st: { [key: string]: any } = { step: -1, collapsed: [], status: "running" };
    for (let i = 0; i < DRIFT_SCRIPT.length; i++) {
      driftApplyStep(st, i, 0);
      if (i === crashAfter) {
        driftApplyStep(st, i, 0);                     // the resumed orchestrator applies the same step again
      }
    }
    return JSON.stringify(st);
  };
  const clean = run(-1);
  for (let k = 0; k < DRIFT_SCRIPT.length; k++) {
    if (run(k) !== clean) { problems.push("resume after step " + k + " ends differently"); }
  }
  return { ok: problems.length === 0, problems: problems };
}

function rpcDriftDryRun(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const r = driftDryRun();
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: "drift_dry_runs", edit: function (v) {
    v.runs = v.runs || {};
    v.runs[String(DRIFT_SCRIPT_VERSION)] = { at: socNow(), by: admin, ok: r.ok, problems: r.problems };
  } }]);
  socAudit(nk, admin, "drift_dry_run", { version: DRIFT_SCRIPT_VERSION, ok: r.ok, problems: r.problems.length });
  return JSON.stringify({ ok: r.ok, problems: r.problems, version: DRIFT_SCRIPT_VERSION });
}

function rpcDriftPause(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const reason = String(req.reason || "").trim().substring(0, 200);
  if (!wldRecord(nk, worldId) || reason === "") {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  let status = "";
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: driftKey(worldId), edit: function (v) {
    if (req.on === true && v.status === "running") { v.status = "paused"; v.pausedAt = now; }
    else if (req.on !== true && v.status === "paused") { v.status = "running"; v.shift = Number(v.shift || 0) + (now - Number(v.pausedAt)); delete v.pausedAt; }
    status = String(v.status || "none");
  } }]);
  socAudit(nk, admin, "drift_pause", { world: worldId, on: req.on === true, reason: reason });
  wldAppend(nk, worldId, [{ type: "drift_paused", at: now, by: "staff", visibility: "public", actors: [], data: { on: req.on === true } }]);
  return JSON.stringify({ ok: true, status: status });
}
