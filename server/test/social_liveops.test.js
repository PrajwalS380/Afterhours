// B-10: analytics (consent, whitelist, daily counters), remote config with versions/rollback, feature flags.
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
const [ADMIN, A, B] = [1, 2, 3].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const track = (uid, events) => call("track", uid, { events });
const day = () => call("analytics_day", ADMIN, { day: "2026-12-01" });
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

// Analytics consent is the optional tick on the consent screen (account.ts): gate.consent.analytics.
const consent = (uid, analytics) => {
  const versions = vm.runInContext("CONSENT_VERSIONS", sandbox);
  const c = { analytics };
  for (const d in versions) c[d] = { version: versions[d], at: 1 };
  nk.storageWrite([{ collection: "account", key: "gate", userId: uid, value: { adult: true, consent: c }, permissionRead: 0, permissionWrite: 0 }]);
};

test("without analytics consent nothing is stored (the default is off)", () => {
  assert.deepStrictEqual(track(A, [{ name: "app_open" }]), { ok: true, stored: 0, dropped: 1 });
  assert.strictEqual(Object.keys(store).filter((key) => key.indexOf("analytics/") === 0).length, 0);
});

test("with consent, only whitelisted events and values are counted", () => {
  consent(A, true);
  consent(B, true);
  const r = track(A, [
    { name: "app_open" },
    { name: "match_end", props: { mode: "last_call", placement: 2, extracted: true } },
    { name: "match_end", props: { mode: "last_call", placement: 2, extracted: true } },
    { name: "tutorial_step", props: { step: 3 } },
    { name: "chat_message", props: { text: "hi" } },                  // not an event we track
    { name: "match_end", props: { mode: "last_call", player: "Ravi" } }, // field not allowed
    { name: "tutorial_step", props: { step: 3.5 } },                  // not a whole number
    { name: "tutorial_step", props: { step: 99 } },                   // out of range
    { name: "quality_tier", props: { tier: "ultra" } },               // not a choice
    "garbage", null,
  ]);
  assert.deepStrictEqual(r, { ok: true, stored: 4, dropped: 7 });
  track(B, [{ name: "app_open" }, { name: "match_end", props: { placement: 2, extracted: "true", mode: "last_call" } }]);
  const d = day();
  assert.strictEqual(d.active, 2, "two players active today");
  assert.deepStrictEqual(d.counts, { app_open: 2, "match_end|extracted=true|mode=last_call|placement=2": 3, "tutorial_step|step=3": 1 });
});

test("counters hold no names, ids or text; active players are counted once a day", () => {
  const all = JSON.stringify(Object.keys(store).filter((key) => key.indexOf("analytics/") === 0).map((key) => store[key].value));
  assert.ok(all.indexOf("cdcdcdcd") < 0 && all.indexOf("Ravi") < 0 && all.indexOf("hi") < 0);
  track(A, [{ name: "app_open" }]);
  assert.strictEqual(day().active, 2);
  later(24 * 60 * 60 * 1000);
  track(A, [{ name: "app_open" }]);
  assert.strictEqual(call("analytics_day", ADMIN, { day: "2026-12-02" }).active, 1);
});

test("batches are capped at 50 events and calls are rate-limited", () => {
  const many = new Array(80).fill({ name: "store_view" });
  assert.deepStrictEqual(track(B, many), { ok: true, stored: 50, dropped: 30 });
  assert.throws(() => call("track", B, {}), /No events/);
  for (let i = 0; i < 59; i++) track(B, [{ name: "store_view" }]);   // 60 calls this hour with the one above
  assert.throws(() => track(B, [{ name: "store_view" }]), /Too many analytics calls/);
});

test("analytics_day and config changes are for admins only", () => {
  for (const name of ["analytics_day", "config_set", "config_rollback"]) {
    assert.throws(() => call(name, A, {}), /Not allowed/, name);
  }
  assert.throws(() => call("analytics_day", ADMIN, { day: "yesterday" }), /Use a day/);
});

test("remote config: versions, history and rollback", () => {
  assert.deepStrictEqual(call("config_get", A), { version: 0, values: {}, flags: {} });
  assert.deepStrictEqual(call("config_set", ADMIN, { values: { bounty_every_s: 90, motd: "Rain tonight" } }), { ok: true, version: 1 });
  call("config_set", ADMIN, { values: { bounty_every_s: 60, motd: "Storm" } });
  assert.deepStrictEqual(call("config_get", A).values, { bounty_every_s: 60, motd: "Storm" });
  assert.deepStrictEqual(call("config_rollback", ADMIN, { version: 1 }), { ok: true, version: 3 });
  assert.deepStrictEqual(call("config_get", A), { version: 3, values: { bounty_every_s: 90, motd: "Rain tonight" }, flags: {} });
  assert.throws(() => call("config_rollback", ADMIN, { version: 99 }), /isn't kept/);
  assert.throws(() => call("config_set", ADMIN, { values: [1, 2] }), /must be objects/);
  assert.throws(() => call("config_set", ADMIN, { values: { big: "x".repeat(20001) } }), /too big/);
  for (let i = 0; i < 12; i++) call("config_set", ADMIN, { values: { i } });
  assert.strictEqual(store["liveops/" + SYS + "/config"].value.history.length, 10, "the last 10 versions are kept");
  assert.ok(JSON.stringify(logs).indexOf("cdcdcdcd") < 0, "no ids in logs");
});

test("feature flags: kill switch, named users, percentage rollout (stable per player)", () => {
  call("config_set", ADMIN, { flags: {
    dates: { enabled: true, percent: 100 },
    calls: { enabled: true, kill: true, users: [A] },
    new_hud: { enabled: false, users: [B] },
    half: { enabled: true, percent: 50 },
  } });
  const fa = call("config_get", A).flags;
  assert.strictEqual(fa.dates, true);
  assert.strictEqual(fa.calls, false, "the kill switch wins even for listed users");
  assert.strictEqual(fa.new_hud, false);
  assert.strictEqual(call("config_get", B).flags.new_hud, true, "named testers get it early");
  const flagsJson = JSON.stringify(call("config_get", A));
  assert.ok(flagsJson.indexOf("percent") < 0 && flagsJson.indexOf(B) < 0, "no percentages or other players' ids");
  // 50 % of 1,000 players, and the same answer every time for each player.
  let on = 0;
  for (let i = 0; i < 1000; i++) {
    const id = "eeeeeeee-0000-0000-0000-" + String(i).padStart(12, "0");
    const first = sandbox.socFlagOn({ enabled: true, percent: 50 }, "half", id);
    assert.strictEqual(sandbox.socFlagOn({ enabled: true, percent: 50 }, "half", id), first);
    if (first) on++;
  }
  assert.ok(on > 450 && on < 550, String(on));
  assert.strictEqual(sandbox.socFeatureOn(nk, A, "dates"), true);
  assert.strictEqual(sandbox.socFeatureOn(nk, A, "unknown"), false);
  assert.throws(() => call("config_set", ADMIN, { flags: { "Bad Name": {} } }), /Bad flag/);
  assert.throws(() => call("config_set", ADMIN, { flags: { x: { percent: 150 } } }), /Bad percent/);
  assert.throws(() => call("config_set", ADMIN, { flags: { x: { users: ["bob"] } } }), /Bad user list/);
});

test("the shard hash is the standard FNV-1a", () => {
  assert.strictEqual(sandbox.socHash("hello", 4294967296), 1335831723);
  assert.strictEqual(sandbox.socHash("", 4294967296), 2166136261);
});

console.log(`SOCIAL LIVEOPS TESTS done (${passed})`);
