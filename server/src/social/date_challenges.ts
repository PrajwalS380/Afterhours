// Duo date challenges (DATE-005, decision D-1064). Co-op mini games played inside a date room; both people share one
// score, either can quit at any moment, nothing is ever bet and nothing is won by chance (a finished challenge only
// adds a line to the pair's Memory Book). All state lives in the date's room, so both phones see the same thing.
//
//   date_challenge_start {date_id, kind}  → room   kind: "escape" | "cans" | "lights"; both must be there, one at a time
//   date_challenge_act   {date_id, ...}    → room   escape {answer}; cans {hits}; lights {cell}
//   date_challenge_quit  {date_id}         → room   either person, any time
//
// room.challenge (each phone sees its own view):
//   {id, kind, state: "on" | "done" | "quit", score, mine: "a"|"b", ...}
//   escape  {stage 0..2, stages: 3, title, clues: [my clues only], wrong}    the two halves of each answer are split
//   cans    {seed, count, mine: hits|null, theirs: hits|null}                 each plays a 30 s run; hits add up
//   lights  {grid: [16 × 0/1], cols: [my two columns], moves}                 4×4 lights out; I press only my half
// No clocks: a challenge waits when someone drops out (it can't be lost by a disconnect).

const CHALLENGE_KINDS = ["escape", "cans", "lights"];
const CANS_COUNT = 20;
const ESCAPE_SYMBOLS = ["moon", "star", "fish", "key", "cup", "bell", "kite", "leaf"];
const ESCAPE_WIRES = ["red", "blue", "green", "yellow", "white", "black"];

