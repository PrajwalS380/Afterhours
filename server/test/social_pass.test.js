// B-32: Night Pass, free track only: points from match XP and challenges, fixed store cosmetics, no paid track.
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
const u = (i) => "abababab-7777-7777-7777-" + String(i).padStart(12, "0");
const [A, B, C, D, E] = [1, 2, 3, 4, 5].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const report = (body) => JSON.parse(rpc.match_result({ env: {}, node: "t" }, logger, nk, JSON.stringify(body)));
const later = (ms) => { sandbox.__now += ms; };
const progress = (uid) => call("progress_get", uid);
const mmr = (uid) => sandbox.socMmrOf(nk, uid).mmr;
const P = (id, team, placement, extra) => Object.assign({ user_id: id, team, placement }, extra || {});
let mid = 0;
const lc = (players, extra) => report(Object.assign({ match_id: "m" + (++mid), mode: "last_call", teams: 6, duration_s: 960, players }, extra || {}));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const SYS = "00000000-0000-0000-0000-000000000000";
const DAY = 24 * 60 * 60 * 1000;
[A, B, C].forEach((id, i) => call("username_set", id, { name: "pass" + i }));
const setConfig = (values) => nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 1, flags: {}, values } }]);
const pass = (uid) => call("pass_get", uid);
const match = () => lc([P(A, 0, 1, { extracted: true, alive_s: 900, revives: 2, eliminations: 2, cash: 500 }), P(B, 0, 1, { extracted: true, alive_s: 900 }),
  P(C, 1, 2, { alive_s: 300 })]);

test("free track only: fixed store cosmetics, nothing to buy", () => {
  const p = pass(A);
  assert.strictEqual(p.paid_track, false);
  assert.strictEqual(p.points, 0);
  const catalog = call("store_list", A).items.map((i) => i.id);
  assert.ok(p.levels.length >= 5 && p.levels.every((l) => catalog.indexOf(l.item) >= 0), "every reward is a store cosmetic");
  assert.ok(p.levels.every((l, i) => i === 0 || l.at > p.levels[i - 1].at));
  assert.deepStrictEqual(Object.keys(rpc).filter((n) => /pass/.test(n)).sort(), ["pass_claim", "pass_get"], "no buy endpoint");
});

test("points come from match XP; levels unlock; a reward is claimed once and owned", () => {
  match();
  const xp = call("progress_get", A).xp;
  assert.strictEqual(pass(A).points, xp);
  assert.throws(() => call("pass_claim", A, { level: 8 }), /Not unlocked yet/);
  assert.ok(pass(A).levels[0].unlocked);
  const r = call("pass_claim", A, { level: 1 });
  assert.strictEqual(r.item, "acc_round_glasses");
  assert.ok(call("store_list", A).owned.indexOf("acc_round_glasses") >= 0);
  assert.throws(() => call("pass_claim", A, { level: 1 }), /Already claimed/);
  assert.throws(() => call("pass_claim", A, { level: 99 }), /Pick a level/);
});

test("claiming a challenge adds 50 pass points", () => {
  const before = pass(A).points;
  const done = call("challenges_get", A).daily.filter((c) => c.done && !c.claimed)[0];
  assert.ok(done, "a daily challenge is done after the match");
  call("challenge_claim", A, { id: done.id });
  assert.strictEqual(pass(A).points, before + 50);
});

test("a new season starts from 0", () => {
  setConfig({ season: { id: "s1", name: "S1", start: sandbox.__now - 1000, end: sandbox.__now + 30 * DAY } });
  assert.strictEqual(pass(A).points, 0);
  assert.strictEqual(pass(A).season, "s1");
  assert.ok(pass(A).levels.every((l) => !l.claimed));
});

test("the track can come from remote config; anything that isn't a store cosmetic is dropped", () => {
  setConfig({ night_pass: [{ at: 100, item: "frame_neon_border" }, { at: 50, item: "emote_slow_clap" }, { at: 200, item: "xp_boost_2x" },
    { at: 300, item: "emote_umbrella_twirl" }] });
  assert.deepStrictEqual(pass(A).levels.map((l) => [l.at, l.item]), [[100, "frame_neon_border"], [300, "emote_umbrella_twirl"]],
    "points must go up and only cosmetics count");
  setConfig({ night_pass: [{ at: 10, item: "xp_boost_2x" }] });
  assert.strictEqual(pass(A).levels[0].item, "acc_round_glasses", "nothing valid: the default track");
});

console.log("SOCIAL PASS TESTS done (" + passed + ")");
