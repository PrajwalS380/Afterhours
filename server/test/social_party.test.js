// B-9: parties of two, invites, ready check, play again, and the pure duo-forming function for matchmaking.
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
const u = (i) => "bcbcbcbc-8888-8888-8888-" + String(i).padStart(12, "0");
const [A, B, C, D, E] = [1, 2, 3, 4, 5].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const formDuos = (...a) => clone(sandbox.formDuos(...a));   // plain copy: the sandbox is another JS realm
const party = (uid) => call("party_get", uid).party;
const memberIds = (uid) => { const p = party(uid); return p ? p.members.map((m) => m.user_id).sort() : null; };
const invite = (from, to) => call("party_invite", from, { target: to });
const acceptLast = (uid) => call("party_accept", uid, { invite_id: call("party_get", uid).invites.pop().invite_id });
let mid = 0;
const match = (players) => JSON.parse(rpc.match_result({ env: {}, node: "t" }, logger, nk, JSON.stringify({
  match_id: "p" + (++mid), teams: 6, duration_s: 960, players })));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

[A, B, C, D, E].forEach((id, i) => call("username_set", id, { name: "party" + i }));
// A and B are connections; A and C were teammates; D is a stranger to A.
call("privacy_set", B, { connection_requests: "everyone" });
call("connection_request", A, { target: B });
call("connection_respond", B, { request_id: call("connection_requests_incoming", B).requests[0].request_id, accept: true });
match([{ user_id: A, team: 0, placement: 1 }, { user_id: C, team: 0, placement: 1 }, { user_id: D, team: 1, placement: 2 }]);

