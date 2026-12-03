// New clue types for the Great Mystery (DR-042, ₹0 code per D-203). Decision D-1009.
// A season template may list `puzzles` (art, music, genealogy, tide). The builder locks that many real clues behind a
// seeded puzzle; a crew that holds the clue sees the puzzle, and the clue's text only once it solves it (AC6).
// Every type has a generator (a seeded instance) and a checker rule (solvable from what the player is shown, and
// unambiguous) (AC1). Pure: no Nakama calls, no clock, no Math.random.
//
//   art        pre-authored painting layers (object, number, face direction) combined by seed (AC3); the question
//              asks about one layer. Objects differ by shape, never by colour alone (edge case: colour blindness)
//   music      a melody whose note order encodes a code; always with a symbol sequence too (AC2)
//   genealogy  a family tree as "X is a parent of Y" documents; deduce the only grandchild without siblings
//   tide       a carving readable only at low tide on the World's tide schedule (AC4, world/tides.ts)

const MYS_PUZZLE_TYPES = ["art", "music", "genealogy", "tide"];
const MYS_ART = {
  paintings: ["harbour_at_dusk", "card_players", "market_in_rain", "lighthouse_keeper"],     // fictional, our own art
  object: [{ id: "anchor", shape: "anchor" }, { id: "key", shape: "key" }, { id: "bell", shape: "bell" }, { id: "fish", shape: "fish" },
    { id: "lantern", shape: "lantern" }, { id: "wheel", shape: "wheel" }],
  number: ["1", "2", "3", "4", "5", "6", "7", "8", "9"],
  face: ["left", "right", "front", "down"],
};
const MYS_MUSIC = { notes: ["sa", "re", "ga", "ma", "pa"], symbols: ["triangle", "circle", "square", "diamond", "star"] };   // our own melodies
const MYS_GENEALOGY_NAMES = ["Aria", "Bastian", "Celia", "Dario", "Elena", "Fabio", "Greta", "Hugo", "Ilaria", "Jonas", "Kira", "Lucan",
  "Mira", "Nico", "Orla", "Paolo", "Quinn", "Rosa", "Sergio", "Tessa"];
const MYS_TIDE = { minLevel: 20, maxLevel: 40, minLegibleMs: 15 * 60 * 1000 };

interface MysPuzzle {
  type: string;
  instance: { [key: string]: any };   // what the player is shown
  answer: string;                     // server only
}

function mysArtAsset(painting: string, layer: string, value: string): string {
  return "L" + (mysHash(painting + "|" + layer + "|" + value) % 1000000);   // the client bundle has the same table
}

function mysPuzzleMake(type: string, seed: number): MysPuzzle {
  const rng = mysRng(seed);
  if (type === "art") {
    const painting = MYS_ART.paintings[mysPick(rng, MYS_ART.paintings.length)];
    const layers: { [layer: string]: string } = { object: MYS_ART.object[mysPick(rng, MYS_ART.object.length)].id,
      number: MYS_ART.number[mysPick(rng, MYS_ART.number.length)], face: MYS_ART.face[mysPick(rng, MYS_ART.face.length)] };
    const ask = ["object", "number", "face"][mysPick(rng, 3)];
    const options = ask === "object" ? MYS_ART.object.map(function (o) { return o.id; }) : ((MYS_ART as any)[ask] as string[]).slice();
    return { type: type, answer: layers[ask], instance: { painting: painting, ask: ask, options: options,
      assets: ["object", "number", "face"].map(function (l) { return mysArtAsset(painting, l, layers[l]); }) } };
  }
  if (type === "music") {
    const len = 4 + mysPick(rng, 3);
    const idx: number[] = [];
    for (let i = 0; i < len; i++) { idx.push(mysPick(rng, MYS_MUSIC.notes.length)); }
    return { type: type, answer: idx.map(function (i) { return String(i + 1); }).join(""), instance: {
      notes: idx.map(function (i) { return MYS_MUSIC.notes[i]; }), symbols: idx.map(function (i) { return MYS_MUSIC.symbols[i]; }),
      legend: MYS_MUSIC.symbols.map(function (s, i) { return { symbol: s, note: MYS_MUSIC.notes[i], digit: i + 1 }; }) } };
  }
  if (type === "genealogy") {
    for (let attempt = 0; attempt < 50; attempt++) {
      const names = mysShuffle(rng, MYS_GENEALOGY_NAMES);
      let next = 0;
      const take = function () { return names[next++]; };
      const root = take();
      const docs: string[][] = [];
      const kids = 2 + mysPick(rng, 2);
      let gen2: string[] = [];
      for (let k = 0; k < kids; k++) {
        const child = take();
        docs.push([root, child]);
        const n = [0, 1, 2, 3][mysPick(rng, 4)];
        for (let g = 0; g < n && next < names.length; g++) { const gc = take(); docs.push([child, gc]); gen2.push(gc); }
      }
      const p: MysPuzzle = { type: type, answer: "", instance: { root: root, documents: mysShuffle(rng, docs).map(function (d) { return { parent: d[0], child: d[1] }; }),
        options: mysShuffle(rng, gen2).sort() } };
      const only = mysGenealogySolve(p.instance);
      if (only.length === 1 && gen2.length >= 3) {
        p.answer = only[0];
        return p;
      }
    }
    return { type: type, answer: "", instance: {} };
  }
  if (type === "tide") {
    return { type: type, answer: String(1000 + mysPick(rng, 9000)), instance: { max_level: MYS_TIDE.minLevel + mysPick(rng, MYS_TIDE.maxLevel - MYS_TIDE.minLevel + 1), digits: 4 } };
  }
  return { type: type, answer: "", instance: {} };
}

