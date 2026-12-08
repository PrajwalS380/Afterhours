// DR-056: heist generator and checker. Deterministic per seed (AC1); the checker runs at generation and failed seeds
// are discarded (AC2); 1,000 seeds per template sweep with zero unsolvable outputs (AC3); duo variants (AC4); twists
// from a catalogue with prerequisites, inside the proof (AC5); cooldowns and security per World (AC6); dirty payouts
// with a cap, min players.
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
const H = (t, s, m, sec) => plain(sandbox.heistGenerate(t, s, m || "crew", sec || 0));
const templates = plain(sandbox.heistTemplates()).map((t) => t.id);

test("AC1: the same template, seed, mode and security always give the same layout; seeds differ", () => {
  for (const t of templates) {
    assert.deepStrictEqual(H(t, 42), H(t, 42));
    assert.notDeepStrictEqual(JSON.stringify(H(t, 42)), JSON.stringify(H(t, 43)));
    assert.notDeepStrictEqual(JSON.stringify(H(t, 42, "crew", 0)), JSON.stringify(H(t, 42, "crew", 3)));
  }
  assert.strictEqual(sandbox.heistGenerate("casino", 1, "crew", 0), null, "no such target (and no casinos, D-93)");
});

test("AC2: the checker says no to impossible layouts (so discarding means something)", () => {
  const h = H("bank_vault", 7);
  const sealed = plain(h);
  sealed.keycards.vault = h.vault.room;               // the vault key locked inside the vault
  assert.strictEqual(plain(sandbox.heistCheck(sealed)).failed, "quiet");
  const watched = plain(h);
  watched.guards.push({ route: [6], steps: [6] });     // a guard who never leaves the only corridor
  watched.guards.push({ route: [1], steps: [1] });
  watched.cameras = [];
  const r = plain(sandbox.heistCheck(watched));
  assert.ok(!r.ok);
  const slow = plain(h);
  slow.vault.crack = 99;
  assert.strictEqual(plain(sandbox.heistCheck(slow)).failed, "loud");
  assert.ok(plain(sandbox.heistCheck(h)).ok);
});

test("AC3: 1,000 seeds per template (mixed security, crew and duo): every output passes the checker", () => {
  const t0 = Date.now();
  const stats = {};
  for (const t of templates) {
    let out = 0;
    let retried = 0;
    for (let s = 1; s <= 1000; s++) {
      const mode = s % 4 === 0 ? "duo" : "crew";
      const h = sandbox.heistGenerate(t, s * 2654435761 % 4294967296, mode, s % 6);
      assert.ok(h, t + " seed " + s + ": no layout in 50 sub-seeds");
      out++;
      if (h.subSeed > 0) retried++;
      if (s % 10 === 0) assert.ok(plain(sandbox.heistCheck(h)).ok, "re-check " + t + " " + s);
      assert.ok(h.proof.quiet > 1 && h.proof.smart > 1 && h.proof.loud > 0);
    }
    stats[t] = out + " ok, " + retried + " needed a retry";
  }
  console.log("      (" + JSON.stringify(stats) + " in " + (Date.now() - t0) + " ms)");
});

test("AC4: duo variants are smaller (≤ 2 guards, ≤ 1 camera, later police) and still pass", () => {
  for (const t of templates) {
    for (let s = 1; s <= 50; s++) {
      const d = H(t, s, "duo", 2);
      const c = H(t, s, "crew", 2);
      assert.ok(d.guards.length <= 2 && d.cameras.length <= 1 + (2 >= 3 ? 1 : 0));
      assert.ok(d.police >= c.police);
      assert.ok(!d.twists.includes("extra_patrol"));
    }
  }
});

test("AC5: twists come from the catalogue, 1–3 per heist, only when their prerequisites hold", () => {
  const known = ["extra_patrol", "camera_upgrade", "sealed_exit", "inside_person", "power_flicker", "reinforced_vault"];
  for (const t of templates) {
    for (let s = 1; s <= 100; s++) {
      const h = H(t, s);
      assert.ok(h.twists.length >= 1 && h.twists.length <= 3 && h.twists.every((x) => known.includes(x)));
      if (h.twists.includes("inside_person")) assert.ok(h.staffDoor !== null);
      if (h.twists.includes("sealed_exit")) assert.strictEqual(h.sealed.length, 1);
      if (h.twists.includes("reinforced_vault")) assert.notStrictEqual(h.vault.type, "time_lock");
      if (h.twists.includes("camera_upgrade")) assert.ok(h.cameras.some((c) => c.always));
    }
  }
});

