// B-38: chat spam and broadcast detection: slow down and report to moderators, never auto-ban.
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
const [ADMIN, A, B, C] = [1, 2, 3, 4].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
nk.uuidv4 = () => require("crypto").randomUUID();
const E = u(50);
const friends = Array.from({ length: 12 }, (_, i) => u(300 + i));
const link = (a, b) => nk.storageWrite([
  { collection: "social", key: "connections", userId: a, value: { ids: (clone((store["social/" + a + "/connections"] || {}).value || {}).ids || []).concat([b]) } },
  { collection: "social", key: "connections", userId: b, value: { ids: (clone((store["social/" + b + "/connections"] || {}).value || {}).ids || []).concat([a]) } }]);
friends.forEach((f) => { link(A, f); link(C, f); });
const send = (from, to, text) => call("chat_send", from, { to, text });
const reports = () => Object.keys(store).filter((k) => k.indexOf("reports/") === 0).map((k) => clone(store[k].value)).filter((r) => r.category === "spam");
const MIN = 60 * 1000;
// Old accounts, so only the signal under test fires.
[A, C].forEach((id) => nk.storageWrite([{ collection: "social", key: "profile", userId: id, value: { username: "spam" + id.slice(-2), joinedAt: sandbox.__now - 30 * 24 * 60 * MIN } }]));

test("fingerprints ignore case, spacing, punctuation and emoji; links and numbers are spotted", () => {
  assert.strictEqual(sandbox.socSpamFingerprint("Hey!! Check THIS out 😊"), sandbox.socSpamFingerprint("hey check this out"));
  assert.ok(sandbox.socHasLinkOrNumber("join www.example.com"));
  assert.ok(sandbox.socHasLinkOrNumber("call 98765 43210"));
  assert.ok(sandbox.socHasLinkOrNumber("t.me/somegroup"));
  assert.ok(!sandbox.socHasLinkOrNumber("gg, good game at 9pm"));
});

test("normal chatting with a few friends is fine", () => {
  send(A, friends[0], "good game!");
  send(A, friends[1], "good game!");
  send(A, friends[2], "see you tonight");
  assert.strictEqual(reports().length, 0);
});

test("the same text to 5 people: slowed down and reported once, never banned", () => {
  for (let i = 0; i < 6; i++) { later(5000); send(A, friends[i], "Good game!!"); }
  assert.strictEqual(reports().length, 0, "a short everyday line to many people is fine");
  for (let i = 3; i < 6; i++) { later(5000); send(A, friends[i], "Join my crew for free coins tonight!!"); }
  later(5000); send(A, friends[0], "join my crew for FREE coins tonight");
  later(5000); send(A, friends[1], "Join my crew for free coins tonight");
  assert.strictEqual(reports().length, 1, "the 5th person");
  assert.deepStrictEqual([reports()[0].target, reports()[0].note], [A, "Automatic: chat broadcast"]);
  later(5000);
  assert.throws(() => send(A, friends[6], "hi"), /Slow down a little/);
  later(MIN);
  assert.ok(send(A, friends[6], "hi").ok, "one message a minute still goes through");
  assert.throws(() => send(A, friends[7], "hi"), /Slow down/);
  later(MIN);
  for (let i = 0; i < 5; i++) { later(MIN); send(A, friends[8], "Join my crew for free coins tonight " + i); }
  assert.strictEqual(reports().length, 1, "one report a day");
  assert.ok(!Object.keys(store).some((k) => /\/bans$/.test(k) && JSON.stringify(store[k].value).indexOf(A) >= 0));
  later(61 * MIN);
  send(A, friends[9], "back to normal");
  send(A, friends[9], "really");
});

test("links or numbers to 3 people", () => {
  send(C, friends[0], "check www.cheap-coins.xyz");
  send(C, friends[1], "join t.me/freecoins now");
  send(C, friends[2], "call me 98765 43210");
  assert.strictEqual(reports().filter((r) => r.target === C).length, 1);
  assert.ok(reports().filter((r) => r.target === C)[0].note.indexOf("link_number") >= 0);
});

test("a brand-new account writing to 8 different people", () => {
  nk.storageWrite([{ collection: "social", key: "profile", userId: E, value: { username: "newbie", joinedAt: sandbox.__now } }]);
  friends.forEach((f) => link(E, f));
  for (let i = 0; i < 8; i++) { later(10000); send(E, friends[i], "hello " + "abcdefgh"[i] + " nice to meet you " + i); }
  assert.ok(reports().some((r) => r.target === E && r.note.indexOf("new_account") >= 0));
});

test("speed: 1,000 checks stay fast", () => {
  const t0 = Date.now === undefined ? 0 : process.hrtime.bigint();
  for (let i = 0; i < 1000; i++) sandbox.socSpamFingerprint("message number " + i + " with some text www.x.com");
  const ms = Number(process.hrtime.bigint() - t0) / 1e6;
  assert.ok(ms < 200, ms + " ms");
});

test("fuzz: junk text never crashes the checks", () => {
  const junk = ["", " ", "a".repeat(100000), "\u0000\u0001", "😊".repeat(500), "http://" + "x".repeat(5000), "١٢٣٤٥٦٧٨٩٠١٢", null, undefined, 42, {}];
  for (const j of junk) { sandbox.socSpamFingerprint(j); sandbox.socHasLinkOrNumber(String(j)); }
});

test("only real mobile numbers count as contact details (clue codes and scores don't)", () => {
  const has = (t) => sandbox.socHasLinkOrNumber(t);
  assert.deepStrictEqual(["98765 43210", "+91 98765-43210", "call 09876543210", "my no 7012345678"].map(has), [true, true, true, true]);
  assert.deepStrictEqual(["clue code 3172 9981 04", "score 1234567890", "12345 67890", "we won 15 - 3 tonight", "5123456789"].map(has), [false, false, false, false, false]);
});

console.log("SOCIAL SPAM TESTS done (" + passed + ")");
