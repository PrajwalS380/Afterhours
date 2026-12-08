// DR-089: Houses, dossiers and apprentices. Unique, filtered House names (AC1); dossier visibility (AC2); apprentices
// inherit only the listed items (AC3); account deletion removes the House and releases its name (AC4).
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
nk.storageList = (userId, collection) => ({ objects: Object.keys(store).filter((key) => key.startsWith(collection + "/" + userId + "/"))
  .map((key) => ({ collection, userId, key: key.split("/")[2], value: goValue(store[key].value), version: store[key].version })) });
nk.accountDeleteId = () => {};
[A, B, C, D, E].forEach((id, i) => call("username_set", id, { name: "heir" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const W = "kalapur";
const W2 = "sundar";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
call("world_create", ADMIN, { world_id: W2, name: "Sundar" });
[A, B, C, D].forEach((id) => call("character_create", id, { world_id: W }));
call("character_create", A, { world_id: W2 });
const connect = (a, b) => { [[a, b], [b, a]].forEach(([x, y]) => sandbox.socUpdate(nk, [{ userId: x, key: "connections", edit: (v) => { v.ids = (v.ids || []).concat([y]); } }])); };
const char = (id, w) => plain(sandbox.wldChar(nk, id, w || W));

test("AC1: House names are unique (look-alikes too) and filtered; the first claim wins; taken → suggestions", () => {
  assert.strictEqual(call("house_create", A, { name: "Kapoor House", crest: "lion" }).ok, true);
  fails("house_create", A, { name: "Second House", crest: "lion" }, /already have a House/);
  const t = call("house_create", B, { name: "kapoor  house".replace("  ", " "), crest: "tiger" });
  assert.strictEqual(t.ok, false);
  assert.strictEqual(t.status, "taken");
  assert.ok(t.suggestions.length > 0 && t.suggestions.every((s) => s.toLowerCase() !== "kapoor house"));
  assert.strictEqual(call("house_create", B, { name: "KapoorHouse", crest: "tiger" }).status, "taken");   // spaces don't make it new
  ["House Gaddar", "Google Clan", "Elon Musk", "ab", "Kapoor 7", "Kapoor  Line", "Bad_Name"].forEach((n) =>
    fails("house_create", B, { name: n, crest: "tiger" }, /isn't available|3 to 20 letters/, n));
  fails("house_create", B, { name: "Mehra", crest: "dragonzilla" }, /Bad request/);
  assert.strictEqual(call("house_create", B, { name: t.suggestions[0], crest: "tiger" }).ok, true);
  assert.strictEqual(call("house_get", A).name, "Kapoor House");
});

test("AC2: dossiers are private by default; friends and public settings are enforced; blocks always hide", () => {
  call("house_create", C, { name: "Mehra", crest: "lotus" });
  sandbox.wldAppend(nk, W, [{ type: "heist_done", at: sandbox.__now, by: "game", visibility: "public", actors: [C], data: {} },
    { type: "trial_verdict", at: sandbox.__now, by: "court", visibility: "public", actors: [C], data: {} },
    { type: "crew_note", at: sandbox.__now, by: "crew", visibility: "crew", actors: [C], data: {} }]);
  assert.strictEqual(call("dossier_get", C, { world_id: W }).counts.heist_done, 1);   // the owner always sees it
  assert.strictEqual(call("dossier_get", C, { world_id: W }).counts.crew_note, undefined);   // public events only
  fails("dossier_get", A, { user_id: C, world_id: W }, /private/);
  assert.deepStrictEqual(call("house_get", A, { user_id: C }).characters, []);
  call("dossier_set", C, { world_id: W, visibility: "friends" });
  fails("dossier_get", A, { user_id: C, world_id: W }, /private/);
  connect(A, C);
  assert.strictEqual(call("dossier_get", A, { user_id: C, world_id: W }).house, "Mehra");
  call("dossier_set", C, { world_id: W, visibility: "public" });
  assert.strictEqual(call("dossier_get", D, { user_id: C, world_id: W }).counts.trial_verdict, 1);
  assert.strictEqual(call("house_get", D, { user_id: C }).characters.length, 1);
  call("block_player", C, { target: D });
  fails("dossier_get", D, { user_id: C, world_id: W }, /private/);
  fails("house_get", D, { user_id: C }, /No House/);
  fails("dossier_set", C, { world_id: W2, visibility: "public" }, /Bad request/);   // no character there
  fails("dossier_set", C, { world_id: W, visibility: "everyone" }, /Bad request/);
});

test("AC3: retiring keeps the story; an apprentice inherits only contacts, the crest and a letter", () => {
  sandbox.socCharEdit(nk, A, W, (v) => { v.money = 90000; v.gear = ["rifle_x"]; v.reputation = 400; v.lives = { xp: { thief: 5000, racer: 800 } }; v.contacts = ["npc_fence", "npc_doctor"]; });
  const legacy = call("house_get", A).legacy_level;
  assert.ok(legacy >= 8);
  fails("house_apprentice", A, { world_id: W }, /no retired character/);
  fails("house_retire", A, { world_id: W }, /Confirm/);
  call("house_retire", A, { world_id: W, confirm: true });
  assert.strictEqual(sandbox.wldChar(nk, A, W), null);
  assert.strictEqual(call("house_get", A).legacy_level, legacy);       // retired characters still count
  const r = call("house_apprentice", A, { world_id: W });
  assert.deepStrictEqual(r.inherited, ["contacts", "crest", "letter", "house"]);
  const ch = char(A);
  assert.strictEqual(ch.money, 0);
  assert.deepStrictEqual(ch.gear, []);
  assert.strictEqual(ch.reputation, 0);
  assert.deepStrictEqual(ch.lives, {});
  assert.deepStrictEqual(ch.contacts, ["npc_fence", "npc_doctor"]);
  assert.strictEqual(ch.crest, "lion");
  assert.strictEqual(ch.letter.life, "thief");
  assert.deepStrictEqual(ch.house, { name: "Kapoor House", apprentice: true });
  // Nothing else differs from a brand-new character.
  const fresh = char(B);
  const extra = Object.keys(ch).filter((k) => !(k in fresh));
  assert.deepStrictEqual(extra.sort(), ["contacts", "crest", "house", "letter"]);
  fails("house_apprentice", A, { world_id: W }, /no retired character/);   // once per retired character
  fails("house_retire", E, { world_id: W, confirm: true }, /Bad request/);  // no House, no character
});

test("edge case: one active character per World per House", () => {
  call("house_retire", A, { world_id: W2, confirm: true });
  call("character_create", A, { world_id: W2 });                       // a plain new character took the place
  fails("house_apprentice", A, { world_id: W2 }, /already have a character/);
});

test("AC4: deleting the account removes the House, releases the name and leaves no player id in dossiers", () => {
  call("account_delete", C, { confirm: "DELETE" });
  fails("house_get", A, { user_id: C }, /No House/);
  assert.strictEqual(call("house_create", D, { name: "Mehra", crest: "moon" }).ok, true);
  const evs = plain(sandbox.wldReadEvents(nk, W, 1, plain(sandbox.wldRecord(nk, W)).seq));
  assert.ok(!JSON.stringify(evs).includes(C));
});

console.log("ALL HOUSES TESTS PASSED (" + passed + ")");
