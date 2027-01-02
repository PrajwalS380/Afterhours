// B-17: account_export gives you everything that is yours, and nothing private about anyone else.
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
const wallets = {};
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
  walletUpdate: (userId, changeset, metadata) => {
    wallets[userId] = wallets[userId] || { bal: 0, ledger: [] };
    wallets[userId].bal += changeset.after_coins;
    wallets[userId].ledger.unshift({ createTime: 1, changeset, metadata });
  },
  walletLedgerList: (userId) => ({ items: (wallets[userId] || { ledger: [] }).ledger }),
  accountGetId: (userId) => ({ wallet: { after_coins: (wallets[userId] || { bal: 0 }).bal } }),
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
const u = (i) => "d4d4d4d4-1717-1717-1717-" + String(i).padStart(12, "0");
const [MOD, A, B, C] = [1, 2, 3, 4].map(u);
const DAY = 24 * 60 * 60 * 1000;
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [MOD] }, permissionRead: 0, permissionWrite: 0 }]);
[MOD, A, B, C].forEach((id, i) => { call("username_set", id, { name: "export" + i }); call("privacy_set", id, { connection_requests: "everyone" }); });

// A's social life, including private things about B and C that must NOT leak into A's export.
call("profile_update", A, { avatar_id: "mask_02", vibe: ["chill"] });
call("identity_set", A, { first_name: "Asha" });
call("identity_set", B, { first_name: "Bhavna" });
rpc.match_result({ env: {}, node: "t" }, logger, nk, JSON.stringify({ match_id: "x1", teams: 6, duration_s: 960, players: [
  { user_id: A, team: 0, placement: 1, extracted: true, cash: 1200 }, { user_id: B, team: 0, placement: 1, extracted: true },
  { user_id: C, team: 1, placement: 2 }], events: [{ type: "revive", by: A, for: B }] }));
call("connection_request", A, { target: B });
call("connection_respond", B, { request_id: call("connection_requests_incoming", B).requests[0].request_id, accept: true });
call("chat_send", A, { to: B, text: "gg, same time tomorrow?" });
call("chat_send", B, { to: A, text: "B's secret reply: my number is 98765 43210" });
call("vouch_give", A, { target: B, match_id: "x1", category: "clutch" });
call("vouch_give", C, { target: A, match_id: "x1", category: "respectful" });
call("block_player", C, { target: A });             // C blocked A: A must never learn this
call("report_player", B, { target: A, category: "cheating", note: "B's private note about A" });   // a report about A
call("report_player", A, { target: C, category: "harassment", note: "A's note" });
call("mute_player", A, { target: C });

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("account_export needs sign-in", () => {
  assert.throws(() => rpc.account_export({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/);
});

const ex = call("account_export", A);
const text = JSON.stringify(ex);

test("you get your own data: profile, first name, settings, progress, connections, your messages, wallet", () => {
  assert.strictEqual(ex.account.username, "export1");
  assert.strictEqual(ex.account.first_name, "Asha");
  assert.deepStrictEqual(ex.account.vibe, ["chill"]);
  assert.strictEqual(ex.settings.privacy.connection_requests, "everyone");
  assert.strictEqual(ex.progress.history[0].cash, 1200);
  assert.deepStrictEqual(ex.progress.history[0].teammates, [{ user_id: B, username: "export2", avatar_id: "" }]);
  assert.strictEqual(ex.connections[0].person.username, "export2");
  assert.deepStrictEqual(ex.messages_written.map((m) => m.text), ["gg, same time tomorrow?"]);
  assert.strictEqual(ex.vouches_given[0].to.username, "export2");
  assert.deepStrictEqual(ex.vouches_received.respectful, 1);
  assert.strictEqual(ex.chemistry[0].person.user_id, B);
  assert.strictEqual(ex.wallet.balance, 35);
  assert.strictEqual(ex.muted_by_me[0].user_id, C);
  assert.strictEqual(ex.reports_filed.length, 1);
  assert.strictEqual(typeof ex.trust_level, "number");
});

test("LB-8: the purse of Kaalvansh: coins with every change, things, nights; who has none gets none", () => {
  assert.strictEqual(ex.kaalvansh, null);
  store["social/" + C + "/kv_purse"] = { collection: "social", key: "kv_purse", userId: C, version: "v0", value: { owned: { "kestrel/dusk": 1 }, phones: { abcdef1234: 7 }, used: { "kestrel/dusk": 3 }, level: 4, n: { nights: 12 }, tide: 1, tide_embers: 300 } };
  const was = nk.accountGetId, book = nk.walletLedgerList;
  nk.accountGetId = () => ({ wallet: { kauri: 120, moti: 3 } });
  nk.walletLedgerList = () => ({ items: [{ createTime: 5, changeset: { kauri: 120 }, metadata: { reason: "kv_night", order: "abcdef1234:7" } }, { createTime: 4, changeset: { after_coins: 1 } }] });
  const k = call("account_export", C).kaalvansh;
  nk.accountGetId = was; nk.walletLedgerList = book;
  assert.deepStrictEqual([k.kauri, k.moti, k.mohar, k.owned, k.level, k.counted.nights, k.season.embers, k.phones], [120, 3, 0, ["kestrel/dusk"], 4, 12, 300, 1]);
  assert.deepStrictEqual(k.changes, [{ at: 5000, change: { kauri: 120 }, reason: "kv_night" }]);
  assert.ok(!JSON.stringify(k).includes("abcdef1234"), "no phone's name");
});

test("nothing private about anyone else", () => {
  assert.ok(text.indexOf("B's secret reply") < 0, "other people's messages");
  assert.ok(text.indexOf("98765") < 0, "other people's numbers");
  assert.ok(text.indexOf("Bhavna") < 0, "other people's first names");
  assert.ok(text.indexOf(MOD) < 0);
  // who vouched for A: only counts
  assert.ok(JSON.stringify(ex.vouches_received).indexOf(C) < 0);
});

test("never who blocked you, reports about you, or anyone's hidden rating", () => {
  assert.ok(text.indexOf("B's private note") < 0 && text.indexOf("cheating") < 0, "reports about you");
  assert.ok(text.indexOf("A's note") < 0, "even your own report notes are not echoed (they're evidence)");
  assert.strictEqual(ex.blocked_by_me.length, 0, "C blocked A, A blocked nobody");
  assert.ok(text.toLowerCase().indexOf("mmr") < 0);
  assert.ok(!("blocked_by" in ex) && !("reports_about_me" in ex));
});

test("once a day, and nothing personal in the logs", () => {
  assert.throws(() => call("account_export", A), /once a day/);
  later(DAY);
  assert.strictEqual(call("account_export", A).account.username, "export1");
  assert.ok(JSON.stringify(logs).indexOf("export1") < 0 && JSON.stringify(logs).indexOf(A) < 0);
});

console.log(`SOCIAL EXPORT TESTS done (${passed})`);
