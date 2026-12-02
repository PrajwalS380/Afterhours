// DR-002: first-launch bootstrap. Guest session data, device profile allow-list, tier table, language mapping, intro
// progress (last write wins), short intro / resume, upgrade keeps data, 30-day guest clean-up, no social use.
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "sleuth" + i }));
// A real listing for the maintenance job (all users' objects of a collection, 100 a page).
nk.storageList = (userId, collection, limit, cursor) => {
  const all = Object.keys(store).filter((x) => x.startsWith(collection + "/") && (!userId || x.split("/")[1] === userId)).sort();
  const from = Number(cursor || 0);
  const objects = all.slice(from, from + limit).map((x) => ({ collection, userId: x.split("/")[1], key: x.split("/").slice(2).join("/"),
    version: store[x].version, value: clone(store[x].value) }));
  return { objects, cursor: from + limit < all.length ? String(from + limit) : "" };
};
const G = u(50);                                   // a guest: no age check or consent yet
const H = u(51);
const guest = (id) => nk.storageWrite([{ collection: "account", key: "gate", userId: id, value: {} }]);
guest(G);
guest(H);
const phone = (extra) => Object.assign({ gpu_tier: "mid", ram_gb: 4, android: 12, screen_w: 2400, screen_h: 1080, phone_lang: "en-IN" }, extra || {});
const boot = (uid, device, extra) => call("intro_bootstrap", uid, Object.assign({ device }, extra || {}));
const introOf = (uid) => (nk.storageRead([{ collection: "intro", key: "progress", userId: uid }])[0] || {}).value;
const DAY = 24 * 60 * 60 * 1000;

test("AC1/AC3: a guest gets seed, tier and language at once; first launch is the full intro", () => {
  const t0 = Date.now();
  const r = boot(G, phone());
  assert.ok(Date.now() - t0 < 300, "AC3 well under 300 ms");
  assert.ok(/^[0-9a-f]{16}$/.test(r.seed), "a random 64-bit seed");
  assert.deepStrictEqual([r.tier, r.lang, r.short_intro, r.resume_at], ["medium", "hinglish", false, ""]);
  assert.deepStrictEqual(r.realism, { texture: 1024, shadow_m: 40, rain: 0.5 }, "the tier also picks the realism settings");
  assert.strictEqual(boot(G, phone()).seed, r.seed, "made once per account");
});

test("AC1: an offline first launch keeps the local seed it already used; later it never changes", () => {
  const r = boot(H, phone(), { local_seed: "00ff00ff00ff00ff" });
  assert.strictEqual(r.seed, "00ff00ff00ff00ff");
  assert.strictEqual(boot(H, phone(), { local_seed: "1111111111111111" }).seed, "00ff00ff00ff00ff", "the account's seed wins");
  assert.ok(/^[0-9a-f]{16}$/.test(boot(C, phone(), { local_seed: "NOT HEX" }).seed));
});

test("AC2: only the listed non-personal device fields are stored", () => {
  boot(D, phone({ name: "Rahul", lat: 19.07, contacts: ["x"], imei: "123", gpu_tier: "ultra-mega", ram_gb: 999, phone_lang: "hi-IN; DROP" }));
  const d = introOf(D).device;
  assert.deepStrictEqual(Object.keys(d).sort(), ["android", "gpu_tier", "phone_lang", "ram_gb", "screen_h", "screen_w"]);
  assert.deepStrictEqual([d.gpu_tier, d.ram_gb, d.phone_lang], ["", 0, ""], "bad values are blanked, never kept");
  assert.ok(!JSON.stringify(introOf(D)).includes("Rahul") && !JSON.stringify(introOf(D)).includes("19.07"));
});

test("AC4: the tier table is data; unknown devices get the middle tier; old Android the lowest; low RAM caps it", () => {
  assert.strictEqual(boot(E, phone({ gpu_tier: "flagship", ram_gb: 12 })).tier, "ultra");
  assert.strictEqual(boot(E, phone({ gpu_tier: "high", ram_gb: 8 })).tier, "high");
  assert.strictEqual(boot(E, phone({ gpu_tier: "low", ram_gb: 2 })).tier, "low");
  assert.strictEqual(boot(E, phone({ gpu_tier: undefined })).tier, "medium", "unknown → safe middle tier");
  assert.strictEqual(boot(E, phone({ gpu_tier: "flagship", android: 7 })).tier, "low", "old Android → lowest");
  assert.strictEqual(boot(E, phone({ gpu_tier: "flagship", ram_gb: 3 })).tier, "medium", "little RAM caps the tier");
  setConfig({ device_tiers: { mid: "high", low: "nonsense" } });
  assert.strictEqual(boot(E, phone({ gpu_tier: "mid", ram_gb: 6 })).tier, "high", "editable in remote config");
  assert.strictEqual(boot(E, phone({ gpu_tier: "low" })).tier, "low", "a bad config value falls back to the table");
  setConfig({});
  const t = sandbox.REALISM_BY_TIER;
  assert.ok(t.low.texture < t.medium.texture && t.medium.texture < t.high.texture && t.high.texture < t.ultra.texture);
});

