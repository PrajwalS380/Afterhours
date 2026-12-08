// DR-059: evidence, warrants and case files. Server-only evidence (AC1), decay until bagged (AC2), warrants with a
// judge player or the deterministic NPC rule (AC3), server scoring with struck items (AC4), nothing private (AC5),
// an audit for every action (AC6), chain of custody.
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "citizen" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, E].forEach((id) => call("character_create", id, { world_id: W }));
const setLife = (id, life) => { const k = { collection: "world_chars", key: W, userId: id }; const v = plain(nk.storageRead([k])[0].value); v.lives = { ...(v.lives || {}), active: life }; nk.storageWrite([{ ...k, value: v }]); };
setLife(A, "police");                                // A is the detective; B the suspect; D a judge
let r = 0;
const collect = (body) => server("evidence_collect", Object.assign({ world_id: W, detective: A, suspect: B, crime_ref: "rob1", crime_at: sandbox.__now - HOUR, type: "print", quality: 90, ref: "ev" + (++r) }, body || {}));
const file = (id, who) => call("police_case_get", who || A, { world_id: W, case_id: id });
let CASE;

test("AC1: only servers create evidence, and only for a police character", () => {
  fails("evidence_collect", A, { world_id: W, detective: A, suspect: B, crime_ref: "x", crime_at: 1, type: "print", quality: 90, ref: "p" }, /Servers only/);
  fails("evidence_collect", null, { world_id: W, detective: C, suspect: B, crime_ref: "x", crime_at: sandbox.__now - 1000, type: "print", quality: 90, ref: "p" }, /Bad request/, "C isn't police");
  fails("evidence_collect", null, { world_id: W, detective: A, suspect: B, crime_ref: "x", crime_at: sandbox.__now - 1000, type: "diary", quality: 90, ref: "p" }, /Bad request/);
  const e = collect();
  CASE = e.case_id;
  assert.strictEqual(e.item, "e1");
  assert.strictEqual(collect({ ref: "ev" + r }).item, "", "same ref: once");
  assert.ok(!Object.keys(rpc).some((k) => /evidence_(add|plant|create|edit)$/.test(k)), "no way to plant evidence");
});

test("AC2: quality decays from the crime until bagged, faster in bad weather", () => {
  assert.strictEqual(file(CASE).items[0].quality, 85, "print: 90 − 5/h × 1 h");
  assert.strictEqual(collect({ type: "witness", quality: 80, crime_at: sandbox.__now - 2 * HOUR, weather: "rain" }).quality, 68, "80 − 4 × 2 × 1.5");
  assert.strictEqual(collect({ type: "camera", quality: 60, crime_at: sandbox.__now - 10 * HOUR }).quality, 50);
  const before = file(CASE).items.map((x) => x.quality);
  later(48 * HOUR);
  assert.deepStrictEqual(file(CASE).items.map((x) => x.quality), before, "bagged evidence doesn't decay");
});

test("AC4 / AC3: scoring on the server; phone records need a warrant; items bagged before it are struck", () => {
  // print 85×25 + witness 68×20 + camera 50×30 = 21.25 + 13.6 + 15 → 50
  assert.strictEqual(file(CASE).score, 50);
  collect({ type: "phone_records", quality: 100 });
  const f = file(CASE);
  assert.ok(f.items.find((x) => x.type === "phone_records").struck, "no warrant yet: struck");
  assert.strictEqual(f.score, 50, "struck items don't count");
  // No judge online → the NPC rule approves (score ≥ 40), deterministically.
  const w = call("warrant_request", A, { world_id: W, case_id: CASE, kind: "phone" });
  assert.deepStrictEqual([w.status, w.score], ["approved", 50]);
  later(1000);
  collect({ type: "phone_records", quality: 100, ref: "phone-after" });
  const g = file(CASE);
  assert.deepStrictEqual(g.items.filter((x) => x.type === "phone_records").map((x) => x.struck), [true, false]);
  assert.strictEqual(g.score, 85, "+35 for the phone records bagged after the warrant");
  fails("warrant_request", C, { world_id: W, case_id: CASE, kind: "phone" }, /isn't yours/);
});

test("AC3: a judge player online decides; the NPC rule refuses weak cases and a third warrant in a day", () => {
  call("judge_appoint", ADMIN, { world_id: W, user_id: D });
  call("presence_update", D, { status: "online" });
  const w = call("warrant_request", A, { world_id: W, case_id: CASE, kind: "search" });
  assert.strictEqual(w.status, "waiting");
  fails("warrant_decide", C, { world_id: W, case_id: CASE, warrant_id: w.warrant_id, approve: true }, /Only a judge/);
  call("warrant_decide", D, { world_id: W, case_id: CASE, warrant_id: w.warrant_id, approve: true });
  assert.strictEqual(file(CASE).warrants.find((x) => x.id === w.warrant_id).status, "approved");
  call("judge_appoint", ADMIN, { world_id: W, user_id: D, on: false });
  assert.strictEqual(call("warrant_request", A, { world_id: W, case_id: CASE, kind: "search" }).status, "refused", "third warrant today (NPC rule)");
  // A weak case on another suspect: refused.
  const weak = collect({ suspect: C, type: "casing", quality: 30 }).case_id;
  assert.strictEqual(call("warrant_request", A, { world_id: W, case_id: weak, kind: "phone" }).status, "refused");
});

test("Trial threshold, chain of custody, and the defence sees only presented items", () => {
  const weak = collect({ suspect: C, type: "casing", quality: 30, ref: "w2" }).case_id;
  fails("case_submit", A, { world_id: W, case_id: weak }, /strong enough/);
  assert.strictEqual(call("case_submit", A, { world_id: W, case_id: CASE }).score, 85);
  const items = file(CASE).items;
  assert.ok(items.every((x) => x.custody[0].action === "bagged" && x.custody[x.custody.length - 1].action === "submitted"));
  assert.deepStrictEqual(file(CASE, B).items, [], "nothing presented yet");
  assert.ok(!("score" in file(CASE, B)) && !("warrants" in file(CASE, B)));
  fails("police_case_get", E, { world_id: W, case_id: CASE }, /isn't yours/);
});

test("AC5 / AC6: evidence holds no free text or private data; every action is audited", () => {
  const raw = JSON.stringify(nk.storageRead([{ collection: "world_state", key: W + "_pcase_" + CASE, userId: SYS }])[0].value);
  ["chat", "message", "date", "report", "note", "text"].forEach((w) => assert.ok(!raw.includes('"' + w), "no " + w));
  const audits = Object.values(store).filter((o) => o.value && ["evidence_collect", "warrant_request", "warrant_decide", "case_submit"].includes(o.value.action));
  assert.ok(audits.length >= 10);
});

console.log(`world evidence: ${passed} tests passed`);
