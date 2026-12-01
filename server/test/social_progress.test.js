// B-8: one match report → XP, levels, hidden MMR, match history; impossible reports refused.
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

[A, B, C, D, E].forEach((id, i) => call("username_set", id, { name: "prog" + i }));

test("match_result is for game servers only; match_roster is the same RPC", () => {
  assert.throws(() => call("match_result", A, { match_id: "x", players: [] }), /Servers only/);
  const main = fs.readFileSync(path.join(__dirname, "..", "src", "main.ts"), "utf8");
  assert.ok(main.indexOf('initializer.registerRpc("match_result", rpcMatchRoster);') >= 0, "the same function as match_roster");
});

test("impossible reports are refused as a whole, and nothing is stored", () => {
  const bad = [
    [P(A, 0, 1, { eliminations: 12 }), P(B, 1, 2)],
    [P(A, 0, 1, { cash: 500 }), P(B, 1, 2)],                       // Cash without extracting
    [P(A, 0, 7), P(B, 1, 2)],                                       // 7th of 6
    [P(A, 0, 0), P(B, 1, 2)],
    [P(A, 0, 1), P(B, 0, 2)],                                       // teammates with different places
    [P(A, 0, 1), P(B, 1, 1)],                                       // two teams in 1st place
    [P(A, 0, 1, { revives: -1 }), P(B, 1, 2)],
    [P(A, 0, 1, { downs: 2.5 }), P(B, 1, 2)],
    [P(A, 0, 1, { alive_s: 2000 }), P(B, 1, 2)],
    [P(A, 0, 1, { revives: "lots" }), P(B, 1, 2)],
  ];
  for (const players of bad) {
    assert.throws(() => lc(players), /Impossible value/, JSON.stringify(players));
  }
  assert.throws(() => lc([P(A, 0, 1), P(B, 1, 2)], { duration_s: 99999 }), /Impossible value: duration_s/);
  assert.throws(() => lc([P(A, 0, 1), P(B, 1, 2)], { teams: 1 }), /Impossible value: teams/);
  assert.strictEqual(Object.keys(store).filter((key) => key.indexOf("/progress") > 0 || key.indexOf("/recent") > 0).length, 0);
  assert.ok(logs.some((l) => String(l[0]).indexOf("match_result refused") === 0));
  assert.ok(JSON.stringify(logs).indexOf("abababab") < 0, "no ids in logs");
});

test("XP rewards getting out, placing well and helping, not only kills (D-113)", () => {
  // A: 1st of 6, extracted with $4,200, 2 eliminations, 3 downs, 2 revives, alive 960 s, opened a vault, did a rescue.
  lc([P(A, 0, 1, { extracted: true, cash: 4200, eliminations: 2, downs: 3, revives: 2, alive_s: 960 }),
    P(B, 0, 1, { extracted: true, alive_s: 300 }), P(C, 1, 6, { eliminations: 5, alive_s: 400 })],
  { events: [{ type: "vault", by: A, for: B }, { type: "rescue", by: A, for: B }] });
  // 50 + 150 + 6×20 + 42 + 2×25 + 3×10 + 2×40 + 60 + 30 + 96 = 708
  assert.strictEqual(progress(A).xp, 708);
  // B: 50 + 150 + 120 + 0 + 0 + 0 + 0 + 0 + 0 + 30 = 350
  assert.strictEqual(progress(B).xp, 350);
  // C: 50 + 0 + 1×20 + 0 + 5×25 + 0 + 0 + 0 + 0 + 40 = 235 — five kills but last place earns less than helping out
  assert.strictEqual(progress(C).xp, 235);
});

test("levels: 400 XP for level 2, +150 each level; rank titles; the MMR is never shown", () => {
  assert.deepStrictEqual(progress(A), { xp: 708, level: 2, rank: "Rookie", level_xp: 308, next_level_xp: 550, matches: 1, season: null });
  const lv = (xp) => sandbox.socLevelFromXp(xp).level;
  assert.strictEqual(lv(0), 1);
  assert.strictEqual(lv(399), 1);
  assert.strictEqual(lv(400), 2);
  assert.strictEqual(lv(2500), 5, "level 5 after about 7 good matches");
  assert.strictEqual(lv(196000), 50);
  assert.strictEqual(lv(99999999), 100, "max level 100");
  assert.strictEqual(sandbox.socRankTitle(5), "Rookie");
  assert.strictEqual(sandbox.socRankTitle(6), "Pro");
  assert.strictEqual(sandbox.socRankTitle(80), "Afterhours");
  assert.ok(JSON.stringify(progress(A)).toLowerCase().indexOf("mmr") < 0);
  const shown = call("profile_get", B, { user_id: A });
  assert.deepStrictEqual([shown.level, shown.rank], [2, "Rookie"], "profiles show the real level and rank (PRO-001)");
});

