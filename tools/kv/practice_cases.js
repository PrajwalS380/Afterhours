// Makes practice cases with the real case factory, for playing without a connection: node tools/kv/practice_cases.js
// Their answers are in the game's files, so they're worth nothing. Real cases stay on the server.
const fs = require("fs"), path = require("path"), vm = require("vm"), crypto = require("crypto");
const root = path.join(__dirname, "..", ".."), built = path.join(root, "server", "build", "index.js");
if (!fs.existsSync(built)) { console.error("First: cd server && npm run build"); process.exit(1); }
const sb = {}; vm.createContext(sb); vm.runInContext(fs.readFileSync(built, "utf8"), sb);
sb.__hash = (t) => crypto.createHash("sha256").update("practice" + t).digest().readUInt32BE(0);
const out = vm.runInContext(`(function () {
  const list = [], last = []; let n = 0;
  while (list.length < 24) {
    const c = kvNextCase(function () { return n++; }, 1, __hash, last.slice(-3));
    last.push(c.parts);
    list.push({ suspects: c.suspects.map(function (id) { return { id: id, name: kv1PersonName(id) }; }), board: c.board, past: c.parts.turn, watch: kvWatchClue(c), truth: kvTruth(c), number: c.number,
      clues: c.clues.map(function (q) { return { id: q.id, sense: q.sense, text: q.text, where: q.place.where, big: q.big, carried: q.carried,
        shows: q.watch ? { does: q.watch, hand: q.fact.value } : undefined,
        clears: c.suspects.filter(function (w) { return kvRulesOut(c, q, w); }) }; }) });
  }
  return list; })()`, sb);
fs.writeFileSync(path.join(root, "game", "kv", "case", "practice.json"), JSON.stringify(out, null, "\t") + "\n");
// Every line a case can be made of, with its open places, for the phone's translations (game/kv/case/kv_tongue.gd).
const pieces = vm.runInContext(`(function () {
  const lines = ["Under board {n}: {holds}. Someone climbed three floors to put it there at 3:16, with bare fingers, humming", "{item}, between two boards", "I've never been upstairs."];
  const pics = ["start", "item", "never_up"];      // the picture of each line (game/kv/case/kv_picture.gd)
  Object.keys(KV1_REASONS).forEach(function (k) { KV1_REASONS[k].forEach(function (v) { lines.push(v.a.text, v.b.text); pics.push(k + "/" + v.id + "/a", k + "/" + v.id + "/b"); }); });
  KV1_HINTS.forEach(function (_t, i) { pics.push("hint/" + i); });
  KV1_MOTIVES.forEach(function (_t, i) { pics.push("motive/" + i); });
  return { lines: lines.concat(KV1_HINTS, KV1_MOTIVES), pics: pics, words: { who: KV1_PEOPLE.map(function (x) { return x.name; }), day: KV1_TURNS.map(function (t) { return t.day; }).filter(function (d, i, a) { return a.indexOf(d) === i; }),
    hand: ["left", "right"], holds: KV1_HOLDS, item: KV1_PEOPLE.map(function (x) { return x.item; }), n: Array.from({ length: KV1_BOARDS }, function (_, i) { return String(i + 1); }) } }; })()`, sb);
fs.writeFileSync(path.join(root, "game", "kv", "case", "pieces.json"), JSON.stringify(pieces, null, "\t") + "\n");
console.log(out.length + " cases, hiders: " + out.map((c) => c.truth.who).join(" "));
