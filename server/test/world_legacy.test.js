// DR-090: Iron Worlds and retired legends. Double opt-in with a cool-down (AC1); falls only from marked fights (AC2);
// a 7-day retirement undo, once (AC3); template-only mentor lines (AC4); bans remove statues and mentors (AC5).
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
nk.storageList = (userId, collection) => ({ objects: Object.keys(store).filter((key) => key.startsWith(collection + "/" + userId + "/"))
  .map((key) => ({ collection, userId, key: key.split("/")[2], value: goValue(store[key].value), version: store[key].version })) });
nk.accountDeleteId = () => {};
[A, B, C, D].forEach((id, i) => call("username_set", id, { name: "iron" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const IW = "ironhold";
const W = "kalapur";
call("world_create", ADMIN, { world_id: IW, name: "Ironhold" });
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C].forEach((id) => call("character_create", id, { world_id: IW }));
[A, D].forEach((id) => call("character_create", id, { world_id: W }));
const char = (id, w) => plain(sandbox.wldChar(nk, id, w));
const ban = (id) => nk.storageWrite([{ collection: "social", key: "bans", userId: id, value: { items: [{ feature: "all", until: 0 }] }, permissionRead: 0, permissionWrite: 0 }]);

test("AC1: Iron opt-in needs an Iron World, a double confirmation and a cool-down; one Iron character; leave before fighting", () => {
  fails("iron_world_set", A, { world_id: IW, on: true }, /./);
  fails("iron_optin", A, { world_id: IW }, /isn't an Iron World/);
  call("iron_world_set", ADMIN, { world_id: IW, on: true });
  fails("iron_optin", A, { world_id: IW, confirm: true }, /Read the warning/);    // skipping step 1
  assert.deepStrictEqual(call("iron_optin", A, { world_id: IW }), { step: "confirm", warning: "iron_warning_v1" });
  later(11 * MIN);
  fails("iron_optin", A, { world_id: IW, confirm: true }, /Read the warning/);    // too late
  call("iron_optin", A, { world_id: IW });
  const r = call("iron_optin", A, { world_id: IW, confirm: true });
  assert.strictEqual(r.eligible_at, sandbox.__now + DAY);
  assert.strictEqual(char(A, IW).iron.fought, false);
  call("iron_world_set", ADMIN, { world_id: W, on: true });
  fails("iron_optin", A, { world_id: W }, /already have an Iron character/);
  fails("iron_optin", A, { world_id: W, confirm: true }, /already have an Iron character/);
  call("iron_world_set", ADMIN, { world_id: W, on: false });
  // B joins and regrets it before any fight.
  call("iron_optin", B, { world_id: IW }); call("iron_optin", B, { world_id: IW, confirm: true });
  call("iron_leave", B, { world_id: IW });
  assert.strictEqual(char(B, IW).iron, undefined);
  call("iron_optin", B, { world_id: IW }); call("iron_optin", B, { world_id: IW, confirm: true });
});

test("AC2: only marked iron fights, only players past the cool-down, can end a character; admins can restore", () => {
  fails("iron_fall", A, { world_id: IW, match_id: "m1", user_id: A }, /Servers only/);
  assert.throws(() => server("iron_fall", { world_id: IW, match_id: "m1", user_id: A }), /marked iron fights/);   // not marked
  later(DAY + MIN);                                                // A and B are past the cool-down
  call("iron_optin", C, { world_id: IW }); call("iron_optin", C, { world_id: IW, confirm: true });   // C is not yet
  const m = server("iron_fight_mark", { world_id: IW, match_id: "m1", user_ids: [A, C] });
  assert.deepStrictEqual(m.iron, [A]);
  assert.throws(() => server("iron_fight_mark", { world_id: IW, match_id: "m1", user_ids: [A, B] }), /Bad request/);   // marked once
  assert.throws(() => server("iron_fall", { world_id: IW, match_id: "m1", user_id: C }), /marked iron fights/);
  assert.throws(() => server("iron_fall", { world_id: IW, match_id: "m1", user_id: B }), /marked iron fights/);   // not in it
  fails("iron_leave", A, { world_id: IW }, /can't leave Iron/);
  call("house_create", A, { name: "Ironside", crest: "lion" });
  const r = server("iron_fall", { world_id: IW, match_id: "m1", user_id: A });
  assert.deepStrictEqual(r, { ok: true, support: "unsafe_help" });
  assert.strictEqual(char(A, IW), null);
  assert.deepStrictEqual(call("legacy_statues", D, { world_id: IW }).statues.map((s) => [s.name, s.kind]), [["iron0", "iron"]]);
  assert.strictEqual(plain(sandbox.socRead(nk, A, "house")).retired[IW].past[0].fell, true);   // the dossier chapter
  // A fall caused by a bug: restored with a reason, audited.
  fails("iron_restore", ADMIN, { world_id: IW, user_id: A }, /Bad request/);
  call("iron_restore", ADMIN, { world_id: IW, user_id: A, reason: "desync bug, match m1" });
  assert.strictEqual(char(A, IW).iron.fought, true);
  assert.deepStrictEqual(call("legacy_statues", D, { world_id: IW }).statues, []);
  server("iron_fight_mark", { world_id: IW, match_id: "m2", user_ids: [A] });
  server("iron_fall", { world_id: IW, match_id: "m2", user_id: A });
  fails("legacy_retire", B, { world_id: IW, confirm: true }, /Iron characters can't retire/);
});

test("AC3: retirement can be undone within 7 days, once per character", () => {
  fails("legacy_retire", D, { world_id: W }, /Confirm/);
  const r = call("legacy_retire", D, { world_id: W, confirm: true });
  assert.strictEqual(r.undo_until, sandbox.__now + 7 * DAY);
  assert.strictEqual(char(D, W), null);
  later(6 * DAY);
  call("legacy_unretire", D, { world_id: W });
  assert.ok(char(D, W).charId);
  call("legacy_retire", D, { world_id: W, confirm: true });
  fails("legacy_unretire", D, { world_id: W }, /already undone/);
  // Too late for someone else.
  call("legacy_retire", A, { world_id: W, confirm: true });          // A has a House: house_retire runs too
  assert.strictEqual(plain(sandbox.socRead(nk, A, "house")).retired[W].past.length, 1);
  later(7 * DAY + MIN);
  fails("legacy_unretire", A, { world_id: W }, /no retirement to undo/);
});

test("AC4: retired characters become mentors after the undo window, speaking only our template lines", () => {
  const m = call("legacy_mentors", B, { world_id: W }).mentors;
  assert.deepStrictEqual(m.map((x) => x.name).sort(), ["iron0", "iron3"]);
  m.forEach((x) => {
    assert.ok(x.lines.length > 0 && x.lines.every((l) => /^mentor_[a-z_]+_\d$/.test(l.id)));
    assert.ok(/^contract_/.test(x.contract));
  });
  const all = [].concat(...Object.values(plain(vm.runInContext("MENTOR_LINES", sandbox))));
  m.forEach((x) => x.lines.forEach((l) => assert.ok(all.includes(l.id + ": " + l.text))));
  assert.ok(!JSON.stringify(m).includes(A) && !JSON.stringify(m).includes(D), "no player ids");
});

test("AC5: a ban removes statues and mentors; account deletion removes them too", () => {
  ban(A);
  assert.deepStrictEqual(call("legacy_statues", B, { world_id: IW }).statues, []);
  assert.deepStrictEqual(call("legacy_mentors", B, { world_id: W }).mentors.map((x) => x.name), ["iron3"]);
  call("account_delete", D, { confirm: "DELETE" });
  assert.deepStrictEqual(call("legacy_mentors", B, { world_id: W }).mentors, []);
  assert.ok(!Object.keys(store).some((k) => k.startsWith("legacy/" + D + "/")));
});

console.log("ALL LEGACY TESTS PASSED (" + passed + ")");