test("hidden MMR: winners go up, losers go down, new players move faster (D-114)", () => {
  assert.ok(mmr(A) > 1000 && mmr(B) > 1000, "1st place");
  assert.ok(mmr(C) < 1000, "6th place");
  assert.strictEqual(mmr(A), mmr(B), "teammates move together");
  // Field = (4 bot duos × 900 + C's team 1000) ÷ 5 = 920 → expected 1/(1+10^(−80/400)) = 0.613; actual 1 (1st)
  // → +40 × 0.387 = +15.5
  assert.strictEqual(mmr(A), 1015.5);
  // After 10 matches the step shrinks from 40 to 20.
  for (let i = 0; i < 10; i++) lc([P(D, 0, 1, { extracted: true }), P(E, 1, 6)]);
  const before = mmr(D);
  lc([P(D, 0, 1, { extracted: true }), P(E, 1, 6)]);
  assert.ok(mmr(D) - before < 8, "smaller steps once settled: " + (mmr(D) - before));
  assert.ok(mmr(D) > 1100 && mmr(E) < 900);
});

test("a lone human against bots still gets XP; a report without places stores only the roster", () => {
  const before = progress(C).xp;
  lc([P(C, 2, 3, { extracted: true, alive_s: 960 })]);
  assert.ok(progress(C).xp > before);
  const xpA = progress(A).xp;
  report({ match_id: "roster-only", players: [{ user_id: A, team: 0 }, { user_id: B, team: 0 }] });
  assert.strictEqual(progress(A).xp, xpA);
  assert.ok(call("recently_played", A).players.length > 0);
});

test("the same report sent twice counts once", () => {
  const xp = progress(A).xp;
  const m = mmr(A);
  const body = { match_id: "again", mode: "last_call", teams: 6, duration_s: 960, players: [P(A, 0, 2), P(B, 0, 2)] };
  report(body);
  report(body);
  assert.strictEqual(progress(A).xp, xp + 50 + 5 * 20);
  assert.strictEqual(progress(A).matches, 2, "the roster-only report added no match");
  assert.notStrictEqual(mmr(A), m);
});

test("match history: newest first, pages of 20, last 50 kept, partner by username", () => {
  const h = call("match_history", A).matches;
  assert.strictEqual(h[0].match_id, "again");
  assert.deepStrictEqual(h[0].teammates, [{ user_id: B, username: "prog1" }]);
  assert.strictEqual(h[h.length - 1].cash, 4200);
  for (let i = 0; i < 60; i++) {
    later(60 * 1000);
    lc([P(A, 0, 1 + (i % 6)), P(B, 1, 1 + ((i + 1) % 6))]);
  }
  const page1 = call("match_history", A);
  assert.strictEqual(page1.matches.length, 20);
  assert.strictEqual(page1.more, true);
  let all = page1.matches;
  let p = page1;
  while (p.more) {
    p = call("match_history", A, { before: p.matches[p.matches.length - 1].at });
    all = all.concat(p.matches);
  }
  assert.strictEqual(all.length, 50);
  assert.strictEqual(progress(A).matches, 62, "XP and match count keep everything");
});

test("others see your history only as your privacy allows; blocked partners are left out", () => {
  assert.deepStrictEqual(call("match_history", E, { user_id: A }), { matches: [], more: false, hidden: true }, "default: connections only");
  call("privacy_set", A, { match_history: "everyone" });
  assert.strictEqual(call("match_history", E, { user_id: A }).matches.length, 20);
  call("block_player", A, { target: E });
  assert.strictEqual(call("match_history", E, { user_id: A }).hidden, true);
  call("block_player", D, { target: E });
  lc([P(D, 0, 1), P(E, 0, 1)]);
  assert.deepStrictEqual(call("match_history", D).matches[0].teammates, [], "blocked partner hidden in your own history");
});

test("social actions never give XP (CON-009)", () => {
  const xp = progress(C).xp;
  call("privacy_set", D, { connection_requests: "everyone" });
  call("connection_request", C, { target: D });
  report({ match_id: "v1", players: [{ user_id: C, team: 0 }, { user_id: D, team: 1 }] });
  call("vouch_give", C, { target: D, match_id: "v1", category: "funny" });
  assert.strictEqual(progress(C).xp, xp);
});

console.log(`SOCIAL PROGRESS TESTS done (${passed})`);
