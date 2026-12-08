// DR-038: truces and Rift difficulty. Per-encounter truces that expire (AC1); the allied state the match server reads
// (AC2); server-side truce breaking with automatic penalties (AC3); bounded deterministic difficulty (AC4); stall
// reinforcement as data (AC5); marks fade at season end (AC6).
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
const MIN = 60 * 1000;
const HOUR = 60 * MIN;
const DAY = 24 * HOUR;
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "rifter" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, E, F].forEach((id) => call("character_create", id, { world_id: W }));
const X = call("crew_create", A, { name: "Ash Wolves", join: "open" }).crew.crew_id;
const Y = call("crew_create", C, { name: "Rift Runners", join: "open" }).crew.crew_id;
const Z = call("crew_create", E, { name: "Cinder Kin", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: X }); call("crew_join", D, { crew_id: Y }); call("crew_join", F, { crew_id: Z });
const open = (enc, crews) => server("truce_open", { world_id: W, encounter_id: enc, crews: crews || [X, Y, Z] });
const state = (enc) => server("truce_state", { world_id: W, encounter_id: enc });
const hit = (enc, attacker, victim, damage, kill) => server("truce_damage", { world_id: W, encounter_id: enc, attacker, victim, damage, kill: !!kill });
const allied = (enc, a, b) => sandbox.truceAllied(sandbox.truceRead(nk, W, enc), a, b, sandbox.__now);

test("AC1 + edge case: a per-encounter offer; only accepting crews are in; it ends with the squad or after 10 min", () => {
  fails("truce_open", A, { world_id: W, encounter_id: "e1", crews: [X, Y] }, /Servers only/);
  assert.throws(() => open("e0", [X]), /Bad request/);
  open("e1");
  assert.strictEqual(open("e1").created, false);
  fails("truce_answer", B, { world_id: W, encounter_id: "e1", accept: true }, /leader and officers/);
  call("truce_answer", A, { world_id: W, encounter_id: "e1", accept: true });
  assert.strictEqual(state("e1").active, false);                 // one crew isn't a truce
  call("truce_answer", C, { world_id: W, encounter_id: "e1", accept: true });
  call("truce_answer", E, { world_id: W, encounter_id: "e1", accept: false });
  fails("truce_answer", A, { world_id: W, encounter_id: "e1", accept: false }, /over/);   // answered already
  assert.deepStrictEqual(state("e1"), { active: true, crews: [X, Y], expires_at: sandbox.__now + 10 * MIN });
  assert.deepStrictEqual(call("truce_state", B, { world_id: W, encounter_id: "e1" }).crews, [X, Y]);
  // AC2: the match server's question.
  assert.strictEqual(allied("e1", X, Y), true);
  assert.strictEqual(allied("e1", X, Z), false);
  assert.strictEqual(allied("e1", X, X), false);
  server("truce_end", { world_id: W, encounter_id: "e1" });
  assert.strictEqual(state("e1").active, false);
  open("e2");
  call("truce_answer", A, { world_id: W, encounter_id: "e2", accept: true });
  call("truce_answer", C, { world_id: W, encounter_id: "e2", accept: true });
  later(10 * MIN);
  assert.strictEqual(state("e2").active, false);
  fails("truce_answer", E, { world_id: W, encounter_id: "e2", accept: true }, /over/);
});

test("AC3 + AC6: small accidents are tolerated; a kill or too much damage breaks it with automatic penalties", () => {
  open("e3");
  call("truce_answer", A, { world_id: W, encounter_id: "e3", accept: true });
  call("truce_answer", C, { world_id: W, encounter_id: "e3", accept: true });
  call("truce_answer", E, { world_id: W, encounter_id: "e3", accept: true });
  assert.strictEqual(hit("e3", B, D, 25).broken, false);
  assert.strictEqual(hit("e3", B, D, 15).broken, false);          // 40 in total: still an accident
  assert.strictEqual(hit("e3", A, F, 100, false).broken, true);  // A goes over 40 at once
  assert.strictEqual(allied("e3", X, Y), false);                  // A's crew left the truce
  assert.strictEqual(allied("e3", Y, Z), true);
  assert.strictEqual(hit("e3", B, D, 100).broken, false);         // no longer partners: ordinary damage
  const ch = plain(sandbox.wldChar(nk, A, W));
  assert.ok(ch.heat_p.points >= 120);
  const bounties = plain(nk.storageRead([{ collection: vm.runInContext("WORLD_STATE", sandbox), key: W + "_bounties", userId: SYS }])[0].value).items;
  assert.strictEqual(bounties.find((b) => b.target === A).amount, 3000);
  const ev = plain(sandbox.wldReadEvents(nk, W, 1, plain(sandbox.wldRecord(nk, W)).seq)).filter((e) => e.type === "truce_broken");
  assert.strictEqual(ev.length, 1);
  assert.strictEqual(ev[0].visibility, "public");
  const mark = call("profile_get", B, { user_id: A }).truce_breaker;
  assert.strictEqual(mark.world_id, W);
  // AC6: the mark fades when the World's season ends.
  const st = plain(sandbox.mysSeasonLoad(nk, W));
  const end = st.opened + plain(sandbox.mysSeasonTemplateById(st.season.templateId)).weeks * 7 * DAY;
  assert.strictEqual(mark.fades, new Date(end).toISOString().substring(0, 10));
  const keep = sandbox.__now;
  sandbox.__now = end + MIN;
  assert.strictEqual(call("profile_get", B, { user_id: A }).truce_breaker, null);
  sandbox.__now = keep;
  // A deliberate kill always breaks it.
  assert.strictEqual(hit("e3", D, F, 1, true).broken, true);
  fails("truce_damage", A, { world_id: W, encounter_id: "e3", attacker: A, victim: C, damage: 99 }, /Servers only/);
});

