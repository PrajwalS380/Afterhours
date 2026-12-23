// KV-30: the case factory, version 1 (level 1). One number in, one proven case out, always the same for the same number.
// Answers stay on the server. Only kvClueForPlayer() and kvAccuse() results may go to a phone.

interface KvNight { hand: "left" | "right"; hands: "bare" | "wrapped"; legs: "fine" | "hurt"; voice: "fine" | "gone"; at316: string; }
/** What a clue claims. hider_hand: about the one who hid it. Others: about a named person that night. */
interface KvFact { kind: "hider_hand" | "wrapped" | "away" | "leg" | "voice"; who?: string; value?: string; }
interface KvClue { id: string; role: "start" | "reason" | "false" | "odd"; sense: KvSense; text: string; place: KvPlace; big: boolean; carried: boolean; fact: KvFact | null; breaksLieOf: string | null;
  /** Only seen in the eight seconds of the past: what the hand does there. */
  watch?: string; }
interface KvCase {
  level: number; version: number; number: number;
  parts: { hider: string; motive: string; turn: string; reasons: string; lie: string; hint: string; holds: string };
  suspects: string[]; board: number; past: string; night: { [who: string]: KvNight };
  liar: { who: string; says: string; because: string }; clues: KvClue[];
}

const KV1_KINDS: KvReason[] = ["hand", "wrapped", "away", "leg", "voice"];
const KV1_BOARDS = 14;
const KV_DIFFERENT_PARTS = 4;   // of the 7 in `parts`, from this player's last cases
// hider, motive, turn, 3 of the other 9, order of 3 reasons out of 5, 3 variants, liar, lie, hint, board, what it is
function kv1Sizes(): number[] {   // a function, because the files are joined by name and the lists come later
  return [KV1_PEOPLE.length, KV1_MOTIVES.length, KV1_TURNS.length, 84, 60, 27, 3, KV1_LIES.length, KV1_HINTS.length, KV1_BOARDS, KV1_HOLDS.length];
}

function kv1Count(): number {
  return kv1Sizes().reduce(function (a, b) { return a * b; }, 1);
}

/** The n-th way to choose 3 of `items`, without order. */
function kvChoose3<T>(items: T[], n: number): T[] {
  for (let a = 0; a < items.length; a++) for (let b = a + 1; b < items.length; b++) for (let c = b + 1; c < items.length; c++) {
    if (n-- === 0) return [items[a], items[b], items[c]];
  }
  throw new Error("kvChoose3: outside the list");
}

/** The n-th way to choose 3 of `items`, in order. */
function kvOrder3<T>(items: T[], n: number): T[] {
  const left = items.slice();
  const out: T[] = [];
  for (let i = 0; i < 3; i++) out.push(left.splice(kvPicksStep(n, i, items.length), 1)[0]);
  return out;
}
function kvPicksStep(n: number, step: number, size: number): number {
  for (let i = 0; i < step; i++) n = Math.floor(n / (size - i));
  return n % (size - step);
}

