// KV-30.1 and 30.3: case numbers never repeat, and every case that leaves the factory is fair.
const fs = require("fs"), path = require("path"), vm = require("vm"), assert = require("assert"), crypto = require("crypto");
const sb = {};
vm.createContext(sb);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sb);
const nk = { hmacSha256Hash: (t, k) => { const b = crypto.createHmac("sha256", k).update(t).digest(); return b.buffer.slice(b.byteOffset, b.byteOffset + b.length); } };
const hash = sb.kvHasher(nk, "test secret");

// The mix uses every number exactly once.
for (const n of [1, 2, 1000, 9973]) assert.strictEqual(new Set(Array.from({ length: n }, (_, k) => sb.kvMix(k, n, 0, hash))).size, n);
assert.throws(() => sb.kvMix(5, 5, 0, hash));
const N = sb.kv1Count();
assert(N < Number.MAX_SAFE_INTEGER);
assert.notStrictEqual(sb.kvMix(7, N, 0, hash), sb.kvMix(7, N, 0, sb.kvHasher(nk, "other secret")));

// The pickers reach every combination once.
const five = [0, 1, 2, 3, 4], nine = [0, 1, 2, 3, 4, 5, 6, 7, 8];
assert.strictEqual(new Set(Array.from({ length: 60 }, (_, n) => sb.kvOrder3(five.slice(), n).join())).size, 60);
assert.strictEqual(new Set(Array.from({ length: 84 }, (_, n) => sb.kvChoose3(nine, n).join())).size, 84);

// A few thousand real cases.
let counter = 0;
const take = () => counter++, seen = new Set(), texts = new Set(), hiders = {}, refused = {}, named = { odd: 0, false: 0 }, last = [];
const CASES = 3000, t0 = Date.now();
for (let i = 0; i < CASES; i++) {
  const c = sb.kvNextCase(take, 0, hash, last);
  assert(last.every((b) => sb.kvPartsDifferent(c.parts, b) >= 4));
  last.push(c.parts); if (last.length > 20) last.shift();
  assert(!seen.has(c.number)); seen.add(c.number);
  texts.add(c.clues.map((q) => q.text).join("|"));
  const hiderName = sb.kv1PersonName(c.parts.hider), odd = c.clues.find((q) => q.role === "odd");
  if (odd.text.includes(hiderName)) named.odd++;
  if (c.liar.who === c.parts.hider) named.false++;
  hiders[c.parts.hider] = (hiders[c.parts.hider] || 0) + 1;
  const spots = c.clues.filter((q) => q.place.kind !== "person" && q.place.kind !== "under_floor").map((q) => q.place.where);
  assert.strictEqual(new Set(spots).size, spots.length, "two clues in one place");
  assert(!c.clues.some((q) => /[{}]/.test(q.text)), "a gap in a sentence was not filled");
  // What a phone gets never says which clue is false or who it clears.
  c.clues.forEach((q) => assert.deepStrictEqual(Object.keys(sb.kvClueForPlayer(c, q.id)).sort(), ["id", "sense", "text"]));
}
// No clue outside the reasons may give the answer away: how often does it name the hider?
for (const role of ["odd", "false"]) assert(named[role] / CASES < 0.35, `${role} names the hider in ${named[role]} of ${CASES}`);
const ms = (Date.now() - t0) / CASES;
assert.strictEqual(texts.size, CASES, "two players would read the same clues");
assert.strictEqual(Object.keys(hiders).length, 10);
assert(Math.min(...Object.values(hiders)) > CASES * 0.04, "someone is hardly ever the hider");
for (let k = 0; k < 5000; k++) { const r = sb.kvCheckCase(sb.kv1Build(sb.kvMix(k, N, 0, hash))) || "fair"; refused[r] = (refused[r] || 0) + 1; }
assert(refused.fair > 1000);

