// DR-041: families and the hidden faction. Server-only family writes (AC1); caps and diminishing returns as data (AC2);
// access from values (AC3); the secret faction choice (AC4); one change a season (AC5); crews only (AC6).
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
const G = u(7);
[A, B, C, D, E, F, G].forEach((id, i) => call("username_set", id, { name: "verona" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const W = "verona";
call("world_create", ADMIN, { world_id: W, name: "Port Verona" });
[A, B, C, D, E, F, G].forEach((id) => call("character_create", id, { world_id: W }));
const SMALL = call("crew_create", A, { name: "Little Saints", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: SMALL });
const BIG = call("crew_create", C, { name: "Harbour Giants", join: "open" }).crew.crew_id;
[D, E, F, G].forEach((id) => call("crew_join", id, { crew_id: BIG }));
let rn = 0;
const ev = (crew, family, kind, ref) => server("family_event", { world_id: W, crew_id: crew, family, kind, ref: ref || "r" + (++rn) });
const fam = (crew, f) => plain(sandbox.famRead(nk, W, crew)).fam[f] || { favour: 0, fear: 0 };
const access = (crew, family, a) => server("family_access", { world_id: W, crew_id: crew, family, access: a }).allowed;

test("AC1 + AC6: server-only writes from validated events, for crews only; each event counts once", () => {
  fails("family_event", A, { world_id: W, crew_id: SMALL, family: "valcourt", kind: "quest", ref: "x" }, /Servers only/);
  assert.throws(() => ev(SMALL, "corleone", "quest"), /Bad request/);
  assert.throws(() => ev(SMALL, "valcourt", "bribe"), /Bad request/);
  assert.throws(() => server("family_event", { world_id: W, crew_id: SMALL, family: "valcourt", kind: "fight", ref: "y", user_id: A }), /Bad request/);
  assert.throws(() => server("family_event", { world_id: W, crew_id: SMALL, family: "valcourt", kind: "fight", ref: "y", target: A }), /Bad request/);
  assert.strictEqual(ev(SMALL, "valcourt", "quest", "q1").applied, true);
  assert.strictEqual(ev(SMALL, "valcourt", "quest", "q1").applied, false);
  assert.deepStrictEqual(fam(SMALL, "valcourt"), { favour: 10, fear: 0 });
  const e = plain(sandbox.wldReadEvents(nk, W, 1, plain(sandbox.wldRecord(nk, W)).seq)).filter((x) => x.type === "family_standing");
  assert.strictEqual(e[0].visibility, "crew");
});

test("AC2: diminishing returns, daily caps, gift farming and the ally limit are data", () => {
  const R = plain(vm.runInContext("FAMILY_RULES", sandbox));
  assert.deepStrictEqual([R.dailyGain, R.giftsPerDay, R.allyAt, R.maxAllies], [30, 2, 60, 3]);
  ev(SMALL, "valcourt", "quest"); ev(SMALL, "valcourt", "quest");
  assert.strictEqual(fam(SMALL, "valcourt").favour, 30);
  assert.strictEqual(ev(SMALL, "valcourt", "quest").change.favour, 0);   // 30 a day
  ev(SMALL, "serrano", "gift"); ev(SMALL, "serrano", "gift");
  assert.strictEqual(ev(SMALL, "serrano", "gift").change.favour, 0);     // 2 gifts a day
  assert.strictEqual(plain(sandbox.famStep(0, 10)), 10);
  assert.strictEqual(plain(sandbox.famStep(40, 10)), 10);               // full steps until 50 from the edge
  assert.strictEqual(plain(sandbox.famStep(75, 10)), 5);                // then smaller
  assert.strictEqual(plain(sandbox.famStep(99, 10)), 2);                // never below a fifth
  assert.strictEqual(plain(sandbox.famStep(-90, -25)), -5);
  // Betrayals cost favour and add fear; values stay within −100…100.
  ev(SMALL, "arden", "betrayal");
  assert.deepStrictEqual(fam(SMALL, "arden"), { favour: -25, fear: 10 });
  // The big crew befriends three families, then the fourth stops at 59.
  for (let day = 0; day < 4; day++) {
    ["valcourt", "serrano", "arden", "mirelli"].forEach((f) => { for (let i = 0; i < 3; i++) ev(BIG, f, "quest"); });
    later(DAY);
  }
  const allies = ["valcourt", "serrano", "arden", "mirelli"].filter((f) => fam(BIG, f).favour >= 60);
  assert.strictEqual(allies.length, 3);
  assert.strictEqual(fam(BIG, "mirelli").favour, 59);
  assert.strictEqual(call("family_standing", D, { world_id: W }).allies, 3);
});

test("AC3: access is computed from values and checked by servers on every gated action", () => {
  assert.strictEqual(access(SMALL, "valcourt", "district"), true);      // favour 30
  assert.strictEqual(access(SMALL, "valcourt", "safehouse"), false);
  assert.strictEqual(access(SMALL, "valcourt", "unique_job"), true);    // a small crew at 30
  assert.strictEqual(access(BIG, "valcourt", "unique_job"), false);     // big crews don't get small crews' jobs
  assert.strictEqual(access(BIG, "valcourt", "clues"), true);
  assert.strictEqual(access(BIG, "okonkwo", "protection"), false);
  for (let day = 0; day < 6; day++) { ev(BIG, "okonkwo", "fight"); later(DAY); }
  assert.strictEqual(access(BIG, "okonkwo", "protection"), true);       // fear opens doors too
  assert.strictEqual(access(BIG, "okonkwo", "teleport"), false);
  fails("family_access", A, { world_id: W, crew_id: SMALL, family: "valcourt", access: "district" }, /Servers only/);
  const mine = call("family_standing", A, { world_id: W }).families.find((f) => f.family === "valcourt");
  assert.deepStrictEqual(mine.unlocks, ["district", "unique_job"]);
});

test("AC4: the faction choice is one-time, secret, and never in anyone else's payload", () => {
  fails("faction_choose", A, { world_id: W, choice: "empire" }, /Bad request/);
  call("faction_choose", A, { world_id: W, choice: "syndicate" });
  fails("faction_choose", A, { world_id: W, choice: "resistance" }, /already made/);
  assert.strictEqual(call("faction_get", A, { world_id: W }).choice, "syndicate");
  assert.strictEqual(call("faction_get", B, { world_id: W }).choice, "");
  assert.strictEqual(call("syndicate_me", A, { world_id: W }).applied, true);   // DR-079: a handler gives the test
  // Others see nothing.
  const views = [call("character_get", B, { world_id: W, user_id: A }), call("profile_get", B, { user_id: A }),
    call("family_standing", B, { world_id: W }), plain(sandbox.wldReadEvents(nk, W, 1, plain(sandbox.wldRecord(nk, W)).seq)).filter((e) => e.visibility !== "private")];
  views.forEach((v) => assert.ok(!/syndicate|faction/i.test(JSON.stringify(v)), JSON.stringify(v).substring(0, 80)));
  assert.strictEqual(call("faction_audit", ADMIN, { world_id: W, user_id: A }).faction.choice, "syndicate");
  fails("faction_audit", B, { world_id: W, user_id: A }, /./);
});

test("AC5: one change a season, with in-game consequences", () => {
  server("syndicate_test_result", { world_id: W, user_id: A, passed: true });
  assert.strictEqual(call("syndicate_me", A, { world_id: W }).member, true);
  const heat = plain(sandbox.wldChar(nk, A, W)).heat_p;
  call("faction_change", A, { world_id: W, choice: "resistance" });
  assert.strictEqual(call("faction_get", A, { world_id: W }).choice, "resistance");
  assert.strictEqual(call("syndicate_me", A, { world_id: W }).member, false);   // the rank is gone
  const ch = plain(sandbox.wldChar(nk, A, W));
  assert.ok(ch.heat_p.points > (heat ? heat.points : 0));
  assert.strictEqual(ch.factionScar.from, "syndicate");
  fails("faction_change", A, { world_id: W, choice: "neither" }, /once a season/);
  assert.strictEqual(call("faction_get", A, { world_id: W }).can_change, false);
  const pe = plain(sandbox.wldReadEvents(nk, W, 1, plain(sandbox.wldRecord(nk, W)).seq)).filter((e) => e.type === "faction_turned");
  assert.strictEqual(pe[0].visibility, "private");
  assert.deepStrictEqual(pe[0].actors, [A]);
  // A new season: one more change.
  const MS = vm.runInContext("MYS_SEASONS", sandbox);
  const stored = plain(nk.storageRead([{ collection: MS, key: W, userId: SYS }])[0].value);
  nk.storageWrite([{ collection: MS, key: W, userId: SYS, value: Object.assign(stored, { state: "closed" }) }]);
  assert.strictEqual(call("faction_get", A, { world_id: W }).can_change, true);
  call("faction_change", A, { world_id: W, choice: "syndicate" });
  assert.strictEqual(call("syndicate_me", A, { world_id: W }).applied, true);
  fails("faction_change", B, { world_id: W, choice: "syndicate" }, /Bad request/);   // never chose
});

console.log("ALL FAMILY TESTS PASSED (" + passed + ")");
