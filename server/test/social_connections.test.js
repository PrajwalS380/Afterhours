// B-2: connections, silent decline, cooldowns, blocking and request limits, against an in-memory Nakama fake
// (conditional writes, all-or-nothing multi-object writes, a test clock).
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
  registerRpc: (id, fn) => { rpc[id] = fn; }, registerBeforeAuthenticateDevice: () => {},
  registerBeforeUpdateAccount: () => {}, registerBeforeDeleteAccount: () => {}, registerBeforeWriteStorageObjects: () => {}, registerBeforeDeleteStorageObjects: () => {}, registerBeforeAddFriends: () => {}, registerBeforeCreateGroup: () => {}, registerBeforeJoinGroup: () => {}, registerBeforeAddGroupUsers: () => {}, registerRtBefore: () => {}, registerBeforeAuthenticateGoogle: () => {},
});

// Like Nakama: a stored value reaches JavaScript as a wrapped Go object. Reading a field gives a copy and
// assigning one stores a copy, so editing a nested array in place (`v.items.push(x)`) is silently lost.
const clone = (x) => (x === undefined ? x : JSON.parse(JSON.stringify(x)));
const goValue = (stored) => new Proxy(clone(stored), {
  get: (t, key) => (typeof key === "string" && t[key] !== null && typeof t[key] === "object" ? clone(t[key]) : t[key]),
  set: (t, key, v) => { t[key] = clone(v); return true; },
});
const store = {};
const k = (o) => o.collection + "/" + o.userId + "/" + o.key;
let n = 0;
let ver = 0;
let failNextWrites = 0;          // simulate someone else changing the same object at the same moment
const writes = [];
const nk = {
  storageRead: (keys) => keys.filter((x) => store[k(x)]).map((x) => ({
    collection: x.collection, key: x.key, userId: x.userId, version: store[k(x)].version,
    value: goValue(store[k(x)].value),
  })),
  storageWrite: (objs) => {
    if (failNextWrites > 0 && objs.some((o) => o.version)) { failNextWrites--; ver++; throw new Error("version check failed"); }
    for (const o of objs) {
      const cur = store[k(o)];
      if (o.version === "*" && cur) throw new Error("version check failed");
      if (o.version && o.version !== "*" && (!cur || cur.version !== o.version)) throw new Error("version check failed");
    }
    objs.forEach((o) => { writes.push(o.collection); store[k(o)] = { ...JSON.parse(JSON.stringify(o)), version: "v" + (++ver) }; });
  },
  storageList: () => ({ objects: [] }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
};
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
const logger = { info() {}, warn() {}, error() {} };
const u = (i) => String(i).repeat(8).substring(0, 8) + "-1111-1111-1111-" + String(i).padStart(12, "0");
const [A, B, C, D, E] = [1, 2, 3, 4, 5].map(u);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const ids = (uid) => call("connection_list", uid).connections.map((c) => c.user_id);
const incoming = (uid) => call("connection_requests_incoming", uid).requests;
const open = (uid) => call("privacy_set", uid, { connection_requests: "everyone" });

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

let nameNo = 0;
const named = (uid) => call("username_set", uid, { name: "player" + String.fromCharCode(97 + (nameNo++)) });
[A, B, C, D, E].forEach(named);

// ---------------------------------------------------------------- sending

test("connection RPCs need sign-in, a real player and a username", () => {
  for (const name of ["connection_request", "connection_respond", "connection_requests_incoming", "connection_list", "connection_remove"]) {
    assert.throws(() => rpc[name]({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/, name);
  }
  assert.throws(() => call("connection_request", A, { target: "x" }), /Unknown player/);
  assert.throws(() => call("connection_request", A, { target: A }), /That's you/);
  const noName = u(9);
  open(B);
  assert.throws(() => call("connection_request", noName, { target: B }), /username first/);
});

test("only friend connections for now; date ones come with discovery modes", () => {
  assert.throws(() => call("connection_request", A, { target: B, kind: "date" }), /Date connections come later/);
  assert.throws(() => call("connection_request", A, { target: B, kind: "boss" }), /Unknown connection type/);
});

test("the receiver's privacy setting decides who may ask (default: people they played with)", () => {
  assert.throws(() => call("connection_request", A, { target: C }), /can't send a request/);
  nk.storageWrite([{ collection: "social", key: "recent", userId: C, value: { items: [{ user: A, match: "m1", at: sandbox.__now }] }, permissionRead: 0, permissionWrite: 0 }]);
  assert.strictEqual(call("profile_get", A, { user_id: C }).can_request, true);
  call("privacy_set", C, { connection_requests: "nobody" });
  assert.throws(() => call("connection_request", A, { target: C }), /can't send a request/);
  call("privacy_set", C, { connection_requests: "played_with" });
});

test("a request shows up for the receiver, with username but nothing private", () => {
  const r = call("connection_request", A, { target: C, match_id: "m1" });
  assert.ok(r.ok && r.request_id);
  const list = incoming(C);
  assert.strictEqual(list.length, 1);
  assert.strictEqual(list[0].from.user_id, A);
  assert.strictEqual(list[0].from.username, "playera");
  assert.strictEqual(list[0].kind, "friend");
  assert.strictEqual(list[0].expires_at, list[0].at + 72 * HOUR);
  assert.deepStrictEqual(Object.keys(list[0].from).sort(), ["avatar_id", "user_id", "username"]);
  assert.throws(() => call("connection_request", A, { target: C }), /already sent/, "one request per person");
  assert.strictEqual(call("profile_get", A, { user_id: C }).can_request, false);
});

// ---------------------------------------------------------------- answering

test("accepting connects both players", () => {
  const req = incoming(C)[0];
  assert.deepStrictEqual(call("connection_respond", C, { request_id: req.request_id, accept: true }), { ok: true, connected: true });
  assert.deepStrictEqual(ids(A), [C]);
  assert.deepStrictEqual(ids(C), [A]);
  assert.strictEqual(incoming(C).length, 0);
  const view = call("profile_get", A, { user_id: C });
  assert.strictEqual(view.connected, true);
  assert.strictEqual(view.can_request, false);
  assert.throws(() => call("connection_request", A, { target: C }), /already connected/);
  assert.throws(() => call("connection_respond", C, { request_id: req.request_id, accept: true }), /expired/);
});

test("declining is silent: the sender sees the same thing as when it's ignored", () => {
  open(D); open(E);
  call("connection_request", A, { target: D });     // D will decline
  call("connection_request", B, { target: E });     // E will ignore
  call("connection_respond", D, { request_id: incoming(D)[0].request_id, accept: false });
  assert.strictEqual(incoming(D).length, 0);
  let a; let b;
  try { call("connection_request", A, { target: D }); } catch (e) { a = e.message; }
  try { call("connection_request", B, { target: E }); } catch (e) { b = e.message; }
  assert.strictEqual(a, b, "same answer while the request is 'out'");
  assert.strictEqual(a, "You've already sent a request.");
});

test("requests run out after 72 hours, then a 30-day wait before asking again", () => {
  later(72 * HOUR);
  assert.strictEqual(incoming(E).length, 0, "expired requests disappear");
  let a; let b;
  try { call("connection_request", A, { target: D }); } catch (e) { a = e.message; }
  try { call("connection_request", B, { target: E }); } catch (e) { b = e.message; }
  assert.strictEqual(a, b);
  assert.match(a, /can't send another request to this player yet/);
  later(30 * DAY - HOUR);
  assert.throws(() => call("connection_request", A, { target: D }), /yet/);
  later(HOUR);
  assert.ok(call("connection_request", A, { target: D }).ok);
  assert.ok(call("connection_request", B, { target: E }).ok);
});

test("answering an expired request fails", () => {
  const req = incoming(E)[0];
  later(72 * HOUR + 1);
  assert.throws(() => call("connection_respond", E, { request_id: req.request_id, accept: true }), /expired/);
  assert.deepStrictEqual(ids(E), []);
});

test("if both ask each other, they're connected straight away", () => {
  later(31 * DAY);
  open(B);
  call("connection_request", B, { target: D });
  assert.deepStrictEqual(call("connection_request", D, { target: B }), { ok: true, connected: true });
  assert.ok(ids(B).indexOf(D) >= 0 && ids(D).indexOf(B) >= 0);
  assert.strictEqual(incoming(D).length, 0);
});

// ---------------------------------------------------------------- removing and blocking

test("removing is quiet and mutual; the removed player waits 30 days to ask again", () => {
  assert.deepStrictEqual(call("connection_remove", C, { target: A }), { ok: true });
  assert.deepStrictEqual(ids(A), []);
  assert.deepStrictEqual(ids(C), []);
  open(C);
  assert.throws(() => call("connection_request", A, { target: C }), /yet/);
  open(A);
  assert.ok(call("connection_request", C, { target: A }).ok, "the remover isn't held back");
  later(30 * DAY);
  assert.ok(call("connection_request", A, { target: C }).ok);
});

test("blocking hides everything between the two, and socOnBlock cleans it up", () => {
  // B and D are connected; C has a request waiting from A (or they connected, see above).
  call("block_player", B, { target: D });
  assert.deepStrictEqual(ids(B).filter((x) => x === D), [], "blocked connection hidden at once");
  assert.deepStrictEqual(ids(D).filter((x) => x === B), []);
  assert.throws(() => call("connection_request", D, { target: B }), /can't send a request/);
  open(E);
  call("connection_request", E, { target: B });
  call("block_player", B, { target: E });
  assert.deepStrictEqual(incoming(B).filter((r) => r.from.user_id === E), [], "requests from blocked players hidden");
  sandbox.socOnBlock(nk, B, D);
  sandbox.socOnBlock(nk, B, E);
  assert.deepStrictEqual(store["social/" + B + "/connections"].value.ids.filter((x) => x === D), []);
  assert.deepStrictEqual(store["social/" + D + "/connections"].value.ids.filter((x) => x === B), []);
  assert.deepStrictEqual(store["social/" + B + "/requests_in"].value.items.filter((r) => r.from === E), []);
  call("unblock_player", B, { target: D });
  call("unblock_player", B, { target: E });
  assert.deepStrictEqual(ids(B).filter((x) => x === D), [], "unblocking doesn't bring the connection back");
});

test("accepting after a block doesn't connect", () => {
  later(31 * DAY);
  open(C);
  call("connection_request", E, { target: C });
  const req = incoming(C).filter((r) => r.from.user_id === E)[0];
  call("block_player", E, { target: C });
  assert.strictEqual(incoming(C).filter((r) => r.from.user_id === E).length, 0);
  // block_player now calls socOnBlock (Lead, safety.ts): the request is gone, so answering an old screen
  // just says it expired — which also says nothing about the block.
  assert.throws(() => call("connection_respond", C, { request_id: req.request_id, accept: true }), /expired/);
  assert.strictEqual(ids(C).indexOf(E), -1);
  call("unblock_player", E, { target: C });
  assert.throws(() => call("connection_respond", C, { request_id: req.request_id, accept: true }), /expired/, "gone for good");
});

// ---------------------------------------------------------------- limits (SAF-007)

test("at most 20 requests a day, 30 waiting, and 100 waiting for one receiver", () => {
  later(31 * DAY);
  // These are the Level 1 numbers (B-12: a brand-new Level 0 account gets half). A has played 3 matches.
  nk.storageWrite([{ collection: "social", key: "progress", userId: A, value: { matches: 3 }, permissionRead: 0, permissionWrite: 0 }]);
  const many = [];
  for (let i = 10; i < 160; i++) {
    const p = u(i);
    many.push(p);
    call("username_set", p, { name: "bulk" + i });
    open(p);
  }
  for (let i = 0; i < 20; i++) call("connection_request", A, { target: many[i] });
  assert.throws(() => call("connection_request", A, { target: many[20] }), /a lot of requests today/);
  later(DAY);
  for (let i = 20; i < 30; i++) call("connection_request", A, { target: many[i] });
  assert.throws(() => call("connection_request", A, { target: many[30] }), /a lot of requests waiting/);
  // 100 different senders → the receiver is full.
  for (let i = 0; i < 100; i++) call("connection_request", many[40 + i], { target: E });
  assert.throws(() => call("connection_request", many[145], { target: E }), /can't get new requests/);
  assert.strictEqual(incoming(E).length, 100);
});

test("connection list shows status only as each friend's privacy allows", () => {
  later(31 * DAY);
  open(C);
  call("connection_request", A, { target: C });
  call("connection_respond", C, { request_id: incoming(C)[0].request_id, accept: true });
  call("presence_update", C, { status: "in_match" });
  assert.strictEqual(call("connection_list", A).connections[0].status, "in_match", "default: connections can see");
  call("privacy_set", C, { online_status: "nobody" });
  assert.strictEqual(call("connection_list", A).connections[0].status, undefined);
  const c = call("connection_list", A).connections[0];
  assert.deepStrictEqual(Object.keys(c).sort(), ["avatar_id", "kind", "since", "user_id", "username"]);
});

test("connection list (batched reads, B-39): 'everyone' shows status; a block either way hides the person", () => {
  call("privacy_set", C, { online_status: "everyone" });
  assert.strictEqual(call("connection_list", A).connections.filter((p) => p.user_id === C)[0].status, "in_match");
  // A block always removes the connection too; this checks the list's own filter on a leftover entry.
  nk.storageWrite([{ collection: "safety", key: "blocks", userId: C, value: { ids: [A] }, permissionRead: 0, permissionWrite: 0 }]);
  assert.strictEqual(call("connection_list", A).connections.filter((p) => p.user_id === C).length, 0, "they blocked me");
  nk.storageWrite([{ collection: "safety", key: "blocks", userId: C, value: { ids: [] }, permissionRead: 0, permissionWrite: 0 }]);
  nk.storageWrite([{ collection: "safety", key: "blocks", userId: A, value: { ids: [C] }, permissionRead: 0, permissionWrite: 0 }]);
  assert.strictEqual(call("connection_list", A).connections.filter((p) => p.user_id === C).length, 0, "I blocked them");
  nk.storageWrite([{ collection: "safety", key: "blocks", userId: A, value: { ids: [] }, permissionRead: 0, permissionWrite: 0 }]);
  assert.strictEqual(call("connection_list", A).connections.filter((p) => p.user_id === C).length, 1, "visible again");
});

test("two answers at the same moment: the write retries instead of losing data", () => {
  const before = ids(A).length;
  call("username_set", u(200), { name: "racer200" });
  open(A);
  failNextWrites = 2;
  call("connection_request", u(200), { target: A });
  const req = incoming(A).filter((r) => r.from.user_id === u(200))[0];
  assert.ok(req, "request saved after retries");
  failNextWrites = 1;
  call("connection_respond", A, { request_id: req.request_id, accept: true });
  assert.strictEqual(ids(A).length, before + 1);
  failNextWrites = 10;
  assert.throws(() => call("connection_remove", A, { target: u(200) }), /Busy right now/);
  failNextWrites = 0;
});

test("no rewards for requests (CON-009) and everything stays server-only", () => {
  const allowed = ["social", "usernames", "safety", "memories", "analytics"];   // memories: the Memory Book (B-21); analytics: LIVE-002 funnel counters (no ids)
  assert.deepStrictEqual(writes.filter((c) => allowed.indexOf(c) < 0), [], "only social data is ever written");
  for (const key in store) {
    assert.strictEqual(store[key].permissionRead, 0, key);
  }
});

console.log(`SOCIAL CONNECTIONS TESTS done (${passed})`);
