// DR-015: tonight's plan and the role call (Stage A cut). Decision D-1048.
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
  accountDeleteId: () => {},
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
const u = (i) => "c3c3c3c3-1616-1616-1616-" + String(i).padStart(12, "0");
const [A, B, C, D, E] = [1, 2, 3, 4, 5].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const connect = (a, b) => {
  call("privacy_set", b, { connection_requests: "everyone" });
  call("connection_request", a, { target: b });
  const r = call("connection_requests_incoming", b).requests.filter((x) => x.from.user_id === a)[0];
  call("connection_respond", b, { request_id: r.request_id, accept: true });
};
[A, B, C, D, E].forEach((id, i) => call("username_set", id, { name: "planner" + i }));
connect(A, B);
connect(A, C);
connect(A, D);
const HOUR = 60 * 60 * 1000;
const plan = (uid) => call("crew_plan_get", uid).plan;
const body = (extra) => ({ target: "clue_hunt", start_at: sandbox.__now + 2 * HOUR, note: "Meet at the pier",
  slots: [{ role: "scout" }, { role: "carrier", note: "fast hands" }, { role: "cover" }], ...(extra || {}) });

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

// A leads; B is an officer; C and D are members; E is not in the crew.
call("crew_create", A, { name: "Night Shift", join: "invite" });
for (const x of [B, C, D]) {
  call("crew_invite", A, { target: x });
  call("crew_invite_respond", x, { crew_id: call("crew_get", A).crew.crew_id, accept: true });
}
call("crew_role", A, { user: B, role: "officer" });

test("only crew members see the plan; it starts empty", () => {
  assert.throws(() => call("crew_plan_get", E), /not in a crew/);
  const g = call("crew_plan_get", C);
  assert.strictEqual(g.plan, null);
  assert.strictEqual(g.my_role, "member");
  assert.deepStrictEqual(g.targets, ["clue_hunt", "last_call", "job"]);
});

test("a plan needs a target, a start 5 minutes to 2 days ahead, 1 to 8 known roles and safe short notes (AC2)", () => {
  assert.throws(() => call("crew_plan_pin", A, body({ target: "bank_job" })), /Pick a target/);
  assert.throws(() => call("crew_plan_pin", A, body({ start_at: sandbox.__now + 60 * 1000 })), /at least 5 minutes/);
  assert.throws(() => call("crew_plan_pin", A, body({ start_at: sandbox.__now + 3 * 24 * HOUR })), /within two days/);
  assert.throws(() => call("crew_plan_pin", A, body({ slots: [] })), /1 to 8 roles/);
  assert.throws(() => call("crew_plan_pin", A, body({ slots: [{ role: "sniper-god" }] })), /Unknown role/);
  assert.throws(() => call("crew_plan_pin", A, body({ note: "x".repeat(81) })), /up to 80/);
  const r = call("crew_plan_pin", A, body({ note: "call me on 98765 43210" }));
  assert.ok(r.plan.note.indexOf("98765") < 0, "phone numbers are hidden in notes");
});

test("members can't pin: they suggest, and an officer approves (AC1)", () => {
  call("crew_plan_cancel", A);
  assert.throws(() => call("crew_plan_pin", C, body()), /Only the leader and officers/);
  const s = call("crew_plan_suggest", C, body({ target: "last_call" })).suggestion;
  assert.strictEqual(s.target, "last_call");
  assert.strictEqual(call("crew_plan_get", D).suggestion, null, "members don't see suggestions");
  assert.strictEqual(call("crew_plan_get", B).suggestion.by.username, "planner2");
  assert.throws(() => call("crew_plan_approve", D), /Only the leader and officers/);
  const p = call("crew_plan_approve", B).plan;
  assert.strictEqual(p.target, "last_call");
  assert.strictEqual(p.status, "pinned");
  assert.strictEqual(call("crew_plan_get", B).suggestion, null);
});

test("members hear about a pinned plan once a day in the app (AC5, AC8)", () => {
  const notes = (uid) => call("notifications_list", uid).items.filter((x) => x.type === "crew_plan").length;
  assert.strictEqual(notes(D), 1);
  assert.strictEqual(notes(B), 1, "one notice for today (A's first plan), none for B's own approval");
  call("crew_plan_pin", A, body());
  assert.strictEqual(notes(D), 1, "a change the same day doesn't notify again");
  later(24 * HOUR);
  call("crew_plan_pin", A, body());
  assert.strictEqual(notes(D), 2);
});

