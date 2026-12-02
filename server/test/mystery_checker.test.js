// SYS-M2: the solvability checker. Every case has exactly one answer and can really be solved (D-51).
// AC1 1,000+ seeds × 3 templates pass, AC2 hand-made broken cases fail with the right rule, AC3 R4 for Clue Hunt
// cases, AC4 difficulty table in the CI log, AC5 timing. Also: herrings ignored, rebuilds, hot-fixed clues.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sb = {};
vm.createContext(sb);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sb);
const plain = (x) => (x === undefined ? x : JSON.parse(JSON.stringify(x)));
const IDS = ["mehra_ledger", "pier4_breakin", "stopped_clock"];
const SEEDS = 1000;

const t = plain(sb.mysTemplateById("mehra_ledger"));
const truth = { WHO: "rafiq", WHERE: "harbour_office", WHEN: "t21", HOW: "picked_lock" };
const others = (slot, keep) => t.slots.find((s) => s.id === slot).candidates.map((c) => c.id).filter((id) => id !== keep);
const pin = (slot, id) => ({ slot, op: "notin", values: others(slot, id) });   // "it was none of the others"
const clue = (n, rules, herring = false) => ({ clueId: "c" + n, kind: "document", spawnTag: "office_desk", herring, rules, text: { en: "x", hi: "x", hinglish: "x" } });
const kase = (clues, tr = truth) => ({ templateId: t.id, templateVersion: 1, seed: 1, subSeed: 0, truth: tr, clues });
const check = (c, opts) => plain(sb.mysCheckCase(t, c, opts));

// ---- AC2: hand-made broken cases are rejected with the correct rule.
// A fair case: each wrong candidate ruled out by two clues (the builder's construction), by hand.
// Every wrong candidate is ruled out by two clues, and for each pair of clues some candidate is ruled out only by
// the other two (so no pair is enough).
const fair = kase([
  clue(1, [{ slot: "WHO", op: "notin", values: ["salma", "joseph", "dev"] }, { slot: "WHERE", op: "notin", values: ["customs_shed", "ferry_ramp"] }]),
  clue(2, [{ slot: "WHO", op: "notin", values: ["salma", "kiran", "dev"] }, { slot: "WHERE", op: "notin", values: ["net_market", "ferry_ramp"] },
    { slot: "WHEN", op: "notin", values: ["t23", "t00", "t02"] }]),
  clue(3, [{ slot: "WHO", op: "notin", values: ["joseph", "kiran"] }, { slot: "WHEN", op: "notin", values: ["t22", "t23", "t01"] }, pin("HOW", "picked_lock")]),
  clue(4, [{ slot: "WHERE", op: "notin", values: ["customs_shed", "net_market"] }, { slot: "WHEN", op: "notin", values: ["t22", "t00", "t01", "t02"] }, pin("HOW", "picked_lock")]),
]);
let r = check(fair);
assert.ok(r.ok, "hand-made fair case passes: " + JSON.stringify(r));
assert.strictEqual(r.difficulty, 3, "any 3 of the 4 clues solve it");
assert.strictEqual(r.failedRule, "");

// Two answers: HOW is never settled.
r = check(kase([clue(1, [pin("WHO", "rafiq")]), clue(2, [pin("WHERE", "harbour_office")]), clue(3, [pin("WHEN", "t21")]),
  clue(4, [{ slot: "HOW", op: "notin", values: ["copied_key"] }])]));
