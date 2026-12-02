// DR-024: World history. Built only from World events (AC1); statue opt-in per member (AC2); couples only with both
// opt-ins (AC3); banned / deleted players hidden and anonymised (AC4); street names through safetyCheck (AC5);
// compact, read-only records (AC6); renamed crews keep the old name with today's beside it.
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
nk.storageList = (userId, collection, limit, cursor) => {
  const all = Object.keys(store).filter((x) => x.startsWith(collection + "/") && (!userId || x.split("/")[1] === userId)).sort();
  const from = Number(cursor || 0);
  return { objects: all.slice(from, from + limit).map((x) => ({ collection, userId: x.split("/")[1], key: x.split("/").slice(2).join("/"), version: store[x].version, value: clone(store[x].value) })),
    cursor: from + limit < all.length ? String(from + limit) : "" };
};
nk.accountDeleteId = () => {};
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "legend" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, E].forEach((id) => call("character_create", id, { world_id: W }));
const owls = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: owls });
const rats = call("crew_create", C, { name: "Pier Rats", join: "open" }).crew.crew_id;
// A and B are partners (DR-078).
nk.storageWrite([{ collection: "partners", key: "pk1", userId: SYS, value: { a: A, b: B, since: sandbox.__now, vault: 0, memories: [] } },
  { collection: "social", key: "partner", userId: A, value: { key: "pk1", with: B } }, { collection: "social", key: "partner", userId: B, value: { key: "pk1", with: A } }]);
const S0 = plain(nk.storageRead([{ collection: "mystery_seasons", key: W, userId: SYS }])[0].value);
const runAll = () => { let r = { step: "", cursor: "" }; let n = 0; do { r = call("maintenance_run", ADMIN, { step: r.step, cursor: r.cursor, pages: 5 }); n++; } while (!r.done && n < 200); };
const history = (id) => call("history_get", id || F, { world_id: W }).chapters;
let m = 0;
// The season's events: point takes, a city bounty arrest by D, a capture by E, then Dock Owls solve it.
server("match_result", { match_id: "h" + (++m), mode: "last_call", teams: 2, duration_s: 900, players: [P(A, 0), P(C, 1)],
  world: { world_id: W, points: [{ point: "pier4_depot", crew: owls }] } });
later(1000);
server("match_result", { match_id: "h" + (++m), mode: "last_call", teams: 2, duration_s: 900, players: [P(A, 0), P(C, 1)],
  world: { world_id: W, points: [{ point: "tea_union", crew: rats }] } });
server("bounty_city", { world_id: W, target: C, amount: 1000 });
server("bounty_claim", { world_id: W, target: C, hunter: D, kind: "arrest", ref: "a1" });
sandbox.wldAppend(nk, W, [{ type: "bounty_claimed", at: sandbox.__now, by: "heat", visibility: "public", actors: [C], data: { kind: "capture", hunter: E, bounties: 1 } }]);
const fin = S0.season.clues.filter((c) => c.tier === "final").sort((a, b) => a.unlock.day - b.unlock.day)[0];
sandbox.__now = sandbox.mysTimeLockAt(sandbox.wldRecord(nk, W), S0.opened + fin.unlock.day * DAY, "03:17");
server("mystery_vault_open", { world_id: W, user_id: A, ref: "v1" });
const solved = call("mystery_final_accuse", A, { world_id: W, answer: S0.season.truth });

test("The chapter is compiled after the Drift night by the maintenance, once", () => {
  assert.strictEqual(solved.first, true);
  runAll();
  assert.deepStrictEqual(history(), [], "not before the Drift night");
  sandbox.__now = solved.drift_at + DAY + HOUR;
  runAll();
  runAll();
  assert.strictEqual(history().length, 1);
  assert.strictEqual(call("history_chapter_build", ADMIN, { world_id: W }).ok, false, "already built");
  fails("history_chapter_build", A, { world_id: W }, /./);
});