// The grandchildren of the root who have no siblings, from the documents alone.
function mysGenealogySolve(inst: { [key: string]: any }): string[] {
  const docs: any[] = inst.documents || [];
  const kids = docs.filter(function (d) { return d.parent === inst.root; }).map(function (d) { return d.child; });
  const out: string[] = [];
  kids.forEach(function (k: string) {
    const gc = docs.filter(function (d) { return d.parent === k; }).map(function (d) { return d.child; });
    if (gc.length === 1) { out.push(gc[0]); }
  });
  return out;
}

// The checker rule per type (AC1, AC5): [] means solvable from what is shown, with exactly one answer.
function mysPuzzleCheck(p: MysPuzzle, seed: number): string[] {
  const out: string[] = [];
  const i = p.instance || {};
  if (MYS_PUZZLE_TYPES.indexOf(p.type) < 0) { return ["unknown type"]; }
  if (p.answer === "") { out.push("no answer"); }
  if (p.type === "art") {
    const opts: string[] = i.options || [];
    if (opts.indexOf(p.answer) < 0 || opts.length < 3) { out.push("answer not among options"); }
    if (opts.some(function (o, k) { return opts.indexOf(o) !== k; })) { out.push("duplicate options"); }
    if (i.ask === "object") {
      const shapes = opts.map(function (o) { const d = MYS_ART.object.filter(function (x) { return x.id === o; })[0]; return d ? d.shape : ""; });
      if (shapes.some(function (s, k) { return s === "" || shapes.indexOf(s) !== k; })) { out.push("objects must differ by shape, not colour"); }
    }
    const layer = ["object", "number", "face"].indexOf(i.ask);
    const assets = opts.map(function (o) { return mysArtAsset(i.painting, i.ask, o); });
    if (layer < 0 || (i.assets || [])[layer] !== mysArtAsset(i.painting, i.ask, p.answer) || assets.some(function (a, k) { return assets.indexOf(a) !== k; })) {
      out.push("the painting doesn't show exactly one answer");
    }
  }
  if (p.type === "music") {
    const notes: string[] = i.notes || [];
    const symbols: string[] = i.symbols || [];
    if (notes.length < 4 || notes.length !== symbols.length) { out.push("a symbol for every note"); }   // AC2
    const fromNotes = notes.map(function (n) { return String(MYS_MUSIC.notes.indexOf(n) + 1); }).join("");
    const fromSymbols = symbols.map(function (s) { return String(MYS_MUSIC.symbols.indexOf(s) + 1); }).join("");
    if (fromNotes !== p.answer || fromSymbols !== p.answer || fromNotes.indexOf("0") >= 0) { out.push("notes and symbols must both spell the code"); }
  }
  if (p.type === "genealogy") {
    const only = mysGenealogySolve(i);
    if (only.length !== 1 || only[0] !== p.answer || (i.options || []).indexOf(p.answer) < 0) { out.push("exactly one grandchild without siblings"); }
  }
  if (p.type === "tide") {
    if (!/^[0-9]{4}$/.test(p.answer)) { out.push("a 4-digit carving"); }
    // AC4: every night of the World's schedule has a long enough legible stretch.
    for (let night = 0; night < 24; night++) {
      let best = 0;
      let run = 0;
      for (let s = 0; s <= 240; s++) {
        if (tideLevelAt(seed, night, s / 240) <= Number(i.max_level)) { run++; best = Math.max(best, run); } else { run = 0; }
      }
      if (best / 240 * 2 * 60 * 60 * 1000 < MYS_TIDE.minLegibleMs) { out.push("night " + night + " has no legible window"); break; }
    }
  }
  return out;
}

