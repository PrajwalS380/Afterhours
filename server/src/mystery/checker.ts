// Solvability checker (SYS-M2): every case has exactly one answer and can really be solved. Decision D-51.
// Pure functions, no Nakama calls. Runs on EVERY case before anyone sees it (the builder calls it; a failing case is
// rebuilt with the next sub-seed).
//
//   mysCheckCase(template, case, opts?) → {ok, failedRule, difficulty, answers}
//     R1 One answer:      all real clues together leave exactly 1 answer, and it is the truth.
//     R2 No giveaway:     no single clue leaves 1 answer.
//     R3 Needs teamwork:  no group of fewer than `minClues` clues leaves 1 answer.
//     R4 Survivable loss: (Clue Hunt, on by default) without any ONE clue, the rest still leave exactly 1 answer.
//   failedRule is "" when ok, otherwise the first rule broken ("R1" … "R4"; "size" for a case too big to check).
//   difficulty: the average number of clues needed to reach one answer, over every order of the real clues
//   (all orders up to 7 clues; a fixed seeded sample of 720 orders above that).
//   leftBefore: the average number of answers still open with minClues − 1 clues. With 4 clues where any 3 solve
//   the case, difficulty is always 3, so this second number shows how close a near-solve gets (higher = harder).
// Red herrings are ignored: they carry no rules. Rules are evaluated per answer, so "if" rules can't loop.

interface MysCheck {
  ok: boolean;
  failedRule: string;
  difficulty: number;
  leftBefore: number;               // average answers still open with one clue fewer than minClues (tuning aid)
  answers: number;
}

function mysPermutations(n: number): number[][] {
  const out: number[][] = [];
  const walk = function (acc: number[], left: number[]) {
    if (left.length === 0) {
      out.push(acc);
      return;
    }
    for (let i = 0; i < left.length; i++) {
      walk(acc.concat([left[i]]), left.slice(0, i).concat(left.slice(i + 1)));
    }
  };
  walk([], (function () { const a: number[] = []; for (let i = 0; i < n; i++) { a.push(i); } return a; })());
  return out;
}

// Average clues needed over clue orders (lower = easier). A case that never reaches one answer scores its clue count + 1.
function mysDifficulty(size: number, masks: number[][]): number {
  const n = masks.length;
  let orders: number[][];
  if (n <= 7) {
    orders = mysPermutations(n);
  } else {
    const rng = mysRng(mysHash("difficulty|" + n));
    const base: number[] = [];
    for (let i = 0; i < n; i++) {
      base.push(i);
    }
    orders = [];
    for (let i = 0; i < 720; i++) {
      orders.push(mysShuffle(rng, base));
    }
  }
  let total = 0;
  for (let o = 0; o < orders.length; o++) {
    let bits = mysFull(size);
    let need = n + 1;
    for (let i = 0; i < n; i++) {
      bits = mysAnd(bits, masks[orders[o][i]]);
      if (mysCount(bits) === 1) {
        need = i + 1;
        break;
      }
    }
    total += need;
  }
  return Math.round((total / Math.max(orders.length, 1)) * 100) / 100;
}

function mysCheckCase(t: MysTemplate, c: MysCase, opts?: { clueHunt?: boolean }): MysCheck {
  const clueHunt = !opts || opts.clueHunt !== false;
  const size = mysSpaceSize(t.slots);
  if (size > MYS_MAX_COMBOS) {
    return { ok: false, failedRule: "size", difficulty: 0, leftBefore: 0, answers: 0 };
  }
  const combos = mysAllCombos(t.slots);
  const real = c.clues.filter(function (x) { return !x.herring; });
  const masks = real.map(function (x) { return mysMask(combos, x); });
  const all: number[] = [];
  for (let i = 0; i < real.length; i++) {
    all.push(i);
  }
  const fail = function (rule: string, answers: number): MysCheck {
    return { ok: false, failedRule: rule, difficulty: 0, leftBefore: 0, answers: answers };
  };
  // R1: exactly one answer, and it is the truth.
  const left = mysSurvivorIndexes(size, masks, all);
  if (left.length !== 1) {
    return fail("R1", left.length);
  }
  const answer = combos[left[0]];
  for (let i = 0; i < t.slots.length; i++) {
    if (answer[t.slots[i].id] !== c.truth[t.slots[i].id]) {
      return fail("R1", 1);
    }
  }
  // R2 and R3: the smallest groups first, stopping at the first group that already leaves one answer.
  for (let k = 1; k < Math.min(t.minClues, real.length + 1); k++) {
    const groups = mysSubsets(real.length, k);
    for (let g = 0; g < groups.length; g++) {
      if (mysSurvive(size, masks, groups[g]) === 1) {
        return fail(k === 1 ? "R2" : "R3", 1);
      }
    }
  }
  if (real.length < t.minClues) {
    return fail("R3", 1);
  }
  // R4: losing any one clue still leaves exactly one answer.
  if (clueHunt) {
    for (let i = 0; i < real.length; i++) {
      if (mysSurvive(size, masks, all.filter(function (j) { return j !== i; })) !== 1) {
        return fail("R4", 1);
      }
    }
  }
  const near = mysSubsets(real.length, Math.max(t.minClues - 1, 1));
  let open = 0;
  for (let g = 0; g < near.length; g++) {
    open += mysSurvive(size, masks, near[g]);
  }
  return { ok: true, failedRule: "", difficulty: mysDifficulty(size, masks),
    leftBefore: Math.round((open / Math.max(near.length, 1)) * 10) / 10, answers: 1 };
}
