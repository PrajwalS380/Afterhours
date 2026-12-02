// DR-020: lives. Catalogue as data, XP only from servers (once per ref, daily caps), rank gates, the one-night switch
// cooldown (not during a job or trial), server-tracked missions paid once, nothing for sale, lives on the character.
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "sleuth" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
call("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur" });
call("character_create", A, { world_id: "kalapur" });
const xpEv = (body) => server("life_xp_event", Object.assign({ world_id: "kalapur", user_id: A }, body));
const lives = () => call("life_get", A, { world_id: "kalapur" });

test("AC1: the catalogue is data; a new life from remote config needs no code", () => {
  assert.ok(call("lives_catalogue", A, { world_id: "kalapur" }).lives.length >= 9);
  setConfig({ lives_catalogue: [{ id: "smuggler", name: "Smuggler", ranks: [{ rank: 1, xp: 0, title: "Runner", unlocks: [] }, { rank: 2, xp: 100, title: "Captain", unlocks: ["smuggler_boat"] }],
    sources: [{ event: "drop", xp: 50, daily_cap: 500 }], missions: { daily: [], story: [] } }] });
  assert.deepStrictEqual(call("lives_catalogue", A, { world_id: "kalapur" }).lives.map((l) => l.id), ["smuggler"]);
  setConfig({});
});

test("AC4: switching life has a one-night cooldown and is blocked during a job or a crew trial", () => {
  assert.deepStrictEqual(call("life_set_active", A, { world_id: "kalapur", life: "medic" }), { ok: true, active: "medic" });
  fails("life_set_active", A, { world_id: "kalapur", life: "police" }, /next night/);
  later(2 * HOUR + 1000);
  nk.storageWrite([{ collection: "world_chars", key: "kalapur", userId: A, value: { ...plain(nk.storageRead([{ collection: "world_chars", key: "kalapur", userId: A }])[0].value), busy_until: sandbox.__now + HOUR } }]);
  fails("life_set_active", A, { world_id: "kalapur", life: "police" }, /current job/);
  later(HOUR + 1000);
  nk.storageWrite([{ collection: "social", key: "crew_trial", userId: A, value: { crew: "c1", expires: sandbox.__now + HOUR } }]);
  fails("life_set_active", A, { world_id: "kalapur", life: "police" }, /current trial/);
  nk.storageWrite([{ collection: "social", key: "crew_trial", userId: A, value: {} }]);
  assert.strictEqual(call("life_set_active", A, { world_id: "kalapur", life: "detective" }).active, "detective");
  fails("life_set_active", A, { world_id: "kalapur", life: "astronaut" }, /Bad request/);
});

test("AC2 / AC5: XP only from servers, once per ref, capped per day; never from a client or a purchase", () => {
  fails("life_xp_event", A, { world_id: "kalapur", user_id: A, life: "medic", event: "revive", ref: "x1" }, /Servers only/);
  assert.strictEqual(xpEv({ life: "medic", event: "revive", count: 5, ref: "svc:1" }).xp, 200);
  assert.strictEqual(xpEv({ life: "medic", event: "revive", count: 5, ref: "svc:1" }).xp, 0, "the same ref again");
  assert.strictEqual(xpEv({ life: "medic", event: "revive", count: 100, ref: "svc:2" }).xp, 600, "daily cap 800 for revives");
  assert.strictEqual(xpEv({ life: "medic", event: "free_xp", count: 9, ref: "svc:3" }).xp, 0, "unknown events give nothing");
  // From a signed match report
  server("match_result", { match_id: "lm1", mode: "last_call", teams: 6, duration_s: 900, players: [P(A, 0, { world_char: { life_events: [{ life: "detective", event: "case_solved", count: 1 }] } })],
    world: { world_id: "kalapur" } });
  assert.strictEqual(lives().lives.find((l) => l.id === "detective").xp, 200);
  assert.ok(!Object.keys(rpc).some((k) => /life_(buy|purchase|boost)|xp_buy|rank_buy/.test(k)), "nothing sells XP or ranks");
});

test("AC3: ranks and their unlocks are data; the gate is checked on the server", () => {
  const med = lives().lives.find((l) => l.id === "medic");
  assert.deepStrictEqual([med.xp, med.rank, med.title], [800, 2, "Regular"]);
  assert.deepStrictEqual(call("life_check", A, { world_id: "kalapur", tool: "medic_field_kit" }), { allowed: true });
  assert.deepStrictEqual(call("life_check", A, { world_id: "kalapur", tool: "medic_stretcher" }), { allowed: false }, "rank 3 needed");
  assert.strictEqual(sandbox.socLifeGate(nk, B, "kalapur", "medic_field_kit"), false, "no character, no gate");
});

test("AC6: missions are assigned and tracked on the server; completion pays once", () => {
  const m = call("life_missions", A, { world_id: "kalapur" });
  assert.deepStrictEqual([m.life, m.daily.length, m.story.id], ["detective", 2, "detective_story_1"]);
  const before = lives().lives.find((l) => l.id === "detective").xp;
  for (let i = 0; i < 4; i++) xpEv({ life: "detective", event: "clue_secured", count: 1, ref: "c" + i });
  const after = call("life_missions", A, { world_id: "kalapur" });
  const d = after.daily.find((x) => x.event === "clue_secured");
  assert.deepStrictEqual([d.progress, d.done], [3, true]);
  assert.strictEqual(lives().lives.find((l) => l.id === "detective").xp, before + 4 * 60 + 100, "the mission's 100 XP once");
  xpEv({ life: "detective", event: "clue_secured", count: 1, ref: "c9" });
  assert.strictEqual(lives().lives.find((l) => l.id === "detective").xp, before + 5 * 60 + 100 + 300, "the daily one not paid again; the 5th clue finishes the story mission (+300)");
  assert.strictEqual(call("life_missions", A, { world_id: "kalapur" }).story.id, "detective_story_2", "the chain moves on");
});

test("AC7 / edge case: lives live on the World character; a life removed later keeps its XP as legacy", () => {
  assert.ok(call("character_get", A, { world_id: "kalapur" }).character.lives.xp.medic === 800);
  setConfig({ lives_catalogue: [{ id: "police", name: "Police", ranks: [{ rank: 1, xp: 0, title: "Cadet", unlocks: [] }], sources: [], missions: { daily: [], story: [] } }] });
  const l = lives().lives;
  assert.ok(l.find((x) => x.id === "medic").legacy === true && l.find((x) => x.id === "medic").xp === 800);
  setConfig({});
});

console.log(`world lives: ${passed} tests passed`);
