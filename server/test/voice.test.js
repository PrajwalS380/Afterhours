// PHN-004 (D-1199): voice relay for calls. In-memory Nakama fake that behaves like the real one (conditional writes, wrapped values,
// paged storageList, storageDelete, accountDeleteId).
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sandbox = { __now: Date.UTC(2026, 11, 1, 10, 0, 0) };
vm.createContext(sandbox);
vm.runInContext("Date.now = function () { return __now; };", sandbox);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sandbox);
const rpc = {};
const handlers = {};
sandbox.InitModule({ env: {}, node: "t" }, { info() {}, warn() {}, error() {} }, {}, {
  registerRpc: (id, fn) => { rpc[id] = fn; }, registerMatch: (name, h) => { handlers[name] = h; }, registerBeforeAuthenticateDevice: () => {}, registerBeforeUpdateAccount: () => {}, registerBeforeDeleteAccount: () => {}, registerBeforeWriteStorageObjects: () => {}, registerBeforeDeleteStorageObjects: () => {}, registerBeforeAddFriends: () => {}, registerBeforeCreateGroup: () => {}, registerBeforeJoinGroup: () => {}, registerBeforeAddGroupUsers: () => {}, registerRtBefore: () => {}, registerBeforeAuthenticateGoogle: () => {},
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
const deletedAccounts = [];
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
  // Pages of 2 so the paging loop is exercised.
  storageList: (userId, collection, limit, cursor) => {
    const all = Object.keys(store).filter((key) => key.indexOf(collection + "/" + userId + "/") === 0).sort();
    const from = Number(cursor || 0);
    const page = all.slice(from, from + 2).map((key) => ({ ...store[key], value: goValue(store[key].value) }));
    return { objects: page, cursor: from + 2 < all.length ? String(from + 2) : "" };
  },
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  accountDeleteId: (id) => { deletedAccounts.push(id); },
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
const u = (i) => "dddddddd-4444-4444-4444-" + String(i).padStart(12, "0");
const [A, B, C, D] = [1, 2, 3, 4].map(u);


const ON = { AH_VOICE: "on" };
const as = (uid, env) => ({ env: env || ON, node: "t", userId: uid });
const call = (name, uid, body, env) => JSON.parse(rpc[name](as(uid, env), logger, nk, JSON.stringify(body || {})));
const created = [];
nk.matchCreate = (module, params) => { created.push({ module, params }); return "match-" + created.length; };
const P = (uid) => ({ userId: uid, sessionId: "s-" + uid, username: uid.slice(-2), node: "t" });
const sent = [];
const dispatcher = { broadcastMessage: (op, data, to, from) => sent.push({ op, data, to: to.map((p) => p.userId), from: from ? from.userId : "" }), matchKick() {} };
const RELAY = "relay:adpcm-12k";

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

[A, B, C].forEach((id, i) => { call("username_set", id, { name: "voice" + i }); call("privacy_set", id, { connection_requests: "everyone" }); });
call("connection_request", A, { target: B });
call("connection_respond", B, { request_id: call("connection_requests_incoming", B).requests[0].request_id, accept: true });
call("reveal_set", A, { with: B, level: 2 });
call("reveal_set", B, { with: A, level: 2 });

let callId = "";
test("off by default: nothing to poll, nothing to join", () => {
  assert.deepStrictEqual(call("voice_current", A, {}, {}), { enabled: false });
  callId = call("call_start", A, { to: B, offer: RELAY }).call_id;
  assert.throws(() => call("voice_join", A, { call_id: callId }, {}), /aren't open yet/);
});

test("the person called sees the ring by polling voice_current", () => {
  const cur = call("voice_current", B).call;
  assert.strictEqual(cur.call_id, callId);
  assert.strictEqual(cur.state, "ringing");
  assert.strictEqual(cur.from_me, false);
  assert.strictEqual(cur.other, A);
  assert.strictEqual(cur.other_name, "voice0");
  assert.strictEqual(call("voice_current", C).call, undefined);
});

let handler, state;
test("only an answered call gets a voice room, one per call, for the two of them", () => {
  assert.throws(() => call("voice_join", A, { call_id: callId }), /ended/);
  call("call_answer", B, { call_id: callId, answer: RELAY });
  const m1 = call("voice_join", A, { call_id: callId }).match_id;
  const m2 = call("voice_join", B, { call_id: callId }).match_id;
  assert.strictEqual(m1, m2);
  assert.strictEqual(created.length, 1);
  assert.throws(() => call("voice_join", C, { call_id: callId }), /not found/);
  handler = handlers.voice;
  state = handler.matchInit(as(A), logger, nk, created[0].params).state;
  const ctx = as(A);
  assert.strictEqual(handler.matchJoinAttempt(ctx, logger, nk, dispatcher, 1, state, P(C), {}).accept, false, "a stranger can't listen in");
  assert.strictEqual(handler.matchJoinAttempt(ctx, logger, nk, dispatcher, 1, state, P(A), {}).accept, true);
  state = handler.matchJoin(ctx, logger, nk, dispatcher, 1, state, [P(A), P(B)]).state;
});

test("audio goes only to the other person; too big or too many is dropped", () => {
  const ctx = as(A);
  const msg = (from, op, len) => ({ sender: P(from), opCode: op, data: "x".repeat(len), reliable: false, receiveTimeMs: 0 });
  handler.matchLoop(ctx, logger, nk, dispatcher, 3, state, [msg(A, 1, 300), msg(B, 2, 5), msg(A, 9, 10), msg(A, 1, 5000)]);
  assert.strictEqual(JSON.stringify(sent.map((s) => [s.op, s.from, s.to])), JSON.stringify([[1, A, [B]], [2, B, [A]]]));
  sent.length = 0;
  handler.matchLoop(ctx, logger, nk, dispatcher, 4, state, Array.from({ length: 60 }, () => msg(A, 1, 100)));
  assert.ok(sent.length <= 40, "at most 40 packets a second: " + sent.length);
});

test("hanging up ends the room within a second; a block does too", () => {
  const ctx = as(A);
  assert.ok(handler.matchLoop(ctx, logger, nk, dispatcher, 20, state, []) !== null, "still live");
  call("call_hangup", B, { call_id: callId });
  assert.strictEqual(handler.matchLoop(ctx, logger, nk, dispatcher, 40, state, []), null);
  assert.strictEqual(handler.matchJoinAttempt(ctx, logger, nk, dispatcher, 41, state, P(A), {}).accept, false);
  const id2 = call("call_start", A, { to: B, offer: RELAY }).call_id;
  call("call_answer", B, { call_id: id2, answer: RELAY });
  call("voice_join", A, { call_id: id2 });
  const s2 = handler.matchInit(ctx, logger, nk, created[created.length - 1].params).state;
  call("block_player", B, { target: A });
  assert.strictEqual(handler.matchLoop(ctx, logger, nk, dispatcher, 20, s2, []), null);
});

test("dates: voice for the two people on a live date at Level 2, ended with the date", () => {
  call("unblock_player", B, { target: A });
  call("connection_request", A, { target: B });
  call("connection_respond", B, { request_id: call("connection_requests_incoming", B).requests[0].request_id, accept: true });
  call("reveal_set", A, { with: B, level: 2 });
  call("reveal_set", B, { with: A, level: 2 });
  const D = "dddddddd-0000-4000-8000-000000000001";
  nk.storageWrite([{ collection: "dates", key: D, userId: vm.runInContext("SYSTEM_USER", sandbox), value: { id: D, a: A, b: B, spot: "rooftop", status: "scheduled" } }]);
  assert.throws(() => call("voice_join_date", A, { date_id: D }, {}), /isn't open yet/);
  assert.throws(() => call("voice_join_date", C, { date_id: D }), /not found/);
  const m = call("voice_join_date", A, { date_id: D }).match_id;
  assert.strictEqual(call("voice_join_date", B, { date_id: D }).match_id, m);
  const params = created[created.length - 1].params;
  assert.strictEqual(params.kind, "date");
  const ctx = as(A);
  const s3 = handler.matchInit(ctx, logger, nk, params).state;
  assert.strictEqual(handler.matchJoinAttempt(ctx, logger, nk, dispatcher, 1, s3, P(C), {}).accept, false);
  assert.strictEqual(handler.matchJoinAttempt(ctx, logger, nk, dispatcher, 1, s3, P(B), {}).accept, true);
  call("reveal_set", B, { with: A, level: 1 });
  assert.strictEqual(handler.matchLoop(ctx, logger, nk, dispatcher, 20, s3, []), null, "stepping back to Level 1 ends voice at once");
  assert.throws(() => call("voice_join_date", A, { date_id: D }), /Level 2/);
  call("reveal_set", B, { with: A, level: 2 });
  call("date_end", A, { date_id: D });
  assert.throws(() => call("voice_join_date", A, { date_id: D }), /ended|not found/);
});

test("avatar video (PHN-005): Level 4 only, both must switch it on, only small face frames", () => {
  nk.storageWrite([{ collection: "social", key: "verification", userId: A, value: { selfie: true } }, { collection: "social", key: "verification", userId: B, value: { selfie: true } }]);
  const id3 = call("call_start", A, { to: B, offer: RELAY }).call_id;
  call("call_answer", B, { call_id: id3, answer: RELAY });
  assert.strictEqual(call("voice_join", A, { call_id: id3 }).face, false, "Level 2: no avatar video");
  const ctx = as(A);
  const msg = (from, op, data) => ({ sender: P(from), opCode: op, data: data, reliable: false, receiveTimeMs: 0 });
  let s4 = handler.matchInit(ctx, logger, nk, created[created.length - 1].params).state;
  s4 = handler.matchJoin(ctx, logger, nk, dispatcher, 1, s4, [P(A), P(B)]).state;
  sent.length = 0;
  handler.matchLoop(ctx, logger, nk, dispatcher, 2, s4, [msg(A, 4, "\u0001"), msg(B, 4, "\u0001"), msg(A, 3, "x".repeat(10))]);
  assert.strictEqual(sent.length, 0, "nothing below Level 4");
  [A, B].forEach((x) => call("reveal_set", x, { with: x === A ? B : A, level: 4 }));
  assert.strictEqual(call("voice_join", B, { call_id: id3 }).face, true);
  handler.matchLoop(ctx, logger, nk, dispatcher, 20, s4, []);   // the next second notices Level 4
  handler.matchLoop(ctx, logger, nk, dispatcher, 21, s4, [msg(A, 4, "\u0001"), msg(A, 3, "x".repeat(10))]);
  assert.strictEqual(JSON.stringify(sent.map((x) => [x.op, x.to])), JSON.stringify([[4, [B]]]), "only A agreed: the face frame waits");
  sent.length = 0;
  handler.matchLoop(ctx, logger, nk, dispatcher, 22, s4, [msg(B, 4, "\u0001"), msg(A, 3, "x".repeat(10)), msg(A, 3, "x".repeat(200))]);
  assert.strictEqual(JSON.stringify(sent.map((x) => [x.op, x.to])), JSON.stringify([[4, [A]], [3, [B]]]), "both on: small frames pass, a picture-sized one never does");
  sent.length = 0;
  handler.matchLoop(ctx, logger, nk, dispatcher, 23, s4, [msg(B, 4, "\u0000"), msg(A, 3, "x".repeat(10))]);
  assert.strictEqual(JSON.stringify(sent.map((x) => x.op)), JSON.stringify([4]), "either can switch it off at once");
  handler.matchLoop(ctx, logger, nk, dispatcher, 24, s4, [msg(B, 4, "\u0001")]);
  sent.length = 0;
  call("reveal_set", B, { with: A, level: 3 });
  handler.matchLoop(ctx, logger, nk, dispatcher, 40, s4, [msg(A, 3, "x".repeat(10))]);
  assert.strictEqual(JSON.stringify(sent.map((x) => [x.op, x.to.length])), JSON.stringify([[4, 2]]), "stepping back below 4 switches it off for both");
});

console.log(`ALL ${passed} VOICE TESTS PASSED`);
