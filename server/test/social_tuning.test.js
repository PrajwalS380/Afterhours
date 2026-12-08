// D-127 (Lead round-2 answers): XP, level curve, Trust Level numbers, date cards, prices and match coins are tunable in
// remote config, always checked and clamped; admins can also come from the AH_ADMIN_IDS runtime variable.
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
  accountGetId: () => ({ wallet: {} }),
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
const [ADMIN, A, B] = [1, 2, 3].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const setValues = (values) => call("config_set", ADMIN, { values });
const tuning = () => sandbox.socTuning(nk);

test("with no config every default stays as it was", () => {
  const t = tuning();
  assert.deepStrictEqual(clone(t), {});
  assert.deepStrictEqual(clone(sandbox.socXpTable(t)), clone(vm.runInContext("XP_TABLE", sandbox)));
  assert.deepStrictEqual(clone(sandbox.socXpCurve(t)), { first: 400, step: 150 });
  assert.strictEqual(sandbox.socLevelFromXp(399).level, 1);
  assert.strictEqual(sandbox.socLevelFromXp(400).level, 2);
  assert.deepStrictEqual(clone(sandbox.socTrustLevels(t)[2]), { days: 7, matches: 10, vouchers: 3, verified: false });
  assert.deepStrictEqual(clone(sandbox.socTrustGates(t)), { message_strangers: 2, dates: 2, real_video: 3, share_numbers: 5 });
  assert.deepStrictEqual(clone(sandbox.socMatchCoinTable(t)), { play: 10, extract: 15, first: 10, second: 5, day: 150 });
  assert.deepStrictEqual(clone(sandbox.socDateCardsOff(t)), []);
});

test("XP values and the level curve come from remote config, clamped", () => {
  setValues({ xp: { revive: 80, extracted: 9999, played: -5, down: "x" }, xp_level: { first: 200, step: 50 } });
  const x = sandbox.socXpTable(tuning());
  assert.strictEqual(x.revive, 80);
  assert.strictEqual(x.extracted, 500, "clamped to 500");
  assert.strictEqual(x.played, 0, "never negative");
  assert.strictEqual(x.down, 10, "garbage keeps the default");
  const curve = sandbox.socXpCurve(tuning());
  assert.strictEqual(sandbox.socLevelFromXp(200, curve).level, 2);
  assert.strictEqual(sandbox.socLevelFromXp(449, curve).level, 2);
  assert.strictEqual(sandbox.socLevelFromXp(450, curve).level, 3);
  const r = { user_id: A, team: 0, placement: 1, extracted: true, eliminations: 0, downs: 0, revives: 2, cash: 0, alive_s: 0 };
  assert.strictEqual(sandbox.socMatchXp(r, 6, [], x).revives, 160);
  setValues({ xp_level: { first: 0, step: -1 } });
  assert.deepStrictEqual(clone(sandbox.socXpCurve(tuning())), { first: 50, step: 0 }, "a broken curve can't make levels free");
});

test("Trust Level numbers can be lowered for the beta; never below the level under them; selfie stays required", () => {
  setValues({ trust_levels: { 2: { days: 2, matches: 3, vouchers: 1 }, 3: { days: 0, matches: 0, vouchers: 0 }, 4: { verified: false } },
    trust_gates: { dates: 1, message_strangers: 9, share_numbers: 1, real_video: 1 } });
  const levels = sandbox.socTrustLevels(tuning());
  assert.deepStrictEqual(clone(levels[2]), { days: 2, matches: 3, vouchers: 1, verified: false });
  assert.deepStrictEqual(clone(levels[3]), { days: 2, matches: 3, vouchers: 1, verified: false }, "never easier than Level 2");
  assert.strictEqual(levels[4].verified, true, "selfie verification can't be switched off by config");
  assert.strictEqual(levels[5].verified, true);
  const gates = sandbox.socTrustGates(tuning());
  assert.deepStrictEqual(clone(gates), { message_strangers: 5, dates: 1, real_video: 3, share_numbers: 5 },
    "only dates / message_strangers are tunable (1…5); numbers and video stay fixed");
  // A real player: joined 2 days ago, 3 matches, 1 vouch → Level 2 with the beta numbers.
  nk.storageWrite([{ collection: "social", key: "profile", userId: B, value: { joinedAt: sandbox.__now - 2 * 86400000 } },
    { collection: "social", key: "progress", userId: B, value: { matches: 3 } },
    { collection: "social", key: "vouches", userId: B, value: { by: { teamwork: [A] } } }]);
  assert.strictEqual(sandbox.socTrustLevel(nk, B), 3, "Level 3 was set to zero, so it's raised to Level 2's numbers");
  setValues({ trust_levels: { 2: { days: 2, matches: 3, vouchers: 1 } }, trust_gates: { dates: 1 } });
  assert.strictEqual(sandbox.socTrustLevel(nk, B), 2);
  const t = call("trust_get", B);
  assert.strictEqual(t.gates.dates, true);
  setValues({});
  assert.strictEqual(sandbox.socTrustLevel(nk, B), 1, "back to the default numbers");
});

