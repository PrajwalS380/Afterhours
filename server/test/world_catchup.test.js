// DR-035: catch-up, newcomer protection and returners. XP-only multiplier that tapers (AC1); protection enforced in
// bounties and free-city PvP (AC2); early end for high skill (AC3); re-gear once per return, capped (AC4); no
// protection for suspected smurfs (AC5); recap privacy (AC6); trust decay and re-earn as data (AC7).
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
const devices = {};
const _getId = nk.accountGetId;
nk.accountGetId = (id) => ({ ..._getId(id), user: { id }, devices: (devices[id] || []).map((d) => ({ id: d })) });
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const VET = [u(11), u(12)];
[...VET].forEach((id, i) => call("username_set", id, { name: "veteran" + i }));
sandbox.__now += 30 * DAY;                                 // the veterans joined a month before the others
[A, B, C, D].forEach((id, i) => call("username_set", id, { name: "newbie" + i }));
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[...VET, A, B, C, D].forEach((id) => call("character_create", id, { world_id: W }));
const ck = (id) => ({ collection: "world_chars", key: W, userId: id });
const ch = (id) => plain(nk.storageRead([ck(id)])[0].value);
const patch = (id, p) => nk.storageWrite([{ ...ck(id), value: { ...ch(id), ...p } }]);
VET.forEach((id) => patch(id, { lives: { xp: { medic: 4000 } } }));
const status = (id) => call("catchup_status", id, { world_id: W });
const xpEv = (id, ref) => server("life_xp_event", { world_id: W, user_id: id, life: "medic", event: "revive", count: 1, ref });

test("AC1: below the World's average, life XP is multiplied — tapering to ×1 — and only XP", () => {
  server("world_tick", { world_id: W });               // average total life XP: (4000 + 4000) / 6 ≈ 1333
  assert.strictEqual(status(A).xp_multiplier, 2);
  assert.strictEqual(xpEv(A, "a1").xp, 80, "40 XP × 2");
  patch(B, { lives: { xp: { medic: 1000 } } });
  const m = status(B).xp_multiplier;
  assert.ok(m > 1 && m < 1.5, "closer to the average, a smaller boost: " + m);
  assert.strictEqual(status(VET[0]).xp_multiplier, 1, "above the average: none");
  const money0 = ch(A).money || 0;
  sandbox.wldEarn(nk, A, W, 1000, "job", "j1");
  assert.strictEqual((ch(A).money || 0) - money0, 1000, "money is never multiplied");
});

test("AC2 / AC3: protection in the first week (bounties, free-city PvP); ends early at high MMR", () => {
  assert.strictEqual(status(C).protected, true);
  assert.deepStrictEqual(server("catchup_pvp", { world_id: W, attacker: VET[0], target: C }), { allowed: false });
  assert.deepStrictEqual(server("catchup_pvp", { world_id: W, attacker: C, target: VET[0] }), { allowed: false }, "and a newcomer can't use it to grief");
  assert.deepStrictEqual(server("catchup_pvp", { world_id: W, attacker: VET[0], target: VET[1] }), { allowed: true });
  fails("catchup_pvp", A, { world_id: W, attacker: VET[0], target: C }, /Servers only/);
  // Bounties (DR-017): C is wanted but protected.
  for (let i = 0; i < 3; i++) server("heat_event", { world_id: W, user_id: C, crime: "heist", ref: "c" + i });
  patch(VET[0], { money: 10000 });
  fails("bounty_place", VET[0], { world_id: W, target: C, amount: 500 }, /can't place a bounty/);
  // A skilled newcomer (MMR 1,500+) loses protection early.
  nk.storageWrite([{ collection: "social", key: "progress", userId: C, value: { mmr: 1600, matches: 20 } }]);
  assert.strictEqual(status(C).protected, false);
  assert.ok(call("bounty_place", VET[0], { world_id: W, target: C, amount: 500 }).ok);
});

test("AC5: an account sharing a phone with an older account gets no protection (smurf)", () => {
  devices[VET[1]] = ["phone-x"];
  status(VET[1]);                                      // the veteran's phone is in the hashed index
  devices[D] = ["phone-x"];
  assert.strictEqual(status(D).protected, false);
  assert.strictEqual(status(B).protected, true);
  const raw = JSON.stringify(Object.values(store).filter((o) => o.collection === "device_index").map((o) => o));
  assert.ok(!raw.includes("phone-x"), "device ids are stored only as keyed hashes");
});

test("AC4: a returner (14+ days away) gets one re-gear package per return, capped per 90 days", () => {
  status(A);
  fails("regear_claim", A, { world_id: W }, /no re-gear package/);
  later(15 * DAY);
  const s = status(A);
  assert.deepStrictEqual([s.returner, s.regear_available, s.free_move], [true, true, true]);
  const r = call("regear_claim", A, { world_id: W });
  assert.deepStrictEqual(r.items, ["kit_vesper9", "kit_light_vest", "kit_medkit", "kit_flashlight"]);
  assert.strictEqual(ch(A).freeMove, true);
  fails("regear_claim", A, { world_id: W }, /no re-gear package/, "once per return");
  later(15 * DAY); status(A);
  assert.deepStrictEqual(call("regear_claim", A, { world_id: W }), { ok: true, items: [], capped: true }, "another return within 90 days: capped");
  later(91 * DAY); status(A);
  const gear0 = ch(A).gear.length;
  call("regear_claim", A, { world_id: W });
  assert.strictEqual(ch(A).gear.length, gear0, "only missing basics are given: no duplicates to sell");
});

test("AC7: trust drops one level after 30+ days away and comes back after 3 matches (data)", () => {
  const prog = (n) => nk.storageWrite([{ collection: "social", key: "progress", userId: B, value: { matches: n } }]);
  prog(5);
  status(B);                                           // B is back from the earlier time jumps …
  prog(8);                                             // … and has played 3 matches since: settled
  const before = sandbox.socTrustLevel(nk, B);
  assert.ok(before >= 1);
  later(31 * DAY);
  status(B);
  assert.strictEqual(sandbox.socTrustLevel(nk, B), before - 1, "31 days away: one level lower");
  prog(10);
  assert.strictEqual(sandbox.socTrustLevel(nk, B), before - 1, "2 matches: not yet");
  prog(11);
  assert.strictEqual(sandbox.socTrustLevel(nk, B), before, "re-earned after 3");
});

test("AC6 / step 5: the recap is SYS-W14's (public and crew events only); the consent re-check is reported", () => {
  const r = call("return_recap", B, { world_id: W });
  assert.ok(["none", "card", "full"].includes(r.mode));
  keysOf(r).forEach((k) => assert.ok(!["actors", "players", "user_id"].includes(k)));
  assert.strictEqual(status(B).consent_needed, false);
});

console.log(`world catchup: ${passed} tests passed`);
