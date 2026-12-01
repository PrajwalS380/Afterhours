// B-16: crews — names, join modes, roles and permissions, invites, leaving and leadership, crew chat.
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
const crew = (uid) => call("crew_get", uid).crew;
const roles = (uid) => Object.fromEntries(crew(uid).members.map((m) => [m.username, m.role]));
const connect = (a, b) => {
  call("privacy_set", b, { connection_requests: "everyone" });
  call("connection_request", a, { target: b });
  const r = call("connection_requests_incoming", b).requests.filter((x) => x.from.user_id === a)[0];
  call("connection_respond", b, { request_id: r.request_id, accept: true });
};
[A, B, C, D, E].forEach((id, i) => call("username_set", id, { name: "crewmate" + i }));
connect(A, B);
connect(A, E);

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("crew names are checked and unique", () => {
  for (const name of ["crew_create", "crew_get", "crew_join", "crew_leave", "crew_chat_send"]) {
    assert.throws(() => rpc[name]({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/, name);
  }
  for (const bad of ["ab", "x".repeat(25), "Night_Owls", "Two  Spaces", "12345", "Afterhours Official", "Chutiya Gang", "Call 9876543210"]) {
    assert.throws(() => call("crew_create", A, { name: bad }), /Use 3 to 24|isn't available|isn't allowed/, bad);
  }
  assert.throws(() => call("crew_create", A, { name: "Rain Runners", join: "secret" }), /Unknown join mode/);
  const r = call("crew_create", A, { name: "Rain Runners", join: "request", emblem: "emblem_3" });
  assert.strictEqual(r.crew.name, "Rain Runners");
  assert.strictEqual(r.crew.my_role, "leader");
  assert.throws(() => call("crew_create", B, { name: "rain runners" }), /already has that name/);
  assert.throws(() => call("crew_create", A, { name: "Second Crew" }), /Leave your crew first/);
});

test("join modes: request needs approval (silent decline), open joins at once, invite-only refuses", () => {
  const id = crew(A).crew_id;
  assert.deepStrictEqual(call("crew_join", C, { crew_id: id }), { ok: true, requested: true });
  assert.deepStrictEqual(call("crew_requests", A).requests.map((r) => r.user.username), ["crewmate2"]);
  call("crew_request_respond", A, { user: C, accept: false });
  assert.strictEqual(crew(C), null);
  call("crew_join", C, { crew_id: id });
  call("crew_request_respond", A, { user: C, accept: true });
  assert.strictEqual(crew(C).crew_id, id);
  call("crew_edit", A, { join: "open" });
  assert.deepStrictEqual(call("crew_join", D, { crew_id: id }), { ok: true, joined: true });
  call("crew_edit", A, { join: "invite" });
  assert.throws(() => call("crew_join", E, { crew_id: id }), /can't join/);
  assert.throws(() => call("crew_requests", D), /leader and officers/, "members can't manage");
});

test("invites go only to connections and are accepted or silently declined", () => {
  const stranger = u(9);
  call("username_set", stranger, { name: "stranger9" });
  assert.throws(() => call("crew_invite", A, { target: stranger }), /invite your connections/);
  call("crew_invite", A, { target: E });
  assert.ok(call("notifications_list", E).items.some((x) => x.type === "crew_invite" && x.data.name === "Rain Runners"));
  call("crew_invite_respond", E, { crew_id: crew(A).crew_id, accept: true });
  assert.strictEqual(crew(E).size, 4);
  assert.throws(() => call("crew_invite", A, { target: E }), /Already in your crew/);
  assert.throws(() => call("crew_invite_respond", E, { crew_id: crew(A).crew_id, accept: true }), /expired/);
});

test("roles: the leader names officers; officers can kick members but not officers or the leader", () => {
  call("crew_role", A, { user: C, role: "officer" });
  assert.deepStrictEqual(roles(A), { crewmate0: "leader", crewmate2: "officer", crewmate3: "member", crewmate4: "member" });
  assert.throws(() => call("crew_role", C, { user: D, role: "officer" }), /Only the crew leader/);
  assert.throws(() => call("crew_kick", C, { user: A }), /can't remove/);
  call("crew_role", A, { user: D, role: "officer" });
  assert.throws(() => call("crew_kick", C, { user: D }), /can't remove/, "officers can't kick officers");
  call("crew_role", A, { user: D, role: "member" });
  call("crew_kick", C, { user: D });
  assert.strictEqual(crew(D), null);
  assert.throws(() => call("crew_kick", A, { user: A }), /That's you/);
});

test("leadership can be handed over; a leaving leader is replaced by an officer", () => {
  call("crew_make_leader", A, { user: E });
  assert.deepStrictEqual(roles(E).crewmate4, "leader");
  assert.deepStrictEqual(roles(E).crewmate0, "officer");
  call("crew_leave", E);
  const r = roles(A);
  assert.ok(r.crewmate2 === "leader" || r.crewmate0 === "leader", JSON.stringify(r));
  assert.strictEqual(r.crewmate4, undefined);
});

test("crew chat: safety rules, your own filter, muted and blocked members hidden", () => {
  call("crew_chat_send", A, { text: "push tonight? my insta is rahul_99" });
  call("crew_chat_send", C, { text: "sure, 9 pm" });
  const seenByC = call("crew_chat_history", C).messages;
  assert.strictEqual(seenByC.length, 2);
  assert.ok(seenByC[0].text.indexOf("rahul_99") < 0, "contact details always hidden in groups");
  assert.strictEqual(seenByC[1].from_me, true);
  assert.strictEqual(seenByC[0].from.username, "crewmate0");
  call("mute_player", C, { target: A });
  assert.strictEqual(call("crew_chat_history", C).messages.length, 1, "muted member hidden for you");
  call("unmute_player", C, { target: A });
  assert.throws(() => call("crew_chat_send", D, { text: "hi" }), /not in a crew/);
  assert.throws(() => call("crew_chat_send", A, { text: "" }), /1 to 500/);
});

test("at most 30 members", () => {
  const id = crew(A).crew_id;
  call("crew_edit", A, { join: "open" });
  for (let i = 0; i < 28; i++) {
    const p = u(100 + i);
    call("username_set", p, { name: "filler" + i });
    call("crew_join", p, { crew_id: id });
  }
  assert.strictEqual(crew(A).size, 30);
  const late = u(200);
  call("username_set", late, { name: "latecomer" });
  assert.throws(() => call("crew_join", late, { crew_id: id }), /full/);
});

test("deleting an account leaves the crew and removes its messages; the last one out frees the name", () => {
  call("account_delete", A, { confirm: "DELETE" });
  assert.ok(call("crew_chat_history", C).messages.every((m) => m.from.user_id !== A));
  assert.ok(crew(C).members.every((m) => m.user_id !== A));
  const solo = u(300);
  call("username_set", solo, { name: "soloLeader" });
  call("crew_create", solo, { name: "Lone Wolves" });
  call("crew_leave", solo);
  assert.ok(call("crew_create", B, { name: "Lone Wolves" }).ok, "the name is free again");
});

console.log(`SOCIAL CREWS TESTS done (${passed})`);
