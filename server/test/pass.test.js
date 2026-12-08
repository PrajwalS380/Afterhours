// PRG-005 (D-1077): Night Pass — free + premium tracks, cosmetic only, visible upfront, premium not on sale, season settle.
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
const wallets = {};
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
  storageList: (userId, collection) => ({ objects: Object.keys(store).filter((key) => key.indexOf(collection + "/" + userId + "/") === 0).map((key) => ({ value: clone(store[key].value), version: store[key].version })) }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  accountGetId: (id) => ({ wallet: JSON.stringify(wallets[id] || {}) }),
  walletUpdate: (id, changes) => { const w = wallets[id] = wallets[id] || {}; for (const c in changes) { if ((w[c] || 0) + changes[c] < 0) throw new Error("neg"); w[c] = (w[c] || 0) + changes[c]; } },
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
const A = "efefefef-9999-9999-9999-000000000001";
const ENV = {};
const as = (uid) => ({ env: ENV, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const put = (uid, key, value, collection) => nk.storageWrite([{ collection: collection || "social", key, userId: uid, value, permissionRead: 1, permissionWrite: 0 }]);
const get = (uid, key) => (nk.storageRead([{ collection: "social", key, userId: uid }])[0] || { value: {} }).value;
const DAY = 86400000;
const setSeason = (id) => put(SYS, "config", { values: { season: { id, name: id.toUpperCase(), start: sandbox.__now - DAY, end: sandbox.__now + 60 * DAY } } }, "liveops");

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("no season: the track is visible but nothing unlocks", () => {
  const p = call("pass_get", A);
  assert.strictEqual(p.season, null);
  assert.strictEqual(p.free.length, 30);
  assert.ok(p.premium_track.length >= 10 && p.premium_track.every((r) => r.reward.kind === "item"), "premium track visible upfront (AC3)");
  assert.throws(() => call("pass_claim", A, { tier: 1 }), /next season/);
});

test("every reward is cosmetic (AC2) and the premium track isn't for sale (AC4)", () => {
  const p = call("pass_get", A);
  for (const r of p.free.concat(p.premium_track)) {
    assert.ok(r.reward.kind === "coins" ? r.reward.coins <= 100 : sandbox.passItemIsCosmetic(sandbox.PASS_ITEMS[r.reward.item]), JSON.stringify(r));
  }
  for (const id in sandbox.PASS_ITEMS) assert.ok(sandbox.passItemIsCosmetic(sandbox.PASS_ITEMS[id]), id);
  assert.ok(!sandbox.passItemIsCosmetic({ id: "x", type: "outfit", name: "X", armour: 10 }), "a stat field is refused");
  assert.ok(!sandbox.passItemIsCosmetic({ id: "x", type: "xp_boost", name: "X" }), "a non-cosmetic type is refused");
  assert.strictEqual(p.premium_on_sale, false);
  assert.ok(!Object.keys(rpc).some((k) => /pass_(buy|purchase|gift|trade)/.test(k)), "no way to buy, gift or trade a pass");
});

test("season XP unlocks tiers; claim free rewards once (AC1)", () => {
  setSeason("s1");
  put(A, "progress", { xp: 9000, season: "s1", season_xp: 5400 });
  const p = call("pass_get", A);
  assert.deepStrictEqual([p.season.id, p.tier, p.xp], ["s1", 5, 5400]);
  assert.ok(p.free[4].unlocked && !p.free[5].unlocked);
  assert.throws(() => call("pass_claim", A, { tier: 6 }), /Reach that tier/);
  const c = call("pass_claim", A, { tier: 1 });
  assert.strictEqual(c.balance, 20, "20 coins");
  assert.throws(() => call("pass_claim", A, { tier: 1 }), /Already claimed/);
  call("pass_claim", A, { tier: 5 });
  assert.ok(get(A, "cosmetics").owned.indexOf("np_frame_streetlight") >= 0, "tier 5's frame is yours");
  assert.throws(() => call("pass_claim", A, { tier: 1, track: "premium" }), /isn't on sale yet/);
});

test("season ends: unclaimed free rewards you unlocked are given automatically", () => {
  // the first match of season 2 moves season 1's XP to last_season (socSeasonOnMatch)
  const v = { season: "s1", season_xp: 5400, mmr: 1000 };
  sandbox.socSeasonOnMatch(v, { id: "s2" }, 100);
  assert.deepStrictEqual(JSON.parse(JSON.stringify(v.last_season)), { id: "s1", xp: 5400 });
  setSeason("s2");
  put(A, "progress", Object.assign({ xp: 9100 }, v));
  const before = JSON.parse(JSON.stringify(wallets[A]));
  const p = call("pass_get", A);
  assert.deepStrictEqual(p.granted.map((g) => g.tier), [2, 3, 4], "tiers 2–4 were unlocked but not claimed");
  assert.strictEqual(wallets[A].after_coins - before.after_coins, 20 + 40 + 20);
  assert.strictEqual(call("pass_get", A).granted.length, 0, "only once");
  assert.deepStrictEqual([p.season.id, p.tier], ["s2", 0], "a fresh track for the new season");
});

console.log("PASS TESTS done (" + passed + ")");