assert.deepStrictEqual([r.ok, r.failedRule, r.answers], [false, "R1", 2], "two answers → R1");
// No answer: one clue contradicts the others.
r = check(kase([clue(1, [pin("WHO", "rafiq")]), clue(2, [{ slot: "WHO", op: "notin", values: ["rafiq"] }]), clue(3, [pin("WHEN", "t21")]), clue(4, [pin("HOW", "picked_lock")])]));
assert.deepStrictEqual([r.ok, r.failedRule, r.answers], [false, "R1", 0], "no answer → R1");
// One answer, but not the truth (a false clue).
r = check(kase(fair.clues, { ...truth, WHO: "dev" }));
assert.deepStrictEqual([r.ok, r.failedRule], [false, "R1"], "answer isn't the truth → R1");
// Giveaway: one clue alone settles everything.
r = check(kase([clue(1, [pin("WHO", "rafiq"), pin("WHERE", "harbour_office"), pin("WHEN", "t21"), pin("HOW", "picked_lock")])].concat(fair.clues.slice(1).map((c, i) => clue(i + 2, c.rules)))));
assert.deepStrictEqual([r.ok, r.failedRule], [false, "R2"], "giveaway clue → R2");
// Too easy: two clues are enough.
r = check(kase([clue(1, [pin("WHO", "rafiq"), pin("WHERE", "harbour_office")]), clue(2, [pin("WHEN", "t21"), pin("HOW", "picked_lock")]),
  clue(3, [{ slot: "WHO", op: "notin", values: ["dev"] }]), clue(4, [{ slot: "WHEN", op: "notin", values: ["t02"] }])]));
assert.deepStrictEqual([r.ok, r.failedRule], [false, "R3"], "too easy → R3");
// Too few clues for minClues (each one needed, but only 2 exist).
r = check(kase([clue(1, [pin("WHO", "rafiq"), pin("WHERE", "harbour_office")]), clue(2, [pin("WHEN", "t21"), pin("HOW", "picked_lock")])]));
assert.deepStrictEqual([r.ok, r.failedRule], [false, "R3"], "fewer clues than minClues → R3");
// Not survivable: every clue is needed (one slot each).
const brittle = kase([clue(1, [pin("WHO", "rafiq")]), clue(2, [pin("WHERE", "harbour_office")]), clue(3, [pin("WHEN", "t21")]), clue(4, [pin("HOW", "picked_lock")])]);
r = check(brittle);
assert.deepStrictEqual([r.ok, r.failedRule], [false, "R4"], "a clue that can't be lost → R4");
assert.ok(check(brittle, { clueHunt: false }).ok, "R4 applies only to Clue Hunt cases when asked");
assert.strictEqual(check(brittle, { clueHunt: false }).difficulty, 4, "all four needed in any order");

// Red herrings are ignored, even if (wrongly) given rules.
r = check(kase(fair.clues.concat([clue(9, [{ slot: "WHO", op: "notin", values: ["rafiq"] }], true)])));
assert.ok(r.ok, "herrings are ignored by the checker");
// "if" rules are evaluated per answer, so a circle of links can't loop.
r = check(kase(fair.clues.concat([
  clue(5, [{ slot: "WHO", op: "in", values: ["rafiq", "dev"], if: { slot: "HOW", op: "in", values: ["picked_lock"] } },
    { slot: "HOW", op: "in", values: ["picked_lock", "roof_hatch"], if: { slot: "WHO", op: "in", values: ["rafiq"] } }]),
])));
assert.ok(r.ok, "circular links are fine");
// Too big to check.
const huge = plain(t);
const ten = Array.from({ length: 12 }, (_, i) => ({ id: "p" + i, name: { en: "P" + i, hi: "P" + i, hinglish: "P" + i } }));
huge.slots.forEach((s) => { s.candidates = ten; });
assert.strictEqual(plain(sb.mysCheckCase(huge, kase([]))).failedRule, "size", "over 10,000 answers → refused");

