// B-11: moderator queue, actions, feature bans, appeals, audit log, safety metrics, SAF-013 fast path, purge.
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
  // Pages of 3 so the paging loops are exercised.
  storageList: (userId, collection, limit, cursor) => {
    const all = Object.keys(store).filter((key) => key.indexOf(collection + "/" + userId + "/") === 0).sort();
    const from = Number(cursor || 0);
    const page = all.slice(from, from + 3).map((key) => ({ ...store[key], value: goValue(store[key].value) }));
    return { objects: page, cursor: from + 3 < all.length ? String(from + 3) : "" };
  },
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
const SYS = "00000000-0000-0000-0000-000000000000";
const u = (i) => "dededede-1010-1010-1010-" + String(i).padStart(12, "0");
const [MOD, A, B, C, D, E] = [1, 2, 3, 4, 5, 6].map(u);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const queue = () => call("mod_reports_list", MOD).reports;
const restrictions = (uid) => call("my_restrictions", uid);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [MOD] }, permissionRead: 0, permissionWrite: 0 }]);
[MOD, A, B, C, D, E].forEach((id, i) => { call("username_set", id, { name: "night" + i }); call("privacy_set", id, { connection_requests: "everyone" }); });

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("moderator RPCs are for admins only", () => {
  for (const name of ["mod_reports_list", "mod_report_resolve", "mod_warn", "mod_ban", "mod_unban", "mod_appeals_list",
    "mod_appeal_decide", "mod_audit_list", "mod_metrics", "mod_purge_deleted"]) {
    assert.throws(() => call(name, A, {}), /Not allowed/, name);
  }
  for (const name of ["my_restrictions", "appeal_submit"]) {
    assert.throws(() => rpc[name]({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/, name);
  }
});

test("the queue shows urgent reports first, then the oldest, with usernames", () => {
  call("report_player", A, { target: B, category: "harassment", note: "rude" });
  later(HOUR);
  call("report_player", C, { target: B, category: "cheating" });
  later(HOUR);
  call("report_player", D, { target: E, category: "underage" });
  const q = queue();
  assert.deepStrictEqual(q.map((r) => r.category), ["underage", "harassment", "cheating"]);
  assert.strictEqual(q[1].reporter_name, "night1");
  assert.strictEqual(q[1].target_name, "night2");
});

test("resolving tells the reporter only the outcome, and is measured", () => {
  const r = queue()[1];
  assert.deepStrictEqual(call("mod_report_resolve", MOD, { report_id: r.id, outcome: "action_taken", note: "warned" }), { ok: true });
  assert.throws(() => call("mod_report_resolve", MOD, { report_id: r.id, outcome: "maybe" }), /action_taken or no_action/);
  assert.throws(() => call("mod_report_resolve", MOD, { report_id: "nope", outcome: "no_action" }), /not found/);
  const note = call("notifications_list", A).items.filter((x) => x.type === "report_outcome")[0];
  assert.deepStrictEqual(note.data, { outcome: "action_taken" });
  assert.strictEqual(note.from, undefined);
  assert.strictEqual(queue().length, 2);
  assert.strictEqual(call("mod_reports_list", MOD, { status: "resolved" }).reports[0].resolvedBy, MOD);
});

test("feature bans stop exactly that feature; 'all' stops everything; temporary bans end", () => {
  call("connection_request", A, { target: B });
  call("connection_respond", B, { request_id: call("connection_requests_incoming", B).requests[0].request_id, accept: true });
  const chatBan = call("mod_ban", MOD, { user: B, feature: "chat", days: 3, reason: "spam" }).ban_id;
  assert.throws(() => call("chat_send", B, { to: A, text: "hi" }), /account restriction/);
  assert.ok(call("chat_send", A, { to: B, text: "hi" }).ok, "others can still write to them");
  assert.ok(call("connection_request", B, { target: C }).ok, "a chat ban doesn't stop connections");
  later(3 * DAY);
  assert.ok(call("chat_send", B, { to: A, text: "back" }).ok, "a 3-day ban ends");
  call("mod_ban", MOD, { user: C, feature: "connections", days: 0, reason: "harassment" });
  assert.throws(() => call("connection_request", C, { target: D }), /account restriction/);
  assert.throws(() => call("connection_respond", C, { request_id: "x", accept: true }), /expired|restriction/);
  call("mod_ban", MOD, { user: D, feature: "all", days: 0, reason: "scam" });
  assert.throws(() => call("connection_request", D, { target: A }), /account restriction/);
  assert.throws(() => call("party_invite", D, { target: A }), /account restriction/);
  assert.strictEqual(sandbox.hasBan(nk, D, "matchmaking"), true);
  assert.strictEqual(sandbox.hasBan(nk, B, "chat"), false, "expired");
  assert.ok(chatBan);
  assert.throws(() => call("mod_ban", MOD, { user: A, feature: "everything", days: 1, reason: "x" }), /Feature must be/);
  assert.throws(() => call("mod_ban", MOD, { user: A, feature: "chat", days: 1.5, reason: "x" }), /whole number/);
  assert.throws(() => call("mod_ban", MOD, { user: A, feature: "chat", days: 1 }), /Give a reason/);
  assert.throws(() => call("mod_ban", MOD, { user: "bob", feature: "chat", days: 1, reason: "x" }), /Unknown player/);
});

test("players see their restrictions and warnings; unban", () => {
  call("mod_warn", MOD, { user: E, reason: "be kind in chat" });
  const ban = call("mod_ban", MOD, { user: E, feature: "dating", days: 7, reason: "inappropriate" }).ban_id;
  const r = restrictions(E);
  assert.deepStrictEqual(r.bans.map((b) => [b.feature, b.reason, b.appeal]), [["dating", "inappropriate", ""]]);
  assert.strictEqual(r.warnings[0].reason, "be kind in chat");
  assert.deepStrictEqual(call("mod_unban", MOD, { user: E, ban_id: ban }), { ok: true });
  assert.deepStrictEqual(restrictions(E).bans, []);
  assert.throws(() => call("mod_unban", MOD, { user: E, ban_id: ban }), /not found/);
});

test("appeals: one per ban, visible to the player, overturning lifts the ban", () => {
  const banC = restrictions(C).bans[0].ban_id;
  assert.throws(() => call("appeal_submit", C, { ban_id: banC, text: "  " }), /a few words/);
  assert.throws(() => call("appeal_submit", C, { ban_id: "nope", text: "please" }), /not found/);
  const a = call("appeal_submit", C, { ban_id: banC, text: "It was a misunderstanding." });
  assert.throws(() => call("appeal_submit", C, { ban_id: banC, text: "again" }), /already appealed/);
  assert.strictEqual(restrictions(C).bans[0].appeal, "open");
  const list = call("mod_appeals_list", MOD).appeals;
  assert.strictEqual(list.length, 1);
  assert.strictEqual(list[0].text, "It was a misunderstanding.");
  assert.throws(() => call("mod_appeal_decide", MOD, { appeal_id: a.appeal_id, decision: "maybe" }), /uphold or overturn/);
  call("mod_appeal_decide", MOD, { appeal_id: a.appeal_id, decision: "overturn" });
  assert.deepStrictEqual(restrictions(C).bans, []);
  assert.ok(call("connection_request", C, { target: E }).ok);
  assert.throws(() => call("mod_appeal_decide", MOD, { appeal_id: a.appeal_id, decision: "uphold" }), /Open appeal not found/);
  // Upholding keeps the ban.
  const banD = restrictions(D).bans[0].ban_id;
  const a2 = call("appeal_submit", D, { ban_id: banD, text: "sorry" });
  call("mod_appeal_decide", MOD, { appeal_id: a2.appeal_id, decision: "uphold" });
  assert.strictEqual(restrictions(D).bans[0].appeal, "upheld");
  assert.strictEqual(sandbox.hasBan(nk, D, "chat"), true);
});

test("SAF-013: two different players' underage reports pause social features (not gameplay) at once", () => {
  later(60 * 1000);
  assert.strictEqual(sandbox.socUnderageSignal(nk, A, B, "r1"), false, "one report alone");
  assert.strictEqual(sandbox.socUnderageSignal(nk, A, B, "r2"), false, "the same reporter twice still counts once");
  assert.strictEqual(sandbox.hasBan(nk, A, "chat"), false);
  assert.strictEqual(sandbox.socUnderageSignal(nk, A, C, "r3"), true);
  for (const f of ["chat", "connections", "dating", "calls", "voice"]) assert.strictEqual(sandbox.hasBan(nk, A, f), true, f);
  assert.strictEqual(sandbox.hasBan(nk, A, "matchmaking"), false, "can still play");
  assert.strictEqual(restrictions(A).bans[0].pending_review, true);
  // Reports more than 7 days apart don't add up.
  sandbox.socUnderageSignal(nk, B, C, "r4");
  later(8 * DAY);
  assert.strictEqual(sandbox.socUnderageSignal(nk, B, D, "r5"), false);
});

test("every moderator action is in the audit log, newest first", () => {
  const actions = call("mod_audit_list", MOD).actions;
  assert.strictEqual(actions[0].action, "restrict_pending_review");
  assert.strictEqual(actions[0].by, "system");
  const kinds = actions.map((x) => x.action);
  for (const kind of ["report_resolve", "ban_chat", "ban_connections", "ban_all", "warn", "ban_dating", "unban", "appeal_overturn", "appeal_uphold"]) {
    assert.ok(kinds.indexOf(kind) >= 0, kind);
  }
  assert.ok(actions.filter((x) => x.by === MOD).length >= 9);
});

test("safety metrics for a day: reports per 1,000 matches, time to first action, actions", () => {
  const d = "2026-12-01";
  for (let i = 0; i < 4; i++) {
    rpc.match_result({ env: {}, node: "t" }, logger, nk, JSON.stringify({ match_id: "mm" + i, teams: 6, duration_s: 960,
      players: [{ user_id: A, team: 0, placement: 1 }, { user_id: B, team: 1, placement: 2 }] }));
  }
  const m = call("mod_metrics", MOD, { day: new Date(sandbox.__now).toISOString().substring(0, 10) });
  assert.strictEqual(m.matches, 4);
  assert.strictEqual(m.reports, 0);
  const first = call("mod_metrics", MOD, { day: d });
  assert.deepStrictEqual(first.reports_by_reason, { harassment: 1, cheating: 1, underage: 1 });
  assert.strictEqual(first.avg_hours_to_first_action, 2, "resolved 2 hours after it was filed");
  assert.strictEqual(first.reports_per_1000_matches, null, "no matches that day");
  assert.ok(first.actions.report_resolve >= 1 && first.actions.ban_chat >= 1);
  assert.throws(() => call("mod_metrics", MOD, { day: "today" }), /Use a day/);
});

test("after 180 days, reports about a deleted account lose ids and evidence (D-109)", () => {
  call("account_delete", E, { confirm: "DELETE" });
  assert.deepStrictEqual(call("mod_purge_deleted", MOD), { purged: 0 }, "too early");
  later(181 * DAY);
  const r = call("mod_purge_deleted", MOD);
  assert.strictEqual(r.purged, 1, "the underage report about E");
  const left = Object.keys(store).filter((key) => key.indexOf("reports/") === 0).map((key) => store[key].value);
  assert.ok(left.every((x) => x.target !== E && x.reporter !== E));
  assert.strictEqual(left.filter((x) => x.target === "deleted")[0].note, "");
  assert.strictEqual(Object.keys(store).filter((key) => key.indexOf("deleted_accounts/") === 0).length, 0);
});

console.log(`SOCIAL MODERATION TESTS done (${passed})`);
