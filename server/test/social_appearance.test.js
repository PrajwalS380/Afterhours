// DR-006: character record. Parameters only (no image data), ranges and ownership, banned ids from config, one free
// face/hair change a week (never paid), versions and migration, render-only view for others, reports, moderator reset.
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
const DAY = 24 * 60 * 60 * 1000;
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const look = (extra) => Object.assign({
  version: 1,
  face: { jaw_width: 0.2, nose_length: -0.4, eye_size: 0.1 },
  skin: { tone: 0.62, undertone: "warm", wrinkles: 0.1, freckles: 0, scars: ["scar_brow"] },
  hair: { style: "hair_curly", color: "black", density: 0.8, facial: "stubble" },
  body: { height: 0.55, fat: 0.35, muscle: 0.5, shoulders: 0.5 },
  outfit: { outfit: "outfit_basic_hoodie", accessory: "" },
  marks: { tattoos: ["tat_waves"], piercings: [] },
  source: "selfie",
}, extra || {});
const set = (uid, record) => call("appearance_set", uid, { record });

test("a valid record is saved; the full record is server-only and a render copy is public-read", () => {
  const r = set(A, look());
  assert.deepStrictEqual([r.ok, r.version, r.next_face_edit_at], [true, 1, sandbox.__now + 7 * DAY]);
  const full = store["appearance/" + A + "/current"];
  const render = store["appearance/" + A + "/render"];
  assert.deepStrictEqual([full.permissionRead, render.permissionRead, render.permissionWrite], [0, 2, 0]);
  assert.deepStrictEqual(Object.keys(render.value).sort(), ["body", "face", "hair", "marks", "outfit", "skin", "version"], "AC6: render fields only");
  assert.strictEqual(call("appearance_get", A).record.skin.undertone, "warm");
});

test("AC1: parameters only: anything that looks like image data is refused, anywhere in the payload", () => {
  const png = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==";
  for (const bad of [look({ photo: png }), look({ hair: { style: "data:image/jpeg;base64,/9j/4AAQ", color: "black", density: 1, facial: "none" } }),
    look({ source: png }), look({ marks: { tattoos: [png], piercings: [] } }), look({ face: { jaw_width: 0.1, selfie: "x".repeat(5000) } })]) {
    fails("appearance_set", B, { record: bad }, /never a photo|Bad appearance/);
  }
  fails("appearance_set", B, { record: look({ photo: png }) }, /never a photo/);
  assert.throws(() => rpc.appearance_set(as(B), logger, nk, "\x89PNG\r\n\x1a\n binary"), /never a photo|Bad request/);
  assert.strictEqual(store["appearance/" + B + "/current"], undefined, "nothing stored");
  assert.ok(logs.some((l) => l === "appearance rejected"), "telemetry: rejected values");
});

test("AC2: values out of range, unknown fields or unknown/unowned items are refused with coded errors", () => {
  const code = (record) => { try { set(B, record); return 0; } catch (e) { return e.code; } };
  assert.strictEqual(code(look({ face: { jaw_width: 1.5 } })), 3);
  assert.strictEqual(code(look({ face: { not_a_slider: 0 } })), 3);
  assert.strictEqual(code(look({ skin: { tone: 0.5, undertone: "purple", wrinkles: 0, freckles: 0, scars: [] } })), 3);
  assert.strictEqual(code(look({ body: { height: "tall", fat: 0, muscle: 0, shoulders: 0 } })), 3);
  assert.strictEqual(code(look({ marks: { tattoos: ["tat_waves", "tat_rose", "tat_lines", "tat_anchor", "tat_tiger", "tat_compass"], piercings: [] } })), 3, "max 5");
  assert.strictEqual(code(look({ outfit: { outfit: "outfit_rain_jacket_pink", accessory: "" } })), 7, "a store item you don't own");
  assert.strictEqual(code(look({ outfit: { outfit: "outfit_made_up", accessory: "" } })), 3);
  nk.storageWrite([{ collection: "social", key: "cosmetics", userId: B, value: { owned: ["outfit_rain_jacket_pink", "hair_braid_silver"] } }]);
  assert.strictEqual(code(look({ outfit: { outfit: "outfit_rain_jacket_pink", accessory: "" }, hair: { style: "hair_braid_silver", color: "grey", density: 0.5, facial: "none" } })), 0, "owned items are fine");
});