test("a date card can be switched off without a deploy", () => {
  const cards = vm.runInContext("DATE_CARDS", sandbox);
  const first = cards.filter((c) => Number(c[1]) === 1)[0][0];
  nk.storageWrite([{ collection: "dates", key: "d1", userId: SYS, value: { id: "d1", a: A, b: B, status: "accepted" } }]);
  const before = call("date_prompts", A, { date_id: "d1" }).cards.map((c) => c.id);
  assert.ok(before.indexOf(first) >= 0);
  setValues({ date_cards_off: [first, 42, null] });
  const after = call("date_prompts", A, { date_id: "d1" }).cards.map((c) => c.id);
  assert.ok(after.indexOf(first) < 0);
  assert.strictEqual(after.length, before.length - 1);
});

test("store prices and coins per match are tunable; the cosmetic guard and the daily cap stay", () => {
  setValues({ prices: { emote_slow_clap: 40, outfit_harbour_hoodie: -3, acc_round_glasses: "free" }, match_coins: { play: 500, extract: 0 } });
  const items = call("store_list", A).items;
  const price = (id) => items.filter((i) => i.id === id)[0].price;
  assert.strictEqual(price("emote_slow_clap"), 40);
  assert.strictEqual(price("outfit_harbour_hoodie"), 1, "never free or negative");
  assert.strictEqual(price("acc_round_glasses"), 80, "garbage keeps the default");
  items.forEach((it) => assert.deepStrictEqual(Object.keys(it).sort(), ["id", "name", "price", "type"]));
  assert.deepStrictEqual(clone(sandbox.socMatchCoinTable(tuning())), { play: 100, extract: 0, first: 10, second: 5, day: 150 });
  assert.strictEqual(vm.runInContext("MATCH_COINS_PER_DAY", sandbox), 150);
});

test("AH_ADMIN_IDS makes the listed players admins; nobody else, and garbage is ignored", () => {
  const X = u(9);
  const asEnv = (uid, ids) => ({ env: { AH_ADMIN_IDS: ids }, node: "t", userId: uid });
  const set = (uid, ids) => JSON.parse(rpc.config_set(asEnv(uid, ids), logger, nk, JSON.stringify({ values: { motd: "hi" } })));
  assert.throws(() => call("config_set", X, { values: {} }), /Not allowed/);
  assert.strictEqual(set(X, " " + X.toUpperCase() + " , not-an-id,").ok, true);
  assert.throws(() => set(A, X), /Not allowed/, "only the listed ids");
  assert.throws(() => set(A, ""), /Not allowed/);
  assert.throws(() => set(A, "*"), /Not allowed/, "no wildcards");
  assert.strictEqual(set(ADMIN, "").ok, true, "the storage list still works");
});

test("a broken config value never breaks a feature", () => {
  setValues({ xp: "lots", xp_level: [1, 2], trust_levels: null, trust_gates: 7, date_cards_off: "all", prices: [], match_coins: true });
  const t = tuning();
  assert.deepStrictEqual(clone(sandbox.socXpTable(t)), clone(vm.runInContext("XP_TABLE", sandbox)));
  assert.deepStrictEqual(clone(sandbox.socXpCurve(t)), { first: 400, step: 150 });
  assert.strictEqual(sandbox.socTrustLevels(t)[2].matches, 10);
  assert.strictEqual(sandbox.socTrustGates(t).dates, 2);
  assert.deepStrictEqual(clone(sandbox.socDateCardsOff(t)), []);
  assert.strictEqual(call("store_list", A).items.length, vm.runInContext("CATALOG", sandbox).length);
});

console.log("SOCIAL TUNING TESTS done (" + passed + ")");