// ---- AC1 + AC3: 1,000 seeds × 3 templates. Every served case passes all four rules; rebuilds stay within 50.
const table = [];
for (const id of IDS) {
  const tpl = sb.mysTemplateById(id);
  const diffs = [];
  const lefts = [];
  let rebuilt = 0;
  const times = [];
  const t0 = Date.now();
  for (let seed = 0; seed < SEEDS; seed++) {
    const b = plain(sb.mysBuildCase(id, seed));
    assert.ok(b.ok, `${id} seed ${seed} is served`);
    assert.ok(b.tries <= 50, "rebuilt within 50 sub-seeds");
    rebuilt += b.tries > 1 ? 1 : 0;
    const a = Date.now();
    const v = plain(sb.mysCheckCase(tpl, b.case, { clueHunt: true }));
    times.push(Date.now() - a);
    assert.ok(v.ok && v.answers === 1, `AC1 ${id} seed ${seed}: ${v.failedRule}`);
    assert.strictEqual(v.difficulty, b.difficulty, "the builder reports the checker's difficulty");
    diffs.push(v.difficulty);
    lefts.push(v.leftBefore);
    assert.ok(v.leftBefore >= 2, "one clue short of minClues always leaves 2+ answers");
  }
  const perCheck = (Date.now() - t0) / SEEDS;
  diffs.sort((x, y) => x - y);
  lefts.sort((x, y) => x - y);
  // AC5: a full check of a case up to 1,000 answers takes < 20 ms (p95, so one garbage-collection pause on a busy CI
  // machine doesn't fail the build).
  times.sort((x, y) => x - y);
  const p95 = times[Math.floor(times.length * 0.95)];
  assert.ok(p95 < 20, `AC5 ${id}: p95 check ${p95} ms`);
  table.push({ template: id, answers: diffs.length && sb.mysSpaceSize(tpl.slots), passed: SEEDS, rebuilt, min: diffs[0],
    median: diffs[Math.floor(diffs.length / 2)], max: diffs[diffs.length - 1], left: lefts[0] + " / " + lefts[Math.floor(lefts.length / 2)] + " / " + lefts[lefts.length - 1], msPerCase: perCheck.toFixed(2) });
}

// The builder rebuilds with the next sub-seed when the checker says no, keeping the truth; 50 refusals → not served.
{
  let calls = 0;
  const picky = sb.mysBuildCase("pier4_breakin", 5, (tt, cc) => { calls++; return calls < 4 ? { ok: false, failedRule: "R1", difficulty: 0, leftBefore: 0, answers: 2 } : sb.mysCheckCase(tt, cc); });
  assert.strictEqual(picky.tries, 4, "rebuilt with sub-seeds 1, 2, 3");
  assert.deepStrictEqual(plain(picky.case.truth), plain(sb.mysBuildCase("pier4_breakin", 5).case.truth), "a rebuild keeps the truth");
  assert.strictEqual(picky.case.subSeed, 3);
  const never = plain(sb.mysBuildCase("pier4_breakin", 5, () => ({ ok: false, failedRule: "R1", difficulty: 0, leftBefore: 0, answers: 2 })));
  assert.deepStrictEqual([never.ok, never.tries, never.case], [false, 50, null], "flagged broken after 50 sub-seeds");
}

// ---- AC5: larger templates (up to the 10,000-answer cap) still check in < 200 ms.
{
  const big = plain(sb.mysTemplateById("stopped_clock"));
  const ten = (p) => Array.from({ length: 10 }, (_, i) => ({ id: p + i, name: { en: p.toUpperCase() + i, hi: p + i, hinglish: p + i } }));
  big.slots.forEach((s) => { s.candidates = ten(s.id.toLowerCase()); });
  assert.deepStrictEqual(plain(sb.mysValidateTemplate(big)), [], "a 10,000-answer template is allowed");
  const bigTruth = { WHO: "who3", WHERE: "where7", WHEN: "when0", HOW: "how5" };
  const combos = sb.mysAllCombos(big.slots);
  let rules = null;
  for (let s = 1; !rules && s < 50; s++) {
    rules = sb.mysTryRules(sb.mysRng(s), big, bigTruth, combos);
  }
  assert.ok(rules, "the builder can make a case for a 10,000-answer template");
  const bigCase = { templateId: "big", templateVersion: 1, seed: 1, subSeed: 0, truth: bigTruth, clues: plain(rules).map((rr, i) => clue(i + 1, rr)) };
  const a = Date.now();
  const v = plain(sb.mysCheckCase(big, bigCase));
  const ms = Date.now() - a;
  assert.ok(v.ok, "big case passes: " + v.failedRule);
  assert.ok(ms < 200, "AC5 10,000 answers checked in " + ms + " ms (< 200 ms)");
  table.push({ template: "(synthetic 10×10×10×10)", answers: 10000, passed: 1, rebuilt: 0, min: v.difficulty, median: v.difficulty, max: v.difficulty, left: String(v.leftBefore), msPerCase: String(ms) });
}