function kv1Build(num: number): KvCase {
  const p = kvPicks(num, kv1Sizes());
  const hider = KV1_PEOPLE[p[0]];
  const turn = KV1_TURNS[p[2]];
  const others = kvChoose3(KV1_PEOPLE.filter(function (x) { return x.id !== hider.id; }), p[3]);
  const kinds = kvOrder3(KV1_KINDS, p[4]);
  const liar = others[p[6]];
  const night: { [who: string]: KvNight } = {};
  [hider].concat(others).forEach(function (x) { night[x.id] = { hand: x.hand, hands: "bare", legs: "fine", voice: "fine", at316: x.id === hider.id ? "flat 3-A" : "somewhere, unseen" }; });

  const room = { house: "N3", kind: "under_floor", where: "your room, 3-A" };
  const clues: KvClue[] = [{ id: "c0", role: "start", sense: "felt", text: "Under board " + (p[9] + 1) + ": " + KV1_HOLDS[p[10]] + ". Someone climbed three floors to put it there at 3:16, with bare fingers, humming", place: room, big: false, carried: false, fact: null, breaksLieOf: null }];
  const say = function (t: string, who: string): string { return t.split("{who}").join(who).split("{day}").join(turn.day).split("{hand}").join(hider.hand); };
  const variants = kvPicks(p[5], [3, 3, 3]);
  const names: string[] = [];
  let placeAt = num % KV1_PLACES.length;
  others.forEach(function (x, i) {
    const kind = kinds[i];
    const v = KV1_REASONS[kind][variants[i]];
    names.push(kind + ":" + v.id);
    if (kind === "wrapped") night[x.id].hands = "wrapped";
    if (kind === "leg") night[x.id].legs = "hurt";
    if (kind === "voice") night[x.id].voice = "gone";
    if (kind === "away") night[x.id].at316 = v.id;
    [v.a, v.b].forEach(function (t) {
      const fact: KvFact = kind === "hand" ? { kind: "hider_hand", value: hider.hand } : { kind: kind, who: x.id };
      placeAt = (placeAt + 5) % KV1_PLACES.length;   // 5 and 14 share no factor: no place is used twice
      const place = kind === "hand" ? room : t.sense === "heard" ? { house: "lane", kind: "person", where: "a person in the lane" } : t.big ? KV1_BIG_PLACES[placeAt % KV1_BIG_PLACES.length] : KV1_PLACES[placeAt];
      clues.push({ id: "c" + clues.length, role: "reason", sense: t.sense, text: say(t.text, x.name), place: place, big: t.big === true, carried: false, fact: fact, breaksLieOf: null });
      if (kind === "hand" && t.sense === "seen") clues[clues.length - 1].watch = v.id;
    });
  });
  clues.push({ id: "c7", role: "false", sense: "seen", text: liar.item + ", between two boards", place: room, big: false, carried: false, fact: null, breaksLieOf: liar.id });
  // An odd habit of any of the four. If it always named the hider, players would soon learn to accuse by it.
  const odd = [hider].concat(others)[(p[8] + p[9] + p[10]) % 4];
  clues.push({ id: "c8", role: "odd", sense: "seen", text: say(KV1_HINTS[p[8]], odd.name), place: { house: "lane", kind: "person", where: odd.name }, big: false, carried: false, fact: null, breaksLieOf: null });
  // One small thing travels in a stranger's coat.
  const small = clues.filter(function (c) { return c.role === "reason" && !c.big && c.sense !== "heard" && c.fact !== null && c.fact.kind !== "hider_hand"; });
  if (small.length > 0) small[num % small.length].carried = true;

  return {
    level: 1, version: 1, number: num,
    parts: { hider: hider.id, motive: KV1_MOTIVES[p[1]], turn: turn.id, reasons: names.slice().sort().join("+"), lie: liar.id + ":" + p[7], hint: String(p[8]), holds: String(p[10]) },
    suspects: [hider].concat(others).map(function (x) { return x.id; }).sort(), board: p[9] + 1, past: turn.past, night: night,
    liar: { who: liar.id, says: "I've never been upstairs.", because: KV1_LIES[p[7]] }, clues: clues,
  };
}

// ---------- the checker. It reads only the finished case and never asks the builder what it meant.

/** Is this person ruled out by this clue? */
function kvRulesOut(c: KvCase, clue: KvClue, who: string): boolean {
  if (clue.fact === null) return false;
  if (clue.fact.kind === "hider_hand") return c.night[who].hand !== clue.fact.value;
  return clue.fact.who === who;
}

function kvSolve(c: KvCase, clues: KvClue[]): string[] {
  return c.suspects.filter(function (who) { return !clues.some(function (q) { return kvRulesOut(c, q, who); }); });
}

/** Does the clue agree with what really happened that night? */
function kvClueIsTrue(c: KvCase, clue: KvClue): boolean {
  const f = clue.fact;
  if (f === null) return true;
  if (f.kind === "hider_hand") return c.night[c.parts.hider].hand === f.value;
  const n = c.night[f.who as string];
  if (n === undefined) return false;
  if (f.kind === "wrapped") return n.hands === "wrapped";
  if (f.kind === "leg") return n.legs === "hurt";
  if (f.kind === "voice") return n.voice === "gone";
  return n.at316 !== "flat 3-A" && n.at316 !== "somewhere, unseen";
}

