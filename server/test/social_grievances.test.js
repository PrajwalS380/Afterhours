// B-23: grievance tracking (IT Rules 2021): reference numbers, deadlines by category, status for the player, admin view.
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
  accountGetId: () => ({ wallet: {} }),      // the export lists the purse too (LB-8)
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
const H = 60 * 60 * 1000;
const submit = (uid, body) => call("grievance_submit", uid, body);
const mine = (uid) => call("grievance_list", uid).grievances;
const adminList = (status) => call("mod_grievances_list", ADMIN, { status });
const update = (ref, status, reply, note) => call("mod_grievance_update", ADMIN, { ref, status, reply, note });

test("every complaint gets a reference number and an immediate acknowledgement", () => {
  const g = submit(A, { category: "account_action", text: "My chat ban was a mistake, please look again." });
  assert.strictEqual(g.ref, "AHG-2026-000001");
  assert.strictEqual(g.status, "acknowledged");
  assert.strictEqual(g.ack_at, g.created_at, "acknowledged at once (well within 24 hours)");
  assert.strictEqual(g.due_at - g.created_at, 15 * 24 * H);
  assert.strictEqual(submit(B, { category: "impersonation", text: "Someone is using my name and avatar." }).ref, "AHG-2026-000002");
});

test("deadlines follow the category", () => {
  const due = (category) => { const g = submit(B, { category, text: "Details of the problem here." }); return (g.due_at - g.created_at) / H; };
  assert.strictEqual(due("intimate_imagery"), 24);
  assert.strictEqual(due("child_safety"), 24);
  assert.strictEqual(due("unlawful_content"), 72);
  assert.strictEqual(due("privacy_data"), 360);
  assert.throws(() => submit(B, { category: "rant", text: "Details of the problem here." }), /Pick what/);
  assert.throws(() => submit(B, { category: "other", text: "short" }), /10 to 2,000/);
});

test("5 a day; signing in is enough (a restricted or gated player can still complain)", () => {
  assert.throws(() => submit(B, { category: "other", text: "Details of the problem here." }), /5 complaints today/);
  nk.storageWrite([{ collection: "account", key: "gate", userId: C, value: { adult: false } }]);
  nk.storageWrite([{ collection: "social", key: "bans", userId: C, value: { items: [{ id: "b", feature: "all", until: 0 }] } }]);
  assert.ok(submit(C, { category: "account_action", text: "Please review my account restriction." }).ref);
  assert.throws(() => rpc.grievance_submit({ env: {}, node: "t" }, logger, nk, "{}"));
});

test("players see only their own complaints, never others'", () => {
  assert.deepStrictEqual(mine(A).map((g) => g.ref), ["AHG-2026-000001"]);
  assert.deepStrictEqual(Object.keys(mine(A)[0]).sort(), ["ack_at", "category", "closed_at", "created_at", "due_at", "ref", "reply", "status"]);
  assert.strictEqual(mine(B).length, 5);
});

test("admins see open complaints earliest deadline first, with overdue ones flagged", () => {
  assert.throws(() => call("mod_grievances_list", A, {}), /Not allowed/);
  later(30 * H);
  const l = adminList();
  assert.strictEqual(l.grievances.length, 7);
  assert.ok(l.grievances[0].due_at <= l.grievances[1].due_at);
  assert.strictEqual(l.overdue, 3, "the three 24-hour ones");
  assert.ok(l.grievances[0].text.length > 0 && l.grievances[0].by);
});

test("updates: a reply is needed to close; the player is notified of the status only; everything is audited", () => {
  assert.throws(() => update("AHG-2026-000001", "resolved", ""), /Write a reply/);
  assert.throws(() => update("AHG-2026-000001", "done", "x"), /Status must be/);
  assert.throws(() => update("AHG-2099-000001", "in_review"), /No such complaint/);
  update("AHG-2026-000001", "in_review", "", "checking the chat log");
  update("AHG-2026-000001", "resolved", "We lifted the chat ban. Sorry about that.", "false positive");
  const g = mine(A)[0];
  assert.strictEqual(g.status, "resolved");
  assert.strictEqual(g.reply, "We lifted the chat ban. Sorry about that.");
  assert.ok(g.closed_at > 0);
  assert.strictEqual(JSON.stringify(g).indexOf("false positive"), -1, "internal notes stay internal");
  const n = call("notifications_list", A).items.filter((i) => i.type === "grievance_update");
  assert.deepStrictEqual(n.map((x) => x.data.status), ["resolved", "in_review"]);
  assert.throws(() => update("AHG-2026-000001", "in_review"), /already closed/);
  assert.strictEqual(adminList().grievances.length, 6);
  assert.strictEqual(adminList("closed").grievances[0].ref, "AHG-2026-000001");
  const audit = Object.keys(store).filter((k) => k.indexOf("mod_audit/") === 0).map((k) => store[k].value.action);
  assert.ok(audit.indexOf("grievance_resolved") >= 0 && audit.indexOf("grievance_in_review") >= 0);
});

test("nothing personal in the logs", () => {
  const text = JSON.stringify(logs);
  assert.ok(text.indexOf(A) < 0 && text.indexOf("chat ban") < 0 && text.indexOf("AHG-2026-000001") >= 0);
});

test("deleting an account keeps the record but removes the link; the player's export has their complaints", () => {
  assert.strictEqual(call("account_export", B).grievances.length, 5);
  sandbox.socGrievancesForget(nk, B);
  assert.ok(adminList().grievances.filter((g) => g.by === B).length === 0);
  assert.ok(adminList().grievances.filter((g) => g.by === "deleted").length === 5);
});

console.log("SOCIAL GRIEVANCE TESTS done (" + passed + ")");
