// KV-02.4, KV-30: a player's own case on the server. The answer never leaves it, clues only come through a game
// server, the wall keeps its order on two phones, and guessing costs something but tells nothing.
const fs = require("fs"), path = require("path"), vm = require("vm"), assert = require("assert"), crypto = require("crypto");
const sb = { __now: Date.UTC(2026, 11, 23, 10) };
vm.createContext(sb);
vm.runInContext("Date.now = function () { return __now; };", sb);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sb);
const rpc = {}, noop = () => {};
sb.InitModule({ env: {}, node: "t" }, { info: noop, warn: noop, error: noop }, {}, new Proxy({ registerRpc: (id, fn) => { rpc[id] = fn; } }, { get: (t, k) => t[k] || noop }));
const clone = (x) => JSON.parse(JSON.stringify(x)), store = {}, key = (o) => o.collection + "/" + o.userId + "/" + o.key;
let ver = 0, n = 0, clash = null;
const versions = vm.runInContext("CONSENT_VERSIONS", sb);
const nk = {
  storageRead: (keys) => keys.map((x) => {
    if (x.collection === "account" && x.key === "gate") return { ...x, version: "g", value: { adult: true, consent: Object.fromEntries(Object.keys(versions).map((d) => [d, { version: versions[d], at: 1 }])) } };
    return store[key(x)] && { ...x, version: store[key(x)].version, value: clone(store[key(x)].value) };
  }).filter(Boolean),
  storageWrite: (objs) => {
    if (clash) { const f = clash; clash = null; f(); }
    for (const o of objs) { const cur = store[key(o)]; if (o.version === "*" ? cur : o.version && (!cur || cur.version !== o.version)) throw new Error("version check failed"); }
    objs.forEach((o) => { assert.strictEqual(o.permissionRead, 0, "a phone could read " + key(o)); store[key(o)] = { value: clone(o.value), version: "v" + ++ver }; });
  },
  storageList: () => ({ objects: [] }), storageDelete: noop,
  hmacSha256Hash: (t, k) => { const b = crypto.createHmac("sha256", k).update(t).digest(); return b.buffer.slice(b.byteOffset, b.byteOffset + b.length); },
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
};
const logs = [], logger = { info: (s) => logs.push(s), warn: (s) => logs.push(s), error: (s) => logs.push(s) };
const env = { GAME_SERVER_TOKEN: "secret" }, u = (i) => "cdcdcdcd-6666-6666-6666-" + String(i).padStart(12, "0");
const call = (name, uid, body) => JSON.parse(rpc[name]({ env, node: "t", userId: uid }, logger, nk, JSON.stringify(body || {})));
const ticket = (uid) => ({ token: "m1", ticket: uid + "." + nk.base64UrlEncode(nk.hmacSha256Hash("ticket|" + uid + "|m1", "secret")) });
const server = (name, uid, body) => call(name, "", { ...ticket(uid), ...body });
const truth = (uid) => clone(sb.kv1Build(store["social/" + uid + "/kv_case"].value.number));
const [A, B, C] = [1, 2, 3].map(u);

// Opening: a case of your own, the same one next time, and nothing that gives it away.
const a = call("kv_case", A), b = call("kv_case", B);
assert.deepStrictEqual(call("kv_case", A), a);
assert.notStrictEqual(truth(A).number, truth(B).number);
assert.deepStrictEqual(Object.keys(a).sort(), ["board", "clues", "level", "state", "suspects", "tries_left", "wrong"]);
assert.strictEqual(a.suspects.length, 4); assert.strictEqual(a.clues.length, 0);

// Clues come only from a game server that holds this player's ticket.
assert.throws(() => call("kv_case_find", A, { ...ticket(A), clue_id: "c1" }), /Servers only/);
assert.throws(() => call("kv_case_places", A, ticket(A)), /Servers only/);
assert.throws(() => call("kv_case_find", "", { token: "m1", ticket: A + ".fake", clue_id: "c1" }), /ticket/);
assert.throws(() => server("kv_case_find", A, { clue_id: "c99" }), /No such clue/);
assert.throws(() => server("kv_case_find", C, { clue_id: "c1" }), /no case yet/);
const places = server("kv_case_places", A);
assert.strictEqual(places.places.length, 9);
assert(!/fact|role|hider|breaks|text/.test(JSON.stringify(places)), "the island server is told more than it needs");
assert.deepStrictEqual(Object.keys(places).sort(), ["board", "past", "places", "says", "watch"]);
assert(!/left|right/.test(JSON.stringify(places)), "not which hand, before the watch is held");
assert(["promise", "alone", "last_week"].includes(places.past));
assert.deepStrictEqual(Object.keys(places.says).sort(), ["line", "who"], "only what this person says aloud, not that it's a lie");
server("kv_case_find", A, { clue_id: "c0" }); server("kv_case_find", A, { clue_id: "c0" });
assert.strictEqual(call("kv_case", A).clues.length, 1);
assert.strictEqual(server("kv_case_places", A).places.length, 8);

