// B-14: date invites (Trust Level, Chemistry, bans, kill switch), silent decline, ending a date instantly with
// report/block shortcuts, and conversation cards that open with the reveal level.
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
const SYS = "00000000-0000-0000-0000-000000000000";
const u = (i) => "a1a1a1a1-1414-1414-1414-" + String(i).padStart(12, "0");
const [MOD, A, B, C, D] = [1, 2, 3, 4, 5].map(u);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const put = (uid, key, value) => nk.storageWrite([{ collection: "social", key, userId: uid, value, permissionRead: 0, permissionWrite: 0 }]);
const trust2 = (uid) => { put(uid, "progress", { matches: 12 }); put(uid, "vouches", { by: { funny: ["33333333-0000-0000-0000-000000000001", "33333333-0000-0000-0000-000000000002", "33333333-0000-0000-0000-000000000003"] } }); };
const connect = (a, b) => {
  call("privacy_set", b, { connection_requests: "everyone" });
  call("connection_request", a, { target: b });
  const r = call("connection_requests_incoming", b).requests.filter((x) => x.from.user_id === a)[0];
  call("connection_respond", b, { request_id: r.request_id, accept: true });
};
const notes = (uid, type) => call("notifications_list", uid).items.filter((x) => x.type === type);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [MOD] }, permissionRead: 0, permissionWrite: 0 }]);
[MOD, A, B, C, D].forEach((id, i) => call("username_set", id, { name: "dater" + i }));
connect(A, B);
connect(A, C);
connect(A, D);
// A and B played a great match together (Chemistry ≈ 55 %); A and C only met as opponents.
rpc.match_result({ env: {}, node: "t" }, logger, nk, JSON.stringify({ match_id: "m1", teams: 6, duration_s: 960, players: [
  { user_id: A, team: 0, placement: 1, extracted: true, near_partner_s: 600 }, { user_id: B, team: 0, placement: 1, extracted: true, near_partner_s: 600 },
  { user_id: C, team: 1, placement: 2 }], events: [{ type: "revive", by: A, for: B }, { type: "vault", by: A, for: B }] }));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("date RPCs need sign-in; spots and times are checked", () => {
  for (const name of ["date_invite", "date_respond", "date_list", "date_end", "date_prompts"]) {
    assert.throws(() => rpc[name]({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/, name);
  }
  assert.throws(() => call("date_invite", A, { to: B, spot: "old_cinema" }), /isn't open yet/, "DATE-006: cinema and drive come later");
  assert.throws(() => call("date_invite", A, { to: B, at: sandbox.__now + 8 * DAY }), /next 7 days/);
  assert.throws(() => call("date_invite", A, { to: A }), /Unknown player/);
});

test("both need Trust Level 2 and enough Chemistry, with one answer for anything about the other person", () => {
  assert.throws(() => call("date_invite", A, { to: B }), /Trust Level 2/);
  later(8 * DAY);
  trust2(A);
  assert.throws(() => call("date_invite", A, { to: B }), /can't invite this player to a date yet/, "B isn't Level 2");
  trust2(B);
  trust2(C);
  assert.throws(() => call("date_invite", A, { to: C }), /can't invite this player to a date yet/, "no Chemistry with C");
  assert.ok(call("date_invite", A, { to: B }).ok);
});

test("the invite reaches B; one waiting invite per pair", () => {
  const n = notes(B, "date_invite")[0];
  assert.deepStrictEqual(n.data.spot, "rooftop");
  const inv = call("date_list", B).invites;
  assert.strictEqual(inv.length, 1);
  assert.strictEqual(inv[0].from.username, "dater1");
  assert.throws(() => call("date_invite", A, { to: B }), /already invited/);
});

test("declining is silent; accepting makes a date and tells the inviter", () => {
  call("date_respond", B, { invite_id: call("date_list", B).invites[0].invite_id, accept: false });
  assert.strictEqual(notes(A, "date_accepted").length, 0);
  assert.throws(() => call("date_respond", B, { invite_id: "gone", accept: true }), /expired/);
  const at = sandbox.__now + 2 * HOUR;
  call("date_invite", A, { to: B, at });
  const r = call("date_respond", B, { invite_id: call("date_list", B).invites[0].invite_id, accept: true });
  assert.strictEqual(r.date.with.user_id, A);
  assert.strictEqual(r.date.at, at);
  assert.strictEqual(r.date.status, "scheduled");
  assert.strictEqual(notes(A, "date_accepted")[0].from.user_id, B);
  assert.strictEqual(call("date_list", A).dates[0].date_id, r.date.date_id);
});

test("conversation cards: same order for both, more decks as the reveal level rises", () => {
  const id = call("date_list", A).dates[0].date_id;
  const a = call("date_prompts", A, { date_id: id }).cards;
  const b = call("date_prompts", B, { date_id: id }).cards;
  assert.strictEqual(a.length, 24, "deck 1 at Level 1");
  assert.deepStrictEqual(a.map((c) => c.id), b.map((c) => c.id), "same order");
  assert.notDeepStrictEqual(a.map((c) => c.id), a.map((c) => c.id).slice().sort((x, y) => x - y), "shuffled");
  call("reveal_set", A, { with: B, level: 2 });
  call("reveal_set", B, { with: A, level: 2 });
  assert.strictEqual(call("date_prompts", A, { date_id: id }).cards.length, 44);
  assert.throws(() => call("date_prompts", C, { date_id: id }), /not found/, "only the two of them");
});

test("every card passes our own strict filter (respectful, nothing explicit)", () => {
  const cards = vm.runInContext("DATE_CARDS", sandbox);
  assert.strictEqual(cards.length, 60);
  for (const c of cards) {
    const r = sandbox.safetyCheck(c[3], { shieldContacts: true, filter: "strict" });
    assert.ok(r.masked.length === 0 && r.scam.length === 0 && !r.contactHidden, c[3]);
  }
});

test("either person ends a date at once, with no reason; the other just sees 'date ended'", () => {
  const id = call("date_list", B).dates[0].date_id;
  assert.deepStrictEqual(call("date_end", B, { date_id: id }), { ok: true });
  const n = notes(A, "date_ended")[0];
  assert.deepStrictEqual(n.data, { date_id: id });
  assert.strictEqual(n.from, undefined, "never who or why");
  assert.strictEqual(call("date_list", A).dates[0].status, "ended");
  assert.strictEqual(call("date_list", B).dates[0].ended_by_me, true);
  assert.throws(() => call("date_prompts", A, { date_id: id }), /not found/);
  assert.ok(call("date_end", A, { date_id: id }).ok, "ending twice is harmless");
  assert.throws(() => call("date_end", C, { date_id: id }), /not found/);
  assert.ok(sandbox.socTrustLevel(nk, B) >= 2, "no penalty for ending");
});

test("report and block shortcuts when ending a date", () => {
  call("date_invite", A, { to: B });
  const d = call("date_respond", B, { invite_id: call("date_list", B).invites[0].invite_id, accept: true }).date;
  assert.throws(() => call("date_end", B, { date_id: d.date_id, report: { category: "rude" } }), /report reason/);
  call("date_end", B, { date_id: d.date_id, report: { category: "harassment", note: "made me uncomfortable" }, block: true });
  const r = call("mod_reports_list", MOD).reports.filter((x) => x.source === "date")[0];
  assert.deepStrictEqual([r.reporter, r.target, r.category, r.dateId], [B, A, "harassment", d.date_id]);
  assert.strictEqual(sandbox.isBlocked(nk, A, B), true);
  assert.deepStrictEqual(call("connection_list", B).connections.filter((c) => c.user_id === A), []);
  assert.deepStrictEqual(call("date_list", A).dates, [], "blocking forgets their dates");
});

test("a dating ban or the 'dates' kill switch stops invites", () => {
  // A + D: give them Chemistry first.
  rpc.match_result({ env: {}, node: "t" }, logger, nk, JSON.stringify({ match_id: "m2", teams: 6, duration_s: 960, players: [
    { user_id: A, team: 0, placement: 1, extracted: true, near_partner_s: 600 }, { user_id: D, team: 0, placement: 1, extracted: true, near_partner_s: 600 }],
    events: [{ type: "revive", by: A, for: D }, { type: "vault", by: A, for: D }] }));
  trust2(D);
  call("mod_ban", MOD, { user: A, feature: "dating", days: 1, reason: "test" });
  assert.throws(() => call("date_invite", A, { to: D }), /aren't available/);
  later(DAY + 1);
  call("config_set", MOD, { flags: { dates: { enabled: true, kill: true } } });
  assert.throws(() => call("date_invite", A, { to: D }), /aren't available/);
  call("config_set", MOD, { flags: { dates: { enabled: true } } });
  assert.ok(call("date_invite", A, { to: D }).ok);
});

test("invites run out after 24 hours, and 10 a day at most", () => {
  later(DAY + 1);
  assert.deepStrictEqual(call("date_list", D).invites, []);
  for (let i = 0; i < 9; i++) {
    call("date_invite", A, { to: D });
    call("date_respond", D, { invite_id: call("date_list", D).invites[0].invite_id, accept: false });
  }
  call("date_invite", A, { to: D });
  call("date_respond", D, { invite_id: call("date_list", D).invites[0].invite_id, accept: false });
  assert.throws(() => call("date_invite", A, { to: D }), /a lot of invites today/);
});

console.log(`SOCIAL DATES TESTS done (${passed})`);
