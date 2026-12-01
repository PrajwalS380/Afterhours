// B-7: notifications center. In-memory Nakama fake that behaves like the real one.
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
const u = (i) => "ffffffff-6666-6666-6666-" + String(i).padStart(12, "0");
const [A, B, C, D] = [1, 2, 3, 4].map(u);
const DAY = 24 * 60 * 60 * 1000;
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const list = (uid) => call("notifications_list", uid);
const types = (uid) => list(uid).items.map((x) => x.type + (x.from ? ":" + x.from.username : ""));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

[A, B, C, D].forEach((id, i) => { call("username_set", id, { name: "note" + i }); call("privacy_set", id, { connection_requests: "everyone" }); });

test("notification RPCs need sign-in; nothing at first", () => {
  for (const name of ["notifications_list", "notifications_read"]) {
    assert.throws(() => rpc[name]({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/, name);
  }
  assert.deepStrictEqual(list(A), { items: [], unread: 0, groups: {} });
  assert.throws(() => call("notifications_read", A, {}), /Nothing to mark/);
});

test("a request notifies the receiver; accepting notifies the sender; a 'no' notifies nobody", () => {
  call("connection_request", A, { target: B });
  assert.deepStrictEqual(types(B), ["connection_request:note0"]);
  call("connection_respond", B, { request_id: call("connection_requests_incoming", B).requests[0].request_id, accept: true });
  assert.deepStrictEqual(types(A), ["connection_accepted:note1"]);
  call("connection_request", C, { target: D });
  call("connection_respond", D, { request_id: call("connection_requests_incoming", D).requests[0].request_id, accept: false });
  assert.deepStrictEqual(types(C), [], "declines are silent");
});

test("messages are grouped: one notification per sender, counting up until read", () => {
  call("chat_send", A, { to: B, text: "hi" });
  call("chat_send", A, { to: B, text: "you there?" });
  call("chat_send", A, { to: B, text: "gg" });
  const l = list(B);
  assert.strictEqual(l.items.filter((x) => x.type === "message").length, 1);
  assert.strictEqual(l.items[0].type, "message", "newest first");
  assert.strictEqual(l.items[0].data.count, 3);
  assert.deepStrictEqual(l.groups, { connection_request: 1, message: 1 });
  assert.strictEqual(l.unread, 2);
  assert.ok(JSON.stringify(l).indexOf("you there") < 0, "message text isn't copied into notifications");
});

test("marking read, one by one or all", () => {
  const l = list(B);
  const r = call("notifications_read", B, { ids: [l.items[0].id] });
  assert.deepStrictEqual(r, { ok: true, unread: 1 });
  call("chat_send", A, { to: B, text: "new one" });
  assert.strictEqual(list(B).items.filter((x) => x.type === "message").length, 2, "a new group after reading");
  assert.deepStrictEqual(call("notifications_read", B, { all: true }), { ok: true, unread: 0 });
});

test("vouches are notified anonymously", () => {
  rpc.match_roster({ env: {}, node: "t" }, logger, nk, JSON.stringify({ match_id: "m1", players: [{ user_id: C, team: 0 }, { user_id: D, team: 1 }] }));
  call("vouch_give", C, { target: D, match_id: "m1", category: "funny" });
  const v = list(D).items.filter((x) => x.type === "vouch_received")[0];
  assert.deepStrictEqual(v.data, { category: "funny" });
  assert.strictEqual(v.from, undefined);
  assert.ok(JSON.stringify(v).indexOf(C) < 0 && JSON.stringify(v).indexOf("note2") < 0, "never says who");
  const stored = store["social/" + D + "/notifications"].value.items.filter((x) => x.type === "vouch_received");
  assert.strictEqual(JSON.stringify(stored).indexOf(C), -1, "not even in storage");
});

test("nothing from muted or blocked players; blocking also clears old ones", () => {
  call("mute_player", B, { target: A });
  call("chat_send", A, { to: B, text: "muted?" });
  assert.strictEqual(list(B).unread, 0);
  call("unmute_player", B, { target: A });
  call("chat_send", A, { to: B, text: "back" });
  assert.strictEqual(list(B).unread, 1);
  call("block_player", B, { target: A });
  assert.strictEqual(list(B).items.filter((x) => x.from && x.from.user_id === A).length, 0, "hidden at once");
  sandbox.socOnBlock(nk, B, A);
  assert.strictEqual(store["social/" + B + "/notifications"].value.items.filter((x) => x.from === A).length, 0, "and deleted");
  call("unblock_player", B, { target: A });
});

test("notifications last 30 days and at most 200 are kept", () => {
  later(31 * DAY);
  assert.deepStrictEqual(list(D).items, []);
  for (let i = 0; i < 205; i++) sandbox.socNotify(nk, D, "report_outcome", "", { outcome: "action_taken", i });
  const l = list(D);
  assert.strictEqual(l.items.length, 200);
  assert.strictEqual(l.items[0].data.i, 204, "newest kept");
  sandbox.socNotify(nk, D, "made_up", "", {});
  sandbox.socNotify(nk, "not-a-user", "report_outcome", "", {});
  assert.strictEqual(list(D).items.length, 200, "unknown types and bad ids are ignored");
});

test("a failing notification never breaks the action that caused it", () => {
  const realWrite = nk.storageWrite;
  nk.storageWrite = (objs) => { if (objs.some((o) => o.key === "notifications")) throw new Error("db down"); return realWrite(objs); };
  call("privacy_set", A, { connection_requests: "everyone" });
  assert.ok(call("connection_request", C, { target: A }).ok);
  nk.storageWrite = realWrite;
});

test("a deleted player's notifications disappear from everyone", () => {
  call("connection_request", D, { target: A });
  assert.ok(types(A).indexOf("connection_request:note3") >= 0, "A has D's request");
  call("account_delete", D, { confirm: "DELETE" });
  assert.strictEqual(types(A).indexOf("connection_request:note3"), -1);
  assert.strictEqual(JSON.stringify(store["social/" + A + "/notifications"].value).indexOf(D), -1, "gone from storage too");
});

console.log(`SOCIAL NOTIFICATIONS TESTS done (${passed})`);