// Broken cases are refused for the right reason.
const good = () => JSON.parse(JSON.stringify(sb.kvNextCase((() => { let k = 0; return () => k++; })(), 0, hash, [])));
const breakIt = (f) => { const c = good(); f(c); return sb.kvCheckCase(c); };
const about = (c) => c.clues.filter((q) => q.fact && q.fact.who);
assert.strictEqual(breakIt(() => {}), "");
assert.strictEqual(breakIt((c) => { c.clues.pop(); }), "dials");
assert.strictEqual(breakIt((c) => { c.night[c.parts.hider].hands = "wrapped"; }), "hider_could");
assert.strictEqual(breakIt((c) => { const q = about(c)[0]; c.night[q.fact.who] = { ...c.night[c.parts.hider], at316: "somewhere, unseen" }; }), "true_clues");
assert.strictEqual(breakIt((c) => { const w = about(c)[0].fact.who; about(c).filter((q) => q.fact.who === w).forEach((q) => { q.fact = null; }); }), "one_answer");
assert.strictEqual(breakIt((c) => { about(c)[0].fact = null; }), "one_clue_lost");
assert.strictEqual(breakIt((c) => { c.clues.forEach((q) => { q.sense = "seen"; }); }), "two_senses");
assert.strictEqual(breakIt((c) => { c.clues.forEach((q) => { q.breaksLieOf = null; }); }), "lie_caught");
assert.strictEqual(breakIt((c) => { c.clues.forEach((q) => { q.carried = false; }); }), "carried");
// The hole found in the hand-written case: a left hand that clears three right-handed people at once.
assert.strictEqual(breakIt((c) => {
  const h = c.parts.hider; c.night[h].hand = "left"; c.suspects.forEach((w) => { if (w !== h) c.night[w].hand = "right"; });
  c.clues.filter((q) => q.fact && q.fact.kind === "hider_hand").forEach((q) => { q.fact.value = "left"; });
  if (!c.clues.some((q) => q.fact && q.fact.kind === "hider_hand")) c.clues[0].fact = { kind: "hider_hand", value: "left" };
}), "too_strong");

// Accusing.
const c = good(), ids = c.clues.map((q) => q.id), clears = (id) => c.suspects.find((w) => sb.kvRulesOut(c, c.clues.find((q) => q.id === id), w));
const a = ids.find(clears), same = ids.find((x) => x !== a && clears(x) === clears(a)), other = ids.find((x) => clears(x) && clears(x) !== clears(a));
assert.strictEqual(sb.kvAccuse(c, c.parts.hider, [a, other], ids), "right");
assert.strictEqual(sb.kvAccuse(c, c.parts.hider, [a, same], ids), "weak_proof");
assert.strictEqual(sb.kvAccuse(c, c.parts.hider, [a, other], [a]), "weak_proof", "a proof you don't hold");
assert.strictEqual(sb.kvAccuse(c, c.parts.hider, ids, ids) === "right" && clears("c0") === undefined, false, "only two proofs count");
const third = c.suspects.find((w) => w !== c.parts.hider && w !== clears(a) && w !== clears(other));
assert.strictEqual(sb.kvAccuse(c, third, [a, other], ids), "wrong_person");
// Guessing without proof tells nothing: everybody gets the same answer.
for (const w of c.suspects) for (const x of [[], [a], [a, same], ["c7", "c8"], ["nope", a]]) assert.strictEqual(sb.kvAccuse(c, w, x, ids), "weak_proof");

console.log(`kv case factory: ${N.toLocaleString("en")} numbers, ${CASES} cases built and proven, ${ms.toFixed(2)} ms each, numbers used ${counter}`);
console.log("the odd habit names the hider in", (100 * named.odd / CASES).toFixed(0) + "% of cases (25% is chance)");
console.log("5,000 raw numbers:", JSON.stringify(refused));
console.log("one case:\n" + c.clues.map((q) => `  ${q.role} (${q.sense}) ${q.text} — ${q.place.where}${q.carried ? " [in a stranger's coat]" : ""}`).join("\n") + `\n  answer: ${c.parts.hider}, who ${c.parts.motive}`);