// A small seeded generator (mulberry32), so a challenge is the same on both phones and in tests.
function socSeeded(seed: number): () => number {
  let a = seed >>> 0;
  return function () {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function socSeedOf(text: string): number {
  let h = 2166136261;
  for (let i = 0; i < text.length; i++) {
    h = Math.imul(h ^ text.charCodeAt(i), 16777619);
  }
  return h >>> 0;
}

// Three locks; each answer has four parts, and each person is told two of them.
function socEscapeStages(rnd: () => number): any[] {
  const pick = function (list: string[], n: number): string[] {
    const pool = list.slice();
    const out: string[] = [];
    for (let i = 0; i < n; i++) {
      out.push(pool.splice(Math.floor(rnd() * pool.length), 1)[0]);
    }
    return out;
  };
  const digits: string[] = [];
  const sums: string[] = [];
  for (let i = 0; i < 4; i++) {
    const d = Math.floor(rnd() * 10);
    const x = Math.floor(rnd() * (d + 1));
    digits.push(String(d));
    sums.push(x + " + " + (d - x));
  }
  const ordinal = ["1st", "2nd", "3rd", "4th"];
  const symbols = pick(ESCAPE_SYMBOLS, 4);
  const wires = pick(ESCAPE_WIRES, 4);
  return [
    { title: "The padlock on the cash box", answer: digits.join(""), hint: "Four digits.",
      clues: digits.map(function (d, i) { return "The " + ordinal[i] + " digit is " + sums[i] + "."; }) },
    { title: "The symbol lock on the old trunk", answer: symbols.join(","), hint: "Four symbols in order.",
      clues: symbols.map(function (s, i) { return "The " + ordinal[i] + " symbol is the " + s + "."; }) },
    { title: "The wires on the door", answer: wires.join(","), hint: "Cut four wires in order.",
      clues: wires.map(function (w, i) { return "Cut the " + w + " wire " + ordinal[i] + "."; }) },
  ];
}

// Lights out: pressing a light flips it and its neighbours. Scrambled from solved, so it can always be solved.
function socLightsPress(grid: number[], cell: number): void {
  const r = Math.floor(cell / 4);
  const c = cell % 4;
  const flip = [[r, c], [r - 1, c], [r + 1, c], [r, c - 1], [r, c + 1]];
  for (const f of flip) {
    if (f[0] >= 0 && f[0] < 4 && f[1] >= 0 && f[1] < 4) {
      grid[f[0] * 4 + f[1]] ^= 1;
    }
  }
}

function socLightsGrid(rnd: () => number): number[] {
  const grid = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
  while (grid.every(function (x) { return x === 0; })) {
    for (let i = 0; i < 6; i++) {
      socLightsPress(grid, Math.floor(rnd() * 16));
    }
  }
  return grid;
}

// Each phone's view: only my half of the clues, never the answers.
function socChallengeView(d: { [key: string]: any }, me: string): { [key: string]: any } | null {
  const ch = (d.room || {}).challenge;
  if (!ch) {
    return null;
  }
  const side = d.a === me ? "a" : "b";
  const other = side === "a" ? "b" : "a";
  const out: { [key: string]: any } = { id: ch.id, kind: ch.kind, state: ch.state, score: Number(ch.score || 0), mine: side };
  if (ch.kind === "escape") {
    const st = ch.stages[Math.min(ch.stage, ch.stages.length - 1)];
    out.stage = ch.stage;
    out.stages = ch.stages.length;
    out.title = st.title;
    out.hint = st.hint;
    out.clues = st.clues.filter(function (c: string, i: number) { return (i % 2 === 0) === (side === "a"); });
    out.wrong = Number(ch.wrong || 0);
  } else if (ch.kind === "cans") {
    out.seed = ch.seed;
    out.count = CANS_COUNT;
    out.my_hits = ch.hits[side] === undefined ? null : ch.hits[side];
    out.their_hits = ch.hits[other] === undefined ? null : ch.hits[other];
  } else {
    out.grid = ch.grid.slice();
    out.cols = side === "a" ? [0, 1] : [2, 3];
    out.moves = Number(ch.moves || 0);
  }
  return out;
}

function socChallengeFinish(nk: nkruntime.Nakama, d: { [key: string]: any }, ch: { [key: string]: any }): void {
  ch.state = "done";
  ch.done_at = socNow();
  d.room.challenge_log = (socIsArray(d.room.challenge_log) ? d.room.challenge_log : []).concat([{ kind: ch.kind, score: ch.score }]).slice(-20);
}

function socChallengeDate(ctx: nkruntime.Context, nk: nkruntime.Nakama, payload: string): { [key: string]: any } {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  return { me: me, d: socRoomDate(nk, me, payload) };
}

function rpcDateChallengeStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const x = socChallengeDate(ctx, nk, payload);
  const me: string = x.me;
  const kind = String(parseJson(payload).kind || "");
  if (CHALLENGE_KINDS.indexOf(kind) < 0) {
    throw socError("Pick a challenge.", 3);
  }
  if (socRoomView(nk, x.d, me).state !== "live") {
    throw socError("You both need to be here to start a challenge.", 9);
  }
  const id = nk.uuidv4();
  const rnd = socSeeded(socSeedOf(id));
  const view = socRoomEdit(nk, x.d, me, function (v) {
    if (v.status === "ended") {
      return "This date has ended.";
    }
    const cur = v.room.challenge;
    if (cur && cur.state === "on") {
      return "Finish or quit the challenge you're playing first.";
    }
    const ch: { [key: string]: any } = { id: id, kind: kind, state: "on", score: 0, by: me, at: socNow() };
    if (kind === "escape") {
      ch.stages = socEscapeStages(rnd);
      ch.stage = 0;
      ch.wrong = 0;
    } else if (kind === "cans") {
      ch.seed = Math.floor(rnd() * 1000000);
      ch.hits = {};
    } else {
      ch.grid = socLightsGrid(rnd);
      ch.moves = 0;
    }
    v.room.challenge = ch;
    return "";
  });
  return JSON.stringify(view);
}

function rpcDateChallengeAct(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const x = socChallengeDate(ctx, nk, payload);
  const me: string = x.me;
  const req = parseJson(payload);
  let finished: { [key: string]: any } | null = null;
  const view = socRoomEdit(nk, x.d, me, function (v) {
    const ch = v.room.challenge;
    if (v.status === "ended" || !ch || ch.state !== "on") {
      return "No challenge is running.";
    }
    const side = v.a === me ? "a" : "b";
    if (ch.kind === "escape") {
      const st = ch.stages[ch.stage];
      const answer = String(req.answer || "").toLowerCase().replace(/\s+/g, "").slice(0, 60);
      if (answer === String(st.answer)) {
        ch.score = Number(ch.score || 0) + Math.max(20, 100 - 20 * Number(ch.stage_wrong || 0));
        ch.stage += 1;
        ch.stage_wrong = 0;
        if (ch.stage >= ch.stages.length) {
          ch.stage = ch.stages.length - 1;
          socChallengeFinish(nk, v, ch);
          finished = ch;
        }
      } else {
        ch.wrong = Number(ch.wrong || 0) + 1;
        ch.stage_wrong = Number(ch.stage_wrong || 0) + 1;
      }
    } else if (ch.kind === "cans") {
      if (ch.hits[side] !== undefined) {
        return "You've had your turn.";
      }
      const hits = Math.floor(Number(req.hits));
      ch.hits[side] = hits >= 0 && hits <= CANS_COUNT ? hits : 0;
      if (ch.hits.a !== undefined && ch.hits.b !== undefined) {
        ch.score = (ch.hits.a + ch.hits.b) * 10;          // one shared score: every can counts for both
        socChallengeFinish(nk, v, ch);
        finished = ch;
      }
    } else {
      const cell = Math.floor(Number(req.cell));
      const mine = side === "a" ? [0, 1] : [2, 3];
      if (!(cell >= 0 && cell < 16) || mine.indexOf(cell % 4) < 0) {
        return "That light is on your partner's side.";
      }
      socLightsPress(ch.grid, cell);
      ch.moves = Number(ch.moves || 0) + 1;
      if (ch.grid.every(function (g: number) { return g === 0; })) {
        ch.score = Math.max(50, 300 - 5 * ch.moves);
        socChallengeFinish(nk, v, ch);
        finished = ch;
      }
    }
    return "";
  });
  if (finished !== null) {
    const f: { [key: string]: any } = finished;
    socMemoryAdd(nk, String(x.d.a), String(x.d.b), "challenge", { kind: f.kind, score: f.score }, "");
  }
  return JSON.stringify(view);
}

// AC3: either person can stop, any time, no reason, nothing lost.
function rpcDateChallengeQuit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const x = socChallengeDate(ctx, nk, payload);
  const me: string = x.me;
  const view = socRoomEdit(nk, x.d, me, function (v) {
    const ch = v.room.challenge;
    if (ch && ch.state === "on") {
      ch.state = "quit";
    }
    return "";
  });
  return JSON.stringify(view);
}
