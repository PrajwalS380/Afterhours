// B-18: AFK and leaver penalties: warning first, short matchmaking cool-downs that fade; never for reconnects.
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
  accountGetId: () => ({ wallet: {} }),      // the export lists the purse too (LB-8)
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
const MIN = 60 * 1000;
const DAY = 24 * 60 * MIN;
const block = (uid) => clone(sandbox.socMatchmakingBlock(nk, uid));
const notices = (uid) => call("notifications_list", uid).items.filter((i) => i.type === "matchmaking_notice");
// A finished match for A (team 0) and B (team 1); `a` = extra fields for A.
const play = (a, b) => lc([P(A, 0, 2, Object.assign({ alive_s: 600 }, a || {})), P(B, 1, 1, Object.assign({ alive_s: 900 }, b || {}))]);
const left = () => play({ left: true });

[A, B, C].forEach((id, i) => call("username_set", id, { name: "leav" + i }));

test("a clean player is never blocked; a reconnect inside the 90 s window is simply not reported as left", () => {
  assert.deepStrictEqual(block(A), { blocked: false, until: 0, reason: "", message: "" });
  play({ left: false });
  play({});
  assert.deepStrictEqual(block(A), { blocked: false, until: 0, reason: "", message: "" });
  assert.strictEqual(notices(A).length, 0);
});

test("the first leave is only a warning (a notice, no cool-down)", () => {
  left();
  assert.strictEqual(block(A).blocked, false);
  const n = notices(A);
  assert.strictEqual(n.length, 1);
  assert.deepStrictEqual(clone(n[0].data), { kind: "left", strikes: 1, until: 0, warning: true });
  assert.strictEqual(n[0].from, undefined, "a system notice, from nobody");
  assert.deepStrictEqual(call("my_restrictions", A).leaver, { strikes: 1, warning: true });
});

test("repeat leavers get short, escalating cool-downs: 5, 15, 30, then 60 minutes at most", () => {
  const expect = [5, 15, 30, 60, 60];
  for (const minutes of expect) {
    left();
    const b = block(A);
    assert.strictEqual(b.blocked, true);
    assert.strictEqual(b.reason, "leaver");
    assert.strictEqual(b.until, sandbox.__now + minutes * MIN, minutes + " minutes");
    assert.ok(/queue again in \d+ minutes?/.test(b.message), b.message);
  }
  later(59 * MIN);
  assert.strictEqual(block(A).blocked, true);
  later(1 * MIN);
  assert.strictEqual(block(A).blocked, false, "the cool-down ends on time");
  assert.deepStrictEqual(call("my_restrictions", A).matchmaking.blocked, false);
});

test("strikes fade after 7 days", () => {
  later(7 * DAY);
  assert.deepStrictEqual(call("my_restrictions", A).leaver, { strikes: 0, warning: false });
  left();
  assert.strictEqual(block(A).blocked, false, "a warning again, not a cool-down");
});

test("5 clean matches forgive the oldest strike", () => {
  left();                                    // 2 strikes → 5 minutes
  assert.strictEqual(block(A).blocked, true);
  later(10 * MIN);
  for (let i = 0; i < 4; i++) play({});
  assert.strictEqual(call("my_restrictions", A).leaver.strikes, 2);
  play({});
  assert.strictEqual(call("my_restrictions", A).leaver.strikes, 1, "one forgiven");
  left();                                    // back to 2 strikes, not 3
  assert.strictEqual(block(A).until, sandbox.__now + 5 * MIN);
});

test("AFK: at least 120 s and at least half the time alive", () => {
  later(8 * DAY);
  play({}, { afk_s: 119, alive_s: 200 });
  play({}, { afk_s: 300, alive_s: 900 });            // a third of the time: not AFK
  assert.strictEqual(call("my_restrictions", B).leaver.strikes, 0);
  play({}, { afk_s: 450, alive_s: 900 });
  assert.strictEqual(call("my_restrictions", B).leaver.strikes, 1);
  assert.strictEqual(notices(B)[0].data.kind, "afk");
});

test("one strike per match at most, and a retried report never counts twice", () => {
  later(8 * DAY);
  const body = { match_id: "retry-1", mode: "last_call", teams: 6, duration_s: 960,
    players: [P(C, 0, 3, { alive_s: 500, left: true, afk_s: 400 }), P(B, 1, 1, { alive_s: 900 })] };
  report(body);
  report(body);
  assert.strictEqual(call("my_restrictions", C).leaver.strikes, 1);
});

test("impossible leaver values refuse the report", () => {
  assert.throws(() => play({ afk_s: 700 }), /afk_s/, "AFK longer than alive");
  assert.throws(() => play({ afk_s: -1 }), /afk_s/);
  assert.throws(() => play({ afk_s: 1.5 }), /afk_s/);
  assert.throws(() => lc([P(A, 0, 1, { alive_s: 900, extracted: true, left: true }), P(B, 1, 2, { alive_s: 900 })]), /left/,
    "you can't both leave and extract");
});

test("a moderator's matchmaking ban is reported by the same check", () => {
  const D2 = u(9);
  nk.storageWrite([{ collection: "social", key: "bans", userId: D2, value: { items: [
    { id: "b1", feature: "matchmaking", until: sandbox.__now + DAY, reason: "test" },
  ] } }]);
  const b = block(D2);
  assert.strictEqual(b.blocked, true);
  assert.strictEqual(b.reason, "ban");
  assert.strictEqual(b.until, sandbox.__now + DAY);
  nk.storageWrite([{ collection: "social", key: "bans", userId: D2, value: { items: [{ id: "b2", feature: "all", until: 0 }] } }]);
  assert.deepStrictEqual([block(D2).blocked, block(D2).until], [true, 0], "0 = permanent");
});

test("remote config can soften the rules; broken values keep the defaults", () => {
  const SYS = "00000000-0000-0000-0000-000000000000";
  const setLeaver = (leaver) => nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 1, values: { leaver }, flags: {} } }]);
  setLeaver({ cooldowns_min: [0, 0, 2], fade_days: 1, forgive_after: "x" });
  const rules = sandbox.socLeaverRules(sandbox.socTuning(nk));
  assert.deepStrictEqual(clone(rules), { fadeMs: DAY, forgiveAfter: 5, cooldownsMin: [0, 0, 2] });
  setLeaver({ cooldowns_min: [9999, -5] });
  assert.deepStrictEqual(clone(sandbox.socLeaverRules(sandbox.socTuning(nk)).cooldownsMin), [240, 0]);
  setLeaver("nonsense");
  assert.deepStrictEqual(clone(sandbox.socLeaverRules(sandbox.socTuning(nk))).cooldownsMin, [0, 5, 15, 30, 60]);
  nk.storageDelete([{ collection: "liveops", key: "config", userId: SYS }]);
});

test("strikes are in the player's data export", () => {
  const ex = call("account_export", C);
  assert.strictEqual(ex.matchmaking_strikes.length, 1);
  assert.deepStrictEqual(Object.keys(ex.matchmaking_strikes[0]).sort(), ["at", "kind", "match_id"]);
});

console.log("SOCIAL LEAVER TESTS done (" + passed + ")");
