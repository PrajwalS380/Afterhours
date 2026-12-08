// FUT-001 (D-1078): Night Shift — sessions, new partner each round, blocks, bots never in picks, mutual-only picks.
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

const clone = (x) => (x === undefined ? x : JSON.parse(JSON.stringify(x)));
const goValue = (stored) => new Proxy(clone(stored), {
  get: (t, key) => (typeof key === "string" && t[key] !== null && typeof t[key] === "object" ? clone(t[key]) : t[key]),
  set: (t, key, v) => { t[key] = clone(v); return true; },
});
const store = {};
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
  storageList: (userId, collection) => ({ objects: Object.keys(store).filter((key) => key.indexOf(collection + "/" + userId + "/") === 0).map((key) => ({ value: clone(store[key].value), version: store[key].version })) }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
};
const logs = [];
// B-0: players have passed the account gate (adult + current terms) unless a test stores a different gate.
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
const logger = { info: (...a) => logs.push(a), warn: (...a) => logs.push(a), error: (...a) => logs.push(a) };
const SYS = "00000000-0000-0000-0000-000000000000";
const u = (i) => "12121212-5555-5555-5555-" + String(i).padStart(12, "0");
const P = [1, 2, 3, 4, 5].map(u);
const ENV = { GAME_SERVER_TOKEN: "s3cret", NS_PLAYERS: "5", NS_MIN: "4", NS_ROUNDS: "4" };
const as = (uid) => ({ env: ENV, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const CERT = "-----BEGIN CERTIFICATE-----\nMIIBfake\n-----END CERTIFICATE-----\n";
const hb = (id, state) => JSON.parse(rpc.server_heartbeat({ env: ENV, node: "t" }, logger, nk,
  JSON.stringify({ id: id, host: "dev.example", port: 7777, state: state || "idle", players: 0, cert: CERT })));
const clone2 = (x) => JSON.parse(JSON.stringify(x));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("pairing: new partners each round, never blocked, one bot partner when odd", () => {
  const ids = ["a", "b", "c", "d", "e", "f"];
  const past = {};
  const seen = {};
  for (let r = 0; r < 5; r++) {
    const pairs = clone2(sandbox.nsPair(ids, past, (x, y) => (x === "a" && y === "b") || (x === "b" && y === "a"), "s|" + r));
    assert.strictEqual(pairs.length, 3);
    for (const [x, y] of pairs) {
      assert.ok(!((x === "a" && y === "b") || (x === "b" && y === "a")), "a and b blocked each other: never paired (AC3)");
      const k = x < y ? x + "|" + y : y + "|" + x;
      if (r < 4) assert.ok(!seen[k], "round " + (r + 1) + ": a new partner for everyone (" + k + ")");
      seen[k] = true;
      past[k] = true;
    }
  }
  const odd = clone2(sandbox.nsPair(["a", "b", "c"], {}, () => false, "x"));
  assert.strictEqual(odd.filter((p) => p[1] === "").length, 1, "3 players: one gets a bot partner");
});

let sid = "";
test("a session forms when enough players wait; everyone gets the same round-1 match", () => {
  for (const p of P) sandbox.socWrite(nk, p, "progress", { xp: 0 });
  const first = call("ns_find", P[0]);
  assert.ok(first.queued && /night shift/.test(first.message));
  for (let i = 1; i < 4; i++) call("ns_find", P[i]);
  assert.ok(call("ns_find", P[0]).queued, "4 of 5: still waiting (under 60 s)");
  hb("gs-1");
  for (let t = 0; t < 6; t++) { later(10500); hb("gs-1"); for (let i = 0; i < 4; i++) call("ns_find", P[i]); }   // polling
  const v = call("ns_find", P[0]);
  assert.ok(v.session, "after 60 s, 4 players are enough");
  sid = v.session.id;
  const views = P.slice(0, 4).map((p) => call("ns_get", p).session);
  assert.ok(views.every((x) => x.match && x.match.token === views[0].match.token && x.match.mode === "night_shift"), "one match");
  assert.deepStrictEqual([views[0].round, views[0].rounds, views[0].state], [1, 4, "playing"]);
  const told = hb("gs-1");
  assert.deepStrictEqual([told.mode, told.humans, told.bots], ["night_shift", 4, true]);
  assert.strictEqual(call("ns_get", P[4]).session, null, "the fifth player isn't in it");
});

function finishRound(token) {
  const players = P.slice(0, 4).map((p, i) => ({ ticket: sandbox.matchTicket(as(p), nk, p, token), team: i >> 1, placement: (i >> 1) + 1, alive_s: 200 }));
  return JSON.parse(rpc.match_result({ env: ENV, node: "t" }, logger, nk, JSON.stringify({
    match_id: "ns-" + token.substring(0, 8), token, mode: "night_shift", teams: 2, duration_s: 240, players })));
}

test("picks are private; only a mutual pick is shown, to both (AC2)", () => {
  const a = call("ns_get", P[0]).session;
  const partner = a.partner.user_id;
  assert.throws(() => call("ns_pick", P[0], { round: 1, yes: true }), /after a round/, "not before the round ends");
  assert.ok(finishRound(a.match.token).ok);
  hb("gs-1", "ended"); hb("gs-2");
  const after = call("ns_get", P[0]).session;
  assert.strictEqual(after.picks.length, 1);
  assert.strictEqual(after.picks[0].partner.user_id, partner);
  assert.strictEqual(call("ns_pick", P[0], { round: 1, yes: true }).mutual, false);
  assert.strictEqual(call("ns_get", partner).session.picks[0].picked, null, "the partner can't see my pick");
  const notes = (id) => (nk.storageRead([{ collection: "social", key: "notifications", userId: id }])[0] || { value: { items: [] } }).value.items;
  assert.strictEqual(notes(partner).length, 0, "nothing is sent for a one-sided pick");
  assert.strictEqual(call("ns_pick", partner, { round: 1, yes: true }).mutual, true);
  assert.strictEqual(call("ns_get", P[0]).session.mutual[0].user_id, partner);
  assert.ok(notes(partner).some((n) => n.type === "night_shift_mutual") && notes(P[0]).some((n) => n.type === "night_shift_mutual"));
});

test("round 2 starts with a new partner on a fresh match", () => {
  const before = call("ns_get", P[0]).session;
  assert.strictEqual(before.round, 2);
  assert.ok(before.state === "playing" && before.match, JSON.stringify(before));
  const firstPartner = call("ns_get", P[0]).session.picks[0].partner.user_id;
  assert.notStrictEqual(before.partner.user_id, firstPartner, "a new partner (AC1)");
});

test("a crashed round is skipped after 8 minutes; the session ends after the last round", () => {
  later(8 * 60 * 1000 + 1000);
  hb("gs-2", "ended"); hb("gs-3");
  const v = call("ns_get", P[0]).session;
  assert.strictEqual(v.round, 3);
  for (let r = 3; r <= 4; r++) {
    const cur = call("ns_get", P[0]).session;
    finishRound(cur.match.token);
    hb("gs-" + r, "ended"); hb("gs-" + (r + 1));
  }
  const end = call("ns_get", P[0]).session;
  assert.strictEqual(end.state, "done");
  assert.strictEqual(end.picks.filter((p) => !p.partner.user_id).length, 0, "bots never appear in picks (AC4)");
  assert.ok(call("ns_find", P[0]).queued, "after the last round, ns_find starts a new wait");
  call("ns_leave", P[0]);
});

console.log("NIGHT SHIFT TESTS done (" + passed + ")");