test("AC3: the penalties are one write (crash-tested)", () => {
  open("e4", [X, Y]);
  call("truce_answer", A, { world_id: W, encounter_id: "e4", accept: true });
  call("truce_answer", C, { world_id: W, encounter_id: "e4", accept: true });
  const before = plain(sandbox.wldChar(nk, B, W)).heat_p;
  const real = nk.storageWrite;
  nk.storageWrite = (objs) => { if (objs.length > 1) throw new Error("crash"); return real(objs); };
  assert.throws(() => hit("e4", B, C, 1, true), /Busy/);
  nk.storageWrite = real;
  assert.deepStrictEqual(plain(sandbox.wldChar(nk, B, W)).heat_p, before);
  assert.strictEqual(allied("e4", X, Y), true);
  assert.strictEqual(hit("e4", B, C, 1, true).broken, true);
});

test("AC4: difficulty is bounded and deterministic for the same input", () => {
  const R = plain(vm.runInContext("DIFF_RULES", sandbox));
  const S = plain(vm.runInContext("DIFF_STALL", sandbox));
  const rules = { baseSquad: R.baseSquad, perPlayers: R.perPlayers, mmrSpan: R.mmrSpan };
  const f = (worldMmr, worldGear, players, stalled) => plain(sandbox.difficultyFor({ worldMmr, worldGear, players, stalled }, rules, S));
  const a = f(1500, 50, [{ mmr: 1500, gear: 50 }, { mmr: 1500, gear: 50 }], false);
  assert.deepStrictEqual(a, f(1500, 50, [{ mmr: 1500, gear: 50 }, { mmr: 1500, gear: 50 }], false));
  assert.deepStrictEqual(a, { squad_size: 5, skill: 0.5, accuracy: 0.4, reaction_ms: 575, flankers: 1, supply_drops: 0 });
  const vet = f(2800, 95, Array(8).fill({ mmr: 3000, gear: 100 }), false);
  const newb = f(600, 5, [{ mmr: 400, gear: 0 }], false);
  assert.ok(vet.skill > a.skill && newb.skill < a.skill);
  // Extreme and junk inputs stay inside the bounds.
  [f(99999, 999, Array(100).fill({ mmr: 99999, gear: 999 }), false), f(-5, -5, [{ mmr: -99, gear: "x" }], false), f(0, 0, [], true)].forEach((d) => {
    assert.ok(d.squad_size >= R.minSquad && d.squad_size <= R.maxSquad);
    assert.ok(d.skill >= R.minSkill && d.skill <= R.maxSkill);
    assert.ok(d.reaction_ms >= R.minReactionMs && d.reaction_ms <= R.maxReactionMs);
  });
  fails("difficulty_get", A, { world_id: W, players: [] }, /Servers only/);
});

test("AC5: stall detection and reinforcement as data", () => {
  server("difficulty_world", { world_id: W, avg_mmr: 1500, avg_gear: 50 });
  server("rift_progress", { world_id: W });
  const players = [{ mmr: 1500, gear: 50 }, { mmr: 1500, gear: 50 }];
  const fresh = server("difficulty_get", { world_id: W, players });
  assert.strictEqual(fresh.stalled, false);
  later(3 * DAY);
  const stuck = server("difficulty_get", { world_id: W, players });
  assert.strictEqual(stuck.stalled, true);
  assert.strictEqual(stuck.supply_drops, 2);
  assert.ok(stuck.squad_size < fresh.squad_size && stuck.skill < fresh.skill);
  server("difficulty_get", { world_id: W, players });
  const reinf = plain(sandbox.wldReadEvents(nk, W, 1, plain(sandbox.wldRecord(nk, W)).seq)).filter((e) => e.type === "rift_reinforcement");
  assert.strictEqual(reinf.length, 1);                            // once per stalled day
  setConfig({ rift_stall: { days: 5, supplyDrops: 4 } });
  assert.strictEqual(server("difficulty_get", { world_id: W, players }).stalled, false);   // the data moved the line
  later(2 * DAY);
  assert.strictEqual(server("difficulty_get", { world_id: W, players }).supply_drops, 4);
  server("rift_progress", { world_id: W });
  assert.strictEqual(server("difficulty_get", { world_id: W, players }).stalled, false);
});

console.log("ALL TRUCE TESTS PASSED (" + passed + ")");