// The watch: a case with a clue about the hand tells it when it's held, no other clue ever carries more than its words.
assert.deepStrictEqual(Object.keys(server("kv_case_find", A, { clue_id: "c0" })), ["clue"]);
for (let k = 0, both = 0; both < 2; k++) {
  const c = sb.kv1Build(sb.kvMix(k, sb.kv1Count(), 0, sb.kvHasher(nk, "x"))), w = sb.kvWatchClue(c), q = c.clues.find((x) => x.id === w);
  assert.strictEqual(w !== "", c.parts.reasons.includes("hand:"));
  if (q && !(both++)) { assert(q.text.includes("eight seconds") && q.text.includes(q.fact.value)); assert(["wax", "lever", "knot"].includes(q.watch)); }
}

// The wall: only what you hold, and an old version never writes over a new one.
const wall = { version: 0, cards: [{ clue: "c0", x: .2, y: 5 }, { clue: "c0", x: .1, y: .1 }, { clue: "c1", x: 0, y: 0 }, null], threads: [{ a: "c0", b: a.suspects[0].id }, { a: "c0", b: "c1" }, { a: "c0", b: "c0" }, 7] };
assert.strictEqual(call("kv_case_board", A, wall).version, 1);
assert.deepStrictEqual(call("kv_case", A).board, { version: 1, cards: [{ clue: "c0", x: .2, y: .5 }], threads: [{ a: "c0", b: a.suspects[0].id }] });
assert.throws(() => call("kv_case_board", A, wall), /another phone/);

// Guessing: no proof, no information. The world moves, and it costs no try.
const t = truth(A), before = server("kv_case_places", A).places;
for (const s of t.suspects) assert.strictEqual(call("kv_case_accuse", A, { who: s, proofs: [] }).result, "weak_proof");
assert.throws(() => call("kv_case_accuse", A, { who: "nobody" }), /Nobody/);
assert.strictEqual(call("kv_case", A).tries_left, 3);
assert.notDeepStrictEqual(server("kv_case_places", A).places, before);
const where = server("kv_case_places", A).places.filter((p) => !["person", "under_floor"].includes(p.place.kind)).map((p) => p.place.where);
assert.strictEqual(new Set(where).size, where.length, "two clues moved into one place");

// Proofs you don't hold count for nothing. With the right two, it's solved once, and then the truth is told.
const clears = (q) => t.suspects.find((w) => sb.kvRulesOut(t, q, w)), reasons = t.clues.filter(clears);
const p1 = reasons[0], p2 = reasons.find((q) => clears(q) !== clears(p1));
assert.strictEqual(call("kv_case_accuse", A, { who: t.parts.hider, proofs: [p1.id, p2.id] }).result, "weak_proof");
assert.throws(() => call("kv_case", A, { next: true }) && assert.strictEqual(truth(A).number, t.number) || (() => { throw new Error("same"); })(), /same/, "no new case while one is open");
[p1, p2].forEach((q) => server("kv_case_find", A, { clue_id: q.id }));
const won = call("kv_case_accuse", A, { who: t.parts.hider, proofs: [p1.id, p2.id] });
assert.strictEqual(won.result, "right"); assert.strictEqual(won.truth.who, t.parts.hider); assert(won.truth.why.length > 5);
assert.throws(() => call("kv_case_accuse", A, { who: t.parts.hider, proofs: [p1.id, p2.id] }), /ended/);
assert.throws(() => server("kv_case_find", A, { clue_id: "c8" }), /ended/);
assert.strictEqual(call("kv_case", A).truth.who, t.parts.hider);
call("kv_case", A, { next: true });
assert(sb.kvPartsDifferent(truth(A).parts, t.parts) >= 4);
assert.strictEqual(call("kv_case", A).clues.length, 0);

