// B-28: data retention clean-up: old chats, read notifications, expired requests and invites, ended dates, old
// analytics, stale servers; batches with a cursor; safety records untouched.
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
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);

// Like Nakama: storageList with no owner lists everyone's objects in the collection, page by page.
nk.storageList = (owner, collection, limit, cursor) => {
  const keys = Object.keys(store).filter((key) => key.split("/")[0] === collection && (!owner || key.split("/")[1] === owner)).sort();
  const start = cursor ? Number(cursor) : 0;
  const page = keys.slice(start, start + (limit || 100));
  return { objects: page.map((key) => ({ collection, userId: key.split("/")[1], key: key.split("/").slice(2).join("/"),
    version: store[key].version, value: goValue(store[key].value) })),
    cursor: start + page.length < keys.length ? String(start + page.length) : "" };
};
const _del = nk.storageDelete;
nk.storageDelete = (keys) => {
  for (const x of keys) if (x.version && store[k(x)] && store[k(x)].version !== x.version) throw new Error("version check failed");
  _del(keys);
};
let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const DAY = 24 * 60 * 60 * 1000;
const NOW = sandbox.__now;
const put = (coll, owner, key, value) => nk.storageWrite([{ collection: coll, key, userId: owner, value, permissionRead: 0, permissionWrite: 0 }]);
const get = (coll, owner, key) => (store[coll + "/" + owner + "/" + key] ? clone(store[coll + "/" + owner + "/" + key].value) : undefined);
const runAll = (pages) => {
  let r = { step: "", cursor: "" };
  const totals = { checked: 0, changed: 0, deleted: 0, calls: 0 };
  do {
    r = call("maintenance_run", ADMIN, { step: r.step, cursor: r.cursor, pages });
    totals.checked += r.checked; totals.changed += r.changed; totals.deleted += r.deleted; totals.calls++;
  } while (!r.done && totals.calls < 500);
  return totals;
};

// A world with old and fresh data.
put("social", A, "notifications", { items: [
  { id: "n1", type: "message", at: NOW - 40 * DAY, read: true }, { id: "n2", type: "message", at: NOW - 40 * DAY, read: false },
  { id: "n3", type: "vouch_received", at: NOW - 2 * DAY, read: true }] });
put("social", A, "requests_in", { items: [{ id: "r1", from: B, at: NOW - 5 * DAY }, { id: "r2", from: B, at: NOW - 1000 }] });
put("social", A, "requests_out", { items: [{ id: "r3", to: B, at: NOW - 40 * DAY, endsAt: NOW - 37 * DAY, coolUntil: NOW - 7 * DAY },
  { id: "r4", to: B, at: NOW - 5 * DAY, endsAt: NOW - 2 * DAY, coolUntil: NOW + 28 * DAY }] });
put("social", A, "date_invites", { items: [{ id: "d1", from: B, sent: NOW - 2 * DAY }, { id: "d2", from: B, sent: NOW - 1000 }] });
put("social", A, "limits", { chat: [NOW - 3 * DAY, NOW - 1000], vouch: [NOW - 5 * DAY] });
put("social", A, "profile", { username: "keepme", joinedAt: 1 });
put("chat", SYS, "pair_old", { msgs: [{ id: "m1", from: A, text: "hi", at: NOW - 200 * DAY }] });
put("chat", SYS, "pair_mixed", { msgs: [{ id: "m2", from: A, text: "old", at: NOW - 190 * DAY }, { id: "m3", from: B, text: "new", at: NOW - DAY }] });
put("dates", SYS, "date-old", { id: "date-old", a: A, b: B, status: "ended", endedAt: NOW - 10 * DAY, at: NOW - 11 * DAY });
put("dates", SYS, "date-new", { id: "date-new", a: A, b: B, status: "scheduled", at: NOW + DAY });
put("social", A, "dates", { ids: ["date-old", "date-new"] });
put("social", B, "dates", { ids: ["date-old", "date-new"] });
put("analytics", SYS, "day_2025-01-01_0", { counts: { app_open: 3 } });
put("analytics", SYS, "day_2026-11-30_0", { counts: { app_open: 9 } });
put("game_servers", SYS, "gs-old", { id: "gs-old", lastSeen: NOW - 2 * DAY });
put("game_servers", SYS, "gs-live", { id: "gs-live", lastSeen: NOW - 5000 });
put("reports", SYS, "rep-1", { at: NOW - 400 * DAY, category: "harassment" });
put("mod_audit", SYS, "aud-1", { at: NOW - 400 * DAY, action: "ban" });
put("grievances", SYS, "AHG-2025-000001", { created_at: NOW - 400 * DAY });
for (let i = 0; i < 250; i++) put("social", u(1000 + i), "notifications", { items: [{ id: "x", at: NOW - 60 * DAY, read: true }] });

