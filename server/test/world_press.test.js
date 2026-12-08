// DR-074: tip feed, rumours, fame and public-figure mode. Tips are public events only (AC1); rumours only about crews,
// businesses and officials, template text (AC2); truth server-only, disproval needs evidence (AC3); fame only from
// verified events with repeats discounted (AC4); public-figure controls enforced on the server (AC5).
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
const G = u(7);
const H = u(8);
[A, B, C, D, E, F, G, H].forEach((id, i) => call("username_set", id, { name: "press" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, E, F, G].forEach((id) => call("character_create", id, { world_id: W }));
const ck = (id) => ({ collection: "world_chars", key: W, userId: id });
const ch = (id) => plain(nk.storageRead([ck(id)])[0].value);
const patch = (id, p) => nk.storageWrite([{ ...ck(id), value: { ...ch(id), ...p } }]);
[A, B, C, D, E, F, G].forEach((id) => patch(id, { money: 10000 }));
const owls = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: owls });
const append = (e) => sandbox.wldAppend(nk, W, [Object.assign({ at: sandbox.__now, by: "test" }, e)]);

test("AC1: the tip feed shows public World events only, by type and district", () => {
  server("match_result", { match_id: "t1", mode: "last_call", teams: 2, duration_s: 900, players: [P(A, 0), P(C, 1)],
    world: { world_id: W, turf: [{ district: "docks", crew: owls, delta: 10 }], clues: [{ clue_id: "x", crew: owls }] } });
  append({ type: "player_heat", visibility: "private", actors: [C], data: { crime: "robbery" } });
  append({ type: "econ_alert", visibility: "staff", actors: [], data: { kind: "supply_spike" } });
  const t = call("tips_get", E, { world_id: W }).tips;
  assert.deepStrictEqual(t.map((x) => x.type), ["turf"]);
  assert.strictEqual(t[0].text, "Dock Owls tightened their grip on docks.");
  assert.deepStrictEqual(call("tips_get", E, { world_id: W, district: "market" }).tips, []);
  assert.deepStrictEqual(call("tips_get", E, { world_id: W, type: "clue" }).tips, [], "crew-only events never");
});

