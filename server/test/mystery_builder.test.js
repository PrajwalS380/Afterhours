// SYS-M1: the mystery builder. A case template + a seed → one true answer and a clue set (D-51).
// Checks every acceptance criterion: determinism (AC1), spread of truths over 1,000 seeds (AC2), every case solvable
// with one answer and no giveaway (AC3, checked here by a separate brute-force solver), no false clue (AC4), the
// truth never in what leaves the server (AC5), the three Stage A templates (AC6), and build time (AC7). Also template
// validation, text safety and server-side storage.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");
// Values from the sandbox belong to another JS realm; compare them as plain data.
const plain = (x) => (x === undefined ? x : JSON.parse(JSON.stringify(x)));
const deepEq = assert.deepStrictEqual;
assert.deepStrictEqual = (a, b, m) => deepEq(plain(a), plain(b), m);

const code = fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8");
const load = () => { const sb = {}; vm.createContext(sb); vm.runInContext(code, sb); return sb; };
const sb = load();
const SEEDS = 1000;
const IDS = ["mehra_ledger", "pier4_breakin", "stopped_clock"];
const LANGS = ["en", "hi", "hinglish"];

// ---- An independent solver (plain loops, none of the builder's bit sets), used to check the builder's output.
const holds = (c, combo) => {
  const inside = c.values.includes(combo[c.slot]);
  return c.op === "eq" || c.op === "in" ? inside : !inside;
};
const ruleOk = (r, combo) => (r.if && !holds(r.if, combo)) || holds(r, combo);
const allCombos = (t) => t.slots.reduce((acc, s) => acc.flatMap((a) => s.candidates.map((c) => ({ ...a, [s.id]: c.id }))), [{}]);
const answersLeft = (combos, clues) => combos.filter((combo) => clues.every((c) => c.rules.every((r) => ruleOk(r, combo))));
const subsets = (list, k) => (k === 0 ? [[]] : list.flatMap((x, i) => subsets(list.slice(i + 1), k - 1).map((s) => [x, ...s])));

// ---- AC6: the three Stage A templates exist and are valid.
const templates = sb.mysTemplateList();
assert.deepStrictEqual(templates.map((t) => t.id).sort(), IDS.slice().sort(), "AC6: Mehra Ledger, Pier 4 Break-in, Stopped Clock");
for (const t of templates) {
  assert.deepStrictEqual(sb.mysValidateTemplate(t), [], t.id + " is valid");
}

// ---- Template validation rejects bad templates.
const copy = (x) => JSON.parse(JSON.stringify(x));
const base = sb.mysTemplateById("mehra_ledger");
const broken = (edit) => { const t = copy(base); edit(t); return sb.mysValidateTemplate(t); };
assert.ok(broken((t) => { t.slots[3].candidates.pop(); }).some((p) => p.includes("need 3-12 candidates")), "fewer than 3 candidates");
assert.ok(broken((t) => {
  t.slots[1].candidates = Array.from({ length: 12 }, (_, i) => ({ id: "p" + i, name: { en: "P" + i, hi: "P" + i, hinglish: "P" + i } }));
  for (const s of t.slots) s.candidates = t.slots[1].candidates.slice();
}).some((p) => p.includes("too many answers")), "more than 10,000 answers");
assert.ok(broken((t) => { t.herrings[0].text.en = "Rafiq left the kettle on."; }).some((p) => p.includes("names a candidate")), "herring names a suspect");
assert.ok(broken((t) => { delete t.slots[0].candidates[0].name.hi; }).some((p) => p.includes("missing hi")), "missing Hindi");
assert.ok(broken((t) => { t.slots[0].clause.in.en = "it was them"; }).some((p) => p.includes("no {list}")), "clause without {list}");
assert.ok(broken((t) => { t.realClues = t.minClues; }).some((p) => p.includes("clue counts")), "no spare clue for R4");
assert.ok(broken((t) => { t.slots[1].id = "WHO"; }).some((p) => p.includes("repeated slot")), "repeated slot");
assert.strictEqual(sb.mysBuildCase("no_such_case", 1).ok, false, "unknown template is not built");

