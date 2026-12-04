// Police life: the academy, duty, dispatch calls and arrests (DR-058 AC1–AC3, AC8; Lead decision D-1096).
//
//   police_status {world_id}            → {life_active, academy, on_duty, rank, title, tools, can_go_on_duty, why}
//   police_academy_pass {world_id}      → {ok, academy}   the phone's academy night was finished (AC2). Training only:
//                                         it pays nothing and gives no XP, so a self-report is enough.
//   police_duty_set {world_id, on}      → {ok, on_duty}   going on duty needs the police life active and the academy
//   police_calls {world_id}             → {calls: [{id, kind, district, at, priority, from}], on_duty_count}
//                                         on-duty officers only (AC3): real crimes from the World log (Heat events
//                                         of the last 20 minutes, heists that left evidence) and NPC calls the city makes every
//                                         5 minutes (seeded, so every officer sees the same calls). Calls never name
//                                         or point at a player: a kind, a district and a time.
//   police_arrest {world_id, officer, suspect, ref}   SERVERS ONLY (the game server that ran the arrest) →
//                                         {ok, counted, xp} | {ok: false, reason: "cooldown" | "off_duty"}
//                                         AC8: the same suspect can't be arrested again for 2 city nights unless they
//                                         committed a new crime since. A counted arrest is a World event and gives
//                                         police life XP (daily cap in the lives catalogue).
//   crime_scene_open {world_id, scene}  → {token, items: [{id, type}], weather}   an on-duty officer takes a heist
//                                         scene from the radio (AC6). The items' suspects and qualities stay on the
//                                         server. One officer works a scene at a time (15 minutes).
//   crime_scene_bag {world_id, token, items: [{id, care}]} → {filed, left}   the items bagged on the phone. `care`
//                                         (0.1–1: gloves, photo, not trampled, AC7) can only LOWER the stored quality;
//                                         a run too quick for the bagging times files nothing. Each item goes to the
//                                         officer's case on its suspect through DR-059's evidence_collect (decay by
//                                         time since the crime and weather).
// Rank-gated tools come from the lives catalogue (socLifeGate): cuffs, radio, dog unit, detective badge (AC1).

const POLICE_CALL_WINDOW_MS = 20 * 60 * 1000;
const POLICE_NPC_SLOT_MS = 5 * 60 * 1000;
const POLICE_NPC_SLOTS = 3;                      // the last 3 slots' NPC calls are still open
const POLICE_COOLDOWN_NIGHTS = 2;
const POLICE_DISTRICTS = ["docks", "harbour", "market", "old_port", "glass_towers"];
const POLICE_NPC_KINDS = ["robbery", "fight", "break_in", "street_race"];
const POLICE_PRIORITY: { [kind: string]: number } = {
  heist: 3, assault_police: 3, robbery: 2, escape: 2, break_in: 2, outlaw_race: 1, street_race: 1, fight: 1,
};
const POLICE_STREET_CRIMES = ["robbery", "heist", "escape", "assault_police", "outlaw_race"];   // laundering is no call

function policeChar(nk: nkruntime.Nakama, me: string, worldId: string): { w: any; ch: any } {
  const w = wldRecord(nk, worldId);
  const ch = w ? wldChar(nk, me, worldId) : null;
  if (!w || !ch) {
    throw socError("You don't have a character in this World.", 5);
  }
  return { w: w, ch: ch };
}

function policeView(nk: nkruntime.Nakama, ch: any): { [key: string]: any } {
  const L = ch.lives || {};
  const active = String(L.active || "") === "police";
  const p = ch.police || {};
  const life = lifeOf(lifeCatalogue(nk), "police");
  const xp = Number((L.xp || {}).police || 0);
  const r = life ? lifeRank(life, xp) : { rank: 1, title: "Rookie" };
  const tools: string[] = [];
  if (life) {
    life.ranks.forEach(function (x: any) {
      if (xp >= Number(x.xp)) { (x.unlocks || []).forEach(function (t: string) { tools.push(t); }); }
    });
  }
  const academy = Number(p.academy || 0) > 0;
  const badge = p.badge_removed !== true;
  const why = !badge ? "badge" : !active ? "life" : !academy ? "academy" : "";
  return { life_active: active, academy: academy, on_duty: why === "" && p.duty === true, rank: Number(r.rank),
    title: String(r.title), tools: tools, can_go_on_duty: why === "", why: why, violations: Number(p.violations || 0) };
}

function rpcPoliceStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const c = policeChar(nk, me, String(parseJson(payload).world_id || ""));
  return JSON.stringify(policeView(nk, c.ch));
}

function rpcPoliceAcademyPass(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  policeChar(nk, me, worldId);
  const now = socNow();
  socCharEdit(nk, me, worldId, function (v) {
    v.police = v.police || {};
    if (!(Number(v.police.academy || 0) > 0)) { v.police.academy = now; }
  });
  return JSON.stringify({ ok: true, academy: true });
}

function rpcPoliceDutySet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = policeChar(nk, me, worldId);
  const on = req.on === true;
  const view = policeView(nk, c.ch);
  if (on && view.why === "badge") {
    throw socError("Your badge was taken after three violations. Talk to a moderator.", 9);   // AC5
  }
  if (on && view.why === "life") {
    throw socError("Make police your active life first.", 9);
  }
  if (on && view.why === "academy") {
    throw socError("Pass the police academy first.", 9);   // AC2
  }
  const now = socNow();
  socCharEdit(nk, me, worldId, function (v) {
    v.police = v.police || {};
    v.police.duty = on;
    v.police.duty_since = on ? now : 0;
  });
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_police_duty", edit: function (v) {
    v.users = v.users || {};
    if (on) { v.users[me] = now; } else { delete v.users[me]; }
  } }]);
  return JSON.stringify({ ok: true, on_duty: on });
}

// A number from a string, the same everywhere (the city's NPC calls must match on every phone).
function policeHash(s: string): number {
  let h = 2166136261;
  for (let i = 0; i < s.length; i++) {
    h ^= s.charCodeAt(i);
    h = Math.imul(h, 16777619) >>> 0;
  }
  return h >>> 0;
}

// The city's NPC calls for the open slots (AC3, edge case "few police online": AI crime keeps patrols busy, D-94).
function policeNpcCalls(worldId: string, now: number): any[] {
  const out: any[] = [];
  const slot = Math.floor(now / POLICE_NPC_SLOT_MS);
  for (let s = slot - POLICE_NPC_SLOTS + 1; s <= slot; s++) {
    const h = policeHash(worldId + ":" + s);
    const kind = POLICE_NPC_KINDS[h % POLICE_NPC_KINDS.length];
    out.push({ id: "n" + s, kind: kind, district: POLICE_DISTRICTS[(h >>> 8) % POLICE_DISTRICTS.length],
      at: s * POLICE_NPC_SLOT_MS + (h >>> 16) % 60000, priority: POLICE_PRIORITY[kind], from: "city" });
  }
  return out;
}

// Real crimes from the World log: Heat events (players' crimes) of the last 20 minutes. Never who, only what and where.
function policePlayerCalls(nk: nkruntime.Nakama, w: any, worldId: string, now: number): any[] {
  const top = Number(w.seq || 0);
  return wldReadEvents(nk, worldId, top - 299, top).filter(function (e: any) {
    return e && e.type === "player_heat" && e.rolled_back !== true && now - Number(e.at) <= POLICE_CALL_WINDOW_MS
      && POLICE_STREET_CRIMES.indexOf(String((e.data || {}).crime)) >= 0;
  }).map(function (e: any) {
    const kind = String(e.data.crime);
    const d = String(e.data.district || "");
    return { id: "e" + e.seq, kind: kind, district: POLICE_DISTRICTS.indexOf(d) >= 0 ? d : "unknown", at: Number(e.at),
      priority: POLICE_PRIORITY[kind] || 1, from: "player" };
  });
}

// A scene's radio id: never the match token behind its ref.
function policeSceneId(c: any): string {
  return "h" + (policeHash("scene:" + String(c.ref)) % 1000000000).toString(36);
}

// Heists that left evidence (DR-055 AC8): the alarm reaches dispatch as a top-priority call (DR-055 AC6, first step).
function policeHeistCalls(nk: nkruntime.Nakama, worldId: string, now: number): any[] {
  return heistCrimeScenes(nk, worldId).filter(function (c: any) {
    return c && now - Number(c.at) <= POLICE_CALL_WINDOW_MS;
  }).map(function (c: any) {
    const left = (c.items || []).filter(function (it: any) { return (c.bagged || []).indexOf(it.id) < 0; }).length;
    return { id: policeSceneId(c), kind: "heist", district: "unknown", at: Number(c.at), priority: POLICE_PRIORITY.heist,
      from: "player", scene: left > 0 };
  });
}

