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

// ACC-009 AC3 (D-1028): a moderator carries out a deletion request that came from the web page.
const ADMIN = u(9);
const adminCtx = { env: { AH_ADMIN_IDS: ADMIN }, node: "t", userId: ADMIN };
const modDelete = (body) => JSON.parse(rpc.mod_account_delete(adminCtx, logger, nk, JSON.stringify(body)));
call("username_set", A, { name: "nightowl" });
call("username_set", B, { name: "friend1" });
call("privacy_set", A, { connection_requests: "everyone" });
call("privacy_set", B, { connection_requests: "everyone" });
call("connection_request", B, { target: A });

test("only moderators can delete someone else's account", () => {
  assert.throws(() => rpc.mod_account_delete(as(B), logger, nk, JSON.stringify({ username: "nightowl", confirm: "DELETE", reason: "x" })), /Not allowed/);
  assert.deepStrictEqual(deletedAccounts, []);
});

test("needs the username, a reason and DELETE", () => {
  assert.throws(() => modDelete({ username: "nightowl", confirm: "DELETE" }), /reason/);
  assert.throws(() => modDelete({ username: "nightowl", reason: "email request" }), /DELETE/);
  assert.throws(() => modDelete({ username: "nobody_here", confirm: "DELETE", reason: "email request" }), /No player/);
  assert.deepStrictEqual(deletedAccounts, []);
});

test("a moderator can't delete their own account this way", () => {
  call("username_set", ADMIN, { name: "the_mod" });
  assert.throws(() => modDelete({ username: "the_mod", confirm: "DELETE", reason: "x" }), /your own/);
});

test("deletes with the same cleanup as the player's own delete, and is audited", () => {
  assert.ok(mentions(A).length > 0, "A has social data before");
  const r = modDelete({ username: "NightOwl", confirm: "DELETE", reason: "Email request 2026-12-03, confirmed by reply" });
  assert.strictEqual(r.ok, true);
  assert.deepStrictEqual(deletedAccounts, [A]);
  assert.deepStrictEqual(mentions(A), [], "nothing left that points to A (reports aside)");
  const audit = Object.keys(store).filter((key) => key.indexOf("mod_audit/") === 0).map((key) => store[key].value);
  assert.ok(audit.some((a) => a.action === "account_delete_request" && a.details.target_hash && a.details.reason), "audited");
  assert.ok(!JSON.stringify(audit).includes(A), "the audit keeps a hash, not the id");
  assert.ok(!JSON.stringify(logs).includes(A), "the log line has no id");
});

console.log(`ALL ${passed} MOD ACCOUNT DELETE TESTS PASSED`);