// ---- Build 1,000 seeds × 3 templates once; reuse below.
const built = {};
let slowest = 0;
const started = Date.now();
for (const id of IDS) {
  built[id] = [];
  for (let seed = 0; seed < SEEDS; seed++) {
    const t0 = Date.now();
    const r = sb.mysBuildCase(id, seed);
    slowest = Math.max(slowest, Date.now() - t0);
    assert.ok(r.ok && r.case, id + " seed " + seed + " builds: " + r.problem);
    assert.ok(r.tries >= 1 && r.tries <= 50, "within 50 sub-seeds");
    built[id].push(r.case);
  }
}
const perCase = (Date.now() - started) / (SEEDS * IDS.length);

// ---- AC1: same template + seed → byte-identical output, also in a fresh runtime (no hidden state).
const fresh = load();
for (const id of IDS) {
  for (const seed of [0, 1, 7, 11, 999, 123456789, 4294967295]) {
    const a = JSON.stringify(sb.mysBuildCase(id, seed));
    assert.strictEqual(JSON.stringify(sb.mysBuildCase(id, seed)), a, "AC1 same run");
    assert.strictEqual(JSON.stringify(fresh.mysBuildCase(id, seed)), a, "AC1 fresh runtime");
  }
  for (let seed = 0; seed < 200; seed++) {
    assert.strictEqual(JSON.stringify(fresh.mysBuildCase(id, seed).case), JSON.stringify(built[id][seed]), "AC1 " + id + " " + seed);
  }
}

// ---- AC2: every candidate of every slot is the truth at least once, and never more than 2× its fair share.
for (const id of IDS) {
  const t = sb.mysTemplateById(id);
  for (const s of t.slots) {
    const fair = SEEDS / s.candidates.length;
    for (const c of s.candidates) {
      const n = built[id].filter((k) => k.truth[s.id] === c.id).length;
      assert.ok(n >= 1 && n <= 2 * fair, `AC2 ${id} ${s.id}=${c.id} is the truth ${n} times (fair ${fair})`);
    }
  }
  const distinct = new Set(built[id].map((k) => JSON.stringify(k.truth))).size;
  assert.ok(distinct > SEEDS / 4, "AC2 different seeds give different truths (" + distinct + " distinct)");
}

// ---- AC3 (builder side; SYS-M2 adds the checker module): one answer equal to the truth, no giveaway clue, at least
// minClues clues needed, and losing any one clue still leaves one answer.
const stats = {};
for (const id of IDS) {
  const t = sb.mysTemplateById(id);
  const combos = allCombos(t);
  const clueCounts = {};
  for (const k of built[id]) {
    const real = k.clues.filter((c) => !c.herring);
    assert.strictEqual(real.length, t.realClues);
    const left = answersLeft(combos, real);
    assert.strictEqual(left.length, 1, "R1 exactly one answer");
    assert.deepStrictEqual(left[0], k.truth, "R1 the answer is the truth");
    for (let m = 1; m < t.minClues; m++) {
      for (const few of subsets(real, m)) {
        assert.ok(answersLeft(combos, few).length > 1, "R2/R3 fewer than minClues clues never leave one answer");
      }
    }
    for (const rest of subsets(real, real.length - 1)) {
      assert.strictEqual(answersLeft(combos, rest).length, 1, "R4 any one clue can be lost");
    }
    clueCounts[k.clues.length] = (clueCounts[k.clues.length] || 0) + 1;
  }
  stats[id] = clueCounts;
}

