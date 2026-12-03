// The seeded cipher language (DR-084, ₹0 code per D-203). Decision D-1014. (The DR-084 carry-over is in
// world/legend.ts, DR-048.)
//
// Pure part (no Nakama, no clock): cipherBuild(seed, weeks) → {glyphs, words, rules, clues, puzzles}
//   glyphs: 17 of a fictional script (shape + sound + spoken name; never colour, AC6), different per World seed
//   words: 12 concepts, each written as two glyphs; rules: word order and three marker glyphs (plural, not, at)
//   clues: "teaching" clues placed across the season (a phrase AND its meaning); puzzles: phrases to read, one a week
//   from week 2. Meanings are concept ids, so answers are the same in every language.
// cipherCheck(c) → problems: every puzzle's words and rules are taught by clues placed in EARLIER weeks; every glyph
//   is taught somewhere; words are unique; shapes and sounds are unique (AC5, AC6). cipherSweep(n) runs it on n seeds
//   (the test runs 300; admins can run `cipher_check`).
// RPCs (the World's current mystery season seeds the cipher, with the World id so each World differs):
//   cipher_glyphs {world_id}                → {glyphs: [{id, shape, sound}]}   no meanings
//   cipher_board {world_id}                 → {week, learned: [{clue, week, glyphs, meaning}], starter, puzzles:
//                                             [{puzzle, week, glyphs, solved}]}   learned = the teaching clues your
//                                             crew (or you, solo) found; solo players also get the week-1 clues as a
//                                             starter sheet (edge case). Puzzle answers are never sent (AC3).
//   cipher_found {world_id, user_id, clue}  SERVERS ONLY: a player found a teaching clue in play (its week must have come)
//   cipher_solve {world_id, puzzle, answer: {words: [concept], plural?, not?, at?}} → {correct}   10 tries an hour per
//                                             player
//   cipher_check {seeds?}  (admins)         → {ok, seeds, problems}
// Storage: world_state/<world>_cipher_<season opened> {found: {owner: [clue ids]}, solved: {owner: [puzzle ids]}}.

const CIPHER_SHAPES = ["hook", "arc", "spiral", "ladder", "eye", "wave", "fork", "knot", "crown", "drop", "star", "comb",
  "gate", "bow", "anchor", "flame", "key", "bell", "leaf", "moon", "shell", "thorn", "wheel", "feather", "horn", "net",
  "root", "sail", "lantern", "rope", "coil", "tooth", "wing", "stair", "cup", "blade"];
const CIPHER_CONCEPTS = ["vault", "key", "dock", "boat", "bridge", "tower", "market", "tunnel", "lamp", "clock", "gate",
  "river", "north", "south", "east", "west", "night", "dawn", "guard", "money", "crew", "ship", "bell", "stair"];
const CIPHER_GLYPH_COUNT = 17;
const CIPHER_WORD_COUNT = 12;
const CIPHER_MARKERS = ["plural", "not", "at"];
const CIPHER_TRIES = 10;

interface CipherMeaning { words: string[]; plural?: boolean; not?: boolean; at?: boolean }

// Glyph ids of a phrase under the World's grammar (pure).
function cipherRender(c: { [key: string]: any }, m: CipherMeaning): string[] {
  const words = m.words.slice();
  if (words.length === 2 && c.rules.order === "head_last") { words.reverse(); }
  let out: string[] = [];
  words.forEach(function (w, i) {
    out = out.concat(c.words[w]);
    if (m.plural === true && i === 0) { out.push(c.rules.plural); }
  });
  if (m.not === true) { out.unshift(c.rules.not); }
  if (m.at === true) { out.unshift(c.rules.at); }
  return out;
}

// What a phrase teaches or needs: its words, "order" when it has two words, and each marker it uses.
function cipherItems(m: CipherMeaning): string[] {
  const out = m.words.map(function (w) { return "w:" + w; });
  if (m.words.length === 2) { out.push("r:order"); }
  CIPHER_MARKERS.forEach(function (k) { if ((m as any)[k] === true) { out.push("r:" + k); } });
  return out;
}