test("AC5: language from the phone, unless the player chose one in Settings", () => {
  const lang = (l) => boot(F, phone({ phone_lang: l })).lang;
  assert.deepStrictEqual([lang("hi"), lang("hi-IN"), lang("en-IN"), lang("ta-IN"), lang("bn-IN"), lang("en-US"), lang("en-GB"), lang("en"), lang("fr-FR"), lang("")],
    ["hi", "hi", "hinglish", "hinglish", "hinglish", "en", "en", "en", "hinglish", "hinglish"]);
  call("language_set", F, { lang: "en" });
  assert.strictEqual(lang("hi-IN"), "en", "the Settings choice wins");
});

test("AC6: progress is stored; last write wins by the client time, clamped by the server; old writes are ignored", () => {
  const now = sandbox.__now;
  assert.deepStrictEqual(call("intro_progress_set", A, { beat: "window", answered: true, noticed_number: true, skipped_at: "", client_ts: now }), { ok: true, kept: true });
  assert.deepStrictEqual(call("intro_progress_set", A, { beat: "call", answered: false, client_ts: now - 5000 }), { ok: true, kept: false }, "older");
  call("intro_progress_set", A, { beat: "window", answered: true, noticed_number: true, client_ts: now });   // retried: idempotent
  assert.deepStrictEqual(introOf(A).progress, { beat: "window", answered: true, noticed_number: true, skipped_at: "", ts: now });
  // A clock far in the future is clamped to now, so a later honest write still wins after time passes.
  call("intro_progress_set", A, { beat: "suv", client_ts: now + 365 * DAY });
  assert.strictEqual(introOf(A).progress.ts, now);
  later(1000);
  assert.strictEqual(call("intro_progress_set", A, { beat: "run", client_ts: sandbox.__now }).kept, true);
  fails("intro_progress_set", A, { beat: "Bad Beat!" }, /Bad request/);
});

test("AC7: after a crash mid-intro the next launch resumes at the title; once finished, later launches are short", () => {
  boot(B, phone());
  call("intro_progress_set", B, { beat: "suv", client_ts: sandbox.__now });
  const crashed = boot(B, phone());
  assert.deepStrictEqual([crashed.short_intro, crashed.resume_at, crashed.progress.beat], [false, "title", "suv"]);
  call("intro_progress_set", B, { beat: "title", client_ts: sandbox.__now });
  assert.deepStrictEqual([boot(B, phone()).short_intro, boot(B, phone()).resume_at], [true, ""]);
  boot(C, phone());
  call("intro_progress_set", C, { beat: "call", skipped_at: "call", client_ts: sandbox.__now });
  assert.strictEqual(boot(C, phone()).short_intro, true, "skipping also counts as finished");
});

test("AC10: a guest can't use social features; nothing here is visible to other players", () => {
  fails("connection_request", G, { target: A }, /Confirm your age/);
  const stored = store["intro/" + G + "/progress"];
  assert.deepStrictEqual([stored.permissionRead, stored.permissionWrite], [0, 0], "server-only");
});

test("AC8: upgrading the guest to a full account keeps seed, progress and language (same user id)", () => {
  const before = boot(G, phone({ phone_lang: "hi-IN" }));
  call("intro_progress_set", G, { beat: "title", client_ts: sandbox.__now });
  delete store["account/" + G + "/gate"];          // age gate and consent done (the test fake treats G as ready now)
  const after = boot(G, phone({ phone_lang: "hi-IN" }));
  assert.deepStrictEqual([after.seed, after.lang, after.short_intro, after.progress.beat], [before.seed, "hi", true, "title"]);
});

test("AC9: guest data that never upgrades is deleted after 30 days by maintenance_run; upgraded accounts stay", () => {
  later(31 * DAY);
  let r = server("maintenance_run", { pages: 20 });
  while (!r.done) r = server("maintenance_run", { step: r.step, cursor: r.cursor, pages: 20 });
  assert.strictEqual(introOf(H), undefined, "H never upgraded: gone");
  assert.ok(introOf(G), "G upgraded: kept");
  assert.ok(introOf(A), "A (an account that passed the gate) kept");
});

console.log(`bootstrap: ${passed} tests passed`);
