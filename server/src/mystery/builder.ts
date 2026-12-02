// Mystery builder (SYS-M1): a case template + a seed → one true answer and a clue set. Decision D-51.
// Pure functions: no Nakama calls, no clock, no Math.random, so the same template and seed always give the same
// case, in Node tests and in Nakama.
//
//   mysBuildCase(templateId, seed, check?) → {ok, problem, tries, case}
//     case = {templateId, templateVersion, seed, subSeed, truth: {WHO: "rafiq", …}, clues: [MysClue]}
//
// How it works:
//   1. The truth: one candidate per slot, picked from the seed alone (so retries never change it and every candidate
//      is the truth equally often).
//   2. Clues: `realClues` true facts, each with 1–3 rules ("it was Rafiq or Dev"; "the time was not 9 PM"; "if the
//      way in was a copied key, then it happened at the customs shed"), built so that: all of them leave exactly one
//      answer; any one can be lost and the rest still do; fewer than `minClues` never do (see mysTryRules). Lists are
//      always in the template's order, so the order never hints at the answer.
//   3. 0–`maxHerrings` red herrings: true facts that name no candidate and carry no rules.
//   4. Every clue gets a kind (the object it is found in), a spawn tag and player text in en/hi/hinglish.
//   5. The solvability checker (SYS-M2, checker.ts) must accept the case with all four rules; otherwise the next
//      sub-seed is tried (max 50). If all 50 fail, the template is flagged broken and nothing is served.
// The truth and the rules never leave the server: clients get only mysPublicClue() (public.ts).

interface MysCase {
  templateId: string;
  templateVersion: number;
  seed: number;
  subSeed: number;
  truth: { [slot: string]: string };
  clues: MysClue[];
}

interface MysBuildResult {
  ok: boolean;
  problem: string;
  tries: number;
  case: MysCase | null;
  difficulty: number;                // from the solvability checker (SYS-M2)
  leftBefore: number;                // answers left one clue short of minClues (SYS-M2; Case File bands, SYS-M7)
}

const MYS_MAX_SUBSEEDS = 50;

const MYS_GLUE: { [lang: string]: { or: string; comma: string; cond: string; stop: string; caps: boolean } } = {
  en: { or: " or ", comma: ", ", cond: "if {c}, then {t}", stop: ".", caps: true },
  hi: { or: " या ", comma: ", ", cond: "अगर {c}, तो {t}", stop: "।", caps: false },
  hinglish: { or: " ya ", comma: ", ", cond: "agar {c}, toh {t}", stop: ".", caps: true },
};

function mysList(lang: string, names: string[]): string {
  const g = MYS_GLUE[lang];
  if (names.length === 1) {
    return names[0];
  }
  return names.slice(0, -1).join(g.comma) + g.or + names[names.length - 1];
}

function mysSlotOf(t: MysTemplate, id: string): MysSlot {
  for (let i = 0; i < t.slots.length; i++) {
    if (t.slots[i].id === id) {
      return t.slots[i];
    }
  }
  throw new Error("unknown slot " + id);
}

function mysClause(t: MysTemplate, c: MysCond, lang: string): string {
  const s = mysSlotOf(t, c.slot);
  const names = s.candidates.filter(function (x) { return c.values.indexOf(x.id) >= 0; })
    .map(function (x) { return (x.name as any)[lang] as string; });
  const pattern = c.op === "eq" || c.op === "in" ? s.clause.in : s.clause.notin;
  return (pattern as any)[lang].replace("{list}", mysList(lang, names));
}

function mysSentence(lang: string, text: string): string {
  const g = MYS_GLUE[lang];
  return (g.caps ? text.charAt(0).toUpperCase() + text.substring(1) : text) + g.stop;
}

// The player text of a clue in one language, written only from its rules (so the text says exactly what the rules do).
function mysClueText(t: MysTemplate, kind: MysKind, rules: MysRule[], lang: string): string {
  const parts: string[] = [(kind.lead as any)[lang]];
  for (let i = 0; i < rules.length; i++) {
    const r = rules[i];
    const main = mysClause(t, r, lang);
    parts.push(mysSentence(lang, r.if ? MYS_GLUE[lang].cond.replace("{c}", mysClause(t, r.if, lang)).replace("{t}", main) : main));
  }
  return parts.join(" ");
}

// Candidate ids of a slot in template order, for the picked positions.
function mysIdsAt(s: MysSlot, picked: number[]): string[] {
  const sorted = picked.slice().sort(function (a, b) { return a - b; });
  return sorted.map(function (i) { return s.candidates[i].id; });
}

// k distinct positions out of n, optionally always including `must` (or never including `never`).
function mysChoose(rng: () => number, n: number, k: number, must: number, never: number): number[] {
  const out: number[] = must >= 0 ? [must] : [];
  const rest: number[] = [];
  for (let i = 0; i < n; i++) {
    if (i !== must && i !== never) {
      rest.push(i);
    }
  }
  return out.concat(mysShuffle(rng, rest).slice(0, k - out.length));
}