function rpcPoliceCalls(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const c = policeChar(nk, me, worldId);
  if (!policeView(nk, c.ch).on_duty) {
    throw socError("Go on duty to hear the radio.", 9);
  }
  const now = socNow();
  const calls = policePlayerCalls(nk, c.w, worldId, now).concat(policeHeistCalls(nk, worldId, now), policeNpcCalls(worldId, now)).filter(function (x) {
    return x.at <= now;
  }).sort(function (a, b) { return b.priority - a.priority || b.at - a.at; }).slice(0, 12);
  const duty = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_police_duty", userId: SYSTEM_USER }]);
  const users = duty.length > 0 ? (socPlain(duty[0].value).users || {}) : {};
  return JSON.stringify({ calls: calls, on_duty_count: Object.keys(users).length });
}

// SERVERS ONLY: an arrest the game server saw (cuffed + booked). AC8: once per suspect per 2 city nights, unless the
// suspect has a crime since the last arrest. Counted arrests are World events and police XP.
function rpcPoliceArrest(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  const officer = socUserIdFrom(req, "officer");
  const suspect = socUserIdFrom(req, "suspect");
  const ref = String(req.ref || "");
  if (!w || officer === "" || suspect === "" || officer === suspect || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref)) {
    throw socError("Bad request.", 3);
  }
  const oc = wldChar(nk, officer, worldId);
  const sc = wldChar(nk, suspect, worldId);
  if (!oc || !sc) {
    throw socError("Bad request.", 3);
  }
  if (!policeView(nk, oc).on_duty) {
    return JSON.stringify({ ok: false, reason: "off_duty" });
  }
  if ((socIsArray(sc.arrest_refs) ? sc.arrest_refs : []).indexOf(ref) >= 0) {
    return JSON.stringify({ ok: true, counted: false, xp: 0 });   // the game server retried
  }
  const now = socNow();
  const night = nightAt(w, now).night;
  const last = sc.arrested || {};
  const lastCrime = Number(((sc.heat_p || {}).recent || []).filter(function (r: any) { return Number(r.change) > 0; })
    .map(function (r: any) { return Number(r.at); }).reduce(function (a: number, b: number) { return Math.max(a, b); }, 0));
  if (last.night !== undefined && night - Number(last.night) < POLICE_COOLDOWN_NIGHTS && !(lastCrime > Number(last.at || 0))) {
    return JSON.stringify({ ok: false, reason: "cooldown" });
  }
  let fresh = false;
  socCharEdit(nk, suspect, worldId, function (v) {
    const refs: string[] = socIsArray(v.arrest_refs) ? v.arrest_refs : [];
    fresh = refs.indexOf(ref) < 0;
    if (!fresh) { return; }
    v.arrest_refs = refs.concat([ref]).slice(-100);
    v.arrested = { night: night, at: now };
  });
  let xp = 0;
  if (fresh) {
    socCharEdit(nk, officer, worldId, function (v) {
      xp = lifeXpInEdit(v, lifeCatalogue(nk), "police", "arrest", 1, "arrest:" + ref, now);
    });
    try {
      wldAppend(nk, worldId, [{ type: "police_arrest", at: now, by: "police", visibility: "private", actors: [officer, suspect],
        data: { ref: ref } }]);
    } catch (e) {
      // the arrest is stored on the suspect; the log line is best effort
    }
  }
  return JSON.stringify({ ok: true, counted: fresh, xp: xp });
}

const POLICE_SCENE_LOCK_MS = 15 * 60 * 1000;
const POLICE_SCENE_BAG_S: { [type: string]: number } = { casing: 2, print: 3, camera: 2.5, dropped_item: 2, witness: 2 };
const POLICE_SCENE_PHOTO_S = 1;

function rpcCrimeSceneOpen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = policeChar(nk, me, worldId);
  if (!policeView(nk, c.ch).on_duty) {
    throw socError("Go on duty to work a scene.", 9);
  }
  const now = socNow();
  const scene = heistCrimeScenes(nk, worldId).filter(function (x: any) { return x && policeSceneId(x) === String(req.scene || ""); })[0];
  if (!scene) {
    throw socError("That scene is gone.", 5);
  }
  const left = (scene.items || []).filter(function (it: any) { return (scene.bagged || []).indexOf(it.id) < 0; });
  if (left.length === 0) {
    throw socError("That scene has been worked already.", 9);
  }
  const key = worldId + "_crime_" + String(scene.ref);
  let token = "";
  let busy = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: key, edit: function (v) {
    const lock = v.lock || {};
    busy = lock.by && lock.by !== me && now < Number(lock.until || 0);
    if (busy) { return; }
    token = nk.uuidv4();
    v.lock = { by: me, until: now + POLICE_SCENE_LOCK_MS, token: token, at: now };
  } }]);
  if (busy) {
    throw socError("Another officer is working that scene.", 9);
  }
  socWrite(nk, me, "police_scene", { world: worldId, ref: String(scene.ref), token: token, at: now });
  return JSON.stringify({ token: token, weather: "rain", items: left.map(function (it: any) { return { id: String(it.id), type: String(it.type) }; }) });
}

