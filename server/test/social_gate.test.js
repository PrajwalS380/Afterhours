// B-0: the account gate (Lead, account.ts, D-46). Social RPCs that show another person or let players contact each
// other refuse anyone who isn't a confirmed adult with the current terms accepted (code 7). A player's own profile,
// username, privacy settings and account deletion stay open. Also checks the coded error shape (gRPC codes).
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
  registerRpc: (id, fn) => { rpc[id] = fn; }, registerBeforeAuthenticateDevice: () => {}, registerBeforeUpdateAccount: () => {},
  registerBeforeDeleteAccount: () => {}, registerBeforeWriteStorageObjects: () => {}, registerBeforeDeleteStorageObjects: () => {}, registerBeforeAddFriends: () => {}, registerBeforeCreateGroup: () => {}, registerBeforeJoinGroup: () => {}, registerBeforeAddGroupUsers: () => {}, registerRtBefore: () => {}, registerBeforeAuthenticateGoogle: () => {},
});

// Match reports identify players by signed tickets (T-35). Tests describe players by user id; like find_match and
// the game server, reports sent by these tests get each player's ticket signed for the match token.
const TICKET_SECRET = "test-game-server-secret";
const SERVER_CTX = { env: { GAME_SERVER_TOKEN: TICKET_SECRET }, node: "t" };
const ticketFor = (uid, token) => uid + "." + require("crypto").createHmac("sha256", TICKET_SECRET)
  .update("ticket|" + uid + "|" + token).digest("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
const withTickets = (body) => {
  const token = body.token || "tok-" + body.match_id;
  const t = (id) => ticketFor(String(id), token);
  const players = Array.isArray(body.players) ? body.players.map((p) => {
    if (!p || typeof p !== "object" || p.user_id === undefined) return p;
    const copy = { ...p, ticket: t(p.user_id) };
    delete copy.user_id;
    return copy;
  }) : body.players;
  const events = Array.isArray(body.events) ? body.events.map((e) => ({ ...e, by: t(e.by), for: t(e.for) })) : body.events;
  return { ...body, token, players, events };
};
for (const name of ["match_roster", "match_result"]) {
  const real = rpc[name];
  if (real) rpc[name] = (ctx, lg, nkk, payload) => (ctx.userId ? real(ctx, lg, nkk, payload)
    : real(SERVER_CTX, lg, nkk, JSON.stringify(withTickets(JSON.parse(payload)))));
}
const clone = (x) => (x === undefined ? x : JSON.parse(JSON.stringify(x)));
const store = {};
const k = (o) => o.collection + "/" + o.userId + "/" + o.key;
let n = 0;
let ver = 0;
const nk = {
  storageRead: (keys) => keys.filter((x) => store[k(x)]).map((x) => ({
    collection: x.collection, key: x.key, userId: x.userId, version: store[k(x)].version, value: clone(store[k(x)].value),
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
    .map((key) => ({ ...store[key], value: clone(store[key].value) })), cursor: "" }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  accountDeleteId: () => {},
};
const logger = { info() {}, warn() {}, error() {} };
const versions = vm.runInContext("CONSENT_VERSIONS", sandbox);
const gate = (uid, adult, current) => {
  const consent = {};
  for (const d in versions) consent[d] = { version: current ? versions[d] : "old", at: 1 };
  nk.storageWrite([{ collection: "account", key: "gate", userId: uid, value: { adult, consent }, permissionRead: 0, permissionWrite: 0 }]);
};
const u = (i) => "abcdabcd-2020-2020-2020-" + String(i).padStart(12, "0");
const [READY, MINOR, OLDTERMS, NEW] = [1, 2, 3, 4].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const thrown = (fn) => { try { fn(); } catch (e) { return e; } return null; };
gate(READY, true, true);
gate(MINOR, false, true);
gate(OLDTERMS, true, false);   // NEW has no gate at all: a brand-new account
[READY, MINOR, OLDTERMS, NEW].forEach((id, i) => call("username_set", id, { name: "gated" + i }));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

const GATED = [
  ["profile_get", { user_id: READY }], ["connection_request", { target: READY }], ["connection_respond", { request_id: "x", accept: true }],
  ["connection_requests_incoming", {}], ["connection_list", {}], ["connection_remove", { target: READY }], ["recently_played", {}],
  ["chat_send", { to: READY, text: "hi" }], ["chat_history", { with: READY }], ["chat_threads", {}],
  ["vouch_give", { target: READY, match_id: "m", category: "funny" }], ["vouch_summary", { user_id: READY }], ["chemistry_get", { with: READY }],
];

test("players who haven't passed the gate can't see or contact anyone (code 7)", () => {
  for (const who of [MINOR, OLDTERMS, NEW]) {
    for (const [name, body] of GATED) {
      const e = thrown(() => call(name, who, body));
      assert.ok(e, name + " should refuse");
      assert.strictEqual(e.code, 7, name);
      assert.strictEqual(e.message, "Confirm your age and accept the terms first.", name);
    }
  }
});

test("their own profile, username, privacy and account deletion stay open", () => {
  assert.strictEqual(call("profile_get", NEW).found, true);
  assert.strictEqual(call("username_check", NEW, { name: "freeName" }).available, true);
  assert.strictEqual(call("privacy_get", NEW).online_status, "connections");
  assert.strictEqual(call("vouch_summary", NEW).found, true, "your own badges");
  assert.deepStrictEqual(call("account_delete", MINOR, { confirm: "DELETE" }), { ok: true });
});

test("a ready player gets through", () => {
  assert.strictEqual(call("profile_get", READY, { user_id: OLDTERMS }).found, true);
  assert.deepStrictEqual(call("connection_list", READY), { connections: [] });
});

test("refusals carry gRPC codes and a plain message (no stack, no internals)", () => {
  const limits = thrown(() => { for (let i = 0; i < 200; i++) call("username_check", READY, { name: "probe" + i }); });
  assert.strictEqual(limits.code, 8);
  assert.strictEqual(String(limits), limits.message, "toString is the message");
  assert.strictEqual(thrown(() => call("connection_respond", READY, { request_id: "x" })).code, 5, "expired / not found");
  assert.strictEqual(thrown(() => call("profile_update", READY, { age: 20 })).code, 3, "bad input");
  assert.strictEqual(thrown(() => rpc.match_roster(as(READY), logger, nk, "{}")).code, 7, "servers only");
});

test("every later social feature checks the gate too (B-7 … B-16)", () => {
  const later = [
    ["notifications_list", {}], ["notifications_read", { all: true }], ["match_history", { user_id: READY }],
    ["party_invite", { target: READY }], ["party_accept", { invite_id: "x" }], ["party_get", {}], ["play_again", { target: READY }],
    ["identity_set", { first_name: "Asha" }], ["reveal_set", { with: READY, level: 2 }], ["reveal_get", { with: READY }],
    ["numbers_request", { with: READY }], ["numbers_respond", { with: READY, accept: true }],
    ["numbers_share", { with: READY, number: "9876543210", confirm: true }], ["numbers_hide", { with: READY }],
    ["date_invite", { to: READY }], ["date_respond", { invite_id: "x", accept: true }], ["date_list", {}], ["date_prompts", { date_id: "x" }],
    ["crew_create", { name: "Gate Crew" }], ["crew_get", {}], ["crew_join", { crew_id: "x" }], ["crew_requests", {}],
    ["crew_request_respond", { user: READY, accept: true }], ["crew_invite", { target: READY }], ["crew_invite_respond", { crew_id: "x" }],
    ["crew_kick", { user: READY }], ["crew_role", { user: READY, role: "officer" }], ["crew_make_leader", { user: READY }],
    ["crew_edit", { join: "open" }], ["crew_chat_send", { text: "hi" }], ["crew_chat_history", {}],
  ].filter(([name]) => rpc[name]);
  assert.ok(later.length >= 30, "all later RPCs are registered");
  for (const [name, body] of later) {
    const e = thrown(() => call(name, OLDTERMS, body));
    assert.ok(e && e.code === 7 && e.message === "Confirm your age and accept the terms first.", name + " → " + (e && e.message));
  }
  // Always open, even for gated players: seeing your own data, leaving, ending a date, restrictions and appeals.
  for (const [name, body] of [["progress_get", {}], ["trust_get", {}], ["my_restrictions", {}], ["account_export", {}],
    ["crew_leave", {}], ["date_end", { date_id: "x" }], ["store_list", {}], ["wallet_get", {}], ["config_get", {}]].filter(([n]) => rpc[n])) {
    const e = thrown(() => call(name, OLDTERMS, body));
    assert.ok(!e || e.message !== "Confirm your age and accept the terms first.", name + " must stay open");
  }
});

console.log(`SOCIAL GATE TESTS done (${passed})`);