let R1;
test("AC2: rumours only about crews, businesses and officials; template text; they cost money and spread", () => {
  fails("rumour_start", C, { world_id: W, target_kind: "player", target: A, topic: "hiding_loot", district: "docks" }, /Bad request/);
  fails("rumour_start", C, { world_id: W, target_kind: "crew", target: owls, topic: "affair", district: "docks" }, /Bad request/, "no private-life topics exist");
  fails("rumour_start", C, { world_id: W, target_kind: "official", target: D, topic: "bribed_official", district: "docks" }, /Bad request/, "D isn't an official");
  call("block_player", F, { target: B });
  fails("rumour_start", F, { world_id: W, target_kind: "crew", target: owls, topic: "hiding_loot", district: "docks" }, /can't start a rumour/);
  R1 = call("rumour_start", C, { world_id: W, target_kind: "crew", target: owls, topic: "hiding_loot", district: "docks" }).rumour_id;
  assert.strictEqual(ch(C).money, 10000 - 300);
  const here = call("rumours_get", E, { world_id: W, district: "docks" }).rumours;
  assert.deepStrictEqual(here.map((r) => r.text), ["Word is Dock Owls is sitting on dirty money."]);
  assert.deepStrictEqual(Object.keys(here[0]).sort(), ["at", "rumour_id", "text"], "no truth, no source");
  assert.deepStrictEqual(call("rumours_get", E, { world_id: W, district: "old_port" }).rumours, []);
  later(31 * 60 * 1000);                               // two city hours (15 min each)
  assert.strictEqual(call("rumours_get", E, { world_id: W, district: "old_port" }).rumours.length, 1, "spread 2 districts");
  call("judge_appoint", ADMIN, { world_id: W, user_id: D });
  assert.ok(call("rumour_start", C, { world_id: W, target_kind: "official", target: D, topic: "bribed_official", district: "market" }).rumour_id);
});

test("AC3: truth stays on the server; disproving needs real evidence and only works on false rumours", () => {
  const raw = JSON.stringify(call("rumours_get", E, { world_id: W, district: "docks" }));
  assert.ok(!raw.includes("truth") && !raw.includes(C));
  fails("rumour_disprove", E, { world_id: W, rumour_id: R1, evidence: [] }, /people it's about, or a reporter/);
  fails("rumour_disprove", B, { world_id: W, rumour_id: R1, evidence: [] }, /needs evidence/);
  // B is a suspect in a police case: they can show its items.
  patch(G, { lives: { active: "police" } });
  const caseId = server("evidence_collect", { world_id: W, detective: G, suspect: B, crime_ref: "z", crime_at: sandbox.__now - 1000, type: "witness", quality: 80, ref: "z1" }).case_id;
  fails("rumour_disprove", B, { world_id: W, rumour_id: R1, evidence: [{ case_id: caseId, item: "e9" }] }, /needs evidence/, "a made-up item");
  const rep0 = ch(C).reputation || 0;
  call("rumour_disprove", B, { world_id: W, rumour_id: R1, evidence: [{ case_id: caseId, item: "e1" }] });
  assert.strictEqual(ch(C).reputation, rep0 - 20, "the source pays");
  assert.deepStrictEqual(call("rumours_get", E, { world_id: W, district: "docks" }).rumours, []);
  // A TRUE rumour can't be disproved.
  server("crew_bank_loot", { world_id: W, crew_id: owls, clean: 0, dirty: 5000, ref: "dl" });
  const r2 = call("rumour_start", C, { world_id: W, target_kind: "crew", target: owls, topic: "hiding_loot", district: "docks" }).rumour_id;
  fails("rumour_disprove", B, { world_id: W, rumour_id: r2, evidence: [{ case_id: caseId, item: "e1" }] }, /can't be disproved/);
});

test("Edge case: a rumour used to harass is removed after 3 reports; its source is penalised", () => {
  const r3 = call("rumour_start", E, { world_id: W, target_kind: "crew", target: owls, topic: "losing_turf", district: "harbour" }).rumour_id;
  const rep0 = ch(E).reputation || 0;
  call("rumour_report", A, { world_id: W, rumour_id: r3 });
  call("rumour_report", A, { world_id: W, rumour_id: r3 });            // the same reporter twice counts once
  call("rumour_report", B, { world_id: W, rumour_id: r3 });
  assert.strictEqual(call("rumour_report", F, { world_id: W, rumour_id: r3 }).removed, true);
  assert.strictEqual(ch(E).reputation, rep0 - 10);
  assert.ok(Object.values(store).some((o) => o.value && o.value.source === "rumour" && o.value.target === E));
});

test("AC4: fame only from verified events; repeats against the same side count less; it decays", () => {
  assert.deepStrictEqual(call("fame_get", F, { world_id: W }), { score: 0, tier: 1 });
  append({ type: "heist_done", visibility: "public", actors: [owls], data: { crew: owls, target: "bank_vault", players: [F, A, B] } });
  assert.strictEqual(call("fame_get", F, { world_id: W }).score, 20);
  append({ type: "heist_done", visibility: "public", actors: [owls], data: { crew: owls, target: "bank_vault", players: [F, A, B] } });
  append({ type: "heist_done", visibility: "public", actors: [owls], data: { crew: owls, target: "bank_vault", players: [F, A, B] } });
  assert.strictEqual(call("fame_get", F, { world_id: W }).score, 35, "20 + 10 + 5: the same target again and again");
  append({ type: "trial", visibility: "public", actors: [], data: { stage: "verdict", winner: F, loser: C } });
  append({ type: "player_heat", visibility: "private", actors: [F], data: { crime: "escape" } });
  assert.deepStrictEqual(call("fame_get", F, { world_id: W }), { score: 60, tier: 3 });
  later(14 * DAY);
  assert.strictEqual(call("fame_get", F, { world_id: W }).score, Math.round(60 * 0.95 * 0.95));
  assert.ok(!Object.keys(rpc).some((k) => /fame_(set|add|buy)/.test(k)), "nobody can just add fame");
});

test("AC5: public-figure mode hides online status, filters fans and limits strangers, on the server", () => {
  // H plays a lot of verified big moments: fame tier 4+ turns public-figure mode on (auto).
  call("character_create", H, { world_id: W });
  for (let i = 0; i < 8; i++) append({ type: "heist_done", visibility: "public", actors: [], data: { target: "t" + i, players: [H] } });
  assert.ok(call("fame_get", H, { world_id: W }).tier >= 4);
  call("privacy_set", H, { online_status: "everyone", connection_requests: "everyone" });
  call("presence_update", H, { status: "online" });
  const seen = call("profile_get", E, { user_id: H });
  assert.ok(!("status" in seen), "online status hidden");
  const pv = call("privacy_get", H, {});
  assert.deepStrictEqual([pv.online_status, pv.chat_filter, pv.connection_requests], ["nobody", "strict", "played_with"]);
  call("privacy_set", H, { public_figure: "off" });
  assert.ok("status" in call("profile_get", E, { user_id: H }), "anyone can switch it off");
  // Stricter stranger limits by default for a private identity of woman; anyone can choose them.
  nk.storageWrite([{ collection: "social", key: "discovery", userId: G, value: { mode: "friends", prefs: { gender: "woman" } } }]);
  call("privacy_set", G, { connection_requests: "everyone" });
  assert.strictEqual(call("privacy_get", G, {}).connection_requests, "played_with");
  call("privacy_set", G, { stranger_limits: "normal" });
  assert.strictEqual(call("privacy_get", G, {}).connection_requests, "everyone");
  call("privacy_set", D, { connection_requests: "everyone", stranger_limits: "strict" });
  assert.strictEqual(call("privacy_get", D, {}).connection_requests, "played_with");
});

test("AC5: a public figure takes at most 10 connection requests a day", () => {
  call("privacy_set", H, { public_figure: "on", stranger_limits: "normal", connection_requests: "everyone" });
  const now = sandbox.__now;
  assert.strictEqual(sandbox.socRequestProblem(nk, E, H, now), "", "below the cap");
  const items = [];
  for (let i = 0; i < 10; i++) items.push({ from: u(500 + i), at: now - 1000, endsAt: now + 3 * DAY });
  nk.storageWrite([{ collection: "social", key: "requests_in", userId: H, value: { items } }]);
  assert.notStrictEqual(sandbox.socRequestProblem(nk, E, H, now), "", "10 today: no more");
  call("privacy_set", H, { public_figure: "off" });
  assert.strictEqual(sandbox.socRequestProblem(nk, E, H, now), "");
});

console.log(`world press: ${passed} tests passed`);
