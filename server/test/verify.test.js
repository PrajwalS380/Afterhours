// SAF-008 (D-1197): Verify to use Dates. In-memory Nakama fake that behaves like the real one (conditional writes, wrapped values,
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


const ADMIN = u(9);
const ON = { AH_VERIFY_MANUAL: "on", AH_ADMIN_IDS: ADMIN };
const as = (uid, env) => ({ env: env || ON, node: "t", userId: uid });
const call = (name, uid, body, env) => JSON.parse(rpc[name](as(uid, env), logger, nk, JSON.stringify(body || {})));
const JPEG = "/9j/" + "A".repeat(200);
const queue = () => Object.keys(store).filter((key) => key.indexOf("verify_queue/") === 0);
const verified = (id) => { const o = store["social/" + id + "/verification"]; return !!(o && o.value.selfie === true); };

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("off by default: nothing to start, status says not available", () => {
  const st = call("verify_status", A, {}, {});
  assert.strictEqual(st.available, false);
  assert.strictEqual(st.state, "none");
  assert.throws(() => call("verify_start", A, {}, {}), /aren't open yet/);
  assert.throws(() => call("verify_submit", A, { image: JPEG }, {}), /aren't open yet/);
});

test("manual review: a random gesture, then a JPEG selfie waits for a moderator", () => {
  const g = call("verify_start", A).gesture;
  assert.ok(vm.runInContext("VERIFY_GESTURES", sandbox).indexOf(g) >= 0);
  assert.strictEqual(call("verify_status", A).gesture, g);
  assert.throws(() => call("verify_submit", A, { image: "iVBORw0KGgo" }), /didn't work/);
  assert.throws(() => call("verify_submit", A, { image: "/9j/" + "A".repeat(400001) }), /didn't work/);
  assert.strictEqual(call("verify_submit", A, { image: JPEG }).state, "pending");
  assert.strictEqual(call("verify_status", A).state, "pending");
  assert.throws(() => call("verify_start", A), /waiting/);
  assert.deepStrictEqual(queue().length, 1);
  assert.ok(!JSON.stringify(logs).includes(JPEG), "the photo is never logged");
});

test("the gesture only lasts 10 minutes", () => {
  call("verify_start", B);
  sandbox.__now += 11 * 60 * 1000;
  assert.throws(() => call("verify_submit", B, { image: JPEG }), /too long/);
});

test("only moderators see the queue; passing deletes the photo and opens the gates", () => {
  assert.throws(() => call("verify_review_list", B), /Not allowed/);
  const list = call("verify_review_list", ADMIN);
  assert.strictEqual(list.items.length, 1);
  assert.strictEqual(list.items[0].user_id, A);
  assert.strictEqual(list.items[0].image, JPEG);
  assert.throws(() => call("verify_review_decide", ADMIN, { user_id: A, pass: false }), /reason/);
  call("verify_review_decide", ADMIN, { user_id: A, pass: true });
  assert.deepStrictEqual(queue(), []);
  assert.ok(verified(A));
  assert.strictEqual(call("verify_status", A).state, "passed");
  const audit = Object.keys(store).filter((key) => key.indexOf("mod_audit/") === 0).map((key) => store[key].value);
  assert.ok(audit.some((x) => x.action === "verify_decide" && x.details.pass === true));
  assert.ok(!JSON.stringify(audit).includes(JPEG), "no photo in the audit");
  assert.throws(() => call("verify_start", A), /already verified/);
});

test("a fail keeps nothing and tells the player why", () => {
  call("verify_start", C);
  call("verify_submit", C, { image: JPEG });
  call("verify_review_decide", ADMIN, { user_id: C, pass: false, reason: "gesture_missing" });
  assert.deepStrictEqual(queue(), []);
  assert.ok(!verified(C));
  const st = call("verify_status", C);
  assert.strictEqual(st.state, "failed");
  assert.strictEqual(st.reason, "gesture_missing");
  assert.strictEqual(st.tries_left, 2);
});

test("at most 3 tries a day", () => {
  for (let i = 0; i < 2; i++) {
    call("verify_start", C);
    call("verify_submit", C, { image: JPEG });
    call("verify_review_decide", ADMIN, { user_id: C, pass: false, reason: "face_not_clear" });
  }
  assert.throws(() => call("verify_start", C), /3 times/);
  sandbox.__now += 25 * 60 * 60 * 1000;
  assert.ok(call("verify_start", C).gesture);
});

test("a waiting selfie is deleted after 24 hours, even if nobody reviews it", () => {
  call("verify_start", D);
  call("verify_submit", D, { image: JPEG });
  sandbox.__now += 24 * 60 * 60 * 1000;
  rpc.server_heartbeat({ env: {}, node: "t" }, logger, nk, JSON.stringify({ id: "gs-1", host: "h", port: 7777 }));
  assert.deepStrictEqual(queue(), []);
  assert.strictEqual(call("verify_status", D).state, "expired");
  assert.throws(() => call("verify_review_decide", ADMIN, { user_id: D, pass: true }), /gone/);
});

test("withdraw deletes the waiting selfie now", () => {
  call("verify_start", D);
  call("verify_submit", D, { image: JPEG });
  call("verify_withdraw", D);
  assert.deepStrictEqual(queue(), []);
  assert.strictEqual(call("verify_status", D).state, "none");
});

test("a moderator can't pass their own selfie", () => {
  call("verify_start", ADMIN);
  call("verify_submit", ADMIN, { image: JPEG });
  assert.throws(() => call("verify_review_decide", ADMIN, { user_id: ADMIN, pass: true }), /Someone else/);
});

test("provider slot: servers only, off until a provider is set, keeps only the result", () => {
  const P = u(7);
  const srv = (env, body) => JSON.parse(rpc.verify_provider_result({ env: env, node: "t" }, logger, nk, JSON.stringify(body)));
  assert.throws(() => rpc.verify_provider_result(as(P), logger, nk, JSON.stringify({ user_id: P, pass: true, band: "25_plus" })), /Servers only/);
  assert.throws(() => srv({}, { user_id: P, pass: true, band: "25_plus" }), /No verification provider/);
  const env = { AH_VERIFY_PROVIDER: "example" };
  assert.strictEqual(call("verify_status", P, {}, env).method, "provider");
  srv(env, { user_id: P, pass: true, band: "under_18" });
  assert.ok(!verified(P), "under 18 never passes");
  srv(env, { user_id: P, pass: true, band: "25_plus" });
  assert.ok(verified(P));
});

test("verified players can turn on Open to dating's selfie check", () => {
  // Agent B's discovery reads social/verification.selfie: the message about selfies is gone for A.
  call("username_set", A, { name: "nightowl" });
  let msg = "";
  try { call("discovery_set", A, { mode: "dating", prefs: { gender: "woman", interested_in: ["men"] } }); } catch (e) { msg = String(e); }
  assert.ok(!/selfie/.test(msg), msg);
});

console.log(`ALL ${passed} VERIFY TESTS PASSED`);
