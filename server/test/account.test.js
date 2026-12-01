// Account gate (ACC-004 18+, ACC-005 consent) against an in-memory Nakama storage fake.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sandbox = {};
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sandbox);
const rpc = {};
sandbox.InitModule({ env: {}, node: "t" }, { info() {}, warn() {}, error() {} }, {}, {
  registerRpc: (id, fn) => { rpc[id] = fn; }, registerBeforeAuthenticateDevice: () => {},
  registerBeforeUpdateAccount: () => {}, registerBeforeDeleteAccount: () => {}, registerBeforeWriteStorageObjects: () => {}, registerBeforeDeleteStorageObjects: () => {}, registerBeforeAddFriends: () => {}, registerBeforeCreateGroup: () => {}, registerBeforeJoinGroup: () => {}, registerBeforeAddGroupUsers: () => {}, registerRtBefore: () => {}, registerBeforeAuthenticateGoogle: () => {},
});
const store = {};
const sk = (o) => o.collection + "/" + o.userId + "/" + o.key;
const nk = {
  storageRead: (keys) => keys.filter((k) => store[sk(k)]).map((k) => ({ value: JSON.parse(JSON.stringify(store[sk(k)].value)) })),
  storageWrite: (objs) => objs.forEach((o) => { store[sk(o)] = JSON.parse(JSON.stringify(o)); }),
  storageList: () => ({ objects: [] }),
  storageDelete: () => {},
  uuidv4: () => "x",
};
const logger = { info() {}, warn() {}, error() {} };
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const ymd = (d) => d.toISOString().slice(0, 10);
const yearsAgo = (y, extraDays) => { const d = new Date(); d.setUTCFullYear(d.getUTCFullYear() - y); d.setUTCDate(d.getUTCDate() + (extraDays || 0)); return ymd(d); };

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("a new account is not ready", () => {
  const s = call("account_status", "u1");
  assert.strictEqual(s.adult, false);
  assert.strictEqual(s.consent_ok, false);
  assert.ok(!sandbox.accountReady(nk, "u1"));
});
test("nonsense dates are refused", () => {
  ["", "1999-02-31", "02/04/1999", "1890-01-01", yearsAgo(-1)].forEach((dob) =>
    assert.throws(() => call("age_confirm", "u1", { dob: dob }), /real date of birth/, dob));
});
test("exactly 18 today is an adult; 18 tomorrow is not", () => {
  assert.strictEqual(call("age_confirm", "u2", { dob: yearsAgo(18, 1) }).adult, false);
  assert.strictEqual(call("age_confirm", "u3", { dob: yearsAgo(18) }).adult, true);
});
test("under 18: blocked for a while, birth date not kept, can't retry with another date", () => {
  const r = call("age_confirm", "u4", { dob: yearsAgo(16) });
  assert.strictEqual(r.adult, false);
  assert.ok(r.blocked_until > Date.now() + 29 * 24 * 3600 * 1000);
  assert.strictEqual(store["account/u4/gate"].value.dob, undefined, "a minor's birth date is not stored");
  assert.throws(() => call("age_confirm", "u4", { dob: "1990-01-01" }), /adults/);
  assert.ok(call("account_status", "u4").blocked_until > Date.now());
});
test("an adult's date of birth can't be changed", () => {
  call("age_confirm", "u5", { dob: "1995-06-15" });
  assert.throws(() => call("age_confirm", "u5", { dob: "1990-01-01" }), /can't be changed/);
  assert.strictEqual(store["account/u5/gate"].value.permissionRead, undefined);
  assert.strictEqual(store["account/u5/gate"].permissionRead, 0, "only the server can read it");
});
test("consent needs all three current documents; optional ones are separate", () => {
  const v = call("account_status", "u5").versions;
  assert.throws(() => call("consent_set", "u5", { terms: v.terms, privacy: v.privacy }), /accept/);
  assert.throws(() => call("consent_set", "u5", { terms: "old", privacy: v.privacy, guidelines: v.guidelines }), /accept/);
  call("consent_set", "u5", { terms: v.terms, privacy: v.privacy, guidelines: v.guidelines, analytics: true });
  const s = call("account_status", "u5");
  assert.strictEqual(s.consent_ok, true);
  assert.deepStrictEqual(s.optional, { analytics: true, marketing: false });
  assert.ok(store["account/u5/gate"].value.consent.terms.at > 0, "consent time stored");
  assert.ok(sandbox.accountReady(nk, "u5"));
});
test("consent without age is not ready", () => {
  const v = call("account_status", "u6").versions;
  call("consent_set", "u6", { terms: v.terms, privacy: v.privacy, guidelines: v.guidelines });
  assert.ok(!sandbox.accountReady(nk, "u6"));
});

console.log(`ACCOUNT TESTS done (${passed})`);