// A true condition-free rule about slot s: "in" a list holding the truth (2 … n-1 names) or "notin" a list without
// it (1 … n-2 names). Never a single "eq": that would hand over the slot.
function mysTrueRule(rng: () => number, s: MysSlot, truthPos: number): MysRule {
  const n = s.candidates.length;
  if (rng() < 0.55) {
    return { slot: s.id, op: "in", values: mysIdsAt(s, mysChoose(rng, n, 2 + mysPick(rng, n - 2), truthPos, -1)) };
  }
  return { slot: s.id, op: "notin", values: mysIdsAt(s, mysChoose(rng, n, 1 + mysPick(rng, n - 2), -1, truthPos)) };
}

// Score of a pick of clues (lower is better, 0 = all targets met): exactly one answer left even without any one clue,
// and never one answer from fewer than minClues clues.
function mysPickScore(size: number, masks: number[][], pick: number[], minClues: number): number {
  let score = 0;
  const k = pick.length;
  const leaveOneOut = mysSubsets(k, k - 1);
  for (let i = 0; i < leaveOneOut.length; i++) {
    score += mysSurvive(size, masks, leaveOneOut[i].map(function (j) { return pick[j]; })) - 1;
  }
  for (let m = 1; m < minClues; m++) {
    const small = mysSubsets(k, m);
    for (let i = 0; i < small.length; i++) {
      if (mysSurvive(size, masks, small[i].map(function (j) { return pick[j]; })) <= 1) {
        score += 1000;
      }
    }
  }
  return score;
}

// One try with one sub-seed: the real clues' rules, or null if this try didn't meet every target.
// Construction: every wrong candidate of every slot is ruled out by exactly two clues. Then any one clue can be lost
// and the rest still rule everything out (R4), and for every small group of clues some wrong candidate is ruled out
// only by clues outside it, so fewer than minClues clues never leave one answer (R3). Each clue talks about at most
// three slots, so it stays a short fact. The pick is then scored exactly; anything short of perfect is thrown away.
function mysTryRules(rng: () => number, t: MysTemplate, truth: { [slot: string]: string },
  combos: { [slot: string]: string }[]): MysRule[][] | null {
  const k = t.realClues;
  const clueIds: number[] = [];
  for (let i = 0; i < k; i++) {
    clueIds.push(i);
  }
  for (let attempt = 0; attempt < 60; attempt++) {
    const elim: { [slot: string]: string[] }[] = clueIds.map(function () { return {}; });
    const touches = clueIds.map(function () { return 0; });
    let fits = true;
    for (let si = 0; si < t.slots.length && fits; si++) {
      const s = t.slots[si];
      const wrong = mysShuffle(rng, s.candidates.filter(function (c) { return c.id !== truth[s.id]; }).map(function (c) { return c.id; }));
      // The clues that talk about this slot: 3 when the slot has 3+ wrong candidates (more variety), else 2.
      const free = mysShuffle(rng, clueIds.filter(function (c) { return touches[c] < 3; }));
      const want = Math.min(wrong.length >= 3 ? 3 : 2, free.length);
      if (want < 2) {
        fits = false;
        break;
      }
      const set = free.slice(0, want);
      set.forEach(function (c) { touches[c]++; });
      const pairs = mysShuffle(rng, mysSubsets(want, 2).map(function (p) { return [set[p[0]], set[p[1]]]; }));
      for (let w = 0; w < wrong.length; w++) {
        const pair = w < pairs.length ? pairs[w] : pairs[mysPick(rng, pairs.length)];
        for (let j = 0; j < 2; j++) {
          const list = elim[pair[j]][s.id] || [];
          list.push(wrong[w]);
          elim[pair[j]][s.id] = list;
        }
      }
    }
    if (!fits) {
      continue;
    }
    const rules: MysRule[][] = elim.map(function (e) {
      return t.slots.filter(function (s) { return e[s.id] !== undefined; }).map(function (s) {
        const out = e[s.id];
        const keep = s.candidates.map(function (c) { return c.id; }).filter(function (id) { return out.indexOf(id) < 0; });
        // Say it the short way: "it was A or B" when that list is shorter, "it was not C" otherwise (never one name
        // in an "it was" list).
        const pos = function (ids: string[]) {
          return s.candidates.map(function (c, i) { return ids.indexOf(c.id) >= 0 ? i : -1; }).filter(function (i) { return i >= 0; });
        };
        if (keep.length >= 2 && keep.length < out.length) {
          return { slot: s.id, op: "in", values: mysIdsAt(s, pos(keep)) };
        }
        return { slot: s.id, op: "notin", values: mysIdsAt(s, pos(out)) };
      });
    });
    const shell = function (r: MysRule[]): MysClue { return { clueId: "", kind: "", spawnTag: "", herring: false, rules: r, text: {} }; };
    let masks = rules.map(function (r) { return mysMask(combos, shell(r)); });
    if (mysPickScore(combos.length, masks, clueIds, t.minClues) !== 0) {
      continue;
    }
    // Sometimes add a link ("if the way in was a copied key, then it happened at the customs shed or the net
    // market") to a clue with room for it, and keep it only if every target still holds.
    if (rng() < 0.6) {
      const c = mysPick(rng, k);
      const used = rules[c].map(function (r) { return r.slot; });
      const thenSlots = t.slots.filter(function (s) { return used.indexOf(s.id) < 0; });
      if (rules[c].length < 3 && thenSlots.length > 0) {
        const b = thenSlots[mysPick(rng, thenSlots.length)];
        const others = t.slots.filter(function (s) { return s.id !== b.id; });
        const a = others[mysPick(rng, others.length)];
        const aPos = a.candidates.map(function (x) { return x.id; }).indexOf(truth[a.id]);
        const cond: MysCond = { slot: a.id, op: "in", values: mysIdsAt(a, mysChoose(rng, a.candidates.length, 1 + mysPick(rng, a.candidates.length - 2), aPos, -1)) };
        const then = mysTrueRule(rng, b, b.candidates.map(function (x) { return x.id; }).indexOf(truth[b.id]));
        const tried = rules[c].concat([{ slot: then.slot, op: then.op, values: then.values, if: cond }]);
        const next = masks.slice();
        next[c] = mysMask(combos, shell(tried));
        if (mysPickScore(combos.length, next, clueIds, t.minClues) === 0) {
          rules[c] = tried;
          masks = next;
        }
      }
    }
    return rules;
  }
  return null;
}

