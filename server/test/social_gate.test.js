// B-0: the account gate (Lead, account.ts, D-46). Social RPCs that show another person or let players contact each
// other refuse anyone who isn't a confirmed adult with the current terms accepted (code 7). A player's own profile,
// username, privacy settings and account deletion stay open. Also checks the coded error shape (gRPC codes).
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
  registerRpc: (id, fn) => { rpc[id] = fn; }, registerBeforeAuthenticateDevice: () => {}, registerBeforeUpdateAccount: () => {},
  registerBeforeDeleteAccount: () => {},
});

const clone = (x) => (x === undefined ? x : JSON.parse(JSON.stringify(x)));
const store = {};
const k = (o) => o.collection + "/" + o.userId + "/" + o.key;
let n = 0;
let ver = 0;
const nk = {
  storageRead: (keys) => keys.filter((x) => store[k(x)]).map((x) => ({
    collection: x.collection, key: x.key, userId: x.userId, version: store[k(x)].version, value: clone(store[k(x)].value),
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
    .map((key) => ({ ...store[key], value: clone(store[key].value) })), cursor: "" }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  accountDeleteId: () => {},
};
const logger = { info() {}, warn() {}, error() {} };
const versions = vm.runInContext("CONSENT_VERSIONS", sandbox);
const gate = (uid, adult, current) => {
  const consent = {};
  for (const d in versions) consent[d] = { version: current ? versions[d] : "old", at: 1 };
  nk.storageWrite([{ collection: "account", key: "gate", userId: uid, value: { adult, consent }, permissionRead: 0, permissionWrite: 0 }]);
};
const u = (i) => "abcdabcd-2020-2020-2020-" + String(i).padStart(12, "0");
const [READY, MINOR, OLDTERMS, NEW] = [1, 2, 3, 4].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const thrown = (fn) => { try { fn(); } catch (e) { return e; } return null; };
gate(READY, true, true);
gate(MINOR, false, true);
gate(OLDTERMS, true, false);   // NEW has no gate at all: a brand-new account
[READY, MINOR, OLDTERMS, NEW].forEach((id, i) => call("username_set", id, { name: "gated" + i }));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

const GATED = [
  ["profile_get", { user_id: READY }], ["connection_request", { target: READY }], ["connection_respond", { request_id: "x", accept: true }],
  ["connection_requests_incoming", {}], ["connection_list", {}], ["connection_remove", { target: READY }], ["recently_played", {}],
  ["chat_send", { to: READY, text: "hi" }], ["chat_history", { with: READY }], ["chat_threads", {}],
  ["vouch_give", { target: READY, match_id: "m", category: "funny" }], ["vouch_summary", { user_id: READY }], ["chemistry_get", { with: READY }],
];

test("players who haven't passed the gate can't see or contact anyone (code 7)", () => {
  for (const who of [MINOR, OLDTERMS, NEW]) {
    for (const [name, body] of GATED) {
      const e = thrown(() => call(name, who, body));
      assert.ok(e, name + " should refuse");
      assert.strictEqual(e.code, 7, name);
      assert.strictEqual(e.message, "Confirm your age and accept the terms first.", name);
    }
  }
});

test("their own profile, username, privacy and account deletion stay open", () => {
  assert.strictEqual(call("profile_get", NEW).found, true);
  assert.strictEqual(call("username_check", NEW, { name: "freeName" }).available, true);
  assert.strictEqual(call("privacy_get", NEW).online_status, "connections");
  assert.strictEqual(call("vouch_summary", NEW).found, true, "your own badges");
  assert.deepStrictEqual(call("account_delete", MINOR, { confirm: "DELETE" }), { ok: true });
});

test("a ready player gets through", () => {
  assert.strictEqual(call("profile_get", READY, { user_id: OLDTERMS }).found, true);
  assert.deepStrictEqual(call("connection_list", READY), { connections: [] });
});

test("refusals carry gRPC codes and a plain message (no stack, no internals)", () => {
  const limits = thrown(() => { for (let i = 0; i < 200; i++) call("username_check", READY, { name: "probe" + i }); });
  assert.strictEqual(limits.code, 8);
  assert.strictEqual(String(limits), limits.message, "toString is the message");
  assert.strictEqual(thrown(() => call("connection_respond", READY, { request_id: "x" })).code, 5, "expired / not found");
  assert.strictEqual(thrown(() => call("profile_update", READY, { age: 20 })).code, 3, "bad input");
  assert.strictEqual(thrown(() => rpc.match_roster(as(READY), logger, nk, "{}")).code, 7, "servers only");
});

console.log(`SOCIAL GATE TESTS done (${passed})`);
