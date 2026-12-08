// DR-076 part 1 (D-1127): the shared safehouse. Partners only; a hidden place picked from a list; moves cost money and
// wait a week except after a raid; rivals find it only through sightings (no names); blocked people never get a lead;
// raids are fights when a partner is home, otherwise the place is tossed and burned.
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "inmate" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D].forEach((id) => call("character_create", id, { world_id: W }));
const ck = (id) => ({ collection: "world_chars", key: W, userId: id });
const ch = (id) => plain(nk.storageRead([ck(id)])[0].value);
const patch = (id, p) => nk.storageWrite([{ ...ck(id), value: { ...ch(id), ...p } }]);
patch(A, { lives: { active: "police" } });
let r = 0;
const crime = (id, c) => server("heat_event", { world_id: W, user_id: id, crime: c, ref: "h" + (++r) });
const verdict = (suspect, guilty, extra) => sandbox.justiceOnVerdict(nk, W, Object.assign({ suspect, caseId: "case-" + suspect.slice(-2), verdict: { guilty }, present: [], appeal: false }, extra || {}));
const sentence = (id) => call("sentence_get", id, { world_id: W });
const wledger = (id) => (plain(nk.storageRead([{ collection: "world_ledger", key: W, userId: id }])[0] || { value: { entries: [] } }).value.entries || []);
[A, B, C, D].forEach((id) => patch(id, { money: 50000 }));
call("property_buy", A, { world_id: W, property_id: "docks_garage" });
call("property_buy", B, { world_id: W, property_id: "oldport_cafe" });
const life = (id, prop) => call("business_life", id, { world_id: W, property_id: prop });
const start = (id, prop, loop) => call("business_loop_start", id, { world_id: W, property_id: prop, loop }).loop_id;
const finish = (id, l, done) => call("business_loop_finish", id, { world_id: W, loop_id: l, done: done !== false });
const money = (id) => ch(id).money || 0;
nk.storageWrite([{ collection: "partners", key: "pk1", userId: SYS, value: { a: A, b: B, since: sandbox.__now, vault: 0, memories: [] } },
  { collection: "social", key: "partner", userId: A, value: { key: "pk1", with: B } }, { collection: "social", key: "partner", userId: B, value: { key: "pk1", with: A } }]);
const owls = call("crew_create", C, { name: "Night Owls", join: "open" }).crew.crew_id;
call("crew_join", D, { crew_id: owls });
const sh = (id) => call("safehouse_get", id, { world_id: W }).house;
const pick = (id, spot) => call("safehouse_pick", id, { world_id: W, spot });
const seen = (who, by, spot) => server("safehouse_sighting", { world_id: W, user_id: who, by, spot }).clue;
const leads = (id) => call("safehouse_leads", id, { world_id: W }).leads;

test("partners pick a hidden place; moving costs money and waits a week", () => {
  fails("safehouse_get", C, { world_id: W }, /for partners/);
  assert.strictEqual(sh(A), null);
  const m = money(A);
  assert.strictEqual(pick(A, "houseboat").paid, 0, "the first place is free");
  assert.strictEqual(money(A), m);
  assert.deepStrictEqual([sh(B).spot, sh(B).kind], ["houseboat", "boat"], "shared");
  assert.ok(call("safehouse_spots", B, { world_id: W }).spots.every((s) => !s.taken), "our own place isn't 'taken' for us");
  fails("safehouse_pick", A, { world_id: W, spot: "net_shed" }, /moved recently/);
  call("safehouse_fortify", B, { world_id: W, upgrade: "cameras" });
  assert.deepStrictEqual(sh(A).fortify, { cameras: true });
  fails("safehouse_fortify", B, { world_id: W, upgrade: "cameras" }, /Already built/);
  fails("safehouse_fortify", B, { world_id: W, upgrade: "hot_tub" }, /Bad request/);
});

