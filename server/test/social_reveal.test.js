// B-13: Slow Reveal levels (both must agree, either can lower at once), first name, number sharing at Level 5.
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
  storageList: (userId, collection) => ({ objects: Object.keys(store).filter((key) => key.indexOf(collection + "/" + userId + "/") === 0)
    .map((key) => ({ ...store[key], value: goValue(store[key].value) })), cursor: "" }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  accountDeleteId: () => {},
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
const u = (i) => "fafafafa-1313-1313-1313-" + String(i).padStart(12, "0");
const [A, B, C] = [1, 2, 3].map(u);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const put = (uid, key, value) => nk.storageWrite([{ collection: "social", key, userId: uid, value, permissionRead: 0, permissionWrite: 0 }]);
const get = (me, other) => call("reveal_get", me, { with: other });
const set = (me, other, level) => call("reveal_set", me, { with: other, level });
const makeTrusted = (uid) => {   // Trust Level 5 (B-12): old account, many matches, many vouchers, verified
  put(uid, "progress", { matches: 80 });
  put(uid, "vouches", { by: { clutch: Array.from({ length: 30 }, (_, i) => "22222222-0000-0000-0000-" + String(i).padStart(12, "0")) } });
  put(uid, "verification", { selfie: true });
};

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

[A, B, C].forEach((id, i) => { call("username_set", id, { name: "reveal" + i }); call("privacy_set", id, { connection_requests: "everyone" }); });
call("connection_request", A, { target: B });
call("connection_respond", B, { request_id: call("connection_requests_incoming", B).requests[0].request_id, accept: true });

test("connections start at Level 1; strangers have no reveal at all", () => {
  for (const name of ["identity_set", "reveal_set", "reveal_get", "numbers_request", "numbers_respond", "numbers_share", "numbers_hide"]) {
    assert.throws(() => rpc[name]({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/, name);
  }
  const r = get(A, B);
  assert.strictEqual(r.level, 1);
  assert.deepStrictEqual(r.unlocked, { chat: true, first_name: false, voice_calls: false, photo: false, avatar_video: false,
    real_video: false, numbers: false });
  assert.throws(() => get(A, C), /Only your connections/);
  assert.throws(() => set(A, B, 6), /from 1 to 5/);
});

test("a first name is checked and kept private", () => {
  assert.throws(() => call("identity_set", A, { first_name: "Riya123" }), /20 letters/);
  assert.throws(() => call("identity_set", A, { first_name: "x".repeat(21) }), /20 letters/);
  assert.throws(() => call("identity_set", A, { first_name: "@riya" }), /20 letters/);
  assert.throws(() => call("identity_set", A, { first_name: "Chutiya" }), /isn't allowed/);
  call("identity_set", A, { first_name: "Riya" });
  call("identity_set", B, { first_name: "आरव" });
  assert.strictEqual(get(B, A).first_name, undefined, "not at Level 1");
  assert.ok(JSON.stringify(call("profile_get", B, { user_id: A })).indexOf("Riya") < 0, "never on the profile");
});

test("raising is a request until both agree; the other is told", () => {
  const r = set(A, B, 2);
  assert.deepStrictEqual([r.level, r.mine, r.pending], [1, 2, true]);
  assert.strictEqual(get(B, A).theirs_waiting, true);
  const note = call("notifications_list", B).items.filter((x) => x.type === "reveal_request")[0];
  assert.deepStrictEqual(note.data, { level: 2 });
  set(B, A, 2);
  assert.strictEqual(get(A, B).level, 2);
  assert.strictEqual(get(A, B).first_name, "आरव");
  assert.strictEqual(get(B, A).first_name, "Riya");
  assert.strictEqual(get(A, B).unlocked.voice_calls, true);
});

test("either can lower it, and it takes effect at once for both, silently (TRU-008)", () => {
  const notes = call("notifications_list", A).items.length;
  set(B, A, 1);
  assert.strictEqual(get(A, B).level, 1);
  assert.strictEqual(get(A, B).first_name, undefined, "gone from A's view immediately");
  assert.strictEqual(call("notifications_list", A).items.length, notes, "nobody is told about lowering");
  set(B, A, 2);
});

test("Level 3+ needs both selfie-verified; Level 5 needs both at Trust Level 5", () => {
  set(A, B, 5);
  set(B, A, 5);
  let r = get(A, B);
  assert.strictEqual(r.level, 2);
  assert.strictEqual(r.capped_by, "verification");
  put(A, "verification", { selfie: true });
  put(B, "verification", { selfie: true });
  r = get(A, B);
  assert.strictEqual(r.level, 4);
  assert.strictEqual(r.capped_by, "trust_level");
  assert.strictEqual(r.unlocked.real_video, false, "real video needs Trust Level 3 too");
  later(70 * DAY);
  makeTrusted(A);
  makeTrusted(B);
  r = get(A, B);
  assert.strictEqual(r.level, 5);
  assert.strictEqual(r.capped_by, undefined);
  assert.strictEqual(r.unlocked.real_video, true);
  assert.strictEqual(r.unlocked.numbers, true);
});

test("numbers: ask, silent decline, then a 30-day wait", () => {
  assert.throws(() => call("numbers_share", A, { with: B, number: "9876543210", confirm: true }), /both need to agree/);
  assert.deepStrictEqual(call("numbers_request", A, { with: B }), { ok: true });
  assert.strictEqual(get(B, A).numbers_asked, true);
  assert.ok(call("notifications_list", B).items.some((x) => x.type === "numbers_request"));
  call("numbers_respond", B, { with: A, accept: false });
  assert.strictEqual(get(B, A).numbers_asked, undefined);
  assert.throws(() => call("numbers_request", A, { with: B }), /already asked/, "looks the same as no answer");
  later(72 * HOUR);
  assert.throws(() => call("numbers_request", A, { with: B }), /can't ask again yet/);
  later(30 * DAY);
  assert.ok(call("numbers_request", A, { with: B }).ok);
});

test("numbers: both agree, each confirms the warning and types a number; only the other sees it", () => {
  call("numbers_respond", B, { with: A, accept: true });
  assert.strictEqual(sandbox.socNumbersShared(nk, A, B), true);
  assert.throws(() => call("numbers_share", A, { with: B, number: "9876543210" }), /can't be taken back/);
  assert.throws(() => call("numbers_share", A, { with: B, number: "12345", confirm: true }), /10 to 15 digits/);
  call("numbers_share", A, { with: B, number: "+91 98765-43210", confirm: true });
  assert.strictEqual(get(B, A).number, "+919876543210");
  assert.strictEqual(get(A, B).number, undefined, "B hasn't shared theirs");
  call("numbers_hide", B, { with: A });
  assert.strictEqual(get(B, A).number, undefined, "removable from view");
});

test("contact details show in chat only for this Level-5 pair that agreed", () => {
  call("chat_send", A, { to: B, text: "call me on 98765 43210" });
  const m = call("chat_history", B, { with: A }).messages.pop();
  assert.strictEqual(m.text, "call me on 98765 43210");
  set(A, B, 4);
  assert.strictEqual(sandbox.socNumbersShared(nk, A, B), false, "leaving Level 5 cancels the agreement");
  assert.ok(call("chat_history", B, { with: A }).messages.pop().text.indexOf("[contact info hidden]") >= 0);
  set(A, B, 5);
  assert.strictEqual(get(B, A).number, undefined, "numbers need a new agreement");
});

test("removing the connection forgets everything revealed", () => {
  call("connection_remove", B, { target: A });
  assert.throws(() => get(A, B), /Only your connections/);
  assert.strictEqual((store["social/" + A + "/reveal"].value.pairs || {})[B], undefined);
  assert.strictEqual((store["social/" + A + "/shared_numbers"].value || {})[B], undefined);
});

test("deleting an account deletes the first name and numbers it shared", () => {
  call("connection_request", A, { target: C });
  call("connection_respond", C, { request_id: call("connection_requests_incoming", C).requests[0].request_id, accept: true });
  set(A, C, 2);
  set(C, A, 2);
  call("account_delete", A, { confirm: "DELETE" });
  assert.strictEqual(store["social/" + A + "/identity"], undefined);
  assert.strictEqual(JSON.stringify(store["social/" + C + "/reveal"] || {}).indexOf(A), -1);
});

console.log(`SOCIAL REVEAL TESTS done (${passed})`);