/** Returns "" for a fair case, or the name of the first rule it breaks. */
function kvCheckCase(c: KvCase): string {
  const all = c.clues;
  const hider = c.night[c.parts.hider];
  if (c.suspects.length !== 4 || all.length !== 9) return "dials";
  if (hider.hands !== "bare" || hider.legs !== "fine" || hider.voice !== "fine" || hider.at316 !== "flat 3-A") return "hider_could";
  if (!all.every(function (q) { return kvClueIsTrue(c, q); })) return "true_clues";
  const answer = kvSolve(c, all);
  if (answer.length !== 1 || answer[0] !== c.parts.hider) return "one_answer";
  // Each fact may rule out one person only, or a single look would solve half the case.
  if (!all.every(function (q) { return c.suspects.filter(function (w) { return kvRulesOut(c, q, w); }).length <= 1; })) return "too_strong";
  if (!all.every(function (_, i) { return kvSolve(c, all.filter(function (_q, j) { return j !== i; })).length === 1; })) return "one_clue_lost";
  // Each innocent is cleared by two different senses.
  const senses = c.suspects.filter(function (w) { return w !== c.parts.hider; }).every(function (w) {
    const s = all.filter(function (q) { return kvRulesOut(c, q, w); }).map(function (q) { return q.sense; });
    return s.some(function (x) { return x !== s[0]; });
  });
  if (!senses) return "two_senses";
  // Of all ways to hold 4 of the 9, at least two thirds must leave more than one answer.
  let sets = 0, open = 0;
  for (let m = 0; m < 512; m++) {
    const some = all.filter(function (_, i) { return (m >> i) % 2 === 1; });
    if (some.length !== 4) continue;
    sets++;
    if (kvSolve(c, some).length > 1) open++;
  }
  if (open * 3 < sets * 2) return "too_easy";
  if (c.liar.who === c.parts.hider || !all.some(function (q) { return q.breaksLieOf === c.liar.who; })) return "lie_caught";
  if (c.night[c.liar.who].legs !== "fine") return "liar_could_climb";   // the liar was upstairs that evening
  if (all.filter(function (q) { return q.carried; }).length !== 1 || all.some(function (q) { return q.carried && q.big; })) return "carried";
  return "";
}

function kvPartsDifferent(a: KvCase["parts"], b: KvCase["parts"]): number {
  return (Object.keys(a) as (keyof KvCase["parts"])[]).filter(function (k) { return a[k] !== b[k]; }).length;
}

/** Takes numbers from the counter until a fair, different case comes out. Used numbers are gone for ever. */
function kvNextCase(takeNumber: () => number, epoch: number, hash: KvHash, last: KvCase["parts"][]): KvCase {
  for (let i = 0; i < 500; i++) {
    const c = kv1Build(kvMix(takeNumber(), kv1Count(), epoch, hash));
    if (kvCheckCase(c) === "" && last.every(function (b) { return kvPartsDifferent(c.parts, b) >= KV_DIFFERENT_PARTS; })) return c;
  }
  throw new Error("kvNextCase: no fair case in 500 numbers");
}

// ---------- the only things a phone may see

function kvClueForPlayer(c: KvCase, clueId: string): { id: string; sense: string; text: string } | null {
  for (let i = 0; i < c.clues.length; i++) if (c.clues[i].id === clueId) return { id: clueId, sense: c.clues[i].sense, text: c.clues[i].text };
  return null;
}

/** The clue of the watch, or "" when this case shows no single hand. */
function kvWatchClue(c: KvCase): string {
  for (let i = 0; i < c.clues.length; i++) if (c.clues[i].watch) return c.clues[i].id;
  return "";
}

/** You name a person and lay down two proofs you hold. The proofs must clear two different others.
 *  Weak proofs get the same answer for everybody, right or wrong. Otherwise guessing would find the culprit. */
function kvAccuse(c: KvCase, who: string, proofs: string[], held: string[]): "right" | "wrong_person" | "weak_proof" {
  const cleared: { [who: string]: boolean } = {};
  c.clues.forEach(function (q) {
    if (proofs.slice(0, 2).indexOf(q.id) < 0 || held.indexOf(q.id) < 0) return;
    c.suspects.forEach(function (w) { if (w !== who && kvRulesOut(c, q, w)) cleared[w] = true; });
  });
  if (Object.keys(cleared).length < 2) return "weak_proof";
  return who === c.parts.hider ? "right" : "wrong_person";
}
