// DR-017: Heat, the wanted board and bounties. Heat as data from servers only, stars and decay, bribes by visible
// rules (same input → same result), escrowed bounties refunded after 3 days, limits, blocks, alts, newcomers, logging.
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
const devices = {};
const _getId = nk.accountGetId;
nk.accountGetId = (id) => ({ ..._getId(id), user: { id }, devices: (devices[id] || []).map((d) => ({ id: d })) });
nk.multiUpdate = (acc, objs) => { if (objs && objs.length) nk.storageWrite(objs); return {}; };
const G = u(7);
const H = u(8);
[A, B, C, D, E, F, G, H].forEach((id, i) => call("username_set", id, { name: "street" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, E, F, G, H].forEach((id) => call("character_create", id, { world_id: W }));
const charOf = (id) => plain(nk.storageRead([{ collection: "world_chars", key: W, userId: id }])[0].value);
const setChar = (id, patch) => nk.storageWrite([{ collection: "world_chars", key: W, userId: id, value: { ...charOf(id), ...patch } }]);
let refN = 0;
const crime = (id, c, extra) => server("heat_event", Object.assign({ world_id: W, user_id: id, crime: c, ref: "r" + (++refN) }, extra || {}));
const heat = (id) => call("heat_get", id, { world_id: W });
const nightNo = () => plain(sandbox.nightAt(sandbox.wldRecord(nk, W), sandbox.__now)).night;
const nextNight = () => { const n0 = nightNo(); while (nightNo() === n0) later(10 * 60 * 1000); };
const events = (type) => Object.values(store).filter((o) => o.collection === "world_events" && o.value.type === type).map((o) => o.value);
const money = (id) => charOf(id).money || 0;
const phaseHeat = () => call("night_state", A, { world_id: W }).phase.heat;

test("AC1: Heat per crime and the phase factor are data; only servers write Heat, once per ref", () => {
  fails("heat_event", A, { world_id: W, user_id: A, crime: "robbery", ref: "x" }, /Servers only/);
  fails("heat_event", null, { world_id: W, user_id: A, crime: "jaywalking", ref: "x" }, /Bad request/);
  const r = server("heat_event", { world_id: W, user_id: A, crime: "robbery", ref: "once" });
  assert.strictEqual(r.points, Math.round(15 * phaseHeat()));
  assert.strictEqual(server("heat_event", { world_id: W, user_id: A, crime: "robbery", ref: "once" }).points, 0, "same ref again");
  setConfig({ heat_crimes: { robbery: 40 } });
  assert.strictEqual(crime(H, "robbery").points, Math.round(40 * phaseHeat()), "values come from config");
  setConfig({});
  fails("heat_reset", A, { world_id: W, user_id: H, reason: "x" }, /./);
  call("heat_reset", ADMIN, { world_id: W, user_id: H, reason: "test cleanup" });
  assert.strictEqual(heat(H).stars, 0);
});

test("AC2: stars follow the thresholds, the reason is shown, and each quiet night drops a star", () => {
  crime(A, "heist"); crime(A, "heist");            // 15 + 120 = 135 → 3★
  const h = heat(A);
  assert.deepStrictEqual([h.stars, h.recent.map((x) => x.reason)], [3, ["robbery", "heist", "heist"]]);
  nextNight();
  assert.strictEqual(heat(A).stars, 2, "one quiet night");
  assert.strictEqual(heat(A).quiet_nights, 1);
  crime(A, "heist");                                // a crime restarts the count from the decayed points
  assert.strictEqual(heat(A).stars, 3);
  assert.strictEqual(heat(A).quiet_nights, 0);
});

test("AC2 / D-200: bribes follow a rule shown first; the same input always gives the same result", () => {
  setChar(B, { money: 100000 });
  crime(B, "heist"); crime(B, "heist"); crime(B, "heist"); crime(B, "assault_police");   // 210 → 4★
  assert.strictEqual(heat(B).stars, 4);
  const q = call("heat_bribe_quote", B, { world_id: W, officer: "sergeant" });
  assert.deepStrictEqual(q, { officer: "sergeant", price_per_star: 800 * 5, max_stars: 2, stars: 4 });
  fails("heat_bribe", B, { world_id: W, officer: "sergeant", amount: 3999 }, /not enough/);
  assert.strictEqual(money(B), 100000, "nothing is taken when it isn't enough");
  const r = call("heat_bribe", B, { world_id: W, officer: "sergeant", amount: 99999 });
  assert.deepStrictEqual(r, { ok: true, stars: 2, removed: 2, paid: 8000 }, "max 2 stars; pays only what the stars cost");
  assert.strictEqual(money(B), 92000);
  // Same situation again → same result.
  setChar(C, { money: 100000 });
  crime(C, "heist"); crime(C, "heist"); crime(C, "heist"); crime(C, "assault_police");
  assert.deepStrictEqual(call("heat_bribe", C, { world_id: W, officer: "sergeant", amount: 99999 }), r);
  fails("heat_bribe_quote", B, { world_id: W, officer: "minister" }, /Bad request/);
  assert.ok(!Object.keys(rpc).some((k) => /bribe_(roll|chance|gamble)|bounty_bet|wager/.test(k)), "no chance anywhere");
});

test("AC2: changing looks lowers recognition, not stars", () => {
  const before = heat(A).stars;
  call("heat_change_look", A, { world_id: W });
  assert.deepStrictEqual([heat(A).stars, heat(A).recognition], [before, 0.5]);
});

test("AC3: the wanted board shows street name, crew and stars; a district only at 4★+", () => {
  crime(D, "heist", { district: "docks" }); crime(D, "heist", { district: "docks" }); crime(D, "heist", { district: "docks" }); crime(D, "assault_police", { district: "docks" });
  crime(E, "robbery");
  const b = call("wanted_board", F, { world_id: W });
  const rowD = b.players.find((p) => p.name === "street3");
  assert.deepStrictEqual(rowD, { name: "street3", crew: "", stars: 4, district: "docks" });
  const rowA = b.players.find((p) => p.name === "street0");
  assert.deepStrictEqual(Object.keys(rowA).sort(), ["crew", "name", "stars"], "3★: no district");
  assert.ok(!b.players.some((p) => p.name === "street4"), "under 3★ not listed");
  assert.ok(!JSON.stringify(b).includes(D), "no user ids");
});

test("AC4 / AC8: bounties are escrowed World money, refunded after 3 days; newcomers are protected", () => {
  setChar(F, { money: 5000 });
  fails("bounty_place", F, { world_id: W, target: D, amount: 1000 }, /can't place a bounty/, );
  assert.strictEqual(money(F), 5000, "newcomers in week one can't receive player bounties");
  later(8 * DAY);
  [A, D].forEach((id) => { crime(id, "heist"); crime(id, "heist"); crime(id, "heist"); crime(id, "assault_police"); });
  const r = call("bounty_place", F, { world_id: W, target: D, amount: 1000 });
  assert.ok(r.ok && r.bounty_id);
  assert.strictEqual(money(F), 4000, "escrowed");
  fails("bounty_place", F, { world_id: W, target: D, amount: 1e9 }, /Bad request/);
  later(3 * DAY + 1000);
  const hot = (id) => { crime(id, "heist"); crime(id, "heist"); crime(id, "heist"); crime(id, "assault_police"); };
  [A, B, C, D, G].forEach(hot);                    // three days of quiet nights cooled everyone down
  call("bounty_place", F, { world_id: W, target: A, amount: 500 }); // touching bounties refunds the expired one
  assert.strictEqual(money(F), 4500, "4000 + 1000 refund − 500");
  setChar(A, { safe_until: sandbox.__now + HOUR });
  setChar(G, { money: 5000 });
  fails("bounty_place", G, { world_id: W, target: A, amount: 500 }, /can't place a bounty/);
  setChar(A, { safe_until: 0 });
});

test("AC5 / AC7: never yourself, your crew, a same-device alt, or across a block", () => {
  fails("bounty_place", G, { world_id: W, target: G, amount: 500 }, /./);
  const crew = call("crew_create", G, { name: "Rain Kings", join: "open" }).crew;
  call("crew_join", D, { crew_id: crew.crew_id });
  fails("bounty_place", G, { world_id: W, target: D, amount: 500 }, /can't place a bounty/);
  devices[H] = ["phone-1"]; devices[A] = ["phone-1"];
  setChar(H, { money: 5000 });
  fails("bounty_place", H, { world_id: W, target: A, amount: 500 }, /can't place a bounty/);
  call("block_player", A, { target: E });
  setChar(E, { money: 5000 });
  fails("bounty_place", E, { world_id: W, target: A, amount: 500 }, /can't place a bounty/, "they blocked me");
  call("unblock_player", A, { target: E });
  call("block_player", E, { target: A });
  fails("bounty_place", E, { world_id: W, target: A, amount: 500 }, /can't place a bounty/, "I blocked them");
});

test("AC6: limits per target and per placer per day", () => {
  fails("bounty_place", F, { world_id: W, target: A, amount: 500 }, /can't place a bounty/, "one open bounty per placer per target");
  setChar(C, { money: 50000 }); setChar(B, { money: 50000 });
  call("bounty_place", C, { world_id: W, target: A, amount: 500 });
  call("bounty_place", B, { world_id: W, target: A, amount: 500 });
  fails("bounty_place", G, { world_id: W, target: A, amount: 500 }, /can't place a bounty/, "at most three open per target");
  // H (alt of A) can still place on others: three a day, then no more.
  [B, C, D].forEach((t) => call("bounty_place", H, { world_id: W, target: t, amount: 300 }));
  fails("bounty_place", H, { world_id: W, target: G, amount: 300 }, /a lot of bounties/);
});

test("Claims: police arrests collect city bounties, hunters' captures collect players' bounties, once per ref", () => {
  fails("bounty_claim", A, { world_id: W, target: A, hunter: B, kind: "capture", ref: "k" }, /Servers only/);
  fails("bounty_city", A, { world_id: W, target: A, amount: 1000 }, /Servers only/);
  server("bounty_city", { world_id: W, target: A, amount: 2000 });
  setChar(E, { money: 0 });
  const before = money(E);
  const cap = server("bounty_claim", { world_id: W, target: A, hunter: E, kind: "capture", ref: "cap1" });
  assert.deepStrictEqual([cap.paid, cap.withheld], [1500, 0], "F 500 + C 500 + B 500; not the city's");
  assert.strictEqual(money(E), before + 1500);
  assert.strictEqual(server("bounty_claim", { world_id: W, target: A, hunter: E, kind: "capture", ref: "cap1" }).paid, 0, "same ref again");
  const arr = server("bounty_claim", { world_id: W, target: A, hunter: E, kind: "arrest", ref: "arr1" });
  assert.strictEqual(arr.paid, 2000, "the city's bounty");
});

test("Edge case: self-dealing payouts are withheld for moderators", () => {
  // H placed on D; G (D's crewmate) captures D → withheld.
  const r = server("bounty_claim", { world_id: W, target: D, hunter: G, kind: "capture", ref: "self1" });
  assert.deepStrictEqual([r.paid, r.withheld], [0, 1]);
  assert.ok(Object.values(store).some((o) => o.collection === "reports" && o.value.category === "bounty_self_dealing"));
  // A captures C, and A shares a device with H, who placed the bounty → withheld too.
  const r2 = server("bounty_claim", { world_id: W, target: C, hunter: A, kind: "capture", ref: "self2" });
  assert.deepStrictEqual([r2.paid, r2.withheld], [0, 1]);
});

test("AC9: every Heat and bounty change is in the World event log; the reset is audited", () => {
  assert.ok(events("player_heat").length >= 20);
  assert.ok(events("player_heat").some((e) => e.data.bribe === "sergeant"));
  assert.ok(events("player_heat").some((e) => e.data.reset === true && e.visibility === "staff"));
  assert.ok(events("bounty_placed").length >= 7);
  assert.ok(events("bounty_refunded").length >= 1);
  assert.ok(events("bounty_claimed").length >= 3);
  assert.ok(events("player_heat").every((e) => e.visibility !== "public"), "a player's Heat details are private");
});

console.log(`world heat: ${passed} tests passed`);
