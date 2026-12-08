// DR-054: mercenaries and alliances. Escrow, payouts and refunds on the server (AC1), the 25 % cap at signing (AC2),
// reliability from contract outcomes only (AC3), alliances of up to 3 crews whose objectives count (AC4), switching
// sides once per war (AC5), and blocked pairs never on the same side.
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
nk.multiUpdate = (acc, objs) => { if (objs && objs.length) nk.storageWrite(objs); return {}; };
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const people = [];
for (let i = 0; i < 20; i++) { const id = u(300 + i); people.push(id); call("username_set", id, { name: "merc" + i }); }
const [L1, L2, L3, L4, L5] = people;                      // leaders of five crews
const solo = people.slice(10);                            // solo players
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
people.forEach((id) => call("character_create", id, { world_id: W }));
const crew = (leader, name, members) => { const id = call("crew_create", leader, { name, join: "open" }).crew.crew_id; members.forEach((m) => call("crew_join", m, { crew_id: id })); return id; };
const owls = crew(L1, "Dock Owls", people.slice(5, 8));   // 4 players
const rats = crew(L2, "Pier Rats", people.slice(8, 10));  // 3 players
const cats = crew(L3, "Alley Cats", []);
const gulls = crew(L4, "Sea Gulls", []);
const crows = crew(L5, "Crows", []);
const loot = (c, clean) => server("crew_bank_loot", { world_id: W, crew_id: c, clean, dirty: 0, ref: "l" + (++mid) });
[owls, rats, cats, gulls, crows].forEach((c) => loot(c, 100000));   // 20,000 in each bank
const bank = (c) => plain(sandbox.bankRead(nk, W, c)).clean;
const money = (id) => plain(sandbox.wldChar(nk, id, W)).money || 0;
const tick = () => server("world_tick", { world_id: W });
const warId = call("war_declare", L1, { world_id: W, target_crew: rats, cause: "insult" }).war_id;
const war = () => plain(sandbox.warRead(nk, W, warId));
const score = (crewId, objective, ref, user) => server("war_score_event", { world_id: W, war_id: warId, crew: crewId, objective, ref, user_id: user });
const played = (id) => server("match_result", { match_id: "pm" + (++mid), mode: "last_call", teams: 2, duration_s: 900, players: [P(id, 0, { world_char: {} })], world: { world_id: W } });

