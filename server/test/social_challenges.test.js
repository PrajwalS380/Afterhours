// B-22: daily and weekly challenges from match reports only (never social actions), paid through the coin ledger.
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
[A, B, C, D].forEach((id, i) => call("username_set", id, { name: "chal" + i }));
const get = (uid) => call("challenges_get", uid);
const all = (uid) => { const g = get(uid); return g.daily.concat(g.weekly); };
const find = (uid, id) => all(uid).filter((c) => c.id === id)[0];
const setPool = (values) => nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 1, flags: {}, values } }]);
// A whole pool where every challenge is easy to reach, so tests know exactly what each player has.
const easy = [
  { id: "d_play1", period: "daily", stat: "matches", target: 1, coins: 20, title: "Play a match" },
  { id: "d_rev1", period: "daily", stat: "revives", target: 2, coins: 25, title: "Revive twice" },
  { id: "d_win1", period: "daily", stat: "wins", target: 1, coins: 30, title: "Win" },
  { id: "d_spare", period: "daily", stat: "cash", target: 100, coins: 10, title: "Carry out 100 Cash" },
  { id: "w_a", period: "weekly", stat: "matches", target: 3, coins: 60, title: "a" },
  { id: "w_b", period: "weekly", stat: "extractions", target: 2, coins: 60, title: "b" },
  { id: "w_c", period: "weekly", stat: "eliminations", target: 3, coins: 60, title: "c" },
  { id: "w_d", period: "weekly", stat: "vaults", target: 1, coins: 60, title: "d" },
  { id: "w_e", period: "weekly", stat: "alive_min", target: 30, coins: 60, title: "e" },
  { id: "w_f", period: "weekly", stat: "rescues", target: 1, coins: 60, title: "f" },
];
const match = (extraA, events) => lc([P(A, 0, 1, Object.assign({ extracted: true, alive_s: 900, revives: 1, eliminations: 2, cash: 100 }, extraA || {})),
  P(B, 0, 1, { extracted: true, alive_s: 900 }), P(C, 1, 2, { alive_s: 300 })], events ? { events } : {});

test("3 daily and 5 weekly, the same all day, with reset times in India time", () => {
  const g = get(A);
  assert.strictEqual(g.daily.length, 3);
  assert.strictEqual(g.weekly.length, 5);
  assert.deepStrictEqual(get(A).daily.map((c) => c.id), g.daily.map((c) => c.id), "stable");
  assert.ok(g.resets.daily_at > sandbox.__now && g.resets.daily_at - sandbox.__now <= DAY);
  assert.strictEqual((g.resets.daily_at + 5.5 * 3600000) % DAY, 0, "midnight IST");
  assert.strictEqual(new Date(g.resets.weekly_at + 5.5 * 3600000).getUTCDay(), 1, "Monday");
  assert.deepStrictEqual(g.rerolls, { daily: 1, weekly: 1 });
  assert.strictEqual(g.coins_cap, 200);
});

test("no challenge in the pool can count a social action (CON-009)", () => {
  const stats = vm.runInContext("CH_STATS", sandbox);
  for (const bad of ["requests", "connections", "messages", "vouches", "dates", "chats", "friends"]) assert.ok(stats.indexOf(bad) < 0, bad);
  setPool({ challenges: easy.concat([{ id: "d_social", period: "daily", stat: "requests", target: 1, coins: 50, title: "Send a request" }]) });
  assert.ok(sandbox.socChallengePool(sandbox.socTuning(nk)).every((c) => c.id !== "d_social"), "dropped");
  setPool({ challenges: [{ id: "only_one", period: "daily", stat: "matches", target: 1, coins: 5 }] });
  assert.strictEqual(sandbox.socChallengePool(sandbox.socTuning(nk)).length, vm.runInContext("CH_POOL", sandbox).length,
    "too few to fill 3 + 5: the defaults are used");
});