function cipherBuild(seed: number, weeks: number): { [key: string]: any } {
  const rng = mysRng(mysHash("cipher|" + String(seed >>> 0)));
  const shapes = mysShuffle(rng, CIPHER_SHAPES).slice(0, CIPHER_GLYPH_COUNT);
  const sounds = mysShuffle(rng, CIPHER_SHAPES.map(function (_, i) { return "tone_" + (i + 1); })).slice(0, CIPHER_GLYPH_COUNT);
  const glyphs = shapes.map(function (s, i) { return { id: "g" + (i + 1), shape: s, sound: sounds[i] }; });
  const ids = mysShuffle(rng, glyphs.map(function (g) { return g.id; }));
  const concepts = mysShuffle(rng, CIPHER_CONCEPTS).slice(0, CIPHER_WORD_COUNT);
  // 14 glyphs build the words (two each, every pair different, every glyph used); the last 3 are the markers.
  const wordGlyphs = ids.slice(0, 14);
  const words: { [concept: string]: string[] } = {};
  const used: { [pair: string]: boolean } = {};
  concepts.forEach(function (c, i) {
    const a = wordGlyphs[i];
    let b = i < 2 ? wordGlyphs[12 + i] : wordGlyphs[mysPick(rng, 14)];
    let n = 0;
    while ((a === b || used[a + b]) && n < 50) { b = wordGlyphs[mysPick(rng, 14)]; n++; }
    used[a + b] = true;
    words[c] = [a, b];
  });
  const rules = { order: rng() < 0.5 ? "head_first" : "head_last", plural: ids[14], not: ids[15], at: ids[16] };
  const c: { [key: string]: any } = { seed: seed >>> 0, glyphs: glyphs, words: words, rules: rules, clues: [], puzzles: [] };
  // Puzzles: one a week from week 2, two words each, with markers at random.
  const W = Math.max(3, Math.min(12, Math.floor(weeks)));
  const taughtAt: { [item: string]: number } = {};
  const teach = function (m: CipherMeaning, latest: number) {
    const week = Math.max(1, latest - mysPick(rng, 2));
    c.clues.push({ id: "c" + (c.clues.length + 1), week: week, meaning: m });
    cipherItems(m).forEach(function (it) { taughtAt[it] = Math.min(taughtAt[it] || 99, week); });
  };
  for (let wk = 2; wk <= W; wk++) {
    const pick = mysShuffle(rng, concepts).slice(0, 2);
    const m: CipherMeaning = { words: pick };
    CIPHER_MARKERS.forEach(function (k) { if (wk > 2 && rng() < 0.35) { (m as any)[k] = true; } });
    // Teach whatever this puzzle needs that isn't taught before its week.
    const missing = function (it: string) { return !(taughtAt[it] < wk); };
    pick.forEach(function (w) { if (missing("w:" + w)) { teach({ words: [w] }, wk - 1); } });
    if (missing("r:order")) { teach({ words: [pick[1], pick[0]] }, wk - 1); }
    CIPHER_MARKERS.forEach(function (k) {
      if ((m as any)[k] === true && missing("r:" + k)) { const t: CipherMeaning = { words: [pick[0]] }; (t as any)[k] = true; teach(t, wk - 1); }
    });
    c.puzzles.push({ id: "p" + (wk - 1), week: wk, meaning: m });
  }
  // Everything else is still taught during the season (full coverage of the script, AC5).
  concepts.forEach(function (w) { if (!taughtAt["w:" + w]) { teach({ words: [w] }, W); } });
  CIPHER_MARKERS.forEach(function (k) {
    if (!taughtAt["r:" + k]) { const t: CipherMeaning = { words: [concepts[0]] }; (t as any)[k] = true; teach(t, W); }
  });
  c.clues.sort(function (a: any, b: any) { return a.week - b.week || (Number(a.id.substring(1)) - Number(b.id.substring(1))); });
  return c;
}

function cipherCheck(c: { [key: string]: any }): string[] {
  const problems: string[] = [];
  const shapes: { [s: string]: boolean } = {};
  const sounds: { [s: string]: boolean } = {};
  (c.glyphs || []).forEach(function (g: any) {
    if (shapes[g.shape] || sounds[g.sound]) { problems.push("glyph " + g.id + " isn't unique"); }
    if (!g.shape || !g.sound || g.colour !== undefined) { problems.push("glyph " + g.id + " needs a shape and a sound, not colour"); }
    shapes[g.shape] = true; sounds[g.sound] = true;
  });
  const seen: { [k: string]: string } = {};
  for (const w in c.words) {
    const k = c.words[w].join(",");
    if (seen[k] || c.words[w][0] === c.words[w][1]) { problems.push("word " + w + " is ambiguous"); }
    seen[k] = w;
  }
  (c.puzzles || []).forEach(function (p: any) {
    const before: { [it: string]: boolean } = {};
    c.clues.filter(function (cl: any) { return cl.week < p.week; }).forEach(function (cl: any) {
      cipherItems(cl.meaning).forEach(function (it) { before[it] = true; });
    });
    cipherItems(p.meaning).forEach(function (it) {
      if (!before[it]) { problems.push("puzzle " + p.id + " needs " + it + " before week " + p.week); }
    });
  });
  const taughtGlyphs: { [g: string]: boolean } = {};
  (c.clues || []).forEach(function (cl: any) { cipherRender(c, cl.meaning).forEach(function (g) { taughtGlyphs[g] = true; }); });
  (c.glyphs || []).forEach(function (g: any) { if (!taughtGlyphs[g.id]) { problems.push("glyph " + g.id + " is never taught"); } });
  return problems;
}

function cipherSweep(n: number): { ok: boolean; problems: string[] } {
  const problems: string[] = [];
  for (let s = 1; s <= n && problems.length < 20; s++) {
    cipherCheck(cipherBuild(mysHash("sweep|" + s), 6 + (s % 5))).forEach(function (p) { problems.push("seed " + s + ": " + p); });
  }
  return { ok: problems.length === 0, problems: problems };
}

