// B-4: vouches and Chemistry, against an in-memory Nakama fake that behaves like the real one
// (conditional writes, wrapped stored values, a test clock).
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
  storageList: () => ({ objects: [] }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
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
const u = (i) => "cccccccc-3333-3333-3333-" + String(i).padStart(12, "0");
const [A, B, C, D, E] = [1, 2, 3, 4, 5].map(u);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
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
const later = (ms) => { sandbox.__now += ms; };
const chem = (a, b) => call("chemistry_get", a, { with: b });

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

[A, B, C, D, E].forEach((id, i) => call("username_set", id, { name: "trust" + i }));

// A + B are a duo (team 0), C + D are a duo (team 1). E is in a different match.
server({ match_id: "m1", players: [
  { user_id: A, team: 0, extracted: true, near_partner_s: 600 }, { user_id: B, team: 0, extracted: true, near_partner_s: 540 },
  { user_id: C, team: 1, extracted: false, near_partner_s: 900 }, { user_id: D, team: 1, near_partner_s: 30 },
], events: [
  { type: "revive", by: A, for: B }, { type: "revive", by: B, for: A }, { type: "revive", by: A, for: B }, { type: "revive", by: A, for: B },
  { type: "vault", by: A, for: B }, { type: "trade_kill", by: C, for: D }, { type: "revive", by: A, for: C },
  { type: "revive", by: A, for: A }, { type: "hack", by: A, for: B }, { type: "rescue", by: A, for: u(99) },
] });

// ---------------------------------------------------------------- vouches

test("vouch RPCs need sign-in and a known category", () => {
  for (const name of ["vouch_give", "vouch_summary", "chemistry_get"]) {
    assert.throws(() => rpc[name]({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/, name);
  }
  assert.throws(() => call("vouch_give", A, { target: B, match_id: "m1", category: "hot" }), /Pick a vouch/);
  assert.throws(() => call("vouch_give", A, { target: A, match_id: "m1", category: "clutch" }), /That's you/);
});

test("you can vouch for teammates and opponents from that match, once per person per match", () => {
  assert.deepStrictEqual(call("vouch_give", A, { target: B, match_id: "m1", category: "clutch" }), { ok: true });
  assert.deepStrictEqual(call("vouch_give", A, { target: C, match_id: "m1", category: "respectful" }), { ok: true });
  assert.throws(() => call("vouch_give", A, { target: B, match_id: "m1", category: "funny" }), /already vouched/);
  assert.throws(() => call("vouch_give", A, { target: E, match_id: "m1", category: "funny" }), /recent match/, "E wasn't there");
  assert.throws(() => call("vouch_give", A, { target: B, match_id: "m9", category: "funny" }), /recent match/, "wrong match");
  assert.throws(() => call("vouch_give", A, { target: B, category: "funny" }), /recent match/);
});

test("badges count different people, never who", () => {
  call("vouch_give", D, { target: B, match_id: "m1", category: "clutch" });
  const s = call("vouch_summary", E, { user_id: B });
  assert.deepStrictEqual(s, { found: true, vouches: { great_teammate: 0, clutch: 2, respectful: 0, good_comms: 0, funny: 0 } });
  assert.strictEqual(JSON.stringify(s).indexOf(A), -1);
  assert.deepStrictEqual(call("profile_get", E, { user_id: B }).vouches.clutch, 2, "badges on the public profile");
  assert.strictEqual(call("vouch_summary", B).vouches.clutch, 2, "your own badges");
  // The same friend vouching again in another match doesn't grow the badge.
  later(HOUR);
  server({ match_id: "m2", players: [{ user_id: A, team: 0 }, { user_id: B, team: 0 }] });
  call("vouch_give", A, { target: B, match_id: "m2", category: "clutch" });
  assert.strictEqual(call("vouch_summary", E, { user_id: B }).vouches.clutch, 2);
});

test("vouching closes 24 hours after the match", () => {
  later(23 * HOUR);
  assert.throws(() => call("vouch_give", B, { target: A, match_id: "m1", category: "funny" }), /recent match/, "m1 was 24 h ago");
  assert.deepStrictEqual(call("vouch_give", B, { target: A, match_id: "m2", category: "funny" }), { ok: true });
});

test("blocks stop vouches and hide badges, with the same answer as a stranger", () => {
  later(HOUR);
  server({ match_id: "m3", players: [{ user_id: C, team: 0 }, { user_id: E, team: 1 }] });
  call("block_player", E, { target: C });
  assert.throws(() => call("vouch_give", C, { target: E, match_id: "m3", category: "funny" }), /recent match/);
  assert.deepStrictEqual(call("vouch_summary", C, { user_id: E }), { found: false });
  call("unblock_player", E, { target: C });
  assert.deepStrictEqual(call("vouch_give", C, { target: E, match_id: "m3", category: "funny" }), { ok: true });
});

test("at most 20 vouches a day", () => {
  later(HOUR);
  const players = [{ user_id: A, team: 0 }];
  for (let i = 0; i < 22; i++) players.push({ user_id: u(100 + i), team: 1 + (i % 5) });
  server({ match_id: "big", players });
  let given = 0;
  for (let i = 0; i < 22; i++) {
    try { call("vouch_give", A, { target: u(100 + i), match_id: "big", category: "good_comms" }); given++; } catch (e) {
      assert.match(e.message, /a lot of vouches today/);
    }
  }
  assert.strictEqual(given, 20, "A's earlier vouches were more than a day ago");
});

// ---------------------------------------------------------------- Chemistry

test("Chemistry is counted for teammates only, from checked events", () => {
  // A+B in m1: match 5 + both extracted 10 + revives 3×6 (the 4th is over the cap) + vault 8 + near 540 s → 4 = 45
  // A+B in m2: match 5 (1 day ago … decay applied on top)
  const ab = chem(A, B);
  assert.strictEqual(ab.found, true);
  assert.strictEqual(ab.matches, 2);
  assert.strictEqual(ab.extractions, 1);
  assert.ok(ab.percent >= 55 && ab.percent <= 57, "≈ 100 × (1 − e^(−50/60)) = 57, slightly faded: " + ab.percent);
  assert.deepStrictEqual(chem(B, A), ab, "the same for both");
  // C+D: match 5 + trade kill 5 + near min(900, 30) → 0; not both extracted.
  const cd = chem(C, D);
  assert.strictEqual(cd.extractions, 0);
  assert.ok(cd.percent >= 15 && cd.percent <= 16, "≈ 100 × (1 − e^(−10/60)) = 15: " + cd.percent);
  assert.deepStrictEqual(chem(A, C), { found: false }, "opponents have no Chemistry");
  assert.deepStrictEqual(chem(A, E), { found: false });
});

test("only the pair can see it; never across a block", () => {
  // There is no way to ask for someone else's pair: chemistry_get reads the caller's own data.
  assert.deepStrictEqual(call("chemistry_get", E, { with: A }), { found: false });
  call("block_player", B, { target: A });
  assert.deepStrictEqual(chem(A, B), { found: false });
  assert.deepStrictEqual(chem(B, A), { found: false });
  call("unblock_player", B, { target: A });
  assert.strictEqual(chem(A, B).found, true);
  assert.throws(() => call("chemistry_get", A, { with: A }), /Unknown player/);
  assert.throws(() => call("chemistry_get", A, {}), /Unknown player/);
  assert.strictEqual(store["social/" + A + "/chemistry"].permissionRead, 0);
});

test("the same match sent twice is counted once", () => {
  const before = chem(C, D);
  server({ match_id: "m1", players: [{ user_id: C, team: 1 }, { user_id: D, team: 1 }], events: [{ type: "rescue", by: C, for: D }] });
  assert.deepStrictEqual(chem(C, D), before);
});

test("Chemistry fades by half every 30 days without playing, and grows when you play again", () => {
  const start = chem(C, D).percent;
  later(30 * DAY);
  const faded = chem(C, D).percent;
  assert.ok(faded >= 7 && faded <= 9, "about half the points: " + faded);
  server({ match_id: "m4", players: [{ user_id: C, team: 0, extracted: true }, { user_id: D, team: 0, extracted: true }],
    events: [{ type: "rescue", by: C, for: D }] });
  const again = chem(C, D);
  assert.ok(again.percent > start, "5 + 10 + 12 more points");
  assert.strictEqual(again.matches, 2);
});

test("the friends list shows Chemistry to the friend only", () => {
  call("privacy_set", B, { connection_requests: "everyone" });
  call("connection_request", A, { target: B });
  call("connection_respond", B, { request_id: call("connection_requests_incoming", B).requests[0].request_id, accept: true });
  assert.strictEqual(call("connection_list", A).connections[0].chemistry, chem(A, B).percent);
  assert.strictEqual(JSON.stringify(call("profile_get", E, { user_id: A })).indexOf("chem"), -1, "never on profiles");
});

console.log(`SOCIAL TRUST TESTS done (${passed})`);