test("AC4: alliances by mutual acceptance, up to 3 crews per side; allies' objectives count", () => {
  fails("war_ally_invite", people[5], { world_id: W, war_id: warId, crew: cats }, /leader/);
  call("war_ally_invite", L1, { world_id: W, war_id: warId, crew: cats });
  call("war_ally_invite", L1, { world_id: W, war_id: warId, crew: gulls });
  fails("war_ally_accept", L5, { world_id: W, war_id: warId }, /can't join this side/, "not invited");
  call("war_ally_accept", L3, { world_id: W, war_id: warId });
  call("war_ally_accept", L4, { world_id: W, war_id: warId });
  fails("war_ally_invite", L1, { world_id: W, war_id: warId, crew: crows }, /can't join this side/, "3 crews per side");
  fails("war_ally_invite", L2, { world_id: W, war_id: warId, crew: cats }, /can't join this side/, "already on a side");
  later(25 * HOUR);
  assert.strictEqual(score(gulls, "vault", "a1").points, 30);
  assert.deepStrictEqual(war().score, { attacker: 30, defender: 0 }, "the ally's vault counts for the attackers");
  assert.deepStrictEqual(call("war_board", L5, { world_id: W }).wars[0].allies.attacker, ["Alley Cats", "Sea Gulls"]);
});

let perDay;
let perObj;
test("AC1: contracts escrow from the crew bank; only crews on a side post", () => {
  fails("merc_contract_post", L5, { world_id: W, war_id: warId, pay: 500, per: "day", units: 3, slots: 2 }, /leader and officers/);
  const b0 = bank(rats);
  perDay = call("merc_contract_post", L2, { world_id: W, war_id: warId, pay: 500, per: "day", units: 3, slots: 2 }).contract_id;
  assert.strictEqual(bank(rats), b0 - 3000);
  perObj = call("merc_contract_post", L1, { world_id: W, war_id: warId, pay: 400, per: "objective", units: 2, slots: 1 }).contract_id;
  const list = call("merc_contracts", solo[0], { world_id: W }).contracts;
  assert.deepStrictEqual(list.map((c) => [c.crew, c.per, c.slots_left]).sort(), [["Dock Owls", "objective", 1], ["Pier Rats", "day", 2]]);
});

test("AC2 / edge case: signing respects the 25% cap, crew members can't sign, blocked pairs are never on one side", () => {
  fails("merc_sign", people[5], { world_id: W, contract_id: perDay }, /crew is in this war/);
  call("block_player", solo[0], { target: people[8] });
  fails("merc_sign", solo[0], { world_id: W, contract_id: perDay }, /isn't available/, "they'd fight next to someone they blocked");
  call("merc_sign", solo[1], { world_id: W, contract_id: perDay });
  // Rats' side: 3 players → cap 25% = 0 → at least 1. A second mercenary goes over the cap.
  fails("merc_sign", solo[2], { world_id: W, contract_id: perDay }, /enough mercenaries/);
  call("merc_sign", solo[2], { world_id: W, contract_id: perObj });   // attackers: 4+1+1 = 6 players → 1 mercenary
  fails("merc_sign", solo[3], { world_id: W, contract_id: perObj }, /enough mercenaries|full/);
});

test("AC1 / AC3: day pay for days played, no-shows lower reliability; objective pay per scored objective", () => {
  const m0 = money(solo[1]);
  played(solo[1]);
  later(DAY); tick();
  assert.strictEqual(money(solo[1]), m0 + 500, "played yesterday: paid");
  later(DAY); tick();
  assert.strictEqual(money(solo[1]), m0 + 500, "no match yesterday: a no-show");
  assert.deepStrictEqual(call("merc_profile", solo[1], {}), { rating: 50, done: 1, missed: 1 });
  const o0 = money(solo[2]);
  assert.strictEqual(score(owls, "supply_line", "o1", solo[2]).merc_paid, 400);
  assert.strictEqual(score(owls, "supply_line", "o1", solo[2]).merc_paid, 0, "same ref");
  assert.strictEqual(score(owls, "leader_capture", "o2", people[5]).merc_paid, 0, "not a mercenary");
  assert.strictEqual(money(solo[2]), o0 + 400);
});

test("AC5: switching sides once per war, with a reputation hit, never during a match", () => {
  const other = call("merc_contract_post", L1, { world_id: W, war_id: warId, pay: 300, per: "day", units: 2, slots: 1 }).contract_id;
  const k = { collection: "world_chars", key: W, userId: solo[1] };
  const ch = plain(nk.storageRead([k])[0].value);
  nk.storageWrite([{ ...k, value: { ...ch, busy_until: sandbox.__now + HOUR } }]);
  fails("merc_switch", solo[1], { world_id: W, contract_id: other }, /during a match/);
  nk.storageWrite([{ ...k, value: { ...ch, busy_until: 0 } }]);
  // The attackers' cap is 1 and solo[2] holds it: make room by growing the attackers.
  call("crew_join", solo[5], { crew_id: cats }); call("crew_join", solo[6], { crew_id: cats }); call("crew_join", solo[7], { crew_id: gulls });
  const rep0 = plain(nk.storageRead([k])[0].value).reputation || 0;
  call("merc_switch", solo[1], { world_id: W, contract_id: other });
  assert.strictEqual(plain(nk.storageRead([k])[0].value).reputation, rep0 - 10);
  const sides = plain(sandbox.mercAll(nk, W)).contracts;
  assert.ok(sides[perDay].signed[solo[1]].left > 0 && sides[other].signed[solo[1]]);
  fails("merc_switch", solo[1], { world_id: W, contract_id: perDay }, /already switched/);
});

test("AC1: cancelling refunds the unpaid escrow; a war's end closes contracts and refunds the rest", () => {
  const b0 = bank(rats);
  const r = call("merc_contract_cancel", L2, { world_id: W, contract_id: perDay });
  assert.strictEqual(r.refunded, 3000 - 500, "one day was paid");
  assert.strictEqual(bank(rats), b0 + 2500);
  const b1 = bank(owls);
  // End the war: the attackers reach 100.
  score(owls, "vault", "e1"); score(owls, "vault", "e2"); score(owls, "vault", "e3");
  assert.strictEqual(war().state, "ended");
  tick();
  const c = plain(sandbox.mercAll(nk, W)).contracts;
  assert.ok(c[perObj].status === "closed" && c[perObj].closed.reason === "war ended");
  assert.strictEqual(bank(owls), b1 + 400 + 600, "unpaid objective escrow (400) + the unused day contract (600)");
  assert.deepStrictEqual(call("merc_profile", solo[2], {}), { rating: 100, done: 1, missed: 0 }, "reliability from outcomes only");
});

console.log(`world mercs: ${passed} tests passed`);