test("AC1: entries come only from World events", () => {
  const c = history()[0];
  assert.strictEqual(c.solver.crew, "Dock Owls");
  assert.deepStrictEqual(c.fame.mystery_solvers, [{ name: "Dock Owls", count: 1 }]);
  assert.deepStrictEqual(c.fame.turf.map((x) => x.name).sort(), ["Dock Owls", "Pier Rats"]);
  assert.deepStrictEqual(c.fame.police, [{ name: "legend3", count: 1 }]);
  assert.deepStrictEqual(c.fame.hunters, [{ name: "legend4", count: 1 }]);
  assert.deepStrictEqual([c.recap.point_takes, c.recap.arrests, c.recap.captures, c.recap.accusations], [2, 1, 1, 1]);
  assert.ok(!("sieges" in c.fame) && !("heists" in c.fame), "no events, no entries");
  assert.strictEqual(c.solver.street.district, sandbox.turfRules(nk).points.find((p) => p.id === S0.season.vault).district);
});

test("AC2: statues show only members who opt in, with their look", () => {
  assert.deepStrictEqual(history()[0].solver.statue, []);
  call("history_optin", A, { statue: true });
  const s = history()[0].solver.statue;
  assert.deepStrictEqual(s.map((x) => x.name), ["legend0"]);
  assert.ok("look" in s[0]);
});

test("AC5: the leader names the street once; names go through safetyCheck", () => {
  assert.strictEqual(history()[0].solver.street.name, "Dock Owls Lane");
  fails("history_street_name", B, { world_id: W, chapter: 1, name: "Owl Street" }, /leader/);
  fails("history_street_name", A, { world_id: W, chapter: 1, name: "call 9876543210" }, /can't be used/);
  fails("history_street_name", A, { world_id: W, chapter: 1, name: "x" }, /can't be used/);
  fails("history_street_name", A, { world_id: W, chapter: 1, name: "<b>Owl</b>" }, /can't be used/);
  call("history_street_name", A, { world_id: W, chapter: 1, name: "Owl Watch Road" });
  assert.strictEqual(history()[0].solver.street.name, "Owl Watch Road");
  fails("history_street_name", A, { world_id: W, chapter: 1, name: "Another Road" }, /already named/);
});

test("AC3: couples appear only when both opt in; either can remove it", () => {
  assert.deepStrictEqual(history()[0].couples, []);
  call("history_optin", A, { couple: true });
  assert.deepStrictEqual(history()[0].couples, [], "one yes is not enough");
  call("history_optin", B, { couple: true });
  const pair = history()[0].couples;
  assert.strictEqual(pair.length, 1);
  assert.deepStrictEqual(pair[0].slice().sort(), ["legend0", "legend1"]);
  call("history_optin", B, { couple: false });
  assert.deepStrictEqual(history()[0].couples, []);
});

test("Edge case: a renamed crew keeps the old name, with today's beside it", () => {
  const k = { collection: "crews", key: owls, userId: SYS };
  nk.storageWrite([{ ...k, value: { ...plain(nk.storageRead([k])[0].value), name: "Night Owls" } }]);
  const c = history()[0];
  assert.deepStrictEqual([c.solver.crew, c.solver.crew_now], ["Dock Owls", "Night Owls"]);
  assert.deepStrictEqual(c.fame.mystery_solvers[0], { name: "Dock Owls", now: "Night Owls", count: 1 });
});

test("AC4: banned players are hidden from displays; blocked ones too, for the blocker", () => {
  nk.storageWrite([{ collection: "social", key: "bans", userId: D, value: { items: [{ id: "b", feature: "all", until: 0 }] } }]);
  assert.deepStrictEqual(history()[0].fame.police, []);
  nk.storageWrite([{ collection: "social", key: "bans", userId: D, value: { items: [] } }]);
  assert.strictEqual(history()[0].fame.police.length, 1);
  call("block_player", F, { target: D });
  assert.deepStrictEqual(history(F)[0].fame.police, []);
  assert.strictEqual(history(C)[0].fame.police.length, 1);
});

test("AC4 / deletion: the record is anonymised and the player disappears from displays", () => {
  call("account_delete", E, { confirm: "DELETE" });
  const raw = JSON.stringify(Object.values(store).filter((o) => o.key === W + "_history").map((o) => o.value));
  assert.ok(!raw.includes(E) && raw.includes("anon"));
  assert.deepStrictEqual(history()[0].fame.hunters, []);
});

test("AC6: history is read-only and compact", () => {
  assert.ok(!Object.keys(rpc).some((k) => /^history_(edit|set|delete|add)/.test(k)));
  const size = JSON.stringify(Object.values(store).find((o) => o.key === W + "_history").value).length;
  assert.ok(size < 4000, "chapter record " + size + " bytes");
});

console.log(`world history: ${passed} tests passed`);