// The season builder calls this after the clues are made: locks `types.length` real clues behind puzzles, in a
// seeded order. Returns false if any puzzle fails its checker (the builder then tries the next sub-seed).
function mysAttachPuzzles(clues: MysSeasonClue[], types: string[], seed: number, worldSeed: number): boolean {
  if (!types || types.length === 0) { return true; }
  const rng = mysRng(mysHash(seed + "|puzzles"));
  const real = mysShuffle(rng, clues.filter(function (c) { return !c.herring && c.tier !== "final"; }));
  if (real.length < types.length) { return false; }
  let ok = true;
  types.forEach(function (type, k) {
    const p = mysPuzzleMake(type, mysHash(seed + "|puzzle|" + real[k].clueId));
    if (mysPuzzleCheck(p, worldSeed).length > 0) { ok = false; }
    (real[k] as any).puzzle = p;
  });
  return ok;
}

function mysPuzzlePublic(c: { [key: string]: any }): { [key: string]: any } | null {
  return c.puzzle ? Object.assign({ type: c.puzzle.type }, c.puzzle.instance) : null;
}

// ------------------------------------------------------------------ server part
//   mystery_puzzle_view {world_id, clue_id}   a crew holding the clue sees its puzzle (AC6); a tide carving shows its
//                                     digits only while the World's tide is low enough (AC4)
//   mystery_puzzle_solve {world_id, clue_id, answer}   10 tries an hour per crew; right → the clue's text for the crew

function mysPuzzleClue(nk: nkruntime.Nakama, me: string, worldId: string, clueId: string): { crew: { [key: string]: any }; clue: any; w: any } {
  const st = mysSeasonLoad(nk, worldId);
  const crew = socMyCrew(nk, me);
  const held = wldPart(nk, worldId, "clues").clues || {};
  const clue = st ? (st.season.clues || []).filter(function (c: any) { return c.clueId === clueId; })[0] : null;
  if (!crew || !clue || !clue.puzzle || !held[clueId] || held[clueId].holder !== crew.id) {
    throw socError("Your crew doesn't hold that clue.", 7);   // AC6: only when earned
  }
  return { crew: crew, clue: clue, w: wldRecord(nk, worldId) };
}

function mysPuzzleSolved(nk: nkruntime.Nakama, worldId: string, clueId: string, crewId: string): boolean {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_puzzles", userId: SYSTEM_USER }]);
  return got.length > 0 && !!((socPlain(got[0].value).solved || {})[clueId] || {})[crewId];
}

function rpcMysteryPuzzleView(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const f = mysPuzzleClue(nk, me, worldId, String(req.clue_id || ""));
  const out: { [key: string]: any } = mysPuzzlePublic(f.clue) || {};
  out.solved = mysPuzzleSolved(nk, worldId, f.clue.clueId, f.crew.id);
  if (f.clue.puzzle.type === "tide") {
    const t = wldTideLevel(f.w, socNow());
    out.tide_level = t.level;
    out.legible = t.level <= Number(f.clue.puzzle.instance.max_level);
    out.carving = out.legible ? f.clue.puzzle.answer : null;
  }
  return JSON.stringify(out);
}

function rpcMysteryPuzzleSolve(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const f = mysPuzzleClue(nk, me, worldId, String(req.clue_id || ""));
  if (mysPuzzleSolved(nk, worldId, f.clue.clueId, f.crew.id)) {
    return JSON.stringify({ ok: true, correct: true, text: mysPublicClue(f.clue, socLang()).text });
  }
  socRateLimit(nk, f.crew.id, "puzzle_" + f.clue.clueId, 10, 60 * 60 * 1000, "Too many guesses. Try again later.");
  const answer = String(req.answer || "").trim().toLowerCase().substring(0, 40);
  if (answer !== String(f.clue.puzzle.answer).toLowerCase()) {
    return JSON.stringify({ ok: true, correct: false });
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_puzzles", edit: function (v) {
    v.solved = v.solved || {};
    v.solved[f.clue.clueId] = v.solved[f.clue.clueId] || {};
    v.solved[f.clue.clueId][f.crew.id] = socNow();
  } }]);
  return JSON.stringify({ ok: true, correct: true, text: mysPublicClue(f.clue, socLang()).text });
}
