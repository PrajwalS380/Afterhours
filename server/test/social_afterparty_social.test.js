// MM-004 party invites from crewmates and the Afterparty; CON-002 paired emotes that need acceptance (+ cooldown);
// CON-003 the rematch vote: more than half of the real players, blocks never in one lobby, a time limit.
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
const wallets = {};
const ledger = {};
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
  storageList: () => ({ objects: [] }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  walletUpdate: (userId, changeset, metadata) => {
    const next = { ...(wallets[userId] || {}) };
    for (const c in changeset) {
      next[c] = (next[c] || 0) + changeset[c];
      if (next[c] < 0) throw new Error("wallet update rejected, negative value");
    }
    wallets[userId] = next;
    (ledger[userId] = ledger[userId] || []).unshift({ changeset: clone(changeset), metadata: clone(metadata) });
    return {};
  },
  accountGetId: (userId) => ({ wallet: JSON.stringify(wallets[userId] || {}) }),
};
const logs = [];
// B-0: players have passed the account gate (adult + current terms).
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
const logger = { info: (...a) => logs.push(a.join(" ")), warn: (...a) => logs.push(a.join(" ")), error: (...a) => logs.push(a.join(" ")) };
const u = (i) => "cdcdcdcd-6666-6666-6666-" + String(i).padStart(12, "0");
const [A, B, C, D, E, F] = [1, 2, 3, 4, 5, 6].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const fails = (name, uid, body, re) => assert.throws(() => call(name, uid, body), re);
// Groups of 2+ agree on the board first (SYS-M5); these tests drive the accusation itself (SYS-M6) directly.
const acc = (uid, body) => plain(sandbox.mysAccuse(nk, logger, uid, sandbox.mysLoadForMember(nk, uid, body.case_id),
  sandbox.mysCheckAnswer(sandbox.mysTemplateById(sandbox.mysCaseLoad(nk, body.case_id).templateId), body.answer)));
const accFails = (uid, body, re) => assert.throws(() => acc(uid, body), re);
const server = (name, body) => JSON.parse(rpc[name]({ env: {}, node: "t" }, logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const SYS = "00000000-0000-0000-0000-000000000000";
const plain = (x) => JSON.parse(JSON.stringify(x));
let mid = 0;
const P = (id, team, extra) => Object.assign({ user_id: id, team, placement: team + 1, extracted: true, alive_s: 600 }, extra || {});
const huntMatch = (caseId, players, events) => server("match_result", { match_id: "ch" + (++mid), mode: "clue_hunt", teams: 6,
  duration_s: 960, players, events: events || [], case_id: caseId });
const lastCall = (players) => server("match_result", { match_id: "lc" + (++mid), mode: "last_call", teams: 6, duration_s: 960, players });
const caseOf = (id) => plain(sandbox.mysCaseLoad(nk, id));
const tpl = (c) => plain(sandbox.mysTemplateById(c.templateId));
const wrongAnswer = (c, right) => {   // an answer with exactly `right` slots correct
  const t = tpl(c);
  const out = {};
  t.slots.forEach((s, i) => { out[s.id] = i < right ? c.truth[s.id] : s.candidates.find((x) => x.id !== c.truth[s.id]).id; });
  return out;
};
const coins = (uid) => sandbox.socBalance(nk, uid);
const xp = (uid) => call("progress_get", uid).xp;
const setConfig = (values) => nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 1, flags: {}, values } }]);

// The truth must never appear before a group's case is solved or closed (AC1, SYS-M1 AC5).
const SECRET = ["truth", "rules", "seed", "subSeed", "herring", "values", "op", "if", "templateVersion", "answer", "missed"];
const keysOf = (x, out = []) => { if (x && typeof x === "object") for (const [k, v] of Object.entries(x)) { out.push(k); keysOf(v, out); } return out; };
const noSecrets = (label, payload) => keysOf(plain(payload)).forEach((k) => assert.ok(!SECRET.includes(k), label + " leaks " + k));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "sleuth" + i }));
const G = u(80);
call("username_set", G, { name: "latecomer" });
const join = (uid, id) => call("afterparty_join", uid, { match_id: id });
const room = (uid, id) => call("afterparty_get", uid, { match_id: id });
const react = (uid, id, emote, to) => { later(1600); return call("afterparty_react", uid, { match_id: id, emote, to }); };
later(1000);
lastCall([P(A, 0), P(B, 1), P(C, 2), P(D, 3)]);
const M1 = "lc" + mid;
[A, B, C, D].forEach((x) => join(x, M1));

