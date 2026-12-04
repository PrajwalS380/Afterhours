// DR-058 (D-1096): the police academy flag, duty, dispatch calls from World crimes and city NPCs (never naming anyone),
// server-only arrests with a 2-night cooldown unless there is a new crime, and police XP.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sandbox = { __now: Date.UTC(2026, 11, 1, 10, 0, 0) };
vm.createContext(sandbox);
vm.runInContext("Date.now = function () { return __now; };", sandbox);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sandbox);
const rpc = {};
sandbox.InitModule({ env: {}, node: "t" }, { info() {}, warn() {}, error() {} }, {}, {
  registerRpc: (id, fn) => { rpc[id] = fn; }, registerBeforeAuthenticateDevice: () => {}, registerBeforeUpdateAccount: () => {}, registerBeforeDeleteAccount: () => {}, registerBeforeWriteStorageObjects: () => {}, registerBeforeDeleteStorageObjects: () => {}, registerBeforeAddFriends: () => {}, registerBeforeCreateGroup: () => {}, registerBeforeJoinGroup: () => {}, registerBeforeAddGroupUsers: () => {}, registerRtBefore: () => {}, registerBeforeAuthenticateGoogle: () => {},
});

// Match reports identify players by signed tickets (T-35). Tests describe players by user id; like find_match and
// the game server, reports sent by these tests get each player's ticket signed for the match token.
const TICKET_SECRET = "test-game-server-secret";
const SERVER_CTX = { env: { GAME_SERVER_TOKEN: TICKET_SECRET }, node: "t" };
const ticketFor = (uid, token) => uid + "." + require("crypto").createHmac("sha256", TICKET_SECRET)
  .update("ticket|" + uid + "|" + token).digest("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
const withTickets = (body) => {
  const token = body.token || "tok-" + body.match_id;
  const t = (id) => ticketFor(String(id), token);
  const players = Array.isArray(body.players) ? body.players.map((p) => {
    if (!p || typeof p !== "object" || p.user_id === undefined) return p;
    const copy = { ...p, ticket: t(p.user_id) };
    delete copy.user_id;
    return copy;
  }) : body.players;
  const events = Array.isArray(body.events) ? body.events.map((e) => ({ ...e, by: t(e.by), for: t(e.for) })) : body.events;
  return { ...body, token, players, events };
};
for (const name of ["match_roster", "match_result"]) {
  const real = rpc[name];
  if (real) rpc[name] = (ctx, lg, nkk, payload) => (ctx.userId ? real(ctx, lg, nkk, payload)
    : real(SERVER_CTX, lg, nkk, JSON.stringify(withTickets(JSON.parse(payload)))));
}
const clone = (x) => (x === undefined ? x : JSON.parse(JSON.stringify(x)));
const goValue = (stored) => new Proxy(clone(stored), {
  get: (t, key) => (typeof key === "string" && t[key] !== null && typeof t[key] === "object" ? clone(t[key]) : t[key]),
  set: (t, key, v) => { t[key] = clone(v); return true; },
});
const store = {};
const wallets = {};
const ledger = {};
const k = (o) => o.collection + "/" + o.userId + "/" + o.key;
let n = 0;
let ver = 0;
const nk = {
  storageRead: (keys) => keys.filter((x) => store[k(x)]).map((x) => ({
    collection: x.collection, key: x.key, userId: x.userId, version: store[k(x)].version, value: goValue(store[k(x)].value),
  })),
  storageWrite: (objs) => {
    for (const o of objs) {
      const cur = store[k(o)];
      if (o.version === "*" && cur) throw new Error("version check failed");
      if (o.version && o.version !== "*" && (!cur || cur.version !== o.version)) throw new Error("version check failed");
    }
    objs.forEach((o) => { store[k(o)] = { ...clone(o), version: "v" + (++ver) }; });
  },
  storageList: () => ({ objects: [] }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  walletUpdate: (userId, changeset, metadata) => {
    const next = { ...(wallets[userId] || {}) };
    for (const c in changeset) {
      next[c] = (next[c] || 0) + changeset[c];
      if (next[c] < 0) throw new Error("wallet update rejected, negative value");
    }
    wallets[userId] = next;
    (ledger[userId] = ledger[userId] || []).unshift({ changeset: clone(changeset), metadata: clone(metadata) });
    return {};
  },
  accountGetId: (userId) => ({ wallet: JSON.stringify(wallets[userId] || {}) }),
};
const logs = [];
// B-0: players have passed the account gate (adult + current terms).
const _realRead = nk.storageRead;
nk.storageRead = (keys) => {
  const found = _realRead(keys);
  const versions = vm.runInContext("CONSENT_VERSIONS", sandbox);
  for (const x of keys) {
    if (x.collection === "account" && x.key === "gate" && !found.some((f) => f.collection === "account" && f.userId === x.userId)) {
      const consent = {};
      for (const d in versions) consent[d] = { version: versions[d], at: 1 };
      found.push({ collection: "account", key: "gate", userId: x.userId, version: "ready", value: { adult: true, consent } });
    }
  }
  return found;
};
const logger = { info: (...a) => logs.push(a.join(" ")), warn: (...a) => logs.push(a.join(" ")), error: (...a) => logs.push(a.join(" ")) };
const u = (i) => "cdcdcdcd-6666-6666-6666-" + String(i).padStart(12, "0");
const [A, B, C, D, E, F] = [1, 2, 3, 4, 5, 6].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const fails = (name, uid, body, re) => assert.throws(() => call(name, uid, body), re);
// Groups of 2+ agree on the board first (SYS-M5); these tests drive the accusation itself (SYS-M6) directly.
const acc = (uid, body) => plain(sandbox.mysAccuse(nk, logger, uid, sandbox.mysLoadForMember(nk, uid, body.case_id),
  sandbox.mysCheckAnswer(sandbox.mysTemplateById(sandbox.mysCaseLoad(nk, body.case_id).templateId), body.answer)));
const accFails = (uid, body, re) => assert.throws(() => acc(uid, body), re);
const server = (name, body) => JSON.parse(rpc[name]({ env: {}, node: "t" }, logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const SYS = "00000000-0000-0000-0000-000000000000";
const plain = (x) => JSON.parse(JSON.stringify(x));
let mid = 0;
const P = (id, team, extra) => Object.assign({ user_id: id, team, placement: team + 1, extracted: true, alive_s: 600 }, extra || {});
const huntMatch = (caseId, players, events) => server("match_result", { match_id: "ch" + (++mid), mode: "clue_hunt", teams: 6,
  duration_s: 960, players, events: events || [], case_id: caseId });
const lastCall = (players) => server("match_result", { match_id: "lc" + (++mid), mode: "last_call", teams: 6, duration_s: 960, players });

const caseOf = (id) => plain(sandbox.mysCaseLoad(nk, id));
const tpl = (c) => plain(sandbox.mysTemplateById(c.templateId));
const wrongAnswer = (c, right) => {   // an answer with exactly `right` slots correct
  const t = tpl(c);
  const out = {};
  t.slots.forEach((s, i) => { out[s.id] = i < right ? c.truth[s.id] : s.candidates.find((x) => x.id !== c.truth[s.id]).id; });
  return out;
};
const coins = (uid) => sandbox.socBalance(nk, uid);
const xp = (uid) => call("progress_get", uid).xp;
const setConfig = (values) => nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 1, flags: {}, values } }]);