function mysBuildCase(templateId: string, seed: number, check?: (t: MysTemplate, c: MysCase) => MysCheck): MysBuildResult {
  const t = mysTemplateById(templateId);
  if (!t) {
    return { ok: false, problem: "unknown template", tries: 0, case: null, difficulty: 0, leftBefore: 0 };
  }
  const problems = mysValidateTemplate(t);
  if (problems.length > 0) {
    return { ok: false, problem: "template broken: " + problems.join("; "), tries: 0, case: null, difficulty: 0, leftBefore: 0 };
  }
  // Every case is checked with all four rules (R4 on), so any case can be used in a Clue Hunt.
  const accept = check || function (tt: MysTemplate, cc: MysCase) { return mysCheckCase(tt, cc, { clueHunt: true }); };
  const s0 = seed >>> 0;
  const truthRng = mysRng(mysHash("truth|" + t.id + "|" + s0));
  const truth: { [slot: string]: string } = {};
  for (let i = 0; i < t.slots.length; i++) {
    truth[t.slots[i].id] = t.slots[i].candidates[mysPick(truthRng, t.slots[i].candidates.length)].id;
  }
  const combos = mysAllCombos(t.slots);
  for (let sub = 0; sub < MYS_MAX_SUBSEEDS; sub++) {
    const rng = mysRng(mysHash("clues|" + t.id + "|" + s0 + "|" + sub));
    const real = mysTryRules(rng, t, truth, combos);
    if (!real) {
      continue;
    }
    const kinds = mysShuffle(rng, t.kinds);
    const clues: MysClue[] = [];
    for (let i = 0; i < real.length; i++) {
      const kind = kinds[i % kinds.length];
      const text: { [lang: string]: string } = {};
      for (let l = 0; l < MYS_LANGS.length; l++) {
        text[MYS_LANGS[l]] = mysClueText(t, kind, real[i], MYS_LANGS[l]);
      }
      clues.push({ clueId: "", kind: kind.id, spawnTag: kind.spawnTags[mysPick(rng, kind.spawnTags.length)], herring: false,
        rules: real[i], text: text });
    }
    const herrings = mysShuffle(rng, t.herrings).slice(0, mysPick(rng, t.maxHerrings + 1));
    for (let i = 0; i < herrings.length; i++) {
      const kind = t.kinds.filter(function (x) { return x.id === herrings[i].kind; })[0];
      const text: { [lang: string]: string } = {};
      for (let l = 0; l < MYS_LANGS.length; l++) {
        text[MYS_LANGS[l]] = (kind.lead as any)[MYS_LANGS[l]] + " " + (herrings[i].text as any)[MYS_LANGS[l]];
      }
      clues.push({ clueId: "", kind: kind.id, spawnTag: kind.spawnTags[mysPick(rng, kind.spawnTags.length)], herring: true,
        rules: [], text: text });
    }
    const shuffled = mysShuffle(rng, clues);
    for (let i = 0; i < shuffled.length; i++) {
      shuffled[i].clueId = "c" + (i + 1);
    }
    const built: MysCase = { templateId: t.id, templateVersion: t.version, seed: s0, subSeed: sub, truth: truth, clues: shuffled };
    const verdict = accept(t, built);
    if (verdict.ok) {
      return { ok: true, problem: "", tries: sub + 1, case: built, difficulty: verdict.difficulty, leftBefore: verdict.leftBefore };
    }
  }
  return { ok: false, problem: "no solvable case in " + MYS_MAX_SUBSEEDS + " sub-seeds", tries: MYS_MAX_SUBSEEDS, case: null, difficulty: 0, leftBefore: 0 };
}
