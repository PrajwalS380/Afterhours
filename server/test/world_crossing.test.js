// DR-026: the Crossing. Seeded routes stored once (AC1); state saved on every change (AC2); camp storage and raid
// rules (AC3); convoys with a guide, size and block rules (AC4); escrowed fees released on arrival (AC5); offline
// characters safe (AC6); 3–7 days (AC7); a guide who abandons.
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
nk.multiUpdate = (acc, objs) => { if (objs && objs.length) nk.storageWrite(objs); return {}; };
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const G = u(7);
[A, B, C, D, E, F, G].forEach((id, i) => call("username_set", id, { name: "climber" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, E, G].forEach((id) => call("character_create", id, { world_id: W }));
const ck = (id) => ({ collection: "world_chars", key: W, userId: id });
const ch = (id) => plain(nk.storageRead([ck(id)])[0].value);
const patch = (id, p) => nk.storageWrite([{ ...ck(id), value: { ...ch(id), ...p } }]);
[A, B, C, D, E, G].forEach((id) => patch(id, { money: 5000, gear: ["rope", "axe", "stove", "tent"] }));
patch(G, { lives: { active: "guide" } });
const owls = call("crew_create", A, { name: "Rope Owls", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: owls });
let mv = 0;
const move = (id, stage) => server("crossing_move", { world_id: W, user_id: id, stage, ref: "m" + (++mv) });

test("The Crossing opens only after the Drift", () => {
  fails("crossing_routes", A, { world_id: W }, /isn't open/);
  const k = { collection: "worlds", key: W, userId: SYS };
  nk.storageWrite([{ ...k, value: { ...plain(nk.storageRead([k])[0].value), phase: "after_drift" } }]);
});

let R;
test("AC1 / AC7: routes, stages and camps come from the World seed, stored once; 3–7 days", () => {
  const r1 = call("crossing_routes", A, { world_id: W });
  const r2 = call("crossing_routes", B, { world_id: W });
  assert.deepStrictEqual(r1, r2);
  assert.ok(r1.days >= 3 && r1.days <= 7 && r1.routes.length >= 3);
  R = r1.routes[0];
  assert.ok(R.stages[0].camp && R.stages[R.stages.length - 1].camp && R.stages.length >= r1.days * 2 + 1);
  const seed = String(plain(sandbox.wldRecord(nk, W)).seed);
  assert.deepStrictEqual(plain(sandbox.crossingGenerate(seed)).routes, r1.routes, "deterministic from the seed");
  for (let s = 1; s <= 300; s++) { const d = plain(sandbox.crossingGenerate("s" + s)).days; assert.ok(d >= 3 && d <= 7); }
  assert.ok(plain(sandbox.wldRecord(nk, W)).crossingStartedAt > 0, "SYS-C4 eases storms once a Crossing drags on");
});

test("AC2: the state is saved on every stage change and camp interaction", () => {
  [A, B, C, D, E, G].forEach((id) => call("crossing_start", id, { world_id: W, route: R.id }));
  fails("crossing_start", A, { world_id: W, route: R.id }, /already on the Crossing/);
  fails("crossing_move", A, { world_id: W, user_id: A, stage: 1, ref: "x" }, /Servers only/);
  move(A, 1);
  assert.deepStrictEqual([ch(A).crossing.stage, ch(A).crossing.lastCamp], [1, "pub_" + R.id + "_0"]);
  move(A, 2); move(B, 2);
  assert.deepStrictEqual([ch(A).crossing.stage, ch(A).crossing.lastCamp], [2, "pub_" + R.id + "_2"]);
  const s = call("crossing_state", A, { world_id: W });
  assert.deepStrictEqual([s.started, s.route, s.stage], [true, R.id, 2]);
});

let CAMP;
test("AC3: crew camps at camp sites, storage limits, members only, you must be there", () => {
  fails("camp_build", B, { world_id: W }, /leader and officers/);
  move(G, 1);
  CAMP = call("camp_build", A, { world_id: W }).camp_id;
  fails("camp_build", A, { world_id: W }, /already has a camp/);
  call("camp_store", B, { world_id: W, camp_id: CAMP, items: ["stove", "tent"] });
  assert.deepStrictEqual(ch(B).gear, ["rope", "axe"]);
  assert.strictEqual(ch(B).crossing.stash, CAMP);
  fails("camp_store", C, { world_id: W, camp_id: CAMP, items: ["rope"] }, /can't use this camp/, "not in the crew");
  fails("camp_store", B, { world_id: W, camp_id: CAMP, items: ["laser"] }, /Bad request/, "only gear you carry");
  // Public camps: 5 items per player.
  const pub = "pub_" + R.id + "_2";
  patch(A, { gear: ["a1", "a2", "a3", "a4", "a5", "a6"] });
  call("camp_store", A, { world_id: W, camp_id: pub, items: ["a1", "a2", "a3", "a4", "a5"] });
  fails("camp_store", A, { world_id: W, camp_id: pub, items: ["a6"] }, /storage is full/);
  call("camp_store", A, { world_id: W, camp_id: pub, items: ["a1"], take: true });
  assert.ok(ch(A).gear.includes("a1"));
  fails("camp_store", G, { world_id: W, camp_id: pub, items: ["rope"] }, /can't use this camp/, "G is at stage 1, not here");
});

test("AC3 / AC6: raids take stored items from crew camps only, never from the start camp or the summit, never resting players", () => {
  fails("camp_raid", A, { world_id: W, camp_id: CAMP, raider: D, ref: "r" }, /Servers only/);
  assert.deepStrictEqual(server("camp_raid", { world_id: W, camp_id: "pub_" + R.id + "_0", raider: D, ref: "r0" }), { ok: false, reason: "not_raidable" });
  const last = R.stages.length - 1;
  assert.deepStrictEqual(server("camp_raid", { world_id: W, camp_id: "pub_" + R.id + "_" + last, raider: D, ref: "r1" }).reason, "not_raidable");
  const before = ch(B).gear.slice();
  assert.deepStrictEqual(server("camp_raid", { world_id: W, camp_id: CAMP, raider: D, ref: "r2" }).items, ["stove", "tent"]);
  assert.deepStrictEqual(server("camp_raid", { world_id: W, camp_id: CAMP, raider: D, ref: "r2" }).items, [], "once per ref");
  assert.deepStrictEqual(ch(B).gear, before, "the resting character keeps what they carry");
  // AC6: offline characters can't be hit.
  call("presence_update", E, { status: "online" });
  assert.deepStrictEqual(server("crossing_can_hit", { world_id: W, target: E }), { allowed: true });
  call("presence_update", E, { status: "invisible" });
  later(60 * 60 * 1000);
  assert.deepStrictEqual(server("crossing_can_hit", { world_id: W, target: C }), { allowed: false }, "offline: resting in camp");
});

let CV;
test("AC4 / AC5: a guide's convoy: max size, no blocked pairs, fees escrowed and paid on arrival; ratings filtered", () => {
  [C, D, E, G].forEach((id) => move(id, 2));
  fails("convoy_create", A, { world_id: W, fee: 300, max: 3 }, /Only a guide/);
  CV = call("convoy_create", G, { world_id: W, fee: 300, max: 2 }).convoy_id;
  call("block_player", C, { target: G });
  fails("convoy_join", C, { world_id: W, convoy_id: CV }, /isn't open to you/);
  call("convoy_join", D, { world_id: W, convoy_id: CV });
  call("convoy_join", E, { world_id: W, convoy_id: CV });
  fails("convoy_join", A, { world_id: W, convoy_id: CV }, /full/);
  assert.deepStrictEqual([ch(D).money, ch(E).money], [4700, 4700], "escrowed");
  const g0 = ch(G).money;
  fails("convoy_complete", G, { world_id: W, convoy_id: CV, ref: "a" }, /Servers only/);
  server("convoy_complete", { world_id: W, convoy_id: CV, ref: "a" });
  assert.strictEqual(ch(G).money, g0 + 600, "released on arrival");
  assert.strictEqual(server("convoy_complete", { world_id: W, convoy_id: CV, ref: "a" }).closed, false, "once");
  fails("convoy_rate", D, { world_id: W, convoy_id: CV, stars: 5, comment: "call me 9876543210 lol" }, /can't be posted/);
  call("convoy_rate", D, { world_id: W, convoy_id: CV, stars: 5, comment: "Knew every ledge." });
  fails("convoy_rate", D, { world_id: W, convoy_id: CV, stars: 4 }, /Bad request/, "once");
  assert.deepStrictEqual(plain(sandbox.socRead(nk, G, "guide_rating")).stars, [5]);
  assert.ok((ch(G).lives.xp || {}).guide > 0, "guides earn guide XP on arrival");
});

test("Edge case: a guide who abandons the convoy: fees refunded, rating hit; leaving before departure refunds", () => {
  const cv2 = call("convoy_create", G, { world_id: W, fee: 200, max: 4 }).convoy_id;
  call("convoy_join", D, { world_id: W, convoy_id: cv2 });
  call("convoy_join", B, { world_id: W, convoy_id: cv2 });
  assert.strictEqual(call("convoy_leave", B, { world_id: W, convoy_id: cv2 }).refunded, 200);
  const d0 = ch(D).money;
  call("convoy_abandon", G, { world_id: W, convoy_id: cv2 });
  assert.strictEqual(ch(D).money, d0 + 200);
  const r = plain(sandbox.socRead(nk, G, "guide_rating"));
  assert.deepStrictEqual([r.stars, r.abandoned], [[5, 1], 1]);
});

console.log(`world crossing: ${passed} tests passed`);