test("AC3: banned ids come from remote config and can't be saved", () => {
  setConfig({ appearance_banned: ["tat_tiger"] });
  fails("appearance_set", C, { record: look({ marks: { tattoos: ["tat_tiger"], piercings: [] } }) }, /can't be used/);
  setConfig({});
  assert.strictEqual(set(C, look({ marks: { tattoos: ["tat_tiger"], piercings: [] } })).ok, true);
});

test("AC4: face and hair change free once per 7 days; outfits any time; never for coins", () => {
  const coinsBefore = coins(A);
  assert.strictEqual(set(A, look({ outfit: { outfit: "outfit_basic_kurta", accessory: "" } })).ok, true, "outfit: any time");
  fails("appearance_set", A, { record: look({ face: { jaw_width: 0.9 } }) }, /face and hair again on \d{4}-\d{2}-\d{2}/);
  fails("appearance_set", A, { record: look({ hair: { style: "hair_bun", color: "henna", density: 0.8, facial: "none" } }) }, /face and hair again/);
  later(7 * DAY);
  const r = set(A, look({ face: { jaw_width: 0.9 } }));
  assert.strictEqual(r.next_face_edit_at, sandbox.__now + 7 * DAY);
  assert.strictEqual(coins(A), coinsBefore, "no coins ever");
  const code = fs.readFileSync(path.join(__dirname, "..", "src", "social", "appearance.ts"), "utf8");
  assert.ok(!/socCoins|walletUpdate/.test(code), "nothing in the character record touches the wallet");
  assert.ok(logs.some((l) => l === "appearance face edit") && logs.some((l) => l === "appearance saved source=selfie"), "telemetry");
});

test("AC5: records are versioned; an old record is migrated; a newer one asks for an app update", () => {
  const r = set(D, { version: 0, skin_tone: 0.3, outfit_id: "outfit_basic_tee" });
  assert.deepStrictEqual([r.ok, r.version, r.migrated], [true, 1, true]);
  const saved = call("appearance_get", D).record;
  assert.deepStrictEqual([saved.version, saved.skin.tone, saved.outfit.outfit, saved.hair.style], [1, 0.3, "outfit_basic_tee", "hair_short"]);
  fails("appearance_set", D, { record: look({ version: 2 }) }, /update the app/);
});

test("AC6: other players see only the render fields; blocked players see nothing", () => {
  const other = call("appearance_get", B, { user_id: A });
  assert.deepStrictEqual(Object.keys(other.record).sort(), ["body", "face", "hair", "marks", "outfit", "skin", "version"]);
  assert.ok(!("source" in other.record) && !("faceEditAt" in other.record));
  const own = call("appearance_get", A);
  assert.ok(own.next_face_edit_at > 0 && !("faceEditAt" in own.record));
  call("block_player", A, { target: E });
  assert.deepStrictEqual(call("appearance_get", E, { user_id: A }), { found: false });
  assert.deepStrictEqual(call("appearance_get", E, { user_id: F }), { found: false }, "no record yet");
});

test("an item removed from the store is drawn as the closest default", () => {
  nk.storageWrite([{ collection: "appearance", key: "current", userId: F, value: { ...look(), outfit: { outfit: "outfit_gone_forever", accessory: "acc_gone" } } }]);
  const r = call("appearance_get", B, { user_id: F }).record;
  assert.deepStrictEqual(r.outfit, { outfit: "outfit_basic_tee", accessory: "" });
});

test("AC7: reporting a look creates a moderation item with a snapshot of the record", () => {
  fails("appearance_report", B, { user_id: A, reason: "ugly" }, /Bad request/);
  assert.deepStrictEqual(call("appearance_report", B, { user_id: A, reason: "impersonation" }), { ok: true });
  const reps = Object.values(store).filter((o) => o.collection === "reports" && o.value.source === "appearance");
  assert.strictEqual(reps.length, 1);
  const rep = reps[0].value;
  assert.deepStrictEqual([rep.category, rep.target, rep.reporter, rep.status], ["look_impersonation", A, B, "open"]);
  assert.strictEqual(rep.snapshot.face.jaw_width, 0.9, "the look as it was");
  call("appearance_report", C, { user_id: A, reason: "hate" });
  assert.strictEqual(Object.values(store).filter((o) => o.collection === "reports" && o.value.category === "look_hate")[0].value.priority, "high");
});

test("AC8: moderators can reset a look to the default preset with a reason (logged); players can't", () => {
  fails("appearance_reset", B, { user_id: A, reason: "x" }, /Not allowed/);
  fails("appearance_reset", ADMIN, { user_id: A, reason: " " }, /Bad request/);
  assert.deepStrictEqual(call("appearance_reset", ADMIN, { user_id: A, reason: "impersonates a celebrity" }), { ok: true });
  const r = call("appearance_get", A).record;
  assert.deepStrictEqual([r.hair.style, r.outfit.outfit, r.skin.scars], ["hair_short", "outfit_basic_tee", []]);
  const audit = Object.values(store).filter((o) => o.collection === "mod_audit");
  assert.ok(JSON.stringify(audit).includes("appearance_reset") && JSON.stringify(audit).includes("impersonates a celebrity"));
  assert.strictEqual(set(A, look({ face: { jaw_width: -0.3 } })).ok, true, "after a reset the player can build a new look at once");
});

console.log(`appearance: ${passed} tests passed`);
