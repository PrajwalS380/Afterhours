// SYS-W13: the Great Mystery. 1,000 season seeds pass the checker with the multi-faction and final-gate rules (AC1);
// the truth stays on the server (AC2); 6–10 week seasons (AC3); no clue is ever sold (AC4); unlocks, World items,
// the crew board, stealing and the inactive-crew drop.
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "sleuth" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const tplS = () => plain(sandbox.mysSeasonTemplateById("tidewater"));

test("AC1: 1,000 season seeds build and pass R1–R6 (multi-faction, final-gated)", () => {
  const t0 = Date.now();
  const truths = new Set();
  let tries = 0;
  for (let s = 1; s <= 1000; s++) {
    const r = plain(sandbox.mysBuildSeason("tidewater", s * 7919));
    assert.ok(r.ok, "seed " + s + ": " + r.problem);
    tries += r.tries;
    if (s % 10 === 0) {                              // the builder already ran the checker; re-check a tenth independently
      const v = plain(sandbox.mysCheckSeason(sandbox.mysSeasonTemplateById("tidewater"), r.season));
      assert.ok(v.ok, "seed " + s + " " + v.failedRule);
    }
    const real = r.season.clues.filter((c) => !c.herring);
    assert.ok(real.length >= 12 && real.length <= 20 && r.season.clues.length <= 20);
    assert.deepStrictEqual([...new Set(real.map((c) => c.tier))].sort(), ["district", "faction", "final", "street"]);
    truths.add(JSON.stringify(r.season.truth));
  }
  assert.ok(truths.size > 300, "truths vary with the seed: " + truths.size);
  console.log("      (1,000 seasons in " + (Date.now() - t0) + " ms, " + (tries / 1000).toFixed(2) + " tries each)");
});

test("AC1: R5 and R6 really bite — one faction alone, or everything but the final clues, never solves", () => {
  const t = sandbox.mysSeasonTemplateById("tidewater");
  const s = plain(sandbox.mysBuildSeason("tidewater", 42)).season;
  const combos = sandbox.mysAllCombos(t.slots);
  const real = s.clues.filter((c) => !c.herring);
  const masks = real.map((c) => sandbox.mysMask(combos, c));
  const left = (pred) => sandbox.mysSurvive(combos.length, masks, real.map((c, i) => (pred(c) ? i : -1)).filter((i) => i >= 0));
  assert.strictEqual(left(() => true), 1);
  assert.ok(left((c) => c.tier !== "final") > 1);
  for (const f of ["syndicate", "dockers", "police"]) assert.ok(left((c) => ["city", "final", f].includes(c.faction)) > 1, f);
  // A broken season (a final clue removed) fails the checker.
  const broken = plain(s);
  broken.clues = broken.clues.filter((c) => c.clueId !== real.find((x) => x.tier === "final").clueId);
  assert.strictEqual(plain(sandbox.mysCheckSeason(t, broken)).ok, false);
});

test("AC3: seasons last 6–10 weeks; the template is checked", () => {
  assert.ok(tplS().weeks >= 6 && tplS().weeks <= 10);
  const bad = Object.assign(sandbox.mysSeasonTemplateById("tidewater"), { weeks: 12 });
  assert.ok(plain(sandbox.mysSeasonTemplateProblems(bad)).some((p) => /weeks/.test(p)));
  assert.strictEqual(plain(sandbox.mysBuildSeason("nope", 1)).ok, false);
});

// --- In a World
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
const owls = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: owls });
const rats = call("crew_create", C, { name: "Pier Rats", join: "open" }).crew.crew_id;
const season = () => plain(nk.storageRead([{ collection: "mystery_seasons", key: W, userId: SYS }])[0].value);
const S0 = season();
const clueBy = (pred) => S0.season.clues.find(pred);
const report = (clues) => server("match_result", { match_id: "gm" + (++mid), mode: "last_call", teams: 2, duration_s: 900,
  players: [P(A, 0), P(C, 1)], world: { world_id: W, clues } });
const progress = (id) => call("mystery_progress", id || F, { world_id: W });
const SECRET_S = SECRET.concat(["season", "rules", "faction", "unlock", "vault", "crewSeen", "released"]);
const noSeasonSecrets = (label, x) => { keysOf(plain(x)).forEach((k) => assert.ok(!SECRET_S.includes(k), label + " leaks " + k));
  const s = JSON.stringify(x); for (const v of Object.values(S0.season.truth)) assert.ok(!s.includes('"' + v + '"'), label + " names a truth id"); };

test("Step 1 / AC2: opening a World builds its season; progress and spawns never carry the truth", () => {
  assert.strictEqual(S0.state, "open");
  assert.strictEqual(S0.season.templateId, "tidewater");
  const p = progress();
  assert.deepStrictEqual([p.week, p.weeks, p.clues_found, p.clues_total], [1, 8, 0, S0.season.clues.length]);
  noSeasonSecrets("progress", p);
  noSeasonSecrets("spawns", server("mystery_season_spawns", { world_id: W }));
  noSeasonSecrets("board", call("mystery_season_board", A, { world_id: W }));
  fails("mystery_season_spawns", A, { world_id: W }, /Servers only/);
  assert.ok(!Object.keys(rpc).some((k) => /(clue|mystery).*(buy|sell|trade|purchase|gift)/.test(k)), "AC4: no clue for sale or trade");
});