// --- In a World
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const DAY = 24 * 60 * 60 * 1000;
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "robber" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D].forEach((id) => call("character_create", id, { world_id: W }));
const owls = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
[B, C].forEach((id) => call("crew_join", id, { crew_id: owls }));
const result = (body) => server("heist_result", Object.assign({ world_id: W, target: "bank_vault", crew_id: owls, players: [A, B, C], path: "quiet", success: true, mode: "crew" }, body));
const targets = () => call("heist_targets", D, { world_id: W }).targets;
const dirtyOf = (id) => plain(sandbox.wldChar(nk, id, W)).dirty || 0;

test("AC6: every template is a target per World; layouts only for servers; summaries never show routes", () => {
  const t = targets();
  assert.deepStrictEqual(t.map((x) => x.target), templates);
  assert.ok(t.every((x) => x.security === 0 && x.ready && x.twists === undefined), "twists stay secret until the job (DR-055 AC4, D-1092)");
  assert.ok(!JSON.stringify(t).includes("steps") && !JSON.stringify(t).includes("keycards"));
  fails("heist_layout", A, { world_id: W, target: "bank_vault" }, /Servers only/);
  const l = server("heist_layout", { world_id: W, target: "bank_vault" }).layout;
  assert.ok(l.guards.length >= 1 && l.proof);
  assert.strictEqual(server("heist_layout", { world_id: W, target: "bank_vault", mode: "duo" }).layout.mode, "duo");
});

test("AC6 / step 4–5: a robbery pays dirty money through the crew bank, raises security, starts a 3-day cooldown", () => {
  fails("heist_result", A, { world_id: W, target: "bank_vault", crew_id: owls, players: [A, B, C], path: "quiet", success: true, ref: "r1" }, /Servers only/);
  fails("heist_result", null, { world_id: W, target: "bank_vault", crew_id: owls, players: [A, B], path: "quiet", success: true, ref: "r1" }, /Bad request/, "min 3 humans");
  const seed0 = server("heist_layout", { world_id: W, target: "bank_vault" }).layout.seed;
  const d0 = [A, B, C].map(dirtyOf);
  const r = result({ ref: "r1" });
  assert.deepStrictEqual([r.ok, r.dirty, r.paid], [true, true, Math.round(12000 * 1.2)]);
  // Split by the crew's rule (equal, 20% stays): 2,880 in the bank, 3,840 each.
  assert.deepStrictEqual([A, B, C].map((id, i) => dirtyOf(id) - d0[i]), [3840, 3840, 3840]);
  assert.strictEqual(plain(sandbox.bankRead(nk, W, owls)).dirty, 2880);
  assert.strictEqual(plain(sandbox.wldChar(nk, A, W)).money || 0, 0, "dirty money never shows up as clean money");
  assert.deepStrictEqual(result({ ref: "r1" }), { ok: true, paid: 0, duplicate: true }, "the same report twice pays once");
  const t = targets().find((x) => x.target === "bank_vault");
  assert.deepStrictEqual([t.security, t.ready], [1, false]);
  assert.deepStrictEqual(result({ ref: "r2" }), { ok: false, reason: "cooldown" });
  assert.notStrictEqual(server("heist_layout", { world_id: W, target: "bank_vault" }).layout.seed, seed0, "a fresh heist next time");
  sandbox.__now += 3 * DAY + 1000;
  assert.strictEqual(result({ ref: "r3", path: "loud" }).paid, Math.round(12000 * 1.15 * 0.8));
  assert.strictEqual(targets().find((x) => x.target === "bank_vault").security, 2);
  assert.ok(Object.values(store).some((o) => o.value && o.value.type === "heist_done" && o.value.data.crew === owls));
  const season = plain(nk.storageRead([{ collection: "mystery_seasons", key: W, userId: SYS }])[0].value);
  assert.ok(season.refs.includes("heist:r1") && season.refs.includes("heist:r3"), "heists feed SYS-W13's faction clue releases");
});

test("Payout caps come from the economy monitor setting; a failed job pays nothing and changes nothing", () => {
  setConfig({ world_economy: { heist_cap: 5000 } });
  assert.strictEqual(result({ target: "museum", ref: "m1" }).paid, 5000);
  setConfig({});
  const before = targets().find((x) => x.target === "jewellery_exchange");
  assert.deepStrictEqual(result({ target: "jewellery_exchange", ref: "j1", success: false }), { ok: true, paid: 0 });
  assert.deepStrictEqual(targets().find((x) => x.target === "jewellery_exchange"), before);
  assert.strictEqual(result({ target: "cargo_ship", ref: "d1", mode: "duo", players: [A, B] }).paid, Math.round(10000 * 1.2 * 0.5), "duo: 2 humans, half pay");
});

console.log(`world heists: ${passed} tests passed`);