test("role call: I'm in takes one slot, a member holds one slot at a time, can't tonight and leaving work (AC3, AC4)", () => {
  const p = plan(C);
  const [scout, carrier] = p.slots;
  assert.strictEqual(call("crew_plan_answer", C, { answer: "in", slot_id: scout.id }).plan.my_slot, scout.id);
  assert.throws(() => call("crew_plan_answer", D, { answer: "in", slot_id: scout.id }), /just took that role/);
  const q = call("crew_plan_answer", C, { answer: "in", slot_id: carrier.id }).plan;
  assert.strictEqual(q.my_slot, carrier.id, "swap");
  assert.strictEqual(q.slots[0].user, null);
  assert.strictEqual(q.filled, 1);
  const d = call("crew_plan_answer", D, { answer: "cant" }).plan;
  assert.ok(d.i_cant);
  assert.strictEqual(d.cant_count, 1);
  assert.strictEqual(call("crew_plan_answer", D, { answer: "in", slot_id: scout.id }).plan.cant_count, 0);
  assert.strictEqual(call("crew_plan_answer", C, { answer: "out" }).plan.my_slot, "");
  assert.throws(() => call("crew_plan_answer", C, { answer: "maybe" }), /Bad request/);
  assert.throws(() => call("crew_plan_answer", E, { answer: "cant" }), /not in a crew/);
  assert.strictEqual(plan(A).slots[0].user.username, "planner3", "names show to the crew");
});

test("a second officer can't overwrite another officer's plan; the leader can", () => {
  call("crew_role", A, { user: C, role: "officer" });
  assert.throws(() => call("crew_plan_pin", B, body()), /Another officer's plan/, "the leader's plan too");
  call("crew_plan_cancel", A);
  call("crew_plan_pin", B, body({ target: "last_call" }));
  assert.throws(() => call("crew_plan_pin", C, body()), /Another officer's plan/);
  const p = call("crew_plan_pin", A, body()).plan;
  assert.ok(p.rev > 1);
  call("crew_role", A, { user: C, role: "member" });
});

test("a plan nobody closed lapses 6 hours after its start", () => {
  call("crew_plan_pin", A, body({ start_at: sandbox.__now + 10 * 60 * 1000 }));
  later(10 * 60 * 1000 + 6 * HOUR + 1000);
  assert.strictEqual(plan(D), null);
  assert.throws(() => call("crew_plan_answer", D, { answer: "cant" }), /no plan for tonight/);
});

test("changes and cancelling stop 5 minutes before the start (AC8)", () => {
  call("crew_plan_pin", A, body({ start_at: sandbox.__now + 10 * 60 * 1000 }));
  later(6 * 60 * 1000);
  assert.ok(plan(D).locked);
  assert.throws(() => call("crew_plan_pin", A, body()), /locked/);
  assert.throws(() => call("crew_plan_cancel", A), /locked/);
  assert.throws(() => call("crew_plan_finish", A, { outcome: "success" }), /hasn't started/);
  call("crew_plan_answer", D, { answer: "in", slot_id: "s1" });  // answering still works when locked
});

test("after the start an officer closes the plan: a crew-only card with the roles, kept in history (AC7)", () => {
  later(5 * 60 * 1000);
  assert.throws(() => call("crew_plan_finish", C, { outcome: "success" }), /Only the leader and officers/);
  assert.throws(() => call("crew_plan_finish", A, { outcome: "great" }), /Bad request/);
  const p = call("crew_plan_finish", A, { outcome: "success", summary: "Clean run" }).plan;
  assert.strictEqual(p.status, "done");
  assert.strictEqual(p.result.outcome, "success");
  assert.deepStrictEqual(p.result.roles.map((r) => r.role), ["scout"]);
  assert.throws(() => call("crew_plan_answer", D, { answer: "out" }), /no plan for tonight/);
  assert.strictEqual(call("crew_plan_get", D).history.length, 1);
  assert.throws(() => call("crew_plan_get", E), /not in a crew/);
  const next = call("crew_plan_pin", A, body()).plan;
  assert.strictEqual(next.status, "pinned", "a new plan can follow");
});

test("DR-014: a trial member reads the plan and takes a role; closing the plan is their trial job", () => {
  call("crew_offers_pref", E, { offers: "open" });
  call("crew_offer_send", A, { target: E, pitch: "Run with the Night Shift" });
  const offer = call("crew_offers_list", E).offers[0];
  call("crew_offer_respond", E, { offer_id: offer.offer_id, accept: true });
  const g = call("crew_plan_get", E);
  assert.strictEqual(g.my_role, "trial");
  assert.strictEqual(g.plan.status, "pinned");
  assert.throws(() => call("crew_plan_suggest", E, body()), /Trial members can't suggest/);
  assert.throws(() => call("crew_plan_pin", E, body()), /Only the leader and officers/);
  assert.throws(() => call("crew_plan_cancel", E), /Only the leader and officers/);
  call("crew_plan_answer", E, { answer: "in", slot_id: g.plan.slots[1].id });
  assert.throws(() => call("crew_trial_decide", E, { keep: true }), /after the trial job/);
  later(3 * HOUR);
  call("crew_plan_finish", A, { outcome: "success" });
  assert.strictEqual(call("crew_trial_decide", E, { keep: true }).result, "waiting");
  assert.strictEqual(call("crew_trial_decide", A, { keep: true, user: E }).result, "member");
  assert.strictEqual(call("crew_plan_get", E).my_role, "member");
});

console.log(`ok - ${passed} crew plan tests`);