// ---- AC4: no clue is false; herrings are true, carry no rules and name nobody; text is written from the rules.
for (const id of IDS) {
  const t = sb.mysTemplateById(id);
  const names = t.slots.flatMap((s) => s.candidates.flatMap((c) => LANGS.map((l) => c.name[l].toLowerCase())));
  for (const k of built[id]) {
    const herrings = k.clues.filter((c) => c.herring);
    assert.ok(herrings.length <= Math.min(2, t.maxHerrings), "0-2 red herrings");
    for (const c of k.clues) {
      assert.ok(/^c[0-9]+$/.test(c.clueId) && t.kinds.some((x) => x.id === c.kind && x.spawnTags.includes(c.spawnTag)), "kind + spawn tag");
      if (c.herring) {
        assert.deepStrictEqual(c.rules, [], "AC4 herring has no rules (the checker ignores it)");
        for (const l of LANGS) {
          const body = c.text[l].toLowerCase();
          assert.ok(!names.some((n) => body.includes(n)), "AC4 herring names no candidate: " + c.text[l]);
        }
        continue;
      }
      assert.ok(c.rules.length >= 1 && c.rules.length <= 3, "1-3 rules per clue");
      for (const r of c.rules) {
        assert.ok(ruleOk(r, k.truth), "AC4 every rule is true for the truth");
        assert.ok(!(r.op === "in" && r.values.length < 2) && r.op !== "eq", "never names the answer alone");
        const order = t.slots.find((s) => s.id === r.slot).candidates.map((x) => x.id);
        assert.deepStrictEqual(r.values, order.filter((x) => r.values.includes(x)), "lists in template order (no hint)");
      }
      const kind = t.kinds.find((x) => x.id === c.kind);
      for (const l of LANGS) {
        assert.strictEqual(c.text[l], sb.mysClueText(t, kind, c.rules, l), "AC4 text comes only from the rules");
        assert.ok(!c.text[l].includes("{"), "no unfilled pattern");
      }
    }
  }
}
// A clue whose rule were false would be caught: flip one rule and the checks above fail.
{
  const k = copy(built.mehra_ledger[0]);
  const c = k.clues.find((x) => !x.herring);
  c.rules[0].op = c.rules[0].op === "in" ? "notin" : "in";
  assert.ok(!c.rules.every((r) => ruleOk(r, k.truth)) || c.rules[0].if, "a false rule is detectable");
}

// ---- AC5: what leaves the server never holds the truth, the rules, the seed or which clues are herrings.
// Field names that would carry secrets, checked on every object at any depth, plus the seed number itself.
const FORBIDDEN = ["truth", "rules", "seed", "subSeed", "herring", "values", "op", "if", "templateVersion", "worldId", "caseNo"];
const keysOf = (x, out = []) => {
  if (x && typeof x === "object") {
    for (const [k, v] of Object.entries(x)) { out.push(k); keysOf(v, out); }
  }
  return out;
};
const scan = (label, payload, seed) => {
  for (const k of keysOf(plain(payload))) {
    assert.ok(!FORBIDDEN.includes(k), "AC5 " + label + " leaks field " + k);
  }
  if (seed !== undefined && seed > 99) {
    assert.ok(!JSON.stringify(payload).includes(String(seed)), "AC5 " + label + " leaks the seed");
  }
};
for (const id of IDS) {
  const t = sb.mysTemplateById(id);
  const sheets = new Set();
  const herringIds = new Set();
  for (const k of built[id]) {
    for (const l of LANGS.concat(["xx"])) {
      const sheet = sb.mysPublicCase(t, "case-1", l);
      scan("case", sheet, k.seed);
      sheets.add(JSON.stringify(sheet));
      for (const c of k.clues) {
        const pub = sb.mysPublicClue(c, l);
        assert.deepStrictEqual(Object.keys(pub), ["clueId", "kind", "text"]);
        scan("clue", pub, k.seed);
      }
    }
    const drops = sb.mysClueDrops(k);
    drops.forEach((d) => assert.deepStrictEqual(Object.keys(d), ["clueId", "kind", "spawnTag"]));
    scan("drops", drops, k.seed);
    k.clues.filter((c) => c.herring).forEach((c) => herringIds.add(c.clueId));
  }
  assert.strictEqual(sheets.size, LANGS.length, "AC5 the suspect sheet is the same for every seed (no order hint)");
  assert.ok(herringIds.size >= 3, "AC5 herrings sit at different clue ids, so ids don't give them away");
  assert.strictEqual(sb.mysPublicClue(built[id][0].clues[0], "xx").text, built[id][0].clues[0].text.en, "unknown language → English");
}

// ---- AC7: building one case takes < 50 ms (Node here; Nakama's runtime is slower, so the mean must stay far below).
assert.ok(perCase < 5, "AC7 mean build time " + perCase.toFixed(2) + " ms (< 5 ms in Node)");
assert.ok(slowest < 50, "AC7 slowest build " + slowest + " ms (< 50 ms)");

// ---- Text safety at build time: every player text passes the strict chat filter untouched.
for (const id of IDS) {
  const t = sb.mysTemplateById(id);
  for (let seed = 0; seed < 100; seed++) {
    assert.ok(sb.mysTextSafe(t, built[id][seed]), "text safe " + id + " " + seed);
  }
  const bad = copy(t);
  bad.title.en = "The kutta ledger";
  assert.strictEqual(sb.mysTextSafe(bad, built[id][0]), false, "an offensive word is caught");
  const phone = copy(built[id][0]);
  phone.clues[0].text.en += " Call 9876543210.";
  assert.strictEqual(sb.mysTextSafe(t, phone), false, "a phone number is caught");
}