test("MM-004: invites from crewmates and from people in the same Afterparty; never across a block", () => {
  fails("party_invite", A, { target: E }, /crewmates and people from your Afterparty/);
  const crew = call("crew_create", A, { name: "Pier Rats", join: "open" }).crew;
  call("crew_join", E, { crew_id: crew.crew_id });
  assert.strictEqual(call("party_invite", A, { target: E }).ok, true, "a crewmate");
  fails("party_invite", B, { target: C }, /Afterparty/, "an opponent, without saying where from");
  assert.strictEqual(call("party_invite", B, { target: C, match_id: M1 }).ok, true, "both in this Afterparty");
  fails("party_invite", B, { target: G, match_id: M1 }, /Afterparty/, "G isn't in the room");
  call("block_player", D, { target: B });
  fails("party_invite", B, { target: D, match_id: M1 }, /Afterparty/);
});

test("CON-002: toast and high-five need a target and only happen when accepted; others see them only then", () => {
  fails("afterparty_react", A, { match_id: M1, emote: "toast" }, /Pick who/);
  const r = react(A, M1, "toast", C);
  assert.ok(r.reaction_id);
  const mine = room(A, M1).reactions.find((x) => x.reaction_id === r.reaction_id);
  assert.deepStrictEqual([mine.pending, mine.to], [true, C]);
  assert.ok(room(C, M1).reactions.some((x) => x.reaction_id === r.reaction_id), "the receiver sees it");
  assert.ok(!room(B, M1).reactions.some((x) => x.reaction_id === r.reaction_id), "the rest of the room doesn't, yet");
  fails("afterparty_accept", B, { match_id: M1, reaction_id: r.reaction_id }, /no longer waiting/, "only the receiver accepts");
  assert.deepStrictEqual(call("afterparty_accept", C, { match_id: M1, reaction_id: r.reaction_id }), { ok: true });
  assert.strictEqual(room(B, M1).reactions.find((x) => x.reaction_id === r.reaction_id).pending, false, "now everyone sees it");
  // Ignored: it expires after 30 s.
  const h = react(B, M1, "high_five", A);
  later(31000);
  fails("afterparty_accept", A, { match_id: M1, reaction_id: h.reaction_id }, /no longer waiting/);
  assert.ok(!room(A, M1).reactions.some((x) => x.reaction_id === h.reaction_id), "an ignored one disappears");
  // Plain emotes still work without a target; spam has a cooldown.
  later(2000);
  call("afterparty_react", C, { match_id: M1, emote: "wave" });
  fails("afterparty_react", C, { match_id: M1, emote: "gg" }, /Slow down/);
});

test("CON-003: a tie is not a majority; the vote ends after 60 s with no rematch", () => {
  const r1 = call("afterparty_rematch", A, { match_id: M1, yes: true });
  assert.deepStrictEqual([r1.rematch.yes, r1.rematch.needed, r1.rematch.result], [1, 3, ""]);
  const r2 = call("afterparty_rematch", C, { match_id: M1, yes: true });
  assert.deepStrictEqual([r2.rematch.yes, r2.rematch.result], [2, ""], "2 of 4 is a tie: not enough");
  later(61000);
  assert.strictEqual(room(A, M1).rematch.result, "failed");
  fails("afterparty_rematch", B, { match_id: M1, yes: true }, /vote has ended/);
  assert.deepStrictEqual(plain(sandbox.socRematchFor(nk, A)), []);
});

test("CON-003: more than half of the real players → one lobby for find_match, never two who blocked each other", () => {
  later(1000);
  lastCall([P(A, 0), P(B, 1), P(C, 2), P(D, 3), P(E, 4)]);
  const M2 = "lc" + mid;
  [A, B, C, D, E].forEach((x) => join(x, M2));
  call("afterparty_rematch", B, { match_id: M2, yes: true });
  call("afterparty_rematch", D, { match_id: M2, yes: true });        // D blocked B (earlier test): D is left out
  call("afterparty_rematch", E, { match_id: M2, yes: false });
  const r = call("afterparty_rematch", A, { match_id: M2, yes: true });
  assert.deepStrictEqual([r.rematch.yes, r.rematch.needed, r.rematch.result], [3, 3, "requeued"]);
  assert.deepStrictEqual(plain(sandbox.socRematchFor(nk, A)).sort(), [A, B].sort(), "B and A; D blocked B, so D isn't put with them");
  assert.deepStrictEqual(plain(sandbox.socRematchFor(nk, D)), [], "D isn't in the lobby");
  assert.ok(logs.some((l) => l === "rematch agreed players=2"));
  fails("afterparty_rematch", C, { match_id: M2, yes: true }, /vote has ended/, "decided");
  later(6 * 60 * 1000);
  assert.deepStrictEqual(plain(sandbox.socRematchFor(nk, A)), [], "the lobby is only kept for 5 minutes");
});

console.log(`afterparty social: ${passed} tests passed`);
