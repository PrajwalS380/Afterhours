// DR-021 part 5 (D-1109): the weekly Siege of the Fort on the World: sign-up with caps and the alliance rule (AC1),
// orders with item caps paid from the crew bank (AC4), defender bots (AC8), the server's line-up, results and Fort
// ownership (AC7), unopposed weeks (badges, never money), crash resumes, and Fort jobs paid only when played (D-94).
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
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);   // Saturday; the siege slot is Sunday 15:30 UTC (21:00 IST)
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
const people = [];
for (let i = 10; i < 40; i++) people.push(u(i));
people.forEach((id, i) => { call("username_set", id, { name: "siege" + i }); call("character_create", id, { world_id: W }); });
// 12 crews of 2 (leader + member); the first crew gets a third member who is an officer.
const crews = [];
for (let c = 0; c < 12; c++) {
  const lead = people[c * 2];
  const id = call("crew_create", lead, { name: "Crew " + String.fromCharCode(65 + c), join: "open" }).crew.crew_id;
  call("crew_join", people[c * 2 + 1], { crew_id: id });
  crews.push({ id, lead, member: people[c * 2 + 1] });
}
const OFFICER = people[24];
call("crew_join", OFFICER, { crew_id: crews[0].id });
call("crew_role", crews[0].lead, { user: OFFICER, role: "officer" });
const loot = (crew, clean) => server("crew_bank_loot", { world_id: W, crew_id: crew, clean, dirty: 0, ref: "l" + (++mid) });
const bank = (crew) => plain(sandbox.bankRead(nk, W, crew) || { clean: 0 }).clean;
crews.forEach((c) => loot(c.id, 100000));
const board = (uid) => call("siege_board", uid || people[29], { world_id: W });
const sign = (c) => call("siege_signup", c.lead, { world_id: W });
const tick = () => server("world_tick", { world_id: W });
const events = () => call("world_events", people[29], { world_id: W }).events.map((e) => e.text);
const badges = (uid) => plain(sandbox.socBadgesEarned(nk, uid));
const money = (id) => plain(nk.storageRead([{ collection: "world_chars", key: W, userId: id }])[0].value).money || 0;

let WEEK;
test("the week: sign-up until a day before, then preparation, then the slot", () => {
  const b = board();
  WEEK = b.starts_at;
  assert.strictEqual(new Date(WEEK).toISOString(), "2026-12-06T15:30:00.000Z");
  assert.strictEqual(b.state, "signup");
  assert.strictEqual(b.holder, null, "nobody holds the Fort yet");
  assert.strictEqual(b.prep_at, WEEK - DAY);
});

test("AC1: leaders and officers sign up, up to 10 crews; members can't; a crew signs once", () => {
  fails("siege_signup", crews[0].member, { world_id: W }, /leader and officers/);
  call("siege_signup", OFFICER, { world_id: W });
  fails("siege_signup", crews[0].lead, { world_id: W }, /already in this siege/);
  for (let c = 1; c < 10; c++) sign(crews[c]);
  fails("siege_signup", crews[10].lead, { world_id: W }, /full/);
  const b = board(crews[3].member);
  assert.strictEqual(b.attackers.length, 10);
  assert.deepStrictEqual([b.attackers[0].name, b.attackers[0].size, b.attackers[0].wins], ["Crew A", 3, 0], "size and record shown");
  assert.ok(b.attackers[3].mine && b.my.side === "attack");
  call("siege_withdraw", crews[9].lead, { world_id: W });
  assert.strictEqual(board().attackers.length, 9, "left before the preparation day");
});

test("edge: a mega-alliance can't fill the siege (3 crews of one alliance at most)", () => {
  // crews 1..3 are allied in a war against crew 11: a fourth allied crew can't sign up.
  const war = "aaaaaaaa-ffff-0000-0000-000000000001";
  nk.storageWrite([{ collection: "world_state", key: W + "_war_" + war, userId: SYS, value: { id: war, state: "active", attacker: crews[1].id,
    defender: crews[11].id, allies: { attacker: [crews[2].id, crews[3].id, crews[9].id], defender: [] } } },
    { collection: "world_state", key: W + "_wars", userId: SYS, value: { open: [war] } }]);
  assert.strictEqual(plain(sandbox.warRead(nk, W, war)).attacker, crews[1].id, "the test war is where the war code looks");
  fails("siege_signup", crews[9].lead, { world_id: W }, /alliance/);
  nk.storageDelete([{ collection: "world_state", key: W + "_wars", userId: SYS }]);
});