// Three wrong people, each with real proofs: unsolved. The truth stays untold.
const tb = truth(B); tb.clues.forEach((q) => server("kv_case_find", B, { clue_id: q.id }));
const cb = (q) => tb.suspects.find((w) => sb.kvRulesOut(tb, q, w)), innocent = tb.suspects.filter((w) => w !== tb.parts.hider);
let last;
for (const w of innocent) { const others = innocent.filter((x) => x !== w).map((x) => tb.clues.find((q) => cb(q) === x).id); last = call("kv_case_accuse", B, { who: w, proofs: others }); assert.strictEqual(last.result, "wrong_person"); }
assert.strictEqual(last.state, "unsolved"); assert.strictEqual(last.truth, undefined); assert.strictEqual(call("kv_case", B).truth, undefined);

// Two phones open the first case at the same moment: one case.
clash = () => { clash = () => { clash = null; }; };
let inner; const write = nk.storageWrite;
nk.storageWrite = (objs) => { if (objs.some((o) => o.key === "kv_case") && !inner) { inner = 1; call("kv_case", C); inner = truth(C).number; } write(objs); };
call("kv_case", C); nk.storageWrite = write;
assert.strictEqual(truth(C).number, inner);

// Nothing about people or answers is logged, and every sentence passes the text rules.
assert(!logs.some((l) => /cdcdcdcd|kale|farid|rukmini/i.test(l)), logs.join("\n"));
const texts = new Set();
for (let k = 0; k < 1500; k++) { const c = sb.kv1Build(sb.kvMix(k, sb.kv1Count(), 0, sb.kvHasher(nk, "x"))); c.clues.forEach((q) => texts.add(q.text)); texts.add(c.past); texts.add(c.liar.because); texts.add(c.parts.motive); }
const refused = [...texts].filter((x) => !sb.mysTextOk(x));
assert.deepStrictEqual(refused, [], "the chat filter would hide these");
// The island server speaks for a player with their ticket, and only with it.
{
  let k = 50;
  while (server("kv_case", u(k)) && server("kv_case_places", u(k)).watch === "") k++;      // a case with the watch in it
  const D = u(k), file = path.join(__dirname, "..", "..", "tests", "fixtures", "kv_brain.json");
  assert.throws(() => call("kv_case", "", {}), /ticket/);
  assert.throws(() => call("kv_case_accuse", "", { token: "m1", ticket: D + ".fake", who: "x", proofs: [] }), /ticket/);
  const got = { view: server("kv_case", D), places: server("kv_case_places", D) }, answer = truth(D);
  assert.deepStrictEqual(call("kv_case", D), got.view, "the same case as on their own phone");
  got.moved = { reply: server("kv_case_accuse", D, { who: answer.parts.hider, proofs: [] }), places: server("kv_case_places", D) };
  got.finds = {};
  for (const q of got.places.places) got.finds[q.clue_id] = server("kv_case_find", D, { clue_id: q.clue_id });
  got.who = answer.parts.hider;
  got.proofs = [];
  const out = {};
  for (const q of answer.clues) for (const w of answer.suspects) {
    if (got.proofs.length < 2 && !out[w] && got.proofs.indexOf(q.id) < 0 && w !== got.who && sb.kvRulesOut(answer, q, w)) { out[w] = 1; got.proofs.push(q.id); }
  }
  got.board = server("kv_case_board", D, { version: 0, cards: [{ clue: "c0", x: .2, y: .5 }], threads: [] });
  got.right = server("kv_case_accuse", D, { who: got.who, proofs: got.proofs });
  assert.strictEqual(got.right.result, "right");
  got.next = { view: server("kv_case", D, { next: true }), places: server("kv_case_places", D) };
  // The game's tests play against exactly these replies. After changing them: UPDATE=1 node test/kv_case_calls.test.js
  const text = JSON.stringify(got, null, "\t") + "\n";
  if (process.env.UPDATE) fs.writeFileSync(file, text);
  assert.strictEqual(fs.readFileSync(file, "utf8"), text, "the replies changed: UPDATE=1, then run the game's tests");
}

console.log(`kv case calls: open, find, wall, accuse, next, two phones; ${texts.size} sentences pass the text rules`);