function rpcCrimeSceneBag(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const run = socRead(nk, me, "police_scene");
  const now = socNow();
  if (!run.token || run.token !== String(req.token || "") || run.world !== worldId) {
    throw socError("No scene in progress.", 5);
  }
  socWrite(nk, me, "police_scene", {});                 // one report per run
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_crime_" + run.ref, userId: SYSTEM_USER }]);
  const scene = got.length > 0 ? socPlain(got[0].value) : null;
  if (!scene || !scene.lock || scene.lock.token !== run.token) {
    throw socError("No scene in progress.", 5);
  }
  const done: string[] = scene.bagged || [];
  const want: { [id: string]: number } = {};
  (socIsArray(req.items) ? req.items : []).slice(0, 40).forEach(function (x: any) {
    const id = x && typeof x === "object" ? String(x.id || "") : "";
    const care = Number(x && x.care);
    if (id !== "" && isFinite(care) && done.indexOf(id) < 0) { want[id] = Math.max(0.1, Math.min(1, care)); }
  });
  const items = (scene.items || []).filter(function (it: any) { return want[it.id] !== undefined; });
  let need = 0;
  items.forEach(function (it: any) { need += POLICE_SCENE_PHOTO_S + (POLICE_SCENE_BAG_S[it.type] || 2); });
  if ((now - Number(run.at)) / 1000 < need * 0.8) {
    return JSON.stringify({ filed: 0, left: (scene.items || []).length - done.length });   // too quick to be real bagging
  }
  let filed = 0;
  const serverCtx = { env: ctx.env, node: ctx.node } as nkruntime.Context;
  items.forEach(function (it: any) {
    try {
      const r = parseJson(rpcEvidenceCollect(serverCtx, logger, nk, JSON.stringify({ world_id: worldId, detective: me, suspect: String(it.suspect),
        crime_ref: String(scene.ref), crime_at: Number(it.at), type: String(it.type), quality: Math.round(Number(it.quality) * want[it.id]),
        weather: "rain", ref: String(scene.ref) + ":" + String(it.id) })));
      if (r.item) { filed++; }
    } catch (e) {
      // a suspect who left the World: nothing to file for that item
    }
  });
  const ids = items.map(function (it: any) { return String(it.id); });
  let left = 0;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_crime_" + run.ref, edit: function (v) {
    v.bagged = (v.bagged || []).concat(ids.filter(function (id: string) { return (v.bagged || []).indexOf(id) < 0; }));
    v.lock = {};
    left = (v.items || []).length - v.bagged.length;
  } }]);
  return JSON.stringify({ filed: filed, left: left });
}

// ------------------------------------------------------------------ answering a call on a game server (D-1099)
//   police_answer {world_id, call}   → {match: {host, port, token, cert, ticket, mode: "police"}} | {queued: true}
//                                      an on-duty officer answers a radio call: officers answering the same call land
//                                      on the same server (2 seats; an empty seat gets a bot partner).
// The game server's signed report settles it (policeOnResult): each on-duty officer in it gets patrol XP (3 for a
// booked suspect, 1 otherwise, inside the catalogue's daily cap) and every violation it saw is put on that officer's
// record (internal affairs, staff-only World event); the third takes the badge and ends the duty (AC5).
const POLICE_ANSWER_TIMEOUT_MS = 2 * 60 * 1000;
const POLICE_SEATS = 2;
const POLICE_VIOLATIONS_MAX = 3;