// The World's cipher for its current season (seeded with the World id: different per World).
function cipherFor(nk: nkruntime.Nakama, worldId: string): { c: { [key: string]: any }; st: { [key: string]: any } } {
  const st = wldIdOk(worldId) ? mysSeasonLoad(nk, worldId) : null;
  if (!st || !st.season) {
    throw socError("No such World.", 5);
  }
  const t = mysSeasonTemplateById(String(st.season.templateId));
  const c = cipherBuild(mysHash(worldId + "|" + String(st.season.seed) + "|" + String(st.opened)), t ? t.weeks : 8);
  return { c: c, st: st };
}

function cipherOwner(nk: nkruntime.Nakama, user: string): string {
  const crew = socMyCrew(nk, user);
  return crew ? "crew:" + crew.id : "solo:" + user;
}

function cipherStateKey(worldId: string, st: { [key: string]: any }): string {
  return worldId + "_cipher_" + String(st.opened);
}

function cipherState(nk: nkruntime.Nakama, worldId: string, st: { [key: string]: any }): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: cipherStateKey(worldId, st), userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  return { found: v.found || {}, solved: v.solved || {} };
}

function rpcCipherGlyphs(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const r = cipherFor(nk, String(parseJson(payload).world_id || ""));
  return JSON.stringify({ glyphs: r.c.glyphs });
}

function rpcCipherBoard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const r = cipherFor(nk, worldId);
  const week = mysSeasonWeek(r.st, socNow());
  const owner = cipherOwner(nk, me);
  const s = cipherState(nk, worldId, r.st);
  const found: string[] = s.found[owner] || [];
  const solo = owner.indexOf("solo:") === 0;
  const learned = r.c.clues.filter(function (cl: any) {
    return cl.week <= week && (found.indexOf(cl.id) >= 0 || (solo && cl.week === 1));   // the starter sheet
  }).map(function (cl: any) {
    return { clue: cl.id, week: cl.week, glyphs: cipherRender(r.c, cl.meaning), meaning: cl.meaning,
      starter: found.indexOf(cl.id) < 0 };
  });
  const solved: string[] = s.solved[owner] || [];
  const puzzles = r.c.puzzles.filter(function (p: any) { return p.week <= week; }).map(function (p: any) {
    return { puzzle: p.id, week: p.week, glyphs: cipherRender(r.c, p.meaning), solved: solved.indexOf(p.id) >= 0 };   // AC3: no meaning
  });
  return JSON.stringify({ week: week, learned: learned, starter: solo, puzzles: puzzles });
}

function rpcCipherFound(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = String(req.user_id || "");
  const r = cipherFor(nk, worldId);
  const clue = r.c.clues.filter(function (cl: any) { return cl.id === String(req.clue || ""); })[0];
  if (!clue || !SOC_UUID.test(user) || clue.week > mysSeasonWeek(r.st, socNow())) {
    throw socError("Bad request.", 3);
  }
  const owner = cipherOwner(nk, user);
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: cipherStateKey(worldId, r.st), edit: function (v) {
    v.found = v.found || {};
    const list: string[] = socIsArray(v.found[owner]) ? v.found[owner] : [];
    if (list.indexOf(clue.id) < 0) { list.push(clue.id); }
    v.found[owner] = list;
  } }]);
  return JSON.stringify({ ok: true });
}

function cipherSame(a: CipherMeaning, b: any): boolean {
  if (!b || !socIsArray(b.words) || b.words.length !== a.words.length) { return false; }
  for (let i = 0; i < a.words.length; i++) {
    if (String(b.words[i]) !== a.words[i]) { return false; }
  }
  return CIPHER_MARKERS.every(function (k) { return ((a as any)[k] === true) === (b[k] === true); });
}

function rpcCipherSolve(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const r = cipherFor(nk, worldId);
  const p = r.c.puzzles.filter(function (x: any) { return x.id === String(req.puzzle || ""); })[0];
  if (!p || p.week > mysSeasonWeek(r.st, socNow())) {
    throw socError("Bad request.", 3);
  }
  const owner = cipherOwner(nk, me);
  socRateLimit(nk, me, "cipher_solve", CIPHER_TRIES, 3600000, "Too many guesses. Try again later.");
  const correct = cipherSame(p.meaning, req.answer);
  if (correct) {
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: cipherStateKey(worldId, r.st), edit: function (v) {
      v.solved = v.solved || {};
      const list: string[] = socIsArray(v.solved[owner]) ? v.solved[owner] : [];
      if (list.indexOf(p.id) < 0) { list.push(p.id); }
      v.solved[owner] = list;
    } }]);
    logger.info("cipher solved week=" + p.week);   // telemetry: solve timing, no ids
  }
  return JSON.stringify({ correct: correct });
}

function rpcCipherCheck(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const n = Math.max(1, Math.min(1000, Math.floor(Number(parseJson(payload).seeds) || 200)));
  const r = cipherSweep(n);
  return JSON.stringify({ ok: r.ok, seeds: n, problems: r.problems });
}
