// B-26: closed-beta invite codes: the gate, admin codes, personal codes, brute-force limits, grant, revoke.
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
  storageList: () => ({ objects: [] }),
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
const u = (i) => "cdcdcdcd-9999-9999-9999-" + String(i).padStart(12, "0");
const [ADMIN, A, B, C, D] = [1, 2, 3, 4, 5].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);

// Codes come from random UUIDs, like Nakama's (the shared fake's counter ids are too alike).
nk.uuidv4 = () => require("crypto").randomUUID();
let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const DAY = 24 * 60 * 60 * 1000;
const gate = (on) => call("config_set", ADMIN, { values: { beta_gate: on } });
const ready = (uid) => sandbox.accountReady(nk, uid);
const redeem = (uid, code) => call("beta_redeem", uid, { code });
let adminCode = "";

test("with the switch off (the default) nobody needs a code", () => {
  assert.deepStrictEqual(call("beta_status", A), { gate_on: false, redeemed: false });
  assert.strictEqual(ready(A), true);
});

test("with the switch on, a new account isn't ready until it redeems a code", () => {
  gate(true);
  assert.deepStrictEqual(call("beta_status", A), { gate_on: true, redeemed: false });
  assert.strictEqual(ready(A), false);
  assert.throws(() => call("profile_get", A, { user_id: B }), /Confirm your age/, "social features wait too");
  ready(ADMIN) || call("beta_grant", ADMIN, { user_id: ADMIN });   // the admin list doesn't need the gate
});

test("admins create codes that can't be guessed; codes look like AH-XXXX-XXXX", () => {
  assert.throws(() => call("beta_code_create", A, { uses: 5 }), /Not allowed/);
  const c = call("beta_code_create", ADMIN, { uses: 2, days: 7 });
  adminCode = c.code;
  assert.ok(/^AH-[2-9A-HJKMNP-Z]{4}-[2-9A-HJKMNP-Z]{4}$/.test(c.code), c.code);
  assert.strictEqual(c.expires_at, sandbox.__now + 7 * DAY);
  const many = new Set(Array.from({ length: 50 }, () => call("beta_code_create", ADMIN, { uses: 1 }).code));
  assert.strictEqual(many.size, 50, "all different");
});

test("redeeming works with any spacing or case; uses run out", () => {
  assert.strictEqual(redeem(A, " " + adminCode.toLowerCase().replace(/-/g, " ") + " ").ok, true);
  assert.strictEqual(ready(A), true);
  assert.strictEqual(redeem(A, "anything").ok, true, "redeeming again is harmless");
  assert.strictEqual(redeem(B, adminCode.replace(/-/g, "")).ok, true);
  assert.throws(() => redeem(C, adminCode), /doesn't work/, "2 uses only");
});

test("bad, expired or revoked codes all get the same answer", () => {
  const fresh = call("beta_code_create", ADMIN, { uses: 5, days: 1 }).code;
  assert.throws(() => redeem(C, "AH-2222-2222"), /doesn't work/);
  assert.throws(() => redeem(C, "nonsense"), /doesn't work/);
  call("beta_code_revoke", ADMIN, { code: fresh });
  assert.throws(() => redeem(C, fresh), /doesn't work/);
  const old = call("beta_code_create", ADMIN, { uses: 5, days: 1 }).code;
  later(DAY);
  assert.throws(() => redeem(C, old), /doesn't work/, "expired after its day");
});

test("brute force is limited: 5 tries an hour, 20 a day", () => {
  for (let i = 0; i < 4; i++) assert.throws(() => redeem(D, "AH-3333-333" + "456789AB"[i]), /doesn't work/);
  assert.throws(() => redeem(D, "AH-3333-3339"), /doesn't work/);
  assert.throws(() => redeem(D, "AH-3333-333C"), /Too many tries. Wait an hour/);
  for (let h = 0; h < 3; h++) {
    later(60 * 60 * 1000 + 1);
    for (let i = 0; i < 5; i++) { try { redeem(D, "AH-4444-444" + "23456"[i]); } catch (e) { /* counted */ } }
  }
  later(60 * 60 * 1000 + 1);
  assert.throws(() => redeem(D, "AH-5555-5552"), /Try again tomorrow/);
});

test("each tester gets 3 personal single-use codes; who used one is never shown", () => {
  const mine = call("beta_my_codes", A);
  assert.strictEqual(mine.codes.length, 3);
  assert.strictEqual(mine.left, 3);
  assert.deepStrictEqual(call("beta_my_codes", A).codes.map((c) => c.code), mine.codes.map((c) => c.code), "the same 3, never more");
  assert.strictEqual(redeem(A, mine.codes[0].code).ok, true, "already in: nothing is used up");
  assert.strictEqual(call("beta_my_codes", A).left, 3);
  later(DAY);
  assert.strictEqual(redeem(C, mine.codes[0].code).ok, true);
  const after = call("beta_my_codes", A);
  assert.strictEqual(after.left, 2);
  assert.deepStrictEqual(Object.keys(after.codes[0]).sort(), ["code", "expired", "expires_at", "used"], "no names");
  assert.strictEqual(clone(store["social/" + C + "/beta"].value).invited_by, A, "kept server-side for trust checks");
  assert.throws(() => call("beta_my_codes", D), /Confirm your age/, "only testers who are in");
});

test("admins can let an existing account in, list codes, and every action is audited", () => {
  call("beta_grant", ADMIN, { user_id: D });
  assert.strictEqual(ready(D), true);
  const list = call("beta_codes_list", ADMIN).codes;
  assert.ok(list.length >= 50 && list.some((c) => c.kind === "personal"));
  const audit = Object.keys(store).filter((k) => k.indexOf("mod_audit/") === 0).map((k) => store[k].value.action);
  assert.ok(["beta_code_create", "beta_code_revoke", "beta_grant"].every((a) => audit.indexOf(a) >= 0));
  assert.ok(JSON.stringify(logs).indexOf(adminCode) < 0, "codes aren't logged");
});

test("deleting an account stops its unused personal codes", () => {
  const left = call("beta_my_codes", A).codes.filter((c) => !c.used);
  sandbox.socBetaForget(nk, A);
  later(2 * 60 * 60 * 1000);
  assert.throws(() => redeem(u(9), left[0].code), /doesn't work/);
});

test("turning the switch off opens the game again", () => {
  gate(false);
  assert.strictEqual(ready(u(10)), true);
});

console.log("SOCIAL BETA TESTS done (" + passed + ")");
