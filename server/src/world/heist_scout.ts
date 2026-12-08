// Heist scouting and the plan board (DR-055 AC1, AC2; Lead decision D-1092).
// A crew scouts a target on up to 3 city nights (any members, any number of runs on a night they scout). A scouting
// run is played on the phone against the target's scout layout: the real rooms, guards and cameras, but none of
// tonight's twists (those stay secret until the job, AC4). The phone reports what was photographed; the server keeps
// the crew's findings per target (they reset when the target is robbed and regenerated) and unlocks plans from them:
//   loud  — always;
//   smart — the uniform locker was found, or a worker was bribed (a fixed price, shown before paying; D-200);
//   quiet — the blueprints and every guard's round.
// Getting caught or testing the alarm puts the target on alert for that crew: police come sooner in their heist.
// heist_play takes the plan the crew picked; the game server gets the plan and the crew's intel with the layout.

const HEIST_SCOUT = "heist_scout";
const HEIST_SCOUT_NIGHTS = 3;
const HEIST_SCOUT_MIN_MS = 20 * 1000;          // a run shorter than this reports nothing
const HEIST_SCOUT_MAX_MS = 30 * 60 * 1000;
const HEIST_BRIBE_COST = 1500;                 // in-game money (D-93)
const HEIST_ALERT_MAX = 2;
const HEIST_PLANS = ["quiet", "smart", "loud"];

function heistScoutKey(worldId: string, crewId: string, target: string): string {
  return worldId + "_" + crewId + "_" + target;
}

function heistScoutFresh(s: { [key: string]: any }): { [key: string]: any } {
  return { seed: Number(s.seed), security: Number(s.security || 0), nights: [], alert: 0, plan: "loud", sessions: {}, police_s: 0,
    found: { guards: [], cameras: [], keycards: [], blueprints: false, disguise: false, alarm: false, insider: false } };
}

