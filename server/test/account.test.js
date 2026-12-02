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
  storageRead: (keys) => keys.filter((k) => store[sk(k)]).map((k) => ({ key: k.key, value: JSON.parse(JSON.stringify(store[sk(k)].value)) })),
  storageWrite: (objs) => objs.forEach((o) => { store[sk(o)] = JSON.parse(JSON.stringify(o)); }),
  storageList: () => ({ objects: [] }),
  storageDelete: () => {},
  uuidv4: () => "x",
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest("hex"),
  base64UrlEncode: (x) => Buffer.from(String(x)).toString("base64url"),
  accountGetId: (uid) => ({ user: { userId: uid }, devices: (devicesOf[uid] || []).map((id) => ({ id: id })) }),
};
const devicesOf = {};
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
  ["", "1999-02-31", "02/04/1999", "1890-01-01", yearsAgo(-1)].forEach((dob, i) =>   // one account each: 3 tries a day
    assert.throws(() => call("age_confirm", "n" + i, { dob: dob }), /real date of birth/, dob));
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

test("D-202: an adult keeps only year and month of birth, plus the age rule", () => {
  call("age_confirm", "u7", { dob: "1994-03-21" });
  const g = store["account/u7/gate"].value;
  assert.strictEqual(g.birthYm, "1994-03");
  assert.strictEqual(g.dob, undefined, "never the day");
  assert.ok(g.ageRule && g.ageConfirmedAt > 0);
  assert.ok(sandbox.accountAgeOf(nk, "u7", Date.now()) >= 31);
  assert.strictEqual(sandbox.accountAgeOf(nk, "nobody", Date.now()), -1);
});
test("DR-005: an under-18 answer locks the phone, so a new account on it can't retry", () => {
  devicesOf.kid1 = ["phone-A"];
  devicesOf.kid2 = ["phone-A"];
  devicesOf.other = ["phone-B"];
  assert.strictEqual(call("age_confirm", "kid1", { dob: yearsAgo(15) }).adult, false);
  assert.ok(call("account_status", "kid2").blocked_until > Date.now(), "a fresh account on the same phone is told it's blocked");
  assert.throws(() => call("age_confirm", "kid2", { dob: "1990-01-01" }), /adults/);
  assert.strictEqual(call("age_confirm", "other", { dob: "1990-01-01" }).adult, true, "other phones are not affected");
  const locks = Object.keys(store).filter((k) => k.startsWith("device_locks/"));
  assert.ok(locks.length === 1 && !locks[0].includes("phone-A"), "only a keyed hash of the device is stored");
});
test("DR-005: at most 3 date answers per phone per day", () => {
  devicesOf.g1 = ["phone-C"];
  devicesOf.g2 = ["phone-C"];
  ["", "bad", "1999-02-31"].forEach((d) => assert.throws(() => call("age_confirm", "g1", { dob: d }), /real date/));
  assert.throws(() => call("age_confirm", "g1", { dob: "1990-01-01" }), /Too many tries/);
  assert.throws(() => call("age_confirm", "g2", { dob: "1990-01-01" }), /Too many tries/, "a new account on the same phone too");
});
test("SAF-016: every consent change is logged with versions and time", () => {
  const v = call("account_status", "u8").versions;
  call("consent_set", "u8", { terms: v.terms, privacy: v.privacy, guidelines: v.guidelines, marketing: true });
  call("consent_set", "u8", { terms: v.terms, privacy: v.privacy, guidelines: v.guidelines, marketing: false });
  const log = store["account/u8/gate"].value.consentLog;
  assert.strictEqual(log.length, 2);
  assert.strictEqual(log[0].marketing, true);
  assert.strictEqual(log[1].marketing, false);
  assert.strictEqual(log[1].terms, v.terms);
});

console.log(`ACCOUNT TESTS done (${passed})`);
