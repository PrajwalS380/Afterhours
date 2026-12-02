// Clue rules shared by the mystery builder (SYS-M1) and the solvability checker (SYS-M2). Pure functions.
//
// A rule is {slot, op, values, if?}:
//   op "eq" / "in":       the slot's answer is one of `values`
//   op "neq" / "notin":   the slot's answer is none of `values`
//   if {slot, op, values}: the rule only applies when this condition holds (otherwise it is true by itself),
//                          e.g. "the key fits a Pier 4 lock" → WHERE in [pier_4] if HOW in [copied_key].
// A clue holds one to three rules (all must hold). Red herrings hold none: they are true but say nothing about the
// answer, and the checker ignores them. Rules never leave the server.

interface MysCond {
  slot: string;
  op: string;                       // "eq" | "neq" | "in" | "notin"
  values: string[];
}

interface MysRule extends MysCond {
  if?: MysCond;
}

interface MysClue {
  clueId: string;
  kind: string;                     // the object in the world: document, phone, key, footage, witness
  spawnTag: string;                 // where the match server may place it (SYS-M3), e.g. "office_desk"
  herring: boolean;
  rules: MysRule[];
  text: { [lang: string]: string }; // en, hi, hinglish
}

interface MysSlotShape {
  id: string;
  candidates: { id: string }[];
}

const MYS_OPS = ["eq", "neq", "in", "notin"];

function mysCondHolds(c: MysCond, combo: { [slot: string]: string }): boolean {
  const inside = c.values.indexOf(combo[c.slot]) >= 0;
  return c.op === "eq" || c.op === "in" ? inside : !inside;
}

function mysRuleHolds(r: MysRule, combo: { [slot: string]: string }): boolean {
  if (r.if && !mysCondHolds(r.if, combo)) {
    return true;
  }
  return mysCondHolds(r, combo);
}

function mysClueHolds(c: MysClue, combo: { [slot: string]: string }): boolean {
  if (c.herring) {
    return true;
  }
  for (let i = 0; i < c.rules.length; i++) {
    if (!mysRuleHolds(c.rules[i], combo)) {
      return false;
    }
  }
  return true;
}

// Every possible answer, numbered 0 … size-1 (mixed radix over the slots, first slot changes slowest).
function mysSpaceSize(slots: MysSlotShape[]): number {
  let n = 1;
  for (let i = 0; i < slots.length; i++) {
    n *= slots[i].candidates.length;
  }
  return n;
}

function mysCombo(slots: MysSlotShape[], index: number): { [slot: string]: string } {
  const out: { [slot: string]: string } = {};
  let rest = index;
  for (let i = slots.length - 1; i >= 0; i--) {
    const n = slots[i].candidates.length;
    out[slots[i].id] = slots[i].candidates[rest % n].id;
    rest = Math.floor(rest / n);
  }
  return out;
}

// All answers as objects (at most 10,000: templates bigger than that are rejected).
function mysAllCombos(slots: MysSlotShape[]): { [slot: string]: string }[] {
  const size = mysSpaceSize(slots);
  const out: { [slot: string]: string }[] = [];
  for (let i = 0; i < size; i++) {
    out.push(mysCombo(slots, i));
  }
  return out;
}

// Bit sets over the answers: bit i is set when answer i is still possible. 32 answers per number.
function mysMask(combos: { [slot: string]: string }[], clue: MysClue): number[] {
  const words: number[] = [];
  for (let w = 0; w < Math.ceil(combos.length / 32); w++) {
    words.push(0);
  }
  for (let i = 0; i < combos.length; i++) {
    if (mysClueHolds(clue, combos[i])) {
      words[i >>> 5] |= 1 << (i & 31);
    }
  }
  return words;
}

function mysFull(size: number): number[] {
  const words: number[] = [];
  for (let w = 0; w < Math.ceil(size / 32); w++) {
    const left = size - w * 32;
    words.push(left >= 32 ? -1 : (1 << left) - 1);
  }
  return words;
}

function mysAnd(a: number[], b: number[]): number[] {
  const out: number[] = [];
  for (let i = 0; i < a.length; i++) {
    out.push(a[i] & b[i]);
  }
  return out;
}