test("Step 2: clues unlock over the season; a locked clue can't move in a match", () => {
  const street = clueBy((c) => c.tier === "street" && !c.herring && c.unlock.day === 0) || clueBy((c) => c.tier === "street" && !c.herring);
  const district = clueBy((c) => c.tier === "district");
  later(street.unlock.day * DAY + HOUR);
  report([{ clue_id: district.clueId, crew: owls }, { clue_id: street.clueId, crew: owls }]);
  const p = progress();
  assert.strictEqual(p.clues_found, 1, "the district clue was still locked");
  assert.deepStrictEqual(p.held, [{ clue_id: street.clueId, tier: "street", crew: "Dock Owls" }], "a silhouette, no content");
  assert.ok(server("mystery_season_spawns", { world_id: W }).clues.every((c) => c.clue_id !== street.clueId), "held clues don't spawn");
});

test("Step 5: a crew's board shows the text of the clues it holds; stealing moves the item", () => {
  const street = progress().held[0].clue_id;
  const b = call("mystery_season_board", B, { world_id: W }).clues;
  assert.strictEqual(b.length, 1);
  assert.ok(b[0].text.length > 20);
  assert.deepStrictEqual(call("mystery_season_board", C, { world_id: W }).clues, []);
  report([{ clue_id: street, crew: rats }]);           // stolen in a match
  assert.strictEqual(progress().held[0].crew, "Pier Rats");
  assert.strictEqual(call("mystery_season_board", C, { world_id: W }).clues.length, 1);
  assert.deepStrictEqual(call("mystery_season_board", A, { world_id: W }).clues, []);
});

test("Step 2: faction clues come from heists or Case Files (once per ref); final clues are time-locked at 03:17", () => {
  const fc = S0.season.clues.filter((c) => c.tier === "faction").sort((a, b) => a.unlock.day - b.unlock.day)[0];
  sandbox.__now = S0.opened + fc.unlock.day * DAY + HOUR;
  assert.ok(!server("mystery_season_spawns", { world_id: W }).clues.some((c) => c.clue_id === fc.clueId), "not before a release");
  fails("mystery_season_release", A, { world_id: W, source: fc.unlock.source, ref: "h1" }, /Servers only/);
  assert.strictEqual(server("mystery_season_release", { world_id: W, source: fc.unlock.source, ref: "h1" }).released, true);
  assert.strictEqual(server("mystery_season_release", { world_id: W, source: fc.unlock.source, ref: "h1" }).released, false, "same ref");
  assert.ok(server("mystery_season_spawns", { world_id: W }).clues.some((c) => c.clue_id === fc.clueId));
  const fin = S0.season.clues.filter((c) => c.tier === "final").sort((a, b) => a.unlock.day - b.unlock.day)[0];
  const w = sandbox.wldRecord(nk, W);
  const at = sandbox.mysTimeLockAt(w, S0.opened + fin.unlock.day * DAY, "03:17");
  const n = sandbox.nightAt(w, at);
  assert.strictEqual(sandbox.nightCityTime(n, at).text, "03:17", "unlocks when the night clock shows 03:17");
  assert.strictEqual(sandbox.mysSeasonClueOk(nk, W, fin.clueId, at - 60000), false);
  assert.strictEqual(sandbox.mysSeasonClueOk(nk, W, fin.clueId, at), true);
});

test("Edge case: a crew that hasn't played for 7 days drops its clues back into the city", () => {
  sandbox.__now = S0.opened + 10 * DAY;
  const street = S0.season.clues.find((c) => c.tier === "street" && !c.herring && c.unlock.day <= 9 && c.clueId !== progress().held[0].clue_id);
  report([{ clue_id: street.clueId, crew: owls }]);
  later(7 * DAY - HOUR);
  server("world_tick", { world_id: W });
  assert.ok(progress().held.some((h) => h.clue_id === street.clueId && h.crew === "Dock Owls"), "under 7 days: still theirs");
  later(2 * HOUR);
  server("world_tick", { world_id: W });
  const h = progress().held.find((x) => x.clue_id === street.clueId);
  assert.strictEqual(h.crew, "", "back in the city");
  assert.ok(server("mystery_season_spawns", { world_id: W }).clues.some((c) => c.clue_id === street.clueId), "and spawns again");
  // A crew that disbands drops its clues on the next tick.
  report([{ clue_id: street.clueId, crew: rats }]);
  call("crew_leave", C, {});
  server("world_tick", { world_id: W });
  assert.strictEqual(progress().held.find((x) => x.clue_id === street.clueId).crew, "");
});

console.log(`mystery season: ${passed} tests passed`);