function rpcPoliceAnswer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const callId = String(req.call || "");
  const c = policeChar(nk, me, worldId);
  if (!policeView(nk, c.ch).on_duty) {
    throw socError("Go on duty to answer calls.", 9);
  }
  if (!/^[a-z0-9]{2,20}$/.test(callId)) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  const servers = mmServers(nk, now);
  const key = "pc_c_" + worldId + "_" + callId;
  const got = nk.storageRead([{ collection: MM, key: key, userId: SYSTEM_USER }]);
  const open = got.length > 0 ? socPlain(got[0].value) : {};
  if (open.token && now - Number(open.at || 0) < POLICE_ANSWER_TIMEOUT_MS) {
    for (const gs of servers) {
      if (gs.token === open.token) {
        return JSON.stringify({ match: policeMatchInfo(ctx, nk, me, gs) });
      }
    }
  }
  for (const gs of servers) {
    if (!gs.token && gs.state === "idle") {
      gs.token = nk.uuidv4().replace(/-/g, "");
      gs.seed = Math.floor(Math.random() * 1000000) + 1;
      gs.assigned = now;
      gs.humansExpected = POLICE_SEATS;
      gs.reserved = POLICE_SEATS;
      gs.mode = "police";
      gs.lobby = "";
      gs.caseId = callId;
      gs.room = false;
      gs.ranked = false;
      gs.bots = true;
      if (!writeServerIf(nk, gs, gs._v || "*")) {
        continue;
      }
      nk.storageWrite([
        { collection: MM, key: "pc_m_" + gs.token, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
          value: { world: worldId, call: callId, at: now } },
        { collection: MM, key: key, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: { token: gs.token, at: now } }]);
      return JSON.stringify({ match: policeMatchInfo(ctx, nk, me, gs) });
    }
  }
  return JSON.stringify({ queued: true });
}

function policeMatchInfo(ctx: nkruntime.Context, nk: nkruntime.Nakama, me: string, gs: any): any {
  return { host: gs.host, port: gs.port, token: gs.token, cert: gs.cert || "", ticket: matchTicket(ctx, nk, me, String(gs.token)),
    mode: "police" };
}

// From the signed match report (recent.ts): patrol XP and violations for the on-duty officers in it.
function policeOnResult(nk: nkruntime.Nakama, req: { [key: string]: any }): void {
  if (String(req.mode || "") !== "police") {
    return;
  }
  const token = String(req.token || "");
  if (!/^[A-Za-z0-9]{8,64}$/.test(token)) {
    return;
  }
  const got = nk.storageRead([{ collection: MM, key: "pc_m_" + token, userId: SYSTEM_USER }]);
  if (got.length === 0) {
    return;
  }
  const b = socPlain(got[0].value);
  nk.storageDelete([{ collection: MM, key: "pc_m_" + token, userId: SYSTEM_USER }]);
  const worldId = String(b.world);
  const pr = req.police && typeof req.police === "object" ? req.police : {};
  const booked = pr.booked === true;
  const now = socNow();
  const ref = "pc-" + token.substring(0, 40);
  const bad: { [user: string]: number } = {};
  (socIsArray(req.events) ? req.events : []).forEach(function (e: any) {
    if (e && e.type === "police_violation" && e.by) { bad[String(e.by)] = Math.min(5, (bad[String(e.by)] || 0) + 1); }
  });
  (socIsArray(req.players) ? req.players : []).forEach(function (p: any) {
    const user = p && p.user_id ? String(p.user_id) : "";
    const ch = user !== "" ? wldChar(nk, user, worldId) : null;
    if (!ch || !policeView(nk, ch).on_duty) {
      return;
    }
    let lost = false;
    socCharEdit(nk, user, worldId, function (v) {
      const refs: string[] = socIsArray(v.police_refs) ? v.police_refs : [];
      if (refs.indexOf(ref) >= 0) { return; }
      v.police_refs = refs.concat([ref]).slice(-100);
      lifeXpInEdit(v, lifeCatalogue(nk), "police", "patrol", booked ? 3 : 1, "patrol:" + ref, now);
      const n = bad[user] || 0;
      if (n > 0) {
        v.police = v.police || {};
        v.police.violations = Number(v.police.violations || 0) + n;
        if (v.police.violations >= POLICE_VIOLATIONS_MAX && v.police.badge_removed !== true) {
          v.police.badge_removed = true;
          v.police.duty = false;
          lost = true;
        }
      }
    });
    if ((bad[user] || 0) > 0) {
      try {
        wldAppend(nk, worldId, [{ type: "police_violation", at: now, by: "police", visibility: "staff", actors: [user],
          data: { count: bad[user], ref: ref, badge_removed: lost } }]);
      } catch (e) {
        // the record is on the character; the log line is best effort
      }
    }
  });
}