test("progress comes from match reports; a retried report counts once", () => {
  setPool({ challenges: easy });
  later(DAY);
  const ids = all(A).map((c) => c.id);
  assert.strictEqual(ids.filter((i) => i[0] === "d").length, 3);
  const vault = [{ type: "vault", by: A, for: B }];
  const body = { match_id: "c-1", mode: "last_call", teams: 6, duration_s: 960, events: vault,
    players: [P(A, 0, 1, { extracted: true, alive_s: 900, revives: 1, eliminations: 2, cash: 100 }), P(B, 0, 1, { extracted: true, alive_s: 900 }), P(C, 1, 2, { alive_s: 300 })] };
  report(body);
  report(body);
  const w = (id) => find(A, id) && find(A, id).progress;
  assert.strictEqual(w("w_a"), 1);
  assert.strictEqual(w("w_c"), 2);
  if (find(A, "w_d")) assert.strictEqual(w("w_d"), 1, "the vault");
  if (find(A, "w_e")) assert.strictEqual(w("w_e"), 15, "minutes alive");
});

test("claiming pays coins through the ledger once; unfinished or someone else's can't be claimed", () => {
  const d = get(A).daily.filter((c) => c.done)[0];
  assert.ok(d, "a daily one is finished");
  const r = call("challenge_claim", A, { id: d.id });
  assert.strictEqual(r.added, d.coins);
  assert.strictEqual(wallets[A].after_coins, (ledger[A].filter((l) => l.metadata.reason === "match").reduce((s, l) => s + l.changeset.after_coins, 0)) + d.coins);
  assert.strictEqual(ledger[A][0].metadata.reason, "challenge");
  assert.throws(() => call("challenge_claim", A, { id: d.id }), /Already claimed/);
  const notDone = all(A).filter((c) => !c.done)[0];
  assert.throws(() => call("challenge_claim", A, { id: notDone.id }), /Not finished/);
  assert.throws(() => call("challenge_claim", A, { id: "w_zzz" }), /isn't yours/);
});

test("a daily cap on coins from challenges (200, tunable); past it, claims wait for tomorrow", () => {
  setPool({ challenges: easy.map((c) => Object.assign({}, c, { target: 1, coins: 200 })), challenge_coins_per_day: 250 });
  later(7 * DAY);
  match({}, [{ type: "vault", by: A, for: B }, { type: "rescue", by: A, for: B }]);
  const weekly = all(A).filter((c) => c.done && !c.claimed && c.period === "weekly");
  assert.strictEqual(call("challenge_claim", A, { id: weekly[0].id }).added, 200);
  assert.strictEqual(call("challenge_claim", A, { id: weekly[1].id }).added, 50, "only what's left under the cap");
  assert.throws(() => call("challenge_claim", A, { id: weekly[2].id }), /coin limit/);
  assert.strictEqual(find(A, weekly[2].id).claimed, false, "not lost");
  later(DAY);
  assert.strictEqual(call("challenge_claim", A, { id: weekly[2].id }).added, 200, "claimed the next day");
  setPool({ challenges: easy });
});

test("one reroll a day and one a week, only for a challenge not started", () => {
  later(DAY);
  const g = get(B);
  const r = call("challenge_reroll", B, { id: g.daily[0].id });
  assert.notStrictEqual(r.daily[0].id, g.daily[0].id);
  assert.strictEqual(new Set(r.daily.map((c) => c.id)).size, 3, "no duplicates");
  assert.strictEqual(r.rerolls.daily, 0);
  assert.throws(() => call("challenge_reroll", B, { id: r.daily[1].id }), /today's reroll/);
  match();
  const started = all(B).filter((c) => c.period === "weekly" && c.progress > 0)[0];
  assert.throws(() => call("challenge_reroll", B, { id: started.id }), /haven't started/);
  later(DAY);
  assert.strictEqual(get(B).rerolls.daily, 1, "a new day, a new reroll");
});

console.log("SOCIAL CHALLENGES TESTS done (" + passed + ")");