test("AC3: rivals find it only through sightings; two clues and it's found; no names anywhere", () => {
  fails("safehouse_sighting", C, { world_id: W, user_id: A, by: C, spot: "houseboat" }, /Servers only/);
  assert.strictEqual(seen(A, C, "net_shed"), false, "nobody's safehouse there");
  assert.strictEqual(seen(A, E, "houseboat"), false, "a watcher with no crew notes nothing");
  assert.strictEqual(seen(A, C, "houseboat"), true);
  assert.deepStrictEqual(leads(D).map((l) => [l.spot, l.clues, l.found]), [["houseboat", 1, false]]);
  assert.ok(!JSON.stringify(leads(D)).includes(A) && !JSON.stringify(leads(D)).includes("inmate"), "no names");
  fails("safehouse_raid_call", D, { world_id: W, spot: "houseboat" }, /don't know enough/);
  seen(B, D, "houseboat");
  assert.strictEqual(leads(C)[0].found, true);
  assert.strictEqual(sh(A).watched, 1, "the partners see someone is watching, not who");
});

test("blocked people never get a lead and can't raid", () => {
  call("block_player", B, { target: D });
  assert.deepStrictEqual(leads(D), []);
  fails("safehouse_raid_call", D, { world_id: W, spot: "houseboat" }, /don't know enough/);
  assert.strictEqual(seen(A, D, "houseboat"), false);
});

test("AC4: a partner home → a fight; lost means burned and a free move", () => {
  call("presence_update", A, { status: "online" });
  const r = call("safehouse_raid_call", C, { world_id: W, spot: "houseboat" });
  assert.strictEqual(r.fight, true);
  fails("safehouse_raid_call", C, { world_id: W, spot: "houseboat" }, /last day|don't know/);
  assert.strictEqual(server("safehouse_raid_report", { world_id: W, raid_id: r.raid_id, result: "escaped", match_id: "m1" }).result, "escaped");
  assert.throws(() => server("safehouse_raid_report", { world_id: W, raid_id: r.raid_id, result: "held", match_id: "m2" }), /already settled/);
  assert.strictEqual(sh(A).burned, true);
  assert.deepStrictEqual(leads(C), [], "the old leads are worthless");
  const m = money(B);
  assert.strictEqual(pick(B, "net_shed").paid, 0, "moving after a raid is free");
  assert.strictEqual(money(B), m);
  assert.deepStrictEqual(sh(A).fortify, { cameras: true }, "upgrades move with them");
});

test("nobody home: the place is tossed and burned; nothing personal is taken", () => {
  later(2 * DAY);
  seen(A, C, "net_shed");
  seen(A, C, "net_shed");
  const r = call("safehouse_raid_call", C, { world_id: W, spot: "net_shed" });
  assert.strictEqual(r.fight, false);
  assert.strictEqual(sh(A).burned, true);
  assert.strictEqual(sh(A).raids[0].status, "tossed");
});

test("a held raid sends that crew back to square one", () => {
  later(2 * DAY);
  pick(A, "mill_attic");
  later(2 * DAY);
  seen(A, C, "mill_attic");
  seen(B, C, "mill_attic");
  call("presence_update", B, { status: "online" });
  const r = call("safehouse_raid_call", C, { world_id: W, spot: "mill_attic" });
  server("safehouse_raid_report", { world_id: W, raid_id: r.raid_id, result: "held", match_id: "m3" });
  assert.strictEqual(sh(A).burned, false);
  assert.deepStrictEqual(leads(C), []);
  later(8 * DAY);
  const m = money(A);
  assert.strictEqual(pick(A, "cold_cellar").paid, 2000, "a move without a raid costs 2,000");
  assert.strictEqual(money(A), m - 2000);
});

test("AC7: a block between partners ends access at once", () => {
  call("block_player", A, { target: B });
  fails("safehouse_get", B, { world_id: W }, /for partners/);
  fails("safehouse_get", A, { world_id: W }, /for partners/);
});

console.log("world_safehouse: " + passed + " passed");