function mysCount(bits: number[]): number {
  let n = 0;
  for (let i = 0; i < bits.length; i++) {
    let v = bits[i];
    v = v - ((v >>> 1) & 0x55555555);
    v = (v & 0x33333333) + ((v >>> 2) & 0x33333333);
    n += (Math.imul((v + (v >>> 4)) & 0x0f0f0f0f, 0x01010101) >>> 24);
  }
  return n;
}

// How many answers survive the clues at `picked` (indexes into masks).
function mysSurvive(size: number, masks: number[][], picked: number[]): number {
  let bits = mysFull(size);
  for (let i = 0; i < picked.length; i++) {
    bits = mysAnd(bits, masks[picked[i]]);
  }
  return mysCount(bits);
}

// The answer numbers that survive (for tests and the checker's "which answers are left").
function mysSurvivorIndexes(size: number, masks: number[][], picked: number[]): number[] {
  let bits = mysFull(size);
  for (let i = 0; i < picked.length; i++) {
    bits = mysAnd(bits, masks[picked[i]]);
  }
  const out: number[] = [];
  for (let i = 0; i < size; i++) {
    if (bits[i >>> 5] & (1 << (i & 31))) {
      out.push(i);
    }
  }
  return out;
}

// Every subset of {0 … n-1} with exactly k members (n is small: a case has at most 8 real clues).
function mysSubsets(n: number, k: number): number[][] {
  const out: number[][] = [];
  const walk = function (start: number, acc: number[]) {
    if (acc.length === k) {
      out.push(acc.slice());
      return;
    }
    for (let i = start; i < n; i++) {
      acc.push(i);
      walk(i + 1, acc);
      acc.pop();
    }
  };
  walk(0, []);
  return out;
}

// Answers left, summed over every group of exactly k clues, and the number of groups (prefix-sharing, as below).
function mysGroupSurviveSum(size: number, masks: number[][], k: number): { sum: number; groups: number } {
  const words = Math.ceil(size / 32);
  const n = masks.length;
  const stack: number[][] = [];
  for (let d = 0; d <= k; d++) {
    stack.push(mysFull(size));                      // packed number arrays (holey ones are much slower)
  }
  let sum = 0;
  let groups = 0;
  const walk = function (start: number, depth: number): void {
    if (depth === k) {
      sum += mysCount(stack[depth]);
      groups++;
      return;
    }
    const a = stack[depth];
    const b = stack[depth + 1];
    for (let i = start; i <= n - (k - depth); i++) {
      const m = masks[i];
      for (let w = 0; w < words; w++) {
        b[w] = a[w] & m[w];
      }
      walk(i + 1, depth + 1);
    }
  };
  if (k <= n) {
    walk(0, 0);
  }
  return { sum: sum, groups: groups };
}

// Does ANY group of exactly k clues leave exactly one answer? Depth-first over the groups in order, sharing the AND of
// each prefix, so a group of k costs one AND instead of k (SYS-W13: seasons have 16+ clues). Same answer as testing
// every mysSubsets(n, k) group with mysSurvive.
function mysGroupSolves(size: number, masks: number[][], k: number): boolean {
  const words = Math.ceil(size / 32);
  const n = masks.length;
  const stack: number[][] = [];
  for (let d = 0; d <= k; d++) {
    stack.push(mysFull(size));                      // packed number arrays (holey ones are much slower)
  }
  const walk = function (start: number, depth: number): boolean {
    if (depth === k) {
      return mysExactlyOne(stack[depth]);
    }
    const a = stack[depth];
    const b = stack[depth + 1];
    for (let i = start; i <= n - (k - depth); i++) {
      const m = masks[i];
      for (let w = 0; w < words; w++) {
        b[w] = a[w] & m[w];
      }
      if (walk(i + 1, depth + 1)) {
        return true;
      }
    }
    return false;
  };
  return k <= n && walk(0, 0);
}

// Exactly one bit set? Stops at the first sign of two (most groups leave many answers).
function mysExactlyOne(bits: number[]): boolean {
  let seen = false;
  for (let i = 0; i < bits.length; i++) {
    const v = bits[i];
    if (v !== 0) {
      if (seen || (v & (v - 1)) !== 0) {
        return false;
      }
      seen = true;
    }
  }
  return seen;
}
