// B-37: push sender through Firebase, switched off: opt-in, key + flag needed, DND respected, no message text.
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
const [ADMIN, A, B, C] = [1, 2, 3, 4].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const ENV = { AH_FCM_PROJECT: "afterhours-dev", AH_FCM_SERVICE_ACCOUNT: JSON.stringify({ client_email: "push@x.iam.gserviceaccount.com", private_key: "-----BEGIN PRIVATE KEY-----\nAAAA\n-----END PRIVATE KEY-----\n" }) };
const sent = [];
nk.jwtGenerate = (alg, key, claims) => { assert.strictEqual(alg, "RS256"); return "signed.jwt.token"; };
nk.httpRequest = (url, method, headers, body) => {
  if (url.indexOf("oauth2") >= 0) return { code: 200, body: JSON.stringify({ access_token: "ya29.token", expires_in: 3600 }) };
  const msg = JSON.parse(body).message;
  sent.push({ url, auth: headers.Authorization, token: msg.token, text: msg.notification.body, data: msg.data });
  return { code: msg.token.indexOf("dead") === 0 ? 404 : 200, body: "{}" };
};
const as2 = (uid, env) => ({ env: env || {}, node: "t", userId: uid });
const callEnv = (name, uid, body, env) => JSON.parse(rpc[name](as2(uid, env), logger, nk, JSON.stringify(body || {})));
const TOKEN = "fcm-token-1234567890-abcdefghij";
nk.storageWrite([
  { collection: "social", key: "connections", userId: A, value: { ids: [B], meta: {} } },
  { collection: "social", key: "connections", userId: B, value: { ids: [A], meta: {} } },
]);
const flagOn = (on) => nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 1, values: {},
  flags: on ? { push: { enabled: true } } : {} } }]);
const chat = (text) => callEnv("chat_send", A, { to: B, text }, ENV);
[A, B].forEach((id, i) => call("username_set", id, { name: "pusher" + i }));

test("off by default: no flag, no key or no opt-in means no push", () => {
  callEnv("push_register", B, { token: TOKEN });
  assert.strictEqual(callEnv("push_get", B, {}, ENV).available, false, "flag off");
  chat("hi there");
  flagOn(true);
  callEnv("chat_send", A, { to: B, text: "no key on this server" }, {});
  chat("not opted in");
  assert.strictEqual(sent.length, 0);
});

test("opted in: a chat sends 'New message from {name}', never the text", () => {
  callEnv("push_settings", B, { enabled: true });
  assert.deepStrictEqual(callEnv("push_get", B, {}, ENV), { enabled: true, phones: 1, available: true });
  later(61000);
  chat("my secret plan for tonight");
  assert.strictEqual(sent.length, 1);
  assert.strictEqual(sent[0].text, "New message from pusher0");
  assert.ok(JSON.stringify(sent).indexOf("secret") < 0);
  assert.strictEqual(sent[0].auth, "Bearer ya29.token");
  assert.ok(sent[0].url.indexOf("/projects/afterhours-dev/messages:send") > 0);
});

test("a burst of messages buzzes once a minute", () => {
  chat("one"); chat("two"); chat("three");
  assert.strictEqual(sent.length, 1);
  later(61000);
  chat("four");
  assert.strictEqual(sent.length, 2);
});

test("do-not-disturb: stored but no push", () => {
  later(61000);
  call("dnd_set", B, { dnd: true });
  chat("late");
  assert.strictEqual(sent.length, 2);
  call("dnd_set", B, { dnd: false });
});

test("dead phones are removed; at most 5 phones; bad tokens refused", () => {
  later(61000);
  callEnv("push_register", B, { token: "dead-token-1234567890-abcdefghij" });
  chat("hello again");
  assert.strictEqual(callEnv("push_get", B, {}, ENV).phones, 1, "the dead one is gone");
  assert.throws(() => call("push_register", B, { token: "x" }), /couldn't be registered/);
  for (let i = 0; i < 7; i++) call("push_register", B, { token: "fcm-token-" + i + "-abcdefghijklmnop" });
  assert.strictEqual(call("push_get", B).phones, 5);
});

test("nothing private in logs", () => {
  assert.ok(JSON.stringify(logs).indexOf("fcm-token") < 0);
});

console.log("SOCIAL PUSH TESTS done (" + passed + ")");