test("AC4: orders only on the preparation day, inside caps, paid from the crew bank (differences refunded)", () => {
  fails("siege_order", crews[1].lead, { world_id: W, order: { breach_charge: 2 } }, /preparation day/);
  later(HOUR + 60000);
  assert.strictEqual(board().state, "prep");
  fails("siege_signup", crews[9].lead, { world_id: W }, /closed/);
  fails("siege_withdraw", crews[1].lead, { world_id: W }, /before the preparation day/);
  const before = bank(crews[1].id);
  fails("siege_order", crews[1].lead, { world_id: W, order: { breach_charge: 4 } }, /cap/);
  fails("siege_order", crews[1].lead, { world_id: W, order: { barricade: 1 } }, /cap/, "a defender's item");
  fails("siege_order", crews[1].member, { world_id: W, order: { ladder: 1 } }, /leader and officers/);
  fails("siege_order", crews[11].lead, { world_id: W, order: { ladder: 1 } }, /crews in the siege/);
  let r = call("siege_order", crews[1].lead, { world_id: W, order: { breach_charge: 3, ladder: 2, smoke: 1 } });
  assert.deepStrictEqual([r.cost, r.charged], [10300, 10300]);
  assert.strictEqual(bank(crews[1].id), before - 10300);
  r = call("siege_order", crews[1].lead, { world_id: W, order: { breach_charge: 1 } });
  assert.deepStrictEqual([r.cost, r.charged], [2500, -7800], "a smaller order is refunded");
  assert.strictEqual(bank(crews[1].id), before - 2500);
  assert.deepStrictEqual(board(crews[1].member).my.order, { breach_charge: 1 });
});

test("AC2/AC7: the game server gets the line-up; a crash mid-siege resumes next week with the saved state", () => {
  fails("siege_server", crews[1].lead, { world_id: W }, /Servers only/);
  later(DAY);
  const s = server("siege_server", { world_id: W });
  assert.strictEqual(s.state, "live");
  assert.strictEqual(s.defend.length, 0, "no holder yet: the defenders are bots");
  assert.strictEqual(s.attack.length, 9);
  const one = s.attack.find((x) => x.crew === crews[1].id);
  assert.deepStrictEqual([one.name, one.members.length, one.order], ["Crew B", 2, { breach_charge: 1 }]);
  assert.ok(server("siege_checkpoint", { world_id: W, week: WEEK, state: { phase: "courtyard", stage_time: 120, score: { 10: 4 } } }).ok);
  later(3 * HOUR);
  tick();
  const b = board();
  assert.deepStrictEqual([b.state, b.starts_at, b.resumed], ["signup", WEEK + 7 * DAY, true], "carried over to next week's slot");
  assert.strictEqual(b.attackers.length, 9, "with the same line-up");
  assert.strictEqual(server("siege_server", { world_id: W }).resume.phase, "courtyard");
  WEEK += 7 * DAY;
});

