// SYS-D8: community Case Files (review and publishing). The solvability gate (AC1); human review and reports (AC2);
// text safety and no real names (AC3); off until the moderation cost is approved (AC4); copies; re-checks.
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
[A, B, C, D, E].forEach((id, i) => call("username_set", id, { name: "author" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
// A valid case in the submission format, from an official template's structure with our own fictional names.
const NAMES = ["Varnek", "Ollis", "Trembe", "Quisant", "Morrowby", "Halde", "Pellow", "Zanric", "Duvane", "Ketterly", "Ashwold", "Brennic"];
const fresh = () => {
  const t = plain(sandbox.mysTemplateById("pier4_breakin"));
  let n = 0;
  return { title: "The Lantern Ledger", story: "Someone emptied the harbour office safe during the storm.",
    slots: t.slots.map((s) => ({ id: s.id, label: s.label.en, clause_in: s.clause.in.en, clause_notin: s.clause.notin.en,
      candidates: s.candidates.map((c) => ({ id: c.id, name: NAMES[n++ % NAMES.length] + " " + s.id.toLowerCase() + n })) })),
    kinds: t.kinds.map((k) => ({ id: k.id, lead: k.lead.en, spawn_tags: k.spawnTags })),
    herrings: t.herrings.map((h) => ({ kind: h.kind, text: h.text.en })),
    min_clues: t.minClues, real_clues: t.realClues, max_herrings: t.maxHerrings };
};
const on = () => setConfig({ community: { enabled: true } });

test("AC4: the feature stays off until the owner turns it on; the editor's check works", () => {
  fails("community_submit", A, { case: fresh() }, /aren't open yet/);
  assert.deepStrictEqual(call("community_check", A, { case: fresh() }), { ok: true, problems: [] });
});

test("AC1: broken, unsolvable or multi-answer cases can't be submitted", () => {
  on();
  const bad = fresh();
  bad.slots[0].candidates = bad.slots[0].candidates.slice(0, 2);
  let r = call("community_submit", A, { case: bad });
  assert.strictEqual(r.ok, false);
  assert.ok(r.problems.some((p) => /3-12 candidates/.test(p)));
  const noList = fresh();
  noList.slots[0].clause_in = "It was one of them";
  assert.ok(call("community_submit", A, { case: noList }).problems.some((p) => /\{list\}/.test(p)));
  const odd = fresh();
  odd.kinds[0].spawn_tags = ["my_secret_rooftop"];
  assert.ok(call("community_submit", A, { case: odd }).problems.some((p) => /spawn place/.test(p)));
  // The SYS-M2 gate: if test builds can't find exactly one answer, the case is refused.
  const real = sandbox.mysBuildCase;
  sandbox.mysBuildCase = () => ({ ok: false });
  r = call("community_submit", A, { case: fresh() });
  sandbox.mysBuildCase = real;
  assert.strictEqual(r.ok, false);
  assert.ok(/exactly one answer \(0\/12/.test(r.problems[0]));
  assert.deepStrictEqual(call("community_mine", A, {}).cases, []);
});

test("AC3: strict text safety on every field; no real people, places or brands", () => {
  const story = fresh(); story.story = "send nudes to the harbour master";
  assert.ok(call("community_submit", A, { case: story }).problems.includes("story: text isn't allowed"));
  const swear = fresh(); swear.herrings[0].text = "this is shit";
  assert.ok(call("community_submit", A, { case: swear }).problems.some((p) => /herring 1: text isn't allowed/.test(p)));
  const brand = fresh(); brand.slots[0].candidates[0].name = "Google";
  assert.ok(call("community_submit", A, { case: brand }).problems.some((p) => /no real people/.test(p)));
  const city = fresh(); city.title = "The Mumbai Job";
  assert.ok(call("community_submit", A, { case: city }).problems.includes("title: no real people, places or brands"));
  setConfig({ community: { enabled: true }, community_blocked_terms: ["lantern"] });
  assert.ok(call("community_submit", A, { case: fresh() }).problems.includes("title: no real people, places or brands"));
  on();
});

let ID;
test("AC2: only human-reviewed cases are published; play, rate and report; reports send it back to review", () => {
  const r = call("community_submit", A, { case: fresh() });
  assert.ok(r.ok && /^cc_/.test(r.id) && r.similar_to === undefined);
  ID = r.id;
  assert.deepStrictEqual(call("community_list", B, {}).cases, []);
  fails("community_play", B, { id: ID }, /No such case/);
  fails("community_review", A, { id: ID, decision: "approve", reason: "ok" }, /./);
  fails("community_review", ADMIN, { id: ID, decision: "approve" }, /Bad request/);
  assert.strictEqual(call("community_queue", ADMIN, {}).cases[0].id, ID);
  call("community_review", ADMIN, { id: ID, decision: "approve", reason: "fair and fictional" });
  assert.strictEqual(plain(sandbox.socRead(nk, A, "community_author")).published, 1);
  const list = call("community_list", B, {}).cases;
  assert.deepStrictEqual(list.map((c) => [c.id, c.author, c.report]), [[ID, "author0", true]]);
  fails("community_rate", B, { id: ID, stars: 5 }, /Bad request/);            // play first
  const play = call("community_play", B, { id: ID });
  assert.ok(play.clues.length > 0 && play.sheet.title);
  assert.ok(!JSON.stringify(play).includes("truth") && !JSON.stringify(play).includes("rules"));
  call("community_rate", B, { id: ID, stars: 4 });
  assert.deepStrictEqual([call("community_list", C, {}).cases[0].rating, call("community_list", C, {}).cases[0].plays], [4, 1]);
  // A community case loads after a restart too (the template comes from storage).
  delete vm.runInContext("MYS_COMMUNITY_CACHE", sandbox)[ID];
  assert.strictEqual(call("case_file_get", B, { case_id: play.case_id }).case_id, play.case_id);
  fails("community_report", C, { id: ID, reason: "boring" }, /Bad request/);
  [C, D, E].forEach((id) => call("community_report", id, { id: ID, reason: "copied" }));
  assert.deepStrictEqual(call("community_list", B, {}).cases, []);
  const q = call("community_queue", ADMIN, {}).cases[0];
  assert.deepStrictEqual([q.state, q.reports], ["hidden", ["copied", "copied", "copied"]]);
  assert.ok(![C, D, E].some((id) => JSON.stringify(q).includes(id)), "reporters stay private");
  call("community_review", ADMIN, { id: ID, decision: "approve", reason: "checked: original" });
  assert.strictEqual(call("community_list", B, {}).cases.length, 1);
  assert.strictEqual(plain(sandbox.socRead(nk, A, "community_author")).published, 1);   // no second badge
});

test("edge cases: copies are flagged for moderators; a case broken by an update is unpublished and its author told", () => {
  const t = plain(sandbox.mysTemplateById("pier4_breakin"));
  const copy = fresh();
  copy.slots.forEach((s, i) => s.candidates.forEach((c, j) => { c.name = t.slots[i].candidates[j].name.en; }));
  const r = call("community_submit", B, { case: copy });
  assert.deepStrictEqual([r.ok, r.similar_to], [true, "pier4_breakin"]);
  const copy2 = call("community_submit", C, { case: fresh() });
  assert.strictEqual(copy2.similar_to, ID);                         // another author's case
  const real = sandbox.mysBuildCase;
  sandbox.mysBuildCase = () => ({ ok: false });
  fails("community_recheck", A, {}, /./);
  assert.deepStrictEqual(call("community_recheck", ADMIN, {}), { checked: 1, broken: 1 });
  sandbox.mysBuildCase = real;
  assert.deepStrictEqual(call("community_list", B, {}).cases, []);
  const mine = call("community_mine", A, {}).cases.filter((c) => c.id === ID)[0];
  assert.strictEqual(mine.state, "broken");
  assert.ok(/no longer passes/.test(mine.notice));
});

console.log("ALL COMMUNITY TESTS PASSED (" + passed + ")");
