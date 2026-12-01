// B-12: Trust Level 0–5 from account age, matches, vouches, verification, upheld reports and bans; limits scale.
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
const SYS = "00000000-0000-0000-0000-000000000000";
const u = (i) => "efefefef-1212-1212-1212-" + String(i).padStart(12, "0");
const [MOD, A, B, C] = [1, 2, 3, 4].map(u);
const DAY = 24 * 60 * 60 * 1000;
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const level = (uid) => call("trust_get", uid).level;
const put = (uid, key, value) => nk.storageWrite([{ collection: "social", key, userId: uid, value, permissionRead: 0, permissionWrite: 0 }]);
const vouchers = (count) => ({ by: { clutch: Array.from({ length: count }, (_, i) => "11111111-0000-0000-0000-" + String(i).padStart(12, "0")) } });
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [MOD] }, permissionRead: 0, permissionWrite: 0 }]);
[MOD, A, B, C].forEach((id, i) => call("username_set", id, { name: "trusty" + i }));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("a brand-new player is Level 0 and is told how to go up", () => {
  assert.throws(() => rpc.trust_get({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/);
  const t = call("trust_get", A);
  assert.strictEqual(t.level, 0);
  assert.deepStrictEqual(t.next, { level: 1, needs: ["Be a member for 1 more day", "Play 3 more matches"] });
  assert.deepStrictEqual(t.gates, { message_strangers: false, dates: false, real_video: false, share_numbers: false });
});

test("levels 1–3 come from days, matches and different people's vouches", () => {
  later(DAY);
  put(A, "progress", { matches: 3 });
  assert.strictEqual(level(A), 1);
  later(6 * DAY);
  put(A, "progress", { matches: 10 });
  assert.strictEqual(level(A), 1, "needs 3 vouchers too");
  assert.deepStrictEqual(call("trust_get", A).next.needs, ["Get vouches from 3 more players"]);
  put(A, "vouches", vouchers(3));
  assert.strictEqual(level(A), 2);
  assert.deepStrictEqual(call("trust_get", A).gates, { message_strangers: true, dates: true, real_video: false, share_numbers: false });
  later(23 * DAY);
  put(A, "progress", { matches: 30 });
  put(A, "vouches", vouchers(10));
  assert.strictEqual(level(A), 3);
});

test("levels 4 and 5 need selfie verification (Stage 3), so nobody reaches them yet", () => {
  later(30 * DAY);
  put(A, "progress", { matches: 100 });
  put(A, "vouches", vouchers(40));
  assert.strictEqual(level(A), 3);
  assert.ok(call("trust_get", A).next.needs.indexOf("Verify with a selfie (coming soon)") >= 0);
  put(A, "verification", { selfie: true });
  assert.strictEqual(level(A), 5);
  assert.strictEqual(call("trust_get", A).next, null);
  assert.strictEqual(call("trust_get", A).gates.share_numbers, true);
});

test("an upheld report lowers the level by one for 90 days; a filed-but-rejected one doesn't", () => {
  call("report_player", B, { target: A, category: "harassment" });
  call("report_player", C, { target: A, category: "cheating" });
  const reports = call("mod_reports_list", MOD).reports;
  call("mod_report_resolve", MOD, { report_id: reports[1].id, outcome: "no_action" });
  assert.strictEqual(level(A), 5, "a rejected report changes nothing");
  call("mod_report_resolve", MOD, { report_id: reports[0].id, outcome: "action_taken" });
  assert.strictEqual(level(A), 4);
  call("mod_report_resolve", MOD, { report_id: reports[0].id, outcome: "action_taken" });
  assert.strictEqual(level(A), 4, "resolving the same report again doesn't count twice");
  later(91 * DAY);
  assert.strictEqual(level(A), 5);
});

test("while banned: at most Level 1; under review: Level 0", () => {
  const ban = call("mod_ban", MOD, { user: A, feature: "chat", days: 2, reason: "spam" }).ban_id;
  assert.strictEqual(level(A), 1);
  assert.ok(call("trust_get", A).next.needs.indexOf("Wait until your restriction ends") >= 0);
  later(3 * DAY);
  assert.strictEqual(level(A), 5, "back once the ban ends");
  assert.ok(ban);
  sandbox.socUnderageSignal(nk, A, "system", "r");
  assert.strictEqual(level(A), 0);
});

test("connection request limits grow with the level", () => {
  const limit = (uid) => sandbox.socLimit(nk, uid, "requests_per_day");
  assert.strictEqual(limit(C), 10, "Level 0: half of 20");
  later(DAY);
  put(C, "progress", { matches: 3 });
  assert.strictEqual(limit(C), 20);
  put(B, "progress", { matches: 100 });
  put(B, "vouches", vouchers(50));
  later(60 * DAY);
  assert.strictEqual(level(B), 3);
  assert.strictEqual(limit(B), 40, "Level 3: ×2");
  assert.strictEqual(sandbox.socLimit(nk, B, "pending_in"), 100, "the receiver's protection never grows");
});

test("contact details stay hidden until both are Level 5 and both agreed (B-13)", () => {
  put(B, "verification", { selfie: true });
  assert.strictEqual(level(B), 5);
  put(C, "verification", { selfie: true });
  assert.strictEqual(sandbox.socContactsAllowed(nk, B, C), false, "C isn't Level 5");
  assert.strictEqual(sandbox.socContactsAllowed(nk, B, A), false, "A is under review");
});

test("a player who hasn't passed the 18+ / terms gate is Level 0", () => {
  nk.storageWrite([{ collection: "account", key: "gate", userId: B, value: { adult: false }, permissionRead: 0, permissionWrite: 0 }]);
  const t = call("trust_get", B);
  assert.strictEqual(t.level, 0);
  assert.strictEqual(t.next.needs[0], "Confirm your age and accept the terms");
  delete store["account/" + B + "/gate"];
  assert.strictEqual(level(B), 5);
});

test("nobody else can see your Trust Level", () => {
  const p = call("profile_get", C, { user_id: B });
  assert.ok(Object.keys(p).every((key) => key.indexOf("trust") < 0));
  assert.strictEqual(p.level, 1, "the profile's level is the XP level placeholder, not the Trust Level 5");
});

console.log(`SOCIAL TRUST LEVEL TESTS done (${passed})`);