// ---- Storage: built cases live on the server only, one per (World, case number), seeds unique per World.
{
  const store = {};
  const key = (o) => o.collection + "/" + o.userId + "/" + o.key;
  let ids = 0;
  const logs = [];
  const nk = {
    uuidv4: () => "00000000-0000-4000-8000-" + String(++ids).padStart(12, "0"),
    storageRead: (keys) => keys.filter((x) => store[key(x)]).map((x) => ({ ...x, value: JSON.parse(JSON.stringify(store[key(x)].value)) })),
    storageWrite: (objs) => {
      objs.forEach((o) => { if (o.version === "*" && store[key(o)]) throw new Error("version check failed"); });
      objs.forEach((o) => { store[key(o)] = JSON.parse(JSON.stringify(o)); });
    },
  };
  const logger = { info: (m) => logs.push(m), warn: (m) => logs.push(m), error: (m) => logs.push(m) };
  const a = sb.mysCaseCreate(nk, logger, "kalapur", 1, "mehra_ledger", "salt");
  const stored = Object.values(store).filter((o) => o.collection === "mystery_case");
  assert.strictEqual(stored.length, 1);
  assert.strictEqual(stored[0].permissionRead, 0, "no client read");
  assert.strictEqual(stored[0].permissionWrite, 0, "no client write");
  assert.strictEqual(stored[0].userId, "00000000-0000-0000-0000-000000000000", "owned by the system user");
  const loaded = sb.mysCaseLoad(nk, a.caseId);
  assert.strictEqual(loaded.caseId, a.caseId);
  assert.strictEqual(loaded.worldId, "kalapur");
  assert.strictEqual(loaded.templateVersion, 1, "the case keeps its template version");
  assert.deepStrictEqual(loaded.truth, sb.mysBuildCase("mehra_ledger", sb.mysSeedFor("kalapur", 1, "salt")).case.truth);
  assert.strictEqual(sb.mysCaseLoad(nk, "not-an-id"), null);
  assert.throws(() => sb.mysCaseCreate(nk, logger, "kalapur", 1, "mehra_ledger", "salt"), /already exists/, "one case per number");
  assert.throws(() => sb.mysCaseCreate(nk, logger, "Bad World!", 2, "mehra_ledger", "salt"), /bad world/);
  // Same case number in another World → a different seed.
  const b = sb.mysCaseCreate(nk, logger, "al_sahra", 1, "mehra_ledger", "salt");
  assert.notStrictEqual(sb.mysCaseLoad(nk, b.caseId).seed, loaded.seed, "seeds differ per World");
  assert.notStrictEqual(sb.mysSeedFor("kalapur", 1, "salt"), sb.mysSeedFor("kalapur", 1, ""), "the salt changes the seed");
  // A seed already used in this World → re-hashed, never reused.
  const clash = sb.mysSeedFor("kalapur", 2, "salt");
  store["mystery_case_index/00000000-0000-0000-0000-000000000000/w_kalapur_s_" + clash] = { value: { caseId: "x" } };
  const c = sb.mysCaseCreate(nk, logger, "kalapur", 2, "pier4_breakin", "salt");
  assert.notStrictEqual(sb.mysCaseLoad(nk, c.caseId).seed, clash, "seed collision is re-hashed");
  assert.throws(() => sb.mysCaseCreate(nk, logger, "kalapur", 3, "no_such_case", "salt"), /flagged broken/);
  assert.ok(logs.some((m) => m.includes("flagged broken")), "telemetry: broken template logged");
  assert.ok(logs.some((m) => m.includes("mystery case built template=mehra_ledger tries=")), "telemetry: cases built + tries");
  assert.ok(!logs.some((m) => m.includes("kalapur") || m.includes(a.caseId)), "no world or case ids in logs");
}

// The CI log shows how many clues cases have (real + red herrings), per template.
for (const id of IDS) {
  console.log("  " + id + ": clues per case " + JSON.stringify(stats[id]));
}
console.log(`mystery builder: ${SEEDS} seeds × ${IDS.length} templates OK (${perCase.toFixed(2)} ms/case, slowest ${slowest} ms)`);