test("admins only", () => {
  assert.throws(() => call("maintenance_run", A, {}), /Not allowed/);
});

test("runs in small batches with a cursor until done; every page is bounded", () => {
  const r = call("maintenance_run", ADMIN, { pages: 1 });
  assert.strictEqual(r.done, false);
  assert.ok(r.checked <= 100);
  const totals = runAll(2);
  assert.ok(totals.calls > 2, "several calls");
});

test("old personal data is gone, fresh data stays", () => {
  assert.deepStrictEqual(get("social", A, "notifications").items.map((n) => n.id), ["n3"], "30 days");
  assert.deepStrictEqual(get("social", A, "requests_in").items.map((r) => r.id), ["r2"]);
  assert.deepStrictEqual(get("social", A, "requests_out").items.map((r) => r.id), ["r4"], "kept while its cooldown runs");
  assert.deepStrictEqual(get("social", A, "date_invites").items.map((d) => d.id), ["d2"]);
  assert.deepStrictEqual(get("social", A, "limits"), { chat: [NOW - 1000] });
  assert.strictEqual(get("social", A, "profile").username, "keepme");
  assert.strictEqual(get("social", u(1100), "notifications").items.length, 0);
});

test("chats older than 180 days go; an empty chat is deleted", () => {
  assert.strictEqual(get("chat", SYS, "pair_old"), undefined);
  assert.deepStrictEqual(get("chat", SYS, "pair_mixed").msgs.map((m) => m.id), ["m3"]);
});

test("ended dates go from storage and both lists; upcoming ones stay", () => {
  assert.strictEqual(get("dates", SYS, "date-old"), undefined);
  assert.ok(get("dates", SYS, "date-new"));
  assert.deepStrictEqual(get("social", A, "dates").ids, ["date-new"]);
  assert.deepStrictEqual(get("social", B, "dates").ids, ["date-new"]);
});

test("old analytics totals and stale game servers go", () => {
  assert.strictEqual(get("analytics", SYS, "day_2025-01-01_0"), undefined);
  assert.ok(get("analytics", SYS, "day_2026-11-30_0"));
  assert.strictEqual(get("game_servers", SYS, "gs-old"), undefined);
  assert.ok(get("game_servers", SYS, "gs-live"));
});

test("safety records are never touched here", () => {
  assert.ok(get("reports", SYS, "rep-1") && get("mod_audit", SYS, "aud-1") && get("grievances", SYS, "AHG-2025-000001"));
});

test("running it again changes nothing, and it's audited", () => {
  const again = runAll(20);
  assert.strictEqual(again.changed + again.deleted, 0);
  const audit = Object.keys(store).filter((key) => key.indexOf("mod_audit/") === 0).map((key) => store[key].value.action);
  assert.ok(audit.indexOf("maintenance_run") >= 0);
});

test("the chat period is tunable within limits", () => {
  const rules = (values) => clone(sandbox.socRetentionRules(values));
  assert.strictEqual(rules({ retention: { chat_days: 90 } }).chatMs, 90 * DAY);
  assert.strictEqual(rules({ retention: { chat_days: 1 } }).chatMs, 30 * DAY, "never below 30 days");
  assert.strictEqual(rules({}).analyticsMs, 400 * DAY);
});

test("H-5: the server's own cron (http key, no user) can run it to the end; players still can't", () => {
  put("social", A, "notifications", { items: [{ id: "old", type: "message", at: NOW - 400 * DAY }] });
  const server = { env: {}, node: "t" };                            // http key: no userId in the context
  let r = { step: "", cursor: "" };
  let calls = 0;
  do {
    r = JSON.parse(rpc.maintenance_run(server, logger, nk, JSON.stringify({ step: r.step, cursor: r.cursor, pages: 20 })));
    calls++;
  } while (!r.done && calls < 500);
  assert.ok(r.done, "loops over step/cursor until done");
  assert.deepStrictEqual(get("social", A, "notifications").items, [], "old notification removed");
  const audit = Object.keys(store).filter((key) => key.indexOf("mod_audit/") === 0).map((key) => store[key].value);
  assert.ok(audit.some((a) => a.action === "maintenance_run" && a.by === "cron"), "audited as the cron");
  assert.throws(() => call("maintenance_run", A, {}), /Not allowed/);
});

console.log("SOCIAL RETENTION TESTS done (" + passed + ")");
