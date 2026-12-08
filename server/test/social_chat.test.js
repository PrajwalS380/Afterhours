// B-6: chat between connections, the receiver's filter, scam warnings, automatic evidence reports, mutes, limits,
// and the team-chat rule. In-memory Nakama fake that behaves like the real one.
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
  storageList: (userId, collection) => ({ objects: Object.keys(store).filter((key) => key.indexOf(collection + "/" + userId + "/") === 0)
    .map((key) => ({ ...store[key], value: goValue(store[key].value) })), cursor: "" }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  accountDeleteId: () => {},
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
const u = (i) => "eeeeeeee-5555-5555-5555-" + String(i).padStart(12, "0");
const [A, B, C, D] = [1, 2, 3, 4].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const send = (from, to, text) => call("chat_send", from, { to, text });
const history = (me, other, before) => call("chat_history", me, { with: other, before });
const threads = (me) => call("chat_threads", me).threads;
const reports = () => Object.keys(store).filter((key) => key.indexOf("reports/") === 0).map((key) => store[key].value);
const connect = (a, b) => {
  call("privacy_set", b, { connection_requests: "everyone" });
  call("connection_request", a, { target: b });
  const r = call("connection_requests_incoming", b).requests.filter((x) => x.from.user_id === a)[0];
  call("connection_respond", b, { request_id: r.request_id, accept: true });
};

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

[A, B, C, D].forEach((id, i) => call("username_set", id, { name: "chat" + i }));
connect(A, B);
connect(A, D);

test("chat needs sign-in, a connection and some text", () => {
  for (const name of ["chat_send", "chat_history", "chat_threads"]) {
    assert.throws(() => rpc[name]({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/, name);
  }
  assert.throws(() => send(A, C, "hi"), /only message your connections/);
  assert.throws(() => send(A, A, "hi"), /Unknown player/);
  assert.throws(() => send(A, B, "   "), /Type a message/);
  assert.throws(() => send(A, B, "x".repeat(501)), /up to 500/);
  assert.throws(() => send(A, "nobody", "hi"), /Unknown player/);
});

test("messages arrive; the sender sees their words, the receiver sees contact details hidden", () => {
  const r = send(A, B, "hey! my number is 98765 43210, insta: rahul_99");
  assert.ok(r.ok && r.message.id);
  later(1000);
  const mine = history(A, B).messages;
  assert.strictEqual(mine[0].from_me, true);
  assert.strictEqual(mine[0].text, "hey! my number is 98765 43210, insta: rahul_99");
  const theirs = history(B, A).messages;
  assert.strictEqual(theirs[0].from_me, false);
  assert.ok(theirs[0].text.indexOf("98765") < 0 && theirs[0].text.indexOf("rahul_99") < 0, theirs[0].text);
  assert.ok(theirs[0].text.indexOf("[contact info hidden]") >= 0);
});

test("unread counts, threads list and read status", () => {
  send(A, B, "you there?");
  const t = threads(B);
  assert.strictEqual(t.length, 1);
  assert.strictEqual(t[0].with.username, "chat0");
  assert.strictEqual(t[0].unread, 1, "B already read the first message");
  assert.strictEqual(t[0].last_text, "you there?");
  const before = history(A, B).their_read_at;
  later(1000);
  history(B, A);                       // B opens the chat
  assert.strictEqual(threads(B)[0].unread, 0);
  assert.ok(history(A, B).their_read_at > before, "A sees that B read it");
  assert.strictEqual(threads(A)[0].unread, 0, "your own messages are never unread");
});

test("each reader's own filter applies, also to old messages", () => {
  send(A, B, "this map is shit");
  assert.strictEqual(history(B, A).messages.pop().text, "this map is shit", "standard filter keeps mild swearing");
  call("privacy_set", B, { chat_filter: "strict" });
  assert.strictEqual(history(B, A).messages.pop().text, "this map is ****");
  call("privacy_set", B, { chat_filter: "standard" });
  assert.throws(() => call("privacy_set", B, { chat_filter: "none" }), /Unknown choice/);
});

test("money requests warn the receiver and go to moderators once an hour", () => {
  send(A, B, "bhai urgent 500 rs bhej do gpay pe");
  const m = history(B, A).messages.pop();
  assert.strictEqual(m.warning, "scam");
  assert.strictEqual(history(A, B).messages.pop().warning, undefined, "the sender isn't told");
  send(A, B, "please send money on paytm");
  const scams = reports().filter((r) => r.category === "scam");
  assert.strictEqual(scams.length, 1, "one automatic report per hour and category");
  assert.strictEqual(scams[0].reporter, "system");
  assert.strictEqual(scams[0].target, A);
  assert.strictEqual(scams[0].evidence.text, "bhai urgent 500 rs bhej do gpay pe");
  assert.strictEqual(store["reports/00000000-0000-0000-0000-000000000000/" + scams[0].id].permissionRead, 0);
  later(61 * 60 * 1000);
  send(A, B, "send money now please");
  assert.strictEqual(reports().filter((r) => r.category === "scam").length, 2);
});

test("threats and underage hints are reported (underage is urgent); 'how old are you' isn't", () => {
  send(D, A, "how old are you?");
  assert.strictEqual(reports().filter((r) => r.target === D).length, 0);
  send(D, A, "i am 16 lol");
  const urgent = reports().filter((r) => r.target === D && r.category === "underage");
  assert.strictEqual(urgent.length, 1);
  assert.strictEqual(urgent[0].priority, "urgent");
  assert.ok(logs.some((l) => String(l[0]).indexOf("URGENT") >= 0));
  // SAF-013 fast path (B-11): saying it themselves pauses their social features until a moderator decides.
  assert.throws(() => send(D, A, "hello"), /account restriction/);
  const r = call("my_restrictions", D).bans[0];
  assert.strictEqual(r.feature, "social");
  assert.strictEqual(r.pending_review, true);
  sandbox.socRemoveBan(nk, D, r.ban_id);   // a moderator lifts it (here: directly)
  send(D, A, "i know where you live");
  assert.strictEqual(reports().filter((r) => r.target === D && r.category === "harassment").length, 1);
  assert.ok(JSON.stringify(logs).indexOf("i am 16") < 0, "message text never logged");
});

test("blocking stops chat both ways and hides it", () => {
  call("block_player", B, { target: A });
  assert.throws(() => send(A, B, "hello?"), /only message your connections/);
  assert.throws(() => send(B, A, "hello?"), /only message your connections/);
  assert.deepStrictEqual(history(B, A).messages, []);
  assert.deepStrictEqual(threads(B), []);
  call("unblock_player", B, { target: A });
  assert.ok(history(B, A).messages.length > 0, "kept as evidence while blocked");
});

test("a muted connection's messages arrive without counting as unread", () => {
  history(A, D);
  call("mute_player", A, { target: D });
  send(D, A, "gg");
  const t = threads(A).filter((x) => x.with.user_id === D)[0];
  assert.strictEqual(t.unread, 0);
  assert.strictEqual(t.last_text, "gg");
  call("unmute_player", A, { target: D });
});

test("at most 20 messages a minute", () => {
  later(60 * 1000);
  for (let i = 0; i < 20; i++) send(A, D, "msg " + i);
  assert.throws(() => send(A, D, "one more"), /Slow down/);
  later(61 * 1000);
  assert.ok(send(A, D, "ok now").ok);
});

test("history is capped at 200 per pair and pages by 50", () => {
  for (let i = 0; i < 230; i++) {
    later(3100);
    send(D, A, "line " + i);
  }
  const page1 = history(A, D);
  assert.strictEqual(page1.messages.length, 50);
  assert.strictEqual(page1.more, true);
  assert.strictEqual(page1.messages[49].text, "line 229");
  let all = page1.messages;
  let before = page1.messages[0].at;
  for (;;) {
    const p = history(A, D, before);
    all = p.messages.concat(all);
    if (!p.more) break;
    before = p.messages[0].at;
  }
  assert.strictEqual(all.length, 200);
  assert.strictEqual(all[0].text, "line 30");
});

test("removing the connection deletes the chat for both", () => {
  call("connection_remove", A, { target: D });
  assert.deepStrictEqual(history(A, D).messages, []);
  assert.deepStrictEqual(threads(D).filter((x) => x.with.user_id === A), []);
  assert.strictEqual(Object.keys(store).filter((key) => key.indexOf("chat/") === 0 && key.indexOf(D) >= 0).length, 0);
});

test("deleting an account deletes its chats", () => {
  assert.ok(history(B, A).messages.length > 0);
  call("account_delete", A, { confirm: "DELETE" });
  assert.deepStrictEqual(history(B, A).messages, []);
  assert.deepStrictEqual(threads(B), []);
  assert.ok(reports().length > 0, "evidence reports are kept (D-109)");
});

test("SAF-007: a daily cap on new conversations nobody answered, scaled by Trust Level (D-1132)", () => {
  const P = u(20);
  call("username_set", P, { name: "opener" });
  const cap = sandbox.socLimit(nk, P, "first_messages_per_day");
  assert.ok(cap >= 1 && cap <= 20, "a new player gets the base or less: " + cap);
  const people = Array.from({ length: cap + 1 }, (_, i) => u(30 + i));
  people.forEach((id, i) => { call("username_set", id, { name: "listener" + i }); connect(id, P); });
  const MIN = 60 * 1000;   // a minute apart, so B-38's burst check stays out of the way
  for (let i = 0; i < cap; i++) { later(MIN); send(P, people[i], "hi number " + i + " " + "abcdefghijklmnopqrstuvwxyz"[i]); }
  later(MIN); send(P, people[0], "still me");
  later(MIN);
  assert.throws(() => send(P, people[cap], "hello?"), /new conversations today/, "one too many openers");
  send(people[cap], P, "hey there");
  later(MIN); send(P, people[cap], "oh hi!");
  later(24 * 60 * 60 * 1000 + 1);
  send(P, u(30 + cap), "a new day");
  assert.strictEqual(sandbox.socLimit(nk, P, "calls_per_hour") <= 20, true);
  assert.ok(vm.runInContext("TRUST_SCALED_LIMITS", sandbox).indexOf("calls_per_hour") >= 0, "call caps scale with Trust Level");
});

test("teamChatAllowed: the rule for free text between strangers in a match", () => {
  const ok = sandbox.teamChatAllowed("  push left, add me on insta: rahul_99 ");
  assert.strictEqual(ok.allowed, true);
  assert.ok(ok.text.indexOf("rahul_99") < 0 && ok.text.indexOf("push left") === 0);
  assert.strictEqual(sandbox.teamChatAllowed("how old are you").allowed, true, "asking age isn't abuse by itself");
  for (const [text, reason] of [["i will kill you", "threat"], ["send nudes", "sexual"], ["im 15", "underage"],
    ["bhai 100 rs bhej do paytm", "scam"], ["", "empty"], ["x".repeat(121), "too_long"]]) {
    const r = sandbox.teamChatAllowed(text);
    assert.strictEqual(r.allowed, false, text);
    assert.ok(r.reasons.indexOf(reason) >= 0, text + " → " + r.reasons);
    assert.strictEqual(r.text, "");
  }
  assert.strictEqual(sandbox.teamChatAllowed("nice kill, gg").allowed, true, "shooter talk is fine");
});

console.log(`SOCIAL CHAT TESTS done (${passed})`);
