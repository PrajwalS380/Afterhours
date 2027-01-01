// B-5: account_delete removes the player's social data everywhere, keeps reports (legal retention), and deletes
// the Nakama account. In-memory Nakama fake that behaves like the real one (conditional writes, wrapped values,
// paged storageList, storageDelete, accountDeleteId).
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
const deletedAccounts = [];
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
  // Pages of 2 so the paging loop is exercised.
  storageList: (userId, collection, limit, cursor) => {
    const all = Object.keys(store).filter((key) => key.indexOf(collection + "/" + userId + "/") === 0).sort();
    const from = Number(cursor || 0);
    const page = all.slice(from, from + 2).map((key) => ({ ...store[key], value: goValue(store[key].value) }));
    return { objects: page, cursor: from + 2 < all.length ? String(from + 2) : "" };
  },
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  accountDeleteId: (id) => { deletedAccounts.push(id); },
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
const u = (i) => "dddddddd-4444-4444-4444-" + String(i).padStart(12, "0");
const [A, B, C, D] = [1, 2, 3, 4].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
// Match reports identify players by signed tickets (T-35). Tests describe players by user id; like find_match and
// the game server, this signs each one's ticket for the match token before sending.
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
const server = (body) => JSON.parse(rpc.match_roster(SERVER_CTX, logger, nk, JSON.stringify(withTickets(body))));
// Reports, their tombstone and a reporter's own 24-hour anti-spam log are report data, kept by law (D-109).
const mentions = (id) => Object.keys(store).filter((key) => key.indexOf("reports/") !== 0 && key.indexOf("deleted_accounts/") !== 0 &&
  !/^safety\/[^/]+\/report_log$/.test(key) &&
  (key.indexOf(id) >= 0 || JSON.stringify(store[key].value).indexOf(id) >= 0));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

// A has a full social life: a connection (B), a waiting request each way (C), a duo partner with Chemistry and
// vouches (B), recently played (B, C, D), blocks/mutes, a report filed and a report against them.
[A, B, C, D].forEach((id, i) => call("username_set", id, { name: "gone" + i }));
server({ match_id: "m1", teams: 6, duration_s: 960, players: [
  { user_id: A, team: 0, placement: 1, extracted: true, cash: 3000 }, { user_id: B, team: 0, placement: 1, extracted: true },
  { user_id: C, team: 1, placement: 2 }, { user_id: D, team: 2, placement: 3 }], events: [{ type: "revive", by: A, for: B }] });
call("privacy_set", B, { connection_requests: "everyone" });
call("connection_request", A, { target: B });
call("connection_respond", B, { request_id: call("connection_requests_incoming", B).requests[0].request_id, accept: true });
call("connection_request", A, { target: C });
call("privacy_set", A, { connection_requests: "everyone" });
call("connection_request", D, { target: A });
call("vouch_give", A, { target: B, match_id: "m1", category: "clutch" });
call("vouch_give", C, { target: A, match_id: "m1", category: "respectful" });
call("presence_update", A, { status: "online" });
call("block_player", A, { target: D });
call("mute_player", A, { target: C });
const reportBy = call("report_player", A, { target: C, category: "cheating" }).id;
const reportAbout = call("report_player", B, { target: A, category: "harassment" }).id;

store["social/" + A + "/kv_purse"] = { collection: "social", key: "kv_purse", userId: A, version: "v0", value: { owned: { "kestrel/dusk": 1 }, phones: { abcdef1234: 7 } } };   // LB-8

