// LB-6: silent for good, blocks, and a voice that is reported.
const assert = require("assert");
const { sandbox, rpc, store, nk, logger, SYS, u, ENV, later, next } = require("./rooms_kv_desk.js");
const { decode } = require("../tools/voice_listen.js");
let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const T = "match-token-1";
const ticket = (i, t) => sandbox.matchTicket({ env: ENV }, nk, u(i), t || T);
const ask = (name, body) => JSON.parse(rpc[name]({ env: ENV, node: "t" }, logger, nk, JSON.stringify(body)));
const list = (i, key) => (store["safety/" + u(i) + "/" + key] || { value: { ids: [] } }).value.ids;
const voices = () => Object.keys(store).filter((k) => k.indexOf("voice_evidence/") === 0);
const reports = () => Object.keys(store).filter((k) => k.indexOf("reports/") === 0).map((k) => store[k].value);
const lists = (i, others) => ask("kv_voice_lists", { token: T, ticket: ticket(i), others });

test("silent for good, one way, and it can be taken back", () => {
  ask("kv_voice_hush", { token: T, by: ticket(1), of: ticket(2), on: true });
  ask("kv_voice_hush", { token: T, by: ticket(1), of: ticket(2), on: true });
  assert.deepStrictEqual(list(1, "mutes"), [u(2)], "said twice is once");
  assert.deepStrictEqual(lists(1, [ticket(3), ticket(2)]), { mine: [1], theirs: [] });
  assert.deepStrictEqual(lists(2, [ticket(1), ticket(3)]), { mine: [], theirs: [0] });
  ask("kv_voice_hush", { token: T, by: ticket(1), of: ticket(2), on: false });
  assert.deepStrictEqual(lists(1, [ticket(2)]), { mine: [], theirs: [] });
});

test("who blocked whom: neither hears the other, and it looks the same from both sides", () => {
  store["safety/" + u(4) + "/blocks"] = { value: { ids: [u(5)] }, version: next() };
  assert.deepStrictEqual(lists(4, [ticket(5)]), { mine: [0], theirs: [0] });
  assert.deepStrictEqual(lists(5, [ticket(4)]), { mine: [0], theirs: [0] });
});

test("only game servers, only real tickets of this match", () => {
  for (const what of ["kv_voice_lists", "kv_voice_hush", "kv_voice_report"]) {
    assert.throws(() => rpc[what]({ env: ENV, node: "t", userId: u(1) }, logger, nk, "{}"), /Servers only/);
  }
  for (const bad of [{ by: ticket(1), of: "x.y" }, { by: ticket(1, "another"), of: ticket(2) }, { by: ticket(1), of: ticket(1) }, {}]) {
    assert.throws(() => ask("kv_voice_hush", { token: T, on: true, ...bad }), /Not a player/);
  }
  assert.deepStrictEqual(lists(1, ["forged", ticket(1), 7, null]), { mine: [], theirs: [] });
  assert.deepStrictEqual(ask("kv_voice_lists", { token: T, ticket: "forged", others: [ticket(1)] }), { mine: [], theirs: [] });
});

// n pieces, 40 ms each, as the game server writes them
const sound = (n) => { const b = Buffer.alloc(n * 252); for (let i = 0; i < n; i++) { b.writeUInt32LE(i * 40, i * 252); b.writeUInt16LE(246, i * 252 + 4); b[i * 252 + 6] = 1; } return b; };
const say = (by, of, all, more) => { const parts = Math.ceil(all.length / 90000);
  for (let i = 0; i < parts; i++) ask("kv_voice_report", { token: T, by: ticket(by), of: ticket(of), part: i, parts, data: all.subarray(i * 90000, (i + 1) * 90000).toString("base64"), ...more }); };

test("a voice is reported: one report, its whole sound, and they are silent from now on", () => {
  say(1, 2, sound(1500));
  say(1, 2, sound(1500));                     // the answer was lost: all of it again
  assert.strictEqual(reports().length, 1);
  const r = reports()[0];
  assert.deepStrictEqual([r.reporter, r.target, r.category, r.status, r.evidence.kind, r.evidence.parts], [u(1), u(2), "harassment", "open", "voice", 5]);
  assert.strictEqual(voices().length, 5);
  assert.deepStrictEqual(list(1, "mutes"), [u(2)]);
  assert.throws(() => rpc.kv_voice_evidence({ env: ENV, node: "t", userId: u(2) }, logger, nk, JSON.stringify({ report_id: r.id })), /Not allowed/);
  const admin = { env: { ...ENV, AH_ADMIN_IDS: u(9) }, node: "t", userId: u(9) };
  const got = JSON.parse(rpc.kv_voice_evidence(admin, logger, nk, JSON.stringify({ report_id: r.id })));
  const heard = decode(got.parts);
  assert.strictEqual(heard.pieces, 1500);
  assert.ok(Math.abs(heard.seconds - 60) < 0.5, String(heard.seconds));
  assert.ok(Object.values(store).some((o) => o.collection === "mod_audit" && o.value.action === "voice_listen"), "who listened is written down");
});

test("rubbish is no evidence", () => {
  for (const bad of [{ part: 9, parts: 9 }, { part: 1, parts: 1 }, { part: -1, parts: 1 }, { part: 0, parts: 1, data: "<b>" }, { part: 0, parts: 1, data: "" }, { part: 0, parts: 1, data: "A".repeat(130000) }]) {
    assert.throws(() => ask("kv_voice_report", { token: T, by: ticket(6), of: ticket(7), data: "AAAA", ...bad }), /Bad request/);
  }
  assert.strictEqual(reports().length, 1);
});

test("nothing stays longer than it's needed", () => {
  const sweep = () => sandbox.kvVoiceSweep(nk, sandbox.__now);
  assert.strictEqual(sweep(), 0);
  later(100 * 86400000);
  assert.strictEqual(sweep(), 0, "not looked at yet");
  const key = Object.keys(store).filter((k) => k.indexOf("reports/") === 0)[0];
  Object.assign(store[key].value, { status: "resolved", resolvedAt: sandbox.__now });
  later(29 * 86400000);
  assert.strictEqual(sweep(), 0);
  later(2 * 86400000);
  assert.strictEqual(sweep(), 5, "30 days after it was decided");
  say(1, 3, sound(10));
  later(181 * 86400000);
  assert.strictEqual(sweep(), 1, "and never longer than 180");
  assert.strictEqual(voices().length, 0);
});
console.log("KV VOICE TESTS done (" + passed + ")");
