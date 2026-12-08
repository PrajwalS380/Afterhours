// DR-070 part 3 (D-1126): raids and attacks on a business. Fought only in the owner's defence hours (the game server
// reports the result); otherwise the police search with no fight and rivals get nothing. Evidence, seized or robbed dirty
// money, the safe and the hidden room, damage and repairs.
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
const raid = (id, prop, kind) => call("business_raid_call", id, { world_id: W, property_id: prop, kind });
const report = (raidId, result, extra) => server("business_raid_report", Object.assign({ world_id: W, raid_id: raidId, result, damage: 0, match_id: "m" + (++mid) }, extra || {}));
const heatAt = (id) => { const rec = (ch(id).heat_p || {}).recent || []; const last = rec[rec.length - 1]; return last && last.reason === "laundering" ? last.at : 0; };
const owls = call("crew_create", C, { name: "Night Owls", join: "open" }).crew.crew_id;
call("crew_join", D, { crew_id: owls });

test("edge case: outside defence hours the police search with no fight; evidence found, dirty money seized", () => {
  patch(B, { dirty: 10000 });
  assert.strictEqual(call("launder", B, { world_id: W, property_id: "oldport_cafe", amount: 1000 }).laundered, 1000);
  fails("business_raid_call", D, { world_id: W, property_id: "oldport_cafe", kind: "police" }, /Only the police/);
  fails("business_raid_call", B, { world_id: W, property_id: "oldport_cafe", kind: "police" }, /your own/);
  const r = raid(A, "oldport_cafe", "police");
  assert.strictEqual(r.fight, false);
  assert.deepStrictEqual(r.search, { evidence: true, seized: 2250 }, "25 % of the 9,000 left");
  assert.strictEqual(ch(B).dirty, 6750);
  assert.strictEqual(heatAt(B), sandbox.__now, "laundering Heat for the owner");
  fails("business_raid_call", A, { world_id: W, property_id: "oldport_cafe", kind: "police" }, /last day/);
  fails("business_raid_call", C, { world_id: W, property_id: "docks_garage", kind: "rival" }, /defence hours/);
  fails("business_raid_call", B, { world_id: W, property_id: "docks_garage", kind: "rival" }, /rival crew/);
});

test("AC5: a rival attack in defence hours is fought; losing costs dirty money (no safe) and damage to repair", () => {
  call("business_defence", A, { world_id: W, property_id: "docks_garage", from_h: 19, to_h: 23 });   // now is 20:00 in India
  patch(A, { dirty: 5000 });
  const r = raid(C, "docks_garage", "rival");
  assert.strictEqual(r.fight, true);
  fails("business_raid_report", A, { world_id: W, raid_id: r.raid_id, result: "lost", match_id: "x" }, /Servers only/);
  const out = report(r.raid_id, "lost", { damage: 50 });
  assert.deepStrictEqual([out.taken, out.evidence], [1000, false], "rivals take 20 %");
  assert.strictEqual(ch(A).dirty, 4000);
  assert.throws(() => report(r.raid_id, "held"), /already settled/);
  assert.strictEqual(life(A, "docks_garage").repair_due, 750, "50 % of 10 % of 15,000");
  fails("business_loop_start", A, { world_id: W, property_id: "docks_garage", loop: "repair" }, /raid damage/);
  const m = money(A);
  assert.strictEqual(call("business_repair", A, { world_id: W, property_id: "docks_garage" }).paid, 750);
  assert.strictEqual(money(A), m - 750);
  assert.ok(start(A, "docks_garage", "repair"));
  const list = call("business_raids", A, { world_id: W, property_id: "docks_garage" });
  assert.deepStrictEqual([list.raids[0].kind, list.raids[0].status, list.raids[0].taken, list.repair_due], ["rival", "lost", 1000, 0]);
});

test("the safe protects against robbery; held means nothing is taken", () => {
  later(DAY);
  call("business_fortify", A, { world_id: W, property_id: "docks_garage", upgrade: "safe" });
  let r = raid(D, "docks_garage", "rival");
  assert.strictEqual(report(r.raid_id, "lost", { damage: 10 }).taken, 0, "the safe");
  later(DAY);
  r = raid(C, "docks_garage", "rival");
  assert.deepStrictEqual(report(r.raid_id, "held", { damage: 5 }).taken, 0);
  assert.strictEqual(ch(A).dirty, 4000);
});

test("a police raid in defence hours: evidence moved into the hidden room is safe; otherwise it's found", () => {
  call("business_defence", B, { world_id: W, property_id: "oldport_cafe", from_h: 18, to_h: 22 });
  call("business_fortify", B, { world_id: W, property_id: "oldport_cafe", upgrade: "hidden_room" });
  let r = raid(A, "oldport_cafe", "police");
  assert.strictEqual(r.fight, true);
  let out = report(r.raid_id, "lost", { evidence_moved: true, damage: 20 });
  assert.deepStrictEqual([out.evidence, out.taken], [false, 0]);
  later(DAY);
  r = raid(A, "oldport_cafe", "police");
  out = report(r.raid_id, "lost", { evidence_moved: false, damage: 20 });
  assert.strictEqual(out.evidence, true, "not moved in time: found");
  assert.strictEqual(heatAt(B), sandbox.__now);
  assert.strictEqual(out.taken, Math.floor(6750 * 0.25), "seized: 25 % of what was left");
  later(8 * DAY);
  r = raid(A, "oldport_cafe", "police");
  out = report(r.raid_id, "lost", { damage: 0 });
  assert.strictEqual(out.evidence, false, "laundering older than 7 days isn't evidence");
});

test("a fight that's never reported can't be settled hours later", () => {
  later(DAY);
  const r = raid(C, "docks_garage", "rival");
  later(4 * HOUR);
  assert.throws(() => report(r.raid_id, "lost", { damage: 90 }), /already settled/);
});

console.log("world_business_raid: " + passed + " passed");