// ---- Edge case "a clue was hot-fixed after launch": the fixed case is re-checked before it replaces the old one.
{
  const store = {};
  const key = (o) => o.collection + "/" + o.userId + "/" + o.key;
  let ids = 0;
  let ver = 0;
  const nk = {
    uuidv4: () => "00000000-0000-4000-8000-" + String(++ids).padStart(12, "0"),
    storageRead: (keys) => keys.filter((x) => store[key(x)]).map((x) => ({ ...x, version: store[key(x)].version, value: plain(store[key(x)].value) })),
    storageWrite: (objs) => {
      objs.forEach((o) => {
        const cur = store[key(o)];
        if (o.version === "*" && cur) throw new Error("version check failed");
        if (o.version && o.version !== "*" && (!cur || cur.version !== o.version)) throw new Error("version check failed");
      });
      objs.forEach((o) => { store[key(o)] = { ...plain(o), version: "v" + (++ver) }; });
    },
  };
  const logs = [];
  const logger = { info: (m) => logs.push(m), warn: (m) => logs.push(m), error: (m) => logs.push(m) };
  const made = sb.mysCaseCreate(nk, logger, "kalapur", 1, "mehra_ledger", "");
  assert.ok(logs.some((m) => /difficulty=[0-9.]+/.test(m)), "telemetry: difficulty logged");
  const live = plain(sb.mysCaseLoad(nk, made.caseId));
  // A text-only fix (typo) passes and is saved.
  const typo = plain(live.clues);
  typo[0].text.en = typo[0].text.en.replace(/\.$/, " .").replace(/ \.$/, ".");
  const ok = plain(sb.mysCaseFixClues(nk, logger, made.caseId, typo));
  assert.ok(ok.difficulty > 0);
  assert.strictEqual(plain(sb.mysCaseLoad(nk, made.caseId)).fixes, 1);
  // A fix that breaks the case (drops a rule so two answers remain) is refused; the old case stays.
  const bad = plain(live.clues);
  const real = bad.filter((c) => !c.herring);
  real.forEach((c) => { c.rules = c.rules.filter((rr) => rr.slot !== "HOW" && (!rr.if || rr.if.slot !== "HOW")); });
  assert.throws(() => sb.mysCaseFixClues(nk, logger, made.caseId, bad), /fix refused: R1/);
  assert.deepStrictEqual(plain(sb.mysCaseLoad(nk, made.caseId)).clues, typo, "old case kept");
  // A fix with unsafe text is refused.
  const rude = plain(live.clues);
  rude[0].text.en += " kutta";
  assert.throws(() => sb.mysCaseFixClues(nk, logger, made.caseId, rude), /fix refused: text safety/);
  // A fix can't add or remove clues.
  assert.throws(() => sb.mysCaseFixClues(nk, logger, made.caseId, live.clues.slice(1)), /same clues/);
  assert.throws(() => sb.mysCaseFixClues(nk, logger, "00000000-0000-4000-8000-999999999999", live.clues), /no such case/);
}

// ---- AC4: the difficulty table (average clues needed over every clue order), for tuning templates.
console.log("  template                  answers  passed  rebuilt  difficulty min/median/max  left with 2 clues min/median/max  ms/check");
for (const row of table) {
  console.log(`  ${row.template.padEnd(25)} ${String(row.answers).padStart(7)} ${String(row.passed).padStart(7)} ${String(row.rebuilt).padStart(8)}  ${(row.min + " / " + row.median + " / " + row.max).padStart(26)}  ${row.left.padStart(33)}  ${row.msPerCase.padStart(8)}`);
}
console.log(`mystery checker: ${SEEDS} seeds × ${IDS.length} templates pass R1–R4; broken cases rejected`);