// The crew's record for this target; a fresh one when the target has changed since (robbed → new seed / security).
function heistScoutRead(nk: nkruntime.Nakama, worldId: string, crewId: string, target: string, s: { [key: string]: any }): { [key: string]: any } {
  const got = nk.storageRead([{ collection: HEIST_SCOUT, key: heistScoutKey(worldId, crewId, target), userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : null;
  if (!v || Number(v.seed) !== Number(s.seed) || Number(v.security) !== Number(s.security || 0)) {
    return heistScoutFresh(s);
  }
  return v;
}

function heistScoutWrite(nk: nkruntime.Nakama, worldId: string, crewId: string, target: string, v: { [key: string]: any }): void {
  nk.storageWrite([{ collection: HEIST_SCOUT, key: heistScoutKey(worldId, crewId, target), userId: SYSTEM_USER,
    permissionRead: 0, permissionWrite: 0, value: v }]);
}

// The layout without tonight's twists: what scouts can actually see on an ordinary night.
function heistScoutLayout(h: { [key: string]: any }): { [key: string]: any } {
  const x = JSON.parse(JSON.stringify(h));
  const tw: string[] = x.twists || [];
  if (tw.indexOf("extra_patrol") >= 0) {
    x.guards.pop();                                      // the extra guard is always the last one
  }
  x.sealed = [];
  x.cameras.forEach(function (c: any) {
    c.always = false;
    if (tw.indexOf("power_flicker") >= 0) { c.off = Math.max(0, c.off - 1); }
  });
  if (tw.indexOf("reinforced_vault") >= 0) {
    x.vault.crack -= 3;
    x.vault.defend -= 2;
  }
  x.twists = [];
  delete x.proof;
  delete x.subSeed;
  return x;
}

// How many guards and cameras scouts can log (twist guards don't count).
function heistScoutTotals(h: { [key: string]: any }): { guards: number; cameras: number } {
  const extra = (h.twists || []).indexOf("extra_patrol") >= 0 ? 1 : 0;
  return { guards: h.guards.length - extra, cameras: h.cameras.length };
}

// AC2: which plans the findings open, and what is still missing for the others.
function heistPlanStatus(h: { [key: string]: any }, f: { [key: string]: any }): { [key: string]: any } {
  const totals = heistScoutTotals(h);
  const quietMissing: string[] = [];
  if (!f.blueprints) { quietMissing.push("blueprints"); }
  const left = totals.guards - f.guards.length;
  if (left > 0) { quietMissing.push("guard_rounds:" + left); }
  const smartMissing: string[] = f.disguise || f.insider ? [] : ["uniform_or_insider"];
  return { loud: { ok: true, missing: [] }, smart: { ok: smartMissing.length === 0, missing: smartMissing },
    quiet: { ok: quietMissing.length === 0, missing: quietMissing } };
}

// The crew's scouting on a target as the board shows it (never the layout or twists).
function heistScoutBoard(nk: nkruntime.Nakama, worldId: string, crewId: string, target: string, me: string): { [key: string]: any } {
  const s = heistTarget(nk, worldId, target);
  const h = s ? heistGenerate(target, Number(s.seed), "crew", Number(s.security || 0)) : null;
  if (!s || !h) {
    throw socError("Bad request.", 3);
  }
  const v = heistScoutRead(nk, worldId, crewId, target, s);
  const w = wldRecord(nk, worldId);
  const night = nightAt(w || {}, socNow()).night;
  const totals = heistScoutTotals(h);
  const f = v.found;
  const plans = heistPlanStatus(h, f);
  return { target: target, nights_used: v.nights.length, nights_max: HEIST_SCOUT_NIGHTS, scouted_tonight: v.nights.indexOf(night) >= 0,
    can_scout: v.nights.indexOf(night) >= 0 || v.nights.length < HEIST_SCOUT_NIGHTS, ready: socNow() >= Number(s.cooldownUntil || 0),
    found: { guards: f.guards.length, guards_total: totals.guards, cameras: f.cameras.length, cameras_total: totals.cameras,
      keycards: f.keycards.slice(), blueprints: f.blueprints, disguise: f.disguise, alarm: f.alarm, insider: f.insider, police_s: Number(v.police_s || 0) },
    alert: Number(v.alert || 0), plans: plans, plan: plans[v.plan] && plans[v.plan].ok ? v.plan : "loud",
    bribe_cost: HEIST_BRIBE_COST, me_scouting: !!(v.sessions && v.sessions[me]) };
}

function heistScoutCrew(ctx: nkruntime.Context, nk: nkruntime.Nakama, req: { [key: string]: any }): { me: string; worldId: string; target: string; crew: any } {
  const me = socMe(ctx, nk);
  const worldId = String(req.world_id || "");
  const target = String(req.target || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  if (!wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  const crew = socMyCrew(nk, me);
  if (!crew) {
    throw socError("Heists are crew jobs. Join a crew first.", 9);
  }
  if (!heistTemplateById(target)) {
    throw socError("Bad request.", 3);
  }
  return { me: me, worldId: worldId, target: target, crew: crew };
}

function rpcHeistScoutBoard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const c = heistScoutCrew(ctx, nk, parseJson(payload));
  return JSON.stringify(heistScoutBoard(nk, c.worldId, c.crew.id, c.target, c.me));
}

// Starts a scouting run: tonight counts as one of the crew's 3 scouting nights. Returns the scout layout (no twists).
function rpcHeistScoutStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const c = heistScoutCrew(ctx, nk, parseJson(payload));
  const s = heistTarget(nk, c.worldId, c.target);
  const h = s ? heistGenerate(c.target, Number(s.seed), "crew", Number(s.security || 0)) : null;
  if (!s || !h) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  if (now < Number(s.cooldownUntil || 0)) {
    throw socError("This target is cooling down after a robbery.", 9);
  }
  const v = heistScoutRead(nk, c.worldId, c.crew.id, c.target, s);
  const night = nightAt(wldRecord(nk, c.worldId) || {}, now).night;
  if (v.nights.indexOf(night) < 0) {
    if (v.nights.length >= HEIST_SCOUT_NIGHTS) {
      throw socError("Your crew has used its 3 scouting nights on this target.", 9);
    }
    v.nights.push(night);
  }
  const token = nk.uuidv4().replace(/-/g, "");
  v.sessions = v.sessions || {};
  v.sessions[c.me] = { token: token, at: now };
  heistScoutWrite(nk, c.worldId, c.crew.id, c.target, v);
  return JSON.stringify({ token: token, layout: heistScoutLayout(h), night: night, nights_used: v.nights.length });
}

// Ends a scouting run with what was photographed. Indices are checked against the real layout; twist things can't
// be logged. Caught or alarm tested: the target is on alert for this crew (police come sooner), findings stay.
function rpcHeistScoutFinish(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const req = parseJson(payload);
  const c = heistScoutCrew(ctx, nk, req);
  const s = heistTarget(nk, c.worldId, c.target);
  const h = s ? heistGenerate(c.target, Number(s.seed), "crew", Number(s.security || 0)) : null;
  if (!s || !h) {
    throw socError("Bad request.", 3);
  }
  const v = heistScoutRead(nk, c.worldId, c.crew.id, c.target, s);
  const run = v.sessions ? v.sessions[c.me] : null;
  const now = socNow();
  if (!run || run.token !== String(req.token || "")) {
    throw socError("No scouting run to finish.", 9);
  }
  delete v.sessions[c.me];
  const long = now - Number(run.at) >= HEIST_SCOUT_MIN_MS && now - Number(run.at) <= HEIST_SCOUT_MAX_MS;
  const got = req.found && typeof req.found === "object" ? req.found : {};
  const totals = heistScoutTotals(h);
  const f = v.found;
  if (long) {
    const add = function (list: number[], raw: any, max: number): void {
      (socIsArray(raw) ? raw : []).forEach(function (x: any) {
        const i = Math.floor(Number(x));
        if (i >= 0 && i < max && list.indexOf(i) < 0 && list.length < 16) { list.push(i); }
      });
      list.sort(function (a, b) { return a - b; });
    };
    add(f.guards, got.guards, totals.guards);
    add(f.cameras, got.cameras, totals.cameras);
    (socIsArray(got.keycards) ? got.keycards : []).forEach(function (k: any) {
      const id = String(k);
      if ((id === "vault" || (id === "staff" && h.staffDoor !== null)) && f.keycards.indexOf(id) < 0) { f.keycards.push(id); }
    });
    if (got.blueprints === true) { f.blueprints = true; }
    if (got.disguise === true && Number(h.disguise) >= 0) { f.disguise = true; }
    if (got.alarm === true) {
      f.alarm = true;
      v.police_s = Number(h.police) * 6;                 // HeistLayout.STEP_S: what the test showed
    }
  }
  if (req.caught === true || got.alarm === true) {
    v.alert = Math.min(HEIST_ALERT_MAX, Number(v.alert || 0) + 1);
  }
  heistScoutWrite(nk, c.worldId, c.crew.id, c.target, v);
  return JSON.stringify(heistScoutBoard(nk, c.worldId, c.crew.id, c.target, c.me));
}

// A bribed worker leaves a staff uniform for the crew: the smart plan opens. Fixed price, no random result (D-200).
function rpcHeistScoutBribe(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const c = heistScoutCrew(ctx, nk, parseJson(payload));
  const s = heistTarget(nk, c.worldId, c.target);
  if (!s) {
    throw socError("Bad request.", 3);
  }
  const v = heistScoutRead(nk, c.worldId, c.crew.id, c.target, s);
  if (v.found.insider) {
    throw socError("A worker is already on your side.", 9);
  }
  wldSpend(nk, c.me, c.worldId, HEIST_BRIBE_COST, "fine", "heist_bribe:" + c.target);
  v.found.insider = true;
  heistScoutWrite(nk, c.worldId, c.crew.id, c.target, v);
  return JSON.stringify(heistScoutBoard(nk, c.worldId, c.crew.id, c.target, c.me));
}

// The crew's chosen plan (only an open one).
function rpcHeistPlanSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const req = parseJson(payload);
  const c = heistScoutCrew(ctx, nk, req);
  const plan = String(req.plan || "");
  const s = heistTarget(nk, c.worldId, c.target);
  const h = s ? heistGenerate(c.target, Number(s.seed), "crew", Number(s.security || 0)) : null;
  if (!s || !h || HEIST_PLANS.indexOf(plan) < 0) {
    throw socError("Bad request.", 3);
  }
  const v = heistScoutRead(nk, c.worldId, c.crew.id, c.target, s);
  if (!heistPlanStatus(h, v.found)[plan].ok) {
    throw socError("Your crew hasn't scouted enough for that plan yet.", 9);
  }
  v.plan = plan;
  heistScoutWrite(nk, c.worldId, c.crew.id, c.target, v);
  return JSON.stringify(heistScoutBoard(nk, c.worldId, c.crew.id, c.target, c.me));
}

// For the game server (heist_server): the crew's plan, alert and intel on this target.
function heistScoutIntel(nk: nkruntime.Nakama, worldId: string, crewId: string, target: string, h: { [key: string]: any }): { [key: string]: any } {
  const s = heistTarget(nk, worldId, target);
  if (!s) {
    return { plan: "loud", alert: 0, intel: {} };
  }
  const v = heistScoutRead(nk, worldId, crewId, target, s);
  const plans = heistPlanStatus(h, v.found);
  const f = v.found;
  return { plan: plans[v.plan] && plans[v.plan].ok ? v.plan : "loud", alert: Number(v.alert || 0),
    intel: { guards: f.guards.slice(), cameras: f.cameras.slice(), keycards: f.keycards.slice(), blueprints: f.blueprints,
      smart: plans.smart.ok, alarm: f.alarm } };
}