test("party RPCs need sign-in", () => {
  for (const name of ["party_invite", "party_accept", "party_decline", "party_leave", "party_ready", "party_get", "play_again"]) {
    assert.throws(() => rpc[name]({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/, name);
  }
  assert.deepStrictEqual(call("party_get", A), { party: null, invites: [] });
});

test("invite only connections and recent teammates, never across a block", () => {
  assert.throws(() => invite(A, D), /connections, recent teammates, crewmates/, "D was an opponent");
  assert.throws(() => invite(A, E), /connections, recent teammates, crewmates/);
  assert.ok(invite(A, C).ok, "recent teammate");
  call("block_player", B, { target: A });
  assert.throws(() => invite(A, B), /connections, recent teammates, crewmates/, "same answer when blocked");
  call("unblock_player", B, { target: A });
  // the block also removed the connection (socOnBlock isn't wired yet in safety.ts; the read check hides it anyway)
});

test("an invite shows up for the receiver (with a notification) and accepting forms a party of two", () => {
  const inv = call("party_get", C).invites;
  assert.strictEqual(inv.length, 1);
  assert.strictEqual(inv[0].from.username, "party0");
  assert.ok(call("notifications_list", C).items.some((x) => x.type === "party_invite"));
  const r = acceptLast(C);
  assert.deepStrictEqual(r.party.members.map((m) => m.user_id).sort(), [A, C].sort());
  assert.strictEqual(r.party.leader, A);
  assert.deepStrictEqual(memberIds(A), [A, C].sort());
  assert.throws(() => invite(A, C), /full/);
});

test("ready check", () => {
  assert.strictEqual(call("party_ready", C, { ready: true }).party.members.filter((m) => m.ready).length, 1);
  assert.strictEqual(call("party_ready", A, { ready: true }).party.members.every((m) => m.ready), true);
  assert.throws(() => call("party_ready", D, { ready: true }), /not in a party/);
});

test("leaving dissolves a party of two; invites expire after 5 minutes; declining is silent", () => {
  call("party_leave", C);
  assert.strictEqual(party(A), null);
  assert.strictEqual(party(C), null);
  invite(A, C);
  later(5 * 60 * 1000 + 1);
  assert.deepStrictEqual(call("party_get", C).invites, []);
  invite(A, C);
  const id = call("party_get", C).invites[0].invite_id;
  later(1000);
  assert.throws(() => call("party_accept", C, { invite_id: "nope" }), /expired/);
  assert.deepStrictEqual(call("party_decline", C, { invite_id: id }), { ok: true });
  assert.deepStrictEqual(call("party_get", C).invites, []);
  assert.strictEqual(call("notifications_list", A).items.filter((x) => x.type.indexOf("party") >= 0).length, 0, "A isn't told");
});

test("joining another party leaves the old one", () => {
  invite(A, C);
  acceptLast(C);
  // B and A are connected (the earlier block removed nothing yet: socOnBlock isn't called from block_player).
  call("privacy_set", B, { connection_requests: "everyone" });
  if (!call("connection_list", A).connections.some((c) => c.user_id === B)) {
    call("connection_request", A, { target: B });
    call("connection_respond", B, { request_id: call("connection_requests_incoming", B).requests[0].request_id, accept: true });
  }
  call("party_leave", A);
  invite(B, A);
  acceptLast(A);
  assert.deepStrictEqual(memberIds(A), [A, B].sort());
  assert.strictEqual(party(C), null);
});

test("play again: both must tap within 2 minutes; one tap alone does nothing and tells nobody", () => {
  match([{ user_id: D, team: 0, placement: 2 }, { user_id: E, team: 0, placement: 2 }, { user_id: A, team: 1, placement: 1 }]);
  assert.throws(() => call("play_again", D, { target: A }), /last partner/, "A was an opponent");
  assert.deepStrictEqual(call("play_again", D, { target: E }), { waiting: true });
  assert.strictEqual(call("notifications_list", E).items.length, 0, "no notification spam");
  later(2 * 60 * 1000 + 1);
  assert.deepStrictEqual(call("play_again", E, { target: D }), { waiting: true }, "D's tap ran out");
  later(30 * 1000);
  const r = call("play_again", D, { target: E });
  assert.ok(r.ok);
  assert.deepStrictEqual(r.party.members.map((m) => m.user_id).sort(), [D, E].sort());
  call("block_player", E, { target: D });
  assert.throws(() => call("play_again", E, { target: D }), /last partner/);
});

test("formDuos: parties stay together, solos pair by MMR, never across a block", () => {
  const e = (id, mmr, waited, blocked, members) => ({ id, members: members || [id], mmr, waited_s: waited || 0, blocked: blocked || [] });
  const r = formDuos([
    e("p1", 1200, 10, [], ["x1", "x2"]),
    e("s1", 1000), e("s2", 1050), e("s3", 1500), e("s4", 1480, 0, ["s5"]), e("s5", 1490),
  ]);
  const pairs = r.duos.map((d) => d.members.slice().sort().join("+")).sort();
  assert.deepStrictEqual(pairs, ["s1+s2", "s3+s4", "x1+x2"].sort());
  assert.deepStrictEqual(r.waiting, ["s5"], "s5 can't be paired with s4 (blocked) and nobody else is close");
  assert.deepStrictEqual(r.duos.map((d) => d.mmr), [1025, 1200, 1490], "sorted by rating for fair lobbies");
});

test("formDuos: the allowed gap widens with waiting time", () => {
  const e = (id, mmr, waited) => ({ id, members: [id], mmr, waited_s: waited, blocked: [] });
  assert.deepStrictEqual(formDuos([e("a", 1000, 0), e("b", 1400, 0)]).waiting.sort(), ["a", "b"]);
  assert.deepStrictEqual(formDuos([e("a", 1000, 65), e("b", 1400, 65)]).duos.length, 1, "500 allowed after 60 s");
  assert.deepStrictEqual(formDuos([e("a", 1000, 95), e("b", 3000, 10)]).duos.length, 0, "both must allow the gap");
  assert.deepStrictEqual(formDuos([e("a", 1000, 95), e("b", 3000, 95)]).duos.length, 1, "anyone after 90 s");
});

test("socDuoEntries reads MMR and blocks (both ways) from storage", () => {
  const entries = sandbox.socDuoEntries(nk, [{ id: D, members: [D], waited_s: 5 }, { id: E, members: [E], waited_s: 5 }, { id: "pab", members: [A, B] }]);
  assert.strictEqual(entries.length, 3);
  assert.ok(entries[0].blocked.indexOf(E) >= 0, "D is blocked BY E");
  assert.ok(entries[1].blocked.indexOf(D) >= 0, "E blocked D");
  const [ma, mb] = [sandbox.socMmrOf(nk, A).mmr, sandbox.socMmrOf(nk, B).mmr];
  assert.strictEqual(entries[2].mmr, 0.6 * Math.max(ma, mb) + 0.4 * Math.min(ma, mb), "MM-002 AC3: weighted toward the stronger player");
  assert.strictEqual(formDuos(entries, { band_s: [[0, 100000]] }).duos.filter((d) => d.members.length === 2 && d.members.indexOf(D) >= 0).length, 0);
});

test("deleting an account leaves its party and clears its invites", () => {
  invite(C, A);
  call("account_delete", A, { confirm: "DELETE" });
  assert.strictEqual(party(B), null, "B's party with A is gone");
  const left = Object.keys(store).filter((key) => JSON.stringify(store[key].value).indexOf(A) >= 0 &&
    key.indexOf("reports/") !== 0 && key.indexOf("deleted_accounts/") !== 0 && !/report_log$/.test(key) &&
    !/^safety\/[^/]+\/(blocks|mutes)$/.test(key));   // other people's own block/mute lists stay theirs (D-109)
  assert.deepStrictEqual(left, [], "nothing else mentions A: " + left.map((key) => key + " " + JSON.stringify(store[key].value)).join(" | "));
});

console.log(`SOCIAL PARTY TESTS done (${passed})`);