test("deleting needs sign-in and the word DELETE", () => {
  assert.throws(() => rpc.account_delete({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/);
  assert.throws(() => call("account_delete", A, {}), /confirm with DELETE/);
  assert.throws(() => call("account_delete", A, { confirm: "delete" }), /confirm with DELETE/);
  assert.ok(mentions(A).length > 10, "A has lots of data before");
});

test("account_delete removes every trace of the player outside reports", () => {
  assert.deepStrictEqual(call("account_delete", A, { confirm: "DELETE" }), { ok: true });
  assert.deepStrictEqual(deletedAccounts, [A], "Nakama account deleted");
  assert.deepStrictEqual(mentions(A), [], "nothing else mentions A");
  assert.strictEqual(store["social/" + A + "/kv_purse"], undefined, "the purse is gone, with the numbers of their phones");
});

test("other players simply lose A from their lists", () => {
  assert.deepStrictEqual(call("connection_list", B).connections, []);
  assert.deepStrictEqual(call("connection_requests_incoming", C).requests, []);
  assert.deepStrictEqual(call("recently_played", B).players.map((p) => p.user_id).sort(), [C, D].sort());
  assert.deepStrictEqual(call("chemistry_get", B, { with: A }), { found: false });
  assert.deepStrictEqual(call("profile_get", B, { user_id: A }), { found: false });
});

test("vouches A gave still count, anonymously", () => {
  assert.strictEqual(call("vouch_summary", C, { user_id: B }).vouches.clutch, 1);
  const givers = store["social/" + B + "/vouches"].value.by.clutch;
  assert.strictEqual(givers.length, 1);
  assert.ok(givers[0].indexOf("deleted-") === 0);
});

test("the username is free again after the 30-day hold, and not linked to A", () => {
  assert.strictEqual(store["usernames/00000000-0000-0000-0000-000000000000/gone0"].value.userId, "deleted");
  assert.strictEqual(call("username_check", B, { name: "gone0" }).reason, "taken");
  sandbox.__now += 30 * 24 * 60 * 60 * 1000;
  assert.strictEqual(call("username_check", B, { name: "gone0" }).available, true);
});

test("reports by and about A are kept for the legal period, with a tombstone", () => {
  assert.ok(store["reports/00000000-0000-0000-0000-000000000000/" + reportBy], "report filed by A kept");
  assert.ok(store["reports/00000000-0000-0000-0000-000000000000/" + reportAbout], "report about A kept");
  const t = store["deleted_accounts/00000000-0000-0000-0000-000000000000/" + A];
  assert.strictEqual(t.permissionRead, 0);
  assert.deepStrictEqual(Object.keys(t.value).sort(), ["deletedAt", "purgeAfter"]);
  assert.strictEqual(t.value.purgeAfter - t.value.deletedAt, 180 * 24 * 60 * 60 * 1000);
});

test("other players' own data is untouched, and deleting twice is harmless", () => {
  assert.strictEqual(call("profile_get", C, { user_id: B }).username, "gone1");
  assert.strictEqual(call("chemistry_get", B, { with: C }).found, false, "B and C were opponents anyway");
  assert.deepStrictEqual(store["social/" + C + "/recent"].value.items.map((it) => it.user).sort(), [B, D].sort(), "C keeps B and D");
  // A partner who already deleted their account: no empty objects are created for them.
  call("account_delete", B, { confirm: "DELETE" });
  assert.deepStrictEqual(mentions(B), []);
  assert.strictEqual(Object.keys(store).filter((key) => key.indexOf("social/" + A) === 0).length, 0);
  assert.deepStrictEqual(call("account_delete", A, { confirm: "DELETE" }), { ok: true }, "a retry after a failure is fine");
});

test("Nakama's own account deletion (DELETE /v2/account) runs the same cleanup first", () => {
  const F = "dddddddd-4444-4444-4444-000000000099";
  call("username_set", F, { name: "viaNakama" });
  call("privacy_set", F, { connection_requests: "everyone" });
  call("connection_request", D, { target: F });
  call("connection_respond", F, { request_id: call("connection_requests_incoming", F).requests[0].request_id, accept: true });
  const data = {};
  assert.strictEqual(sandbox.beforeDeleteAccountSocial(as(F), logger, nk, data), data, "lets Nakama go on deleting");
  assert.deepStrictEqual(mentions(F), []);
  assert.deepStrictEqual(call("connection_list", D).connections.filter((c) => c.user_id === F), []);
});

test("logs never contain ids or names", () => {
  const text = JSON.stringify(logs);
  assert.ok(text.indexOf("dddddddd") < 0);
  assert.ok(text.indexOf("gone") < 0);
});

console.log(`SOCIAL DELETE TESTS done (${passed})`);