test("AC7: the result sets the holder, posts a public event and hands out badges", () => {
  later(7 * DAY - 3 * HOUR + 60000);
  assert.strictEqual(board().state, "live");
  fails("siege_result", crews[1].lead, { world_id: W, week: WEEK, winner_crew: crews[1].id, phase: "tower" }, /Servers only/);
  assert.strictEqual(server("siege_result", { world_id: W, week: WEEK - 7 * DAY, winner_crew: crews[1].id, phase: "tower" }).ok, false, "old week");
  const r = server("siege_result", { world_id: W, week: WEEK, winner_crew: crews[1].id, phase: "tower",
    players: [{ user_id: crews[1].lead }, { user_id: crews[2].lead }, { user_id: crews[11].lead }] });
  assert.deepStrictEqual(r, { ok: true, outcome: "taken" });
  assert.strictEqual(server("siege_result", { world_id: W, week: WEEK, winner_crew: crews[2].id, phase: "tower" }).ok, false, "once");
  const b = board(crews[1].member);
  assert.deepStrictEqual([b.holder.name, b.holder.mine, b.state], ["Crew B", true, "done"]);
  assert.ok(/^#[0-9a-f]{6}$/.test(b.holder.colour), "its flag colour for the skyline");
  assert.deepStrictEqual(b.holder.perks, ["safe_route", "fort_jobs", "flag"]);
  assert.ok(events().includes("Crew B took the Fort!"));
  assert.ok(badges(crews[1].lead).includes("badge_fort_taken") && badges(crews[1].lead).includes("badge_fort_siege"));
  assert.ok(badges(crews[2].lead).includes("badge_fort_siege") && !badges(crews[2].lead).includes("badge_fort_taken"));
  assert.ok(!badges(crews[11].lead).includes("badge_fort_siege"), "not in the line-up");
});

test("D-94: the Fort pays nothing by itself; Fort jobs pay the holder's members when played, once per ref", () => {
  const before = money(crews[1].member);
  fails("fort_job_report", crews[1].member, { world_id: W, user_id: crews[1].member, job: "fort_patrol", ref: "f1" }, /Servers only/);
  assert.strictEqual(server("fort_job_report", { world_id: W, user_id: crews[1].member, job: "fort_patrol", ref: "f1" }).paid, 300);
  assert.strictEqual(server("fort_job_report", { world_id: W, user_id: crews[1].member, job: "fort_patrol", ref: "f1" }).paid, 0, "once");
  assert.strictEqual(server("fort_job_report", { world_id: W, user_id: crews[2].member, job: "fort_patrol", ref: "f2" }).paid, 0, "not the holder");
  assert.strictEqual(money(crews[1].member), before + 300);
  for (let i = 0; i < 48; i++) { later(HOUR); tick(); }
  assert.strictEqual(money(crews[1].member), before + 300, "two days of holding earned nothing");
});

test("AC1/AC8: the holder defends, calls up to 2 allied crews, and may fill seats with bots", () => {
  const b = board();
  assert.strictEqual(b.state, "signup");
  fails("siege_signup", crews[1].lead, { world_id: W }, /already in this siege/, "the holder defends");
  fails("siege_ally_invite", crews[2].lead, { world_id: W, crew: crews[3].id }, /holder can call allies/);
  call("siege_ally_invite", crews[1].lead, { world_id: W, crew: crews[4].id });
  call("siege_ally_invite", crews[1].lead, { world_id: W, crew: crews[5].id });
  assert.ok(board(crews[4].lead).my.invited);
  call("siege_ally_accept", crews[4].lead, { world_id: W });
  call("siege_ally_accept", crews[5].lead, { world_id: W });
  fails("siege_ally_invite", crews[1].lead, { world_id: W, crew: crews[6].id }, /three crews/);
  fails("siege_signup", crews[4].lead, { world_id: W }, /already in this siege/, "an ally can't attack too");
  assert.deepStrictEqual(board().allies, ["Crew E", "Crew F"]);
  fails("siege_bots", crews[2].lead, { world_id: W, on: true }, /holder/);
  call("siege_bots", crews[1].lead, { world_id: W, on: true });
  sign(crews[6]);
  later(board().starts_at - sandbox.__now + 60000);
  const s = server("siege_server", { world_id: W });
  assert.deepStrictEqual(s.defend.map((x) => x.name), ["Crew B", "Crew E", "Crew F"]);
  assert.strictEqual(s.bots, true);
  WEEK = s.week;
});

test("edge: an ally (not an attacker) winning leaves the Fort with the holder; only one crew can win", () => {
  assert.deepStrictEqual(server("siege_result", { world_id: W, week: WEEK, winner_crew: crews[4].id, phase: "tower",
    players: [{ user_id: crews[1].lead }] }), { ok: true, outcome: "held" });
  assert.strictEqual(board().holder.name, "Crew B");
  assert.ok(badges(crews[1].lead).includes("badge_fort_defended"));
  assert.ok(events().includes("Crew B held the Fort against every attack."));
});

test("edge: nobody signs up: the holder keeps the Fort with a badge and no money", () => {
  const before = bank(crews[1].id);
  const m0 = money(crews[1].lead);
  for (let i = 0; i < 24 * 8; i++) { later(HOUR); tick(); }
  assert.strictEqual(board().holder.name, "Crew B");
  assert.ok(badges(crews[1].member).includes("badge_fort_held_unopposed"));
  assert.ok(events().includes("Nobody challenged Crew B for the Fort this week."));
  assert.strictEqual(bank(crews[1].id), before, "no money for holding");
  assert.strictEqual(money(crews[1].lead), m0);
  const h = board().history;
  assert.ok(h.some((x) => x.unopposed && x.winner === "Crew B" && !x.played));
  assert.ok(h.some((x) => x.played && x.winner === "Crew B"));
});

console.log("world siege: " + passed + " tests passed");