// The truth must never appear before a group's case is solved or closed (AC1, SYS-M1 AC5).
const SECRET = ["truth", "rules", "seed", "subSeed", "herring", "values", "op", "if", "templateVersion", "answer", "missed"];
const keysOf = (x, out = []) => { if (x && typeof x === "object") for (const [k, v] of Object.entries(x)) { out.push(k); keysOf(v, out); } return out; };
const noSecrets = (label, payload) => keysOf(plain(payload)).forEach((k) => assert.ok(!SECRET.includes(k), label + " leaks " + k));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const devices = {};
const _getId = nk.accountGetId;
nk.accountGetId = (id) => ({ ..._getId(id), user: { id }, devices: (devices[id] || []).map((d) => ({ id: d })) });
nk.multiUpdate = (acc, objs) => { if (objs && objs.length) nk.storageWrite(objs); return {}; };
const G = u(7);
const H = u(8);
[A, B, C, D, E, F, G, H].forEach((id, i) => call("username_set", id, { name: "street" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, E, F, G, H].forEach((id) => call("character_create", id, { world_id: W }));
const charOf = (id) => plain(nk.storageRead([{ collection: "world_chars", key: W, userId: id }])[0].value);
const setChar = (id, patch) => nk.storageWrite([{ collection: "world_chars", key: W, userId: id, value: { ...charOf(id), ...patch } }]);
let refN = 0;
const crime = (id, c, extra) => server("heat_event", Object.assign({ world_id: W, user_id: id, crime: c, ref: "r" + (++refN) }, extra || {}));
const heat = (id) => call("heat_get", id, { world_id: W });
const nightNo = () => plain(sandbox.nightAt(sandbox.wldRecord(nk, W), sandbox.__now)).night;
const nextNight = () => { const n0 = nightNo(); while (nightNo() === n0) later(10 * 60 * 1000); };
const events = (type) => Object.values(store).filter((o) => o.collection === "world_events" && o.value.type === type).map((o) => o.value);
const money = (id) => charOf(id).money || 0;
const phaseHeat = () => call("night_state", A, { world_id: W }).phase.heat;


test("police status: going on duty needs the police life and the academy (AC2)", () => {
  let s = call("police_status", A, { world_id: W });
  assert.strictEqual(s.life_active, false);
  assert.strictEqual(s.can_go_on_duty, false);
  assert.strictEqual(s.why, "life");
  fails("police_duty_set", A, { world_id: W, on: true }, /active life/);
  call("life_set_active", A, { world_id: W, life: "police" });
  fails("police_duty_set", A, { world_id: W, on: true }, /academy/);
  assert.deepStrictEqual(call("police_academy_pass", A, { world_id: W }), { ok: true, academy: true });
  s = call("police_status", A, { world_id: W });
  assert.strictEqual(s.academy, true);
  assert.strictEqual(s.can_go_on_duty, true);
  assert.strictEqual(s.title, "Rookie");
  assert.strictEqual(call("police_duty_set", A, { world_id: W, on: true }).on_duty, true);
  assert.strictEqual(call("police_status", A, { world_id: W }).on_duty, true);
  fails("police_status", u(77), { world_id: W }, /character/);
});

test("dispatch: on-duty only; real crimes and city calls, never a name (AC3)", () => {
  fails("police_calls", B, { world_id: W }, /on duty/);
  let r = call("police_calls", A, { world_id: W });
  assert.strictEqual(r.on_duty_count, 1);
  const city = r.calls.filter((c) => c.from === "city").length;
  assert.ok(city >= 2 && city <= 3, "the last 3 slots' city calls that have happened yet");
  const again = call("police_calls", A, { world_id: W });
  assert.deepStrictEqual(again.calls, r.calls, "the same calls for everyone at the same time");
  crime(C, "robbery", { district: "market" });
  crime(C, "laundering");
  r = call("police_calls", A, { world_id: W });
  const real = r.calls.filter((c) => c.from === "player");
  assert.strictEqual(real.length, 1, "laundering is not a street call");
  assert.strictEqual(real[0].kind, "robbery");
  assert.strictEqual(real[0].district, "market");
  assert.ok(r.calls[0].priority >= r.calls[r.calls.length - 1].priority, "most urgent first");
  assert.ok(!JSON.stringify(r).includes(C), "no player ids on the radio");
  assert.ok(!JSON.stringify(r).includes("street2"), "no names on the radio");
  later(21 * 60 * 1000);
  r = call("police_calls", A, { world_id: W });
  assert.strictEqual(r.calls.filter((c) => c.from === "player").length, 0, "old crimes drop off the radio");
  call("police_duty_set", A, { world_id: W, on: false });
  fails("police_calls", A, { world_id: W }, /on duty/);
  assert.strictEqual(call("police_status", A, { world_id: W }).on_duty, false);
  call("police_duty_set", A, { world_id: W, on: true });
});

test("arrests: servers only, on-duty officers, a 2-night cooldown unless a new crime, police XP (AC8)", () => {
  fails("police_arrest", A, { world_id: W, officer: A, suspect: C, ref: "a1" }, /Servers only/);
  fails("police_arrest", null, { world_id: W, officer: A, suspect: A, ref: "a1" }, /Bad request/);
  assert.deepStrictEqual(server("police_arrest", { world_id: W, officer: B, suspect: C, ref: "a0" }), { ok: false, reason: "off_duty" });
  const before = Number((charOf(A).lives.xp || {}).police || 0);
  let r = server("police_arrest", { world_id: W, officer: A, suspect: C, ref: "a1" });
  assert.strictEqual(r.ok, true);
  assert.strictEqual(r.counted, true);
  assert.strictEqual(r.xp, 80);
  assert.strictEqual(charOf(A).lives.xp.police, before + 80);
  assert.strictEqual(server("police_arrest", { world_id: W, officer: A, suspect: C, ref: "a1" }).counted, false, "a retry counts once");
  assert.deepStrictEqual(server("police_arrest", { world_id: W, officer: A, suspect: C, ref: "a2" }), { ok: false, reason: "cooldown" });
  later(1000);
  crime(C, "robbery");
  assert.strictEqual(server("police_arrest", { world_id: W, officer: A, suspect: C, ref: "a3" }).counted, true, "a new crime ends the cooldown");
  assert.strictEqual(server("police_arrest", { world_id: W, officer: A, suspect: C, ref: "a4" }).reason, "cooldown");
  nextNight();
  nextNight();
  assert.strictEqual(server("police_arrest", { world_id: W, officer: A, suspect: C, ref: "a5" }).counted, true, "2 city nights later");
  assert.strictEqual(events("police_arrest").length, 3);
  assert.strictEqual(events("police_arrest")[0].visibility, "private");
});


test("crime scenes: from the radio, one officer at a time, care only lowers quality, too quick files nothing (AC6, AC7)", () => {
  sandbox.heistCrimeScene(nk, W, "museum", "crewx", "hs-scene1", [C, D], [
    { type: "heist_evidence", by: C, kind: "camera", at: 30, room: 1 }, { type: "heist_evidence", by: C, kind: "casing", at: 40, room: 2 },
    { type: "heist_evidence", by: D, kind: "print", at: 50, room: 0 }], 300);
  const r = call("police_calls", A, { world_id: W });
  const h = r.calls.find((c) => c.kind === "heist");
  assert.ok(h && h.scene === true, "the heist is on the radio with a scene to work");
  assert.ok(!JSON.stringify(r).includes("hs-scene1"), "the radio never shows the scene's ref");
  fails("crime_scene_open", B, { world_id: W, scene: h.id }, /on duty/);
  fails("crime_scene_open", A, { world_id: W, scene: "hnope" }, /gone/);
  const open = call("crime_scene_open", A, { world_id: W, scene: h.id });
  assert.strictEqual(open.items.length, 3);
  assert.ok(open.items.every((it) => it.suspect === undefined && it.quality === undefined), "no suspects or qualities on the phone");
  assert.ok(!JSON.stringify(open).includes(C) && !JSON.stringify(open).includes(D));
  // a second on-duty officer can't take it while A works it
  call("life_set_active", E, { world_id: W, life: "police" });
  call("police_academy_pass", E, { world_id: W });
  call("police_duty_set", E, { world_id: W, on: true });
  fails("crime_scene_open", E, { world_id: W, scene: h.id }, /Another officer/);
  fails("crime_scene_bag", A, { world_id: W, token: "x", items: [] }, /No scene/);
  later(2000);
  const quick = call("crime_scene_bag", A, { world_id: W, token: open.token, items: open.items.map((it) => ({ id: it.id, care: 1 })) });
  assert.strictEqual(quick.filed, 0, "2 s for three items is not bagging");
  fails("crime_scene_bag", A, { world_id: W, token: open.token, items: [] }, /No scene/);
  const again = call("crime_scene_open", A, { world_id: W, scene: h.id });
  later(20000);
  const cam = again.items.find((it) => it.type === "camera");
  const cas = again.items.find((it) => it.type === "casing");
  const res = call("crime_scene_bag", A, { world_id: W, token: again.token, items: [{ id: cam.id, care: 5 }, { id: cas.id, care: 0.55 }, { id: "zz", care: 1 }] });
  assert.strictEqual(res.filed, 2);
  assert.strictEqual(res.left, 1);
  const cases = Object.values(store).filter((o) => o.collection === "world_state" && /_pcase_/.test(o.key)).map((o) => o.value);
  const onC = cases.find((x) => x.suspect === C && x.detective === A);
  assert.ok(onC, "a case on the suspect the items point to");
  const q = Object.fromEntries(onC.items.map((it) => [it.type, it.quality]));
  assert.ok(q.camera <= 90 && q.camera >= 85, "care above 1 is clamped: never more than the stored quality");
  assert.ok(q.casing <= Math.round(70 * 0.55), "care lowers quality");
  const next = call("crime_scene_open", E, { world_id: W, scene: h.id });
  assert.strictEqual(next.items.length, 1, "the next officer gets what is left");
});

console.log(passed + " police tests passed");
