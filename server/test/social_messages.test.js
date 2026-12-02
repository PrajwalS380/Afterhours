// B-30: server messages in English, Hindi and Hinglish: language choice, session variable, templates, fallback.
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

const clone = (x) => (x === undefined ? x : JSON.parse(JSON.stringify(x)));
const goValue = (stored) => new Proxy(clone(stored), {
  get: (t, key) => (typeof key === "string" && t[key] !== null && typeof t[key] === "object" ? clone(t[key]) : t[key]),
  set: (t, key, v) => { t[key] = clone(v); return true; },
});
const store = {};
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
};
const logs = [];
// B-0: players have passed the account gate (adult + current terms) unless a test stores a different gate.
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
const logger = { info: (...a) => logs.push(a), warn: (...a) => logs.push(a), error: (...a) => logs.push(a) };
const SYS = "00000000-0000-0000-0000-000000000000";
const u = (i) => "cdcdcdcd-9999-9999-9999-" + String(i).padStart(12, "0");
const [ADMIN, A, B] = [1, 2, 3].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const err = (fn) => { try { fn(); } catch (e) { return String(e.message || e); } return "(no error)"; };
const rows = vm.runInContext("SOC_MESSAGES", sandbox);

test("English by default", () => {
  assert.deepStrictEqual(call("language_get", A), { lang: "en" });
  assert.strictEqual(err(() => call("vouch_give", A, { target: B, match_id: "m", category: "nope" })), "Pick a vouch.");
});

test("Hindi and Hinglish once chosen; an unknown language is refused", () => {
  assert.throws(() => call("language_set", A, { lang: "fr" }), /Pick English, Hindi or Hinglish/);
  assert.deepStrictEqual(call("language_set", A, { lang: "hi" }), { ok: true, lang: "hi" });
  assert.strictEqual(err(() => call("vouch_give", A, { target: B, match_id: "m", category: "nope" })), "एक वाउच चुनो।");
  call("language_set", A, { lang: "hinglish" });
  assert.strictEqual(err(() => call("vouch_give", A, { target: B, match_id: "m", category: "nope" })), "Ek vouch choose karo.");
  assert.strictEqual(err(() => call("vouch_give", B, { target: A, match_id: "m", category: "nope" })), "Pick a vouch.", "B still English");
});

test("messages with a number keep it", () => {
  call("username_set", A, { name: "lango1" });
  let msg = err(() => call("username_set", A, { name: "lango2" }));
  if (msg === "(no error)") msg = err(() => call("username_set", A, { name: "lango3" }));   // one change may be free
  assert.ok(/^Tum \d{4}-\d{2}-\d{2} ko phir se username badal sakte ho\.$/.test(msg), msg);
});

test("the session variable `lang` wins over the saved choice", () => {
  const ctx = { env: {}, node: "t", userId: A, vars: { lang: "hi" } };
  assert.strictEqual(err(() => rpc.vouch_give(ctx, logger, nk, JSON.stringify({ target: B, match_id: "m", category: "x" }))), "एक वाउच चुनो।");
});

test("admin-only and unknown messages stay in English", () => {
  assert.strictEqual(err(() => call("config_set", A, {})), "Iski permission nahi hai.", "player-facing: translated");
  assert.strictEqual(sandbox.socT("Bad match id."), "Bad match id.");
});

test("a stale language note is never used for another request", () => {
  call("language_get", A);                         // A (Hinglish) asked last
  later(6000);
  assert.strictEqual(sandbox.socLang(), "en", "after 5 seconds the note expires");
});

test("every row has three non-empty versions with the same {n}", () => {
  for (const r of rows) {
    assert.strictEqual(r.length, 3, r[0]);
    assert.ok(r.every((x) => typeof x === "string" && x.trim().length > 0), r[0]);
    const n = r[0].indexOf("{n}") >= 0;
    assert.ok(r.every((x) => (x.indexOf("{n}") >= 0) === n), r[0]);
    assert.ok(!/[ऀ-ॿ]/.test(r[2]), "Hinglish uses Latin letters: " + r[2]);
    assert.ok(/[ऀ-ॿ]/.test(r[1]), "Hindi uses Devanagari: " + r[1]);
  }
});

test("every English text in the table still exists in the server code (no silent drift)", () => {
  const code = fs.readdirSync(path.join(__dirname, "..", "src", "social")).map((f) => fs.readFileSync(path.join(__dirname, "..", "src", "social", f), "utf8")).join("\n")
    .split("\n").filter((l) => !/messages\.ts/.test(l)).join("\n");
  const own = fs.readFileSync(path.join(__dirname, "..", "src", "social", "messages.ts"), "utf8");
  const top = fs.readdirSync(path.join(__dirname, "..", "src")).filter((f) => /\.ts$/.test(f))
    .map((f) => fs.readFileSync(path.join(__dirname, "..", "src", f), "utf8")).join("\n")   // H-4: the Lead's files too
    + "\n" + fs.readdirSync(path.join(__dirname, "..", "src", "mystery")).filter((f) => /\.ts$/.test(f))
      .map((f) => fs.readFileSync(path.join(__dirname, "..", "src", "mystery", f), "utf8")).join("\n")   // SYS-M6
    + "\n" + fs.readdirSync(path.join(__dirname, "..", "src", "world")).filter((f) => /\.ts$/.test(f))
      .map((f) => fs.readFileSync(path.join(__dirname, "..", "src", "world", f), "utf8")).join("\n");   // Stage B
  const rest = code.replace(own, "") + "\n" + top;
  for (const r of rows) {
    const probe = r[0].split("{n}")[0].slice(0, 40);
    assert.ok(rest.indexOf(probe) >= 0, "not used anywhere: " + r[0]);
  }
});

test("H-4: the Lead's 13 messages have Hindi and Hinglish", () => {
  const lead = ["AFTERHOURS is for adults (18+). You can't try again for a while.", "Bad request.",
    "Enter your invite code first (closed beta).", "Everyone in your party must tap Ready first.",
    "Matchmaking is busy. Try again in a moment.", "No game server is free right now — still trying…",
    "Please accept the current terms, privacy notice and community rules to continue.", "Please enter a real date of birth.",
    "Sign in first.", "That's you.", "You've sent a lot of reports today. Our team is on it — try again tomorrow.",
    "Your date of birth is already set and can't be changed.", "Your partner can't play right now."];
  lead.forEach((en) => {
    const r = rows.filter((x) => x[0] === en)[0];
    assert.ok(r && r[1] && r[2] && r[1] !== en, "missing: " + en);
  });
  call("language_set", A, { lang: "hinglish" });
  assert.strictEqual(vm.runInContext('socT("Sign in first.")', sandbox), "Pehle sign in karo.");
});

console.log("SOCIAL MESSAGES TESTS done (" + passed + ")");
