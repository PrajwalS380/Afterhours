// KV-02.4 and KV-30: a player's own case on the server (docs/kaalvansh/bible/06, 29 and 44).
//
//   kv_case {next?}                          → the case as the player may see it: suspects, found clues, board, tries.
//                                              The first call opens it. `next` opens another one after the last has ended.
//   kv_case_board {version, cards, threads}  → {version}. The case wall. An old version is refused, nothing is lost.
//   kv_case_accuse {who, proofs}             → {result, ...}. Right, wrong person, or weak proof.
//   A game server may ask these three for a player too, with {ticket, token}: in a shared night the phone talks only to it.
//   Game servers only (the player is named by the signed ticket of that match):
//   kv_case_places {ticket, token}           → where the clues lie that this player hasn't found. No facts, no answer.
//   kv_case_find {ticket, token, clue_id}    → {clue}. The only way to get a clue.
//
// Stored is only the case number and what the player did. The case is built again from the number when it's needed.

const KV_CASE = "kv_case";               // in the player's social storage, so deleting the account removes it
const KV_COUNTER = "kv_case_counter";    // owned by the system
const KV_BLOCK = 60;                     // numbers taken at once. About 3 are used for a case, the rest are burned
const KV_WRONG_MAX = 3;

interface KvRecord {
  number: number; opened: number; found: string[]; moved: number; wrong: number; state: "open" | "solved" | "unsolved";
  board: { version: number; cards: { clue: string; x: number; y: number }[]; threads: { a: string; b: string }[] };
  old: number[];
}

function kvOpenCase(nk: nkruntime.Nakama, old: number[]): KvRecord {
  let from = 0;
  socUpdate(nk, [{ collection: KV_COUNTER, userId: SYSTEM_USER, key: "level1", edit: function (v) {
    from = Number(v.next || 0);
    v.next = from + KV_BLOCK;
  } }]);
  let used = 0;
  const take = function (): number {
    if (used >= KV_BLOCK) throw socError("Busy right now. Try again.", 8);
    return from + used++;
  };
  const last = old.slice(-20).map(function (n) { return kv1Build(n).parts; });
  const c = kvNextCase(take, 0, kvHasher(nk, "kv|" + mysSalt(nk)), last);
  return { number: c.number, opened: socNow(), found: [], moved: 0, wrong: 0, state: "open", board: { version: 0, cards: [], threads: [] }, old: old.slice(-19) };
}

/** Reads the player's record. Without one, there is no case yet. */
function kvRecord(nk: nkruntime.Nakama, userId: string): KvRecord {
  const r = socRead(nk, userId, KV_CASE);
  if (typeof r.number !== "number") throw socError("You have no case yet.", 5);
  return r as KvRecord;
}

function kvCaseView(r: KvRecord): { [key: string]: any } {
  const c = kv1Build(r.number);
  const view: { [key: string]: any } = {
    level: c.level, state: r.state, wrong: r.wrong, tries_left: KV_WRONG_MAX - r.wrong,
    suspects: c.suspects.map(function (id) { return { id: id, name: kv1PersonName(id) }; }),
    clues: r.found.map(function (id) { return kvClueForPlayer(c, id); }), board: r.board,
  };
  if (r.state === "solved") view.truth = kvTruth(c);
  return view;
}

/** Told only after the case is solved. */
function kvTruth(c: KvCase): { [key: string]: any } {
  return { who: c.parts.hider, why: c.parts.motive, liar: c.liar.who, lied_because: c.liar.because };
}

function rpcKvCase(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const req = parseJson(payload);
  const me = kvWho(ctx, nk, req);
  const next = req.next === true;
  const now = socRead(nk, me, KV_CASE) as any;
  const none = typeof now.number !== "number";
  if (none || (next && now.state !== "open")) {
    socRateLimit(nk, me, "kv_case_open", 20, 60 * 60 * 1000, "You've opened a lot of cases. Try again later.");
    const fresh = kvOpenCase(nk, none ? [] : (now.old || []).concat([now.number])) as any;
    socUpdate(nk, [{ userId: me, key: KV_CASE, edit: function (v) {
      // Two calls at once: the first one's case stays.
      if ((none && typeof v.number === "number") || (!none && v.number !== now.number)) return;
      for (const k in fresh) v[k] = fresh[k];
    } }]);
  }
  return JSON.stringify(kvCaseView(kvRecord(nk, me)));
}

function rpcKvCaseBoard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const req = parseJson(payload);
  const me = kvWho(ctx, nk, req);
  kvRecord(nk, me);
  let version = 0;
  socUpdate(nk, [{ userId: me, key: KV_CASE, edit: function (v) {
    const c = kv1Build(v.number);
    if (Number(req.version) !== v.board.version) throw socError("Your wall was changed on another phone.", 10);
    const onWall: { [id: string]: boolean } = {};
    const cards: any[] = [];
    (socIsArray(req.cards) ? req.cards : []).slice(0, 40).forEach(function (x: any) {
      const id = String((x || {}).clue);
      if (v.found.indexOf(id) < 0 || onWall[id] === true) return;
      onWall[id] = true;
      cards.push({ clue: id, x: kvShare(x.x), y: kvShare(x.y) });
    });
    const threads: any[] = [];
    const known: { [pair: string]: boolean } = {};
    (socIsArray(req.threads) ? req.threads : []).slice(0, 40).forEach(function (x: any) {
      const a = String((x || {}).a), b = String((x || {}).b);
      if (onWall[a] !== true || a === b || known[a + "|" + b] === true || (onWall[b] !== true && c.suspects.indexOf(b) < 0)) return;
      known[a + "|" + b] = true;
      threads.push({ a: a, b: b });
    });
    version = v.board.version + 1;
    v.board = { version: version, cards: cards, threads: threads };
  } }]);
  return JSON.stringify({ version: version });
}

function kvShare(n: any): number {
  const v = Number(n);
  return v >= 0 && v <= 1 ? Math.round(v * 1000) / 1000 : 0.5;
}

function rpcKvCaseAccuse(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const req = parseJson(payload);
  const me = kvWho(ctx, nk, req);
  const who = String(req.who || "");
  const proofs: string[] = (socIsArray(req.proofs) ? req.proofs : []).slice(0, 2).map(function (x: any) { return String(x); });
  const before = kvRecord(nk, me);
  if (kv1Build(before.number).suspects.indexOf(who) < 0) throw socError("Nobody by that name is part of this.", 3);
  let out: { [key: string]: any } = {};
  socUpdate(nk, [{ userId: me, key: KV_CASE, edit: function (v) {
    if (v.number !== before.number || v.state !== "open") throw socError("This case has ended.", 9);
    const c = kv1Build(v.number);
    const result = kvAccuse(c, who, proofs, v.found);
    if (result === "right") {
      v.state = "solved";
    } else {
      v.moved = Number(v.moved) + 1;                   // the world reacts: what you haven't found lies somewhere else now
      if (result === "wrong_person") v.wrong = Number(v.wrong) + 1;
      if (v.wrong >= KV_WRONG_MAX) v.state = "unsolved";
    }
    out = { result: result, state: v.state, tries_left: KV_WRONG_MAX - v.wrong };
    if (result === "right") out.truth = kvTruth(c);
  } }]);
  logger.info("kv case accused: " + out.result);       // no ids, no names
  return JSON.stringify(out);
}

/** The player themselves, or the one a game server speaks for. */
function kvWho(ctx: nkruntime.Context, nk: nkruntime.Nakama, req: { [key: string]: any }): string {
  return ctx.userId ? socMe(ctx, nk) : kvTicketPlayer(ctx, nk, req);
}

/** The player a game server speaks for. */
function kvTicketPlayer(ctx: nkruntime.Context, nk: nkruntime.Nakama, req: { [key: string]: any }): string {
  if (ctx.userId) throw socError("Servers only.", 7);
  const user = matchTicketUser(ctx, nk, req.ticket, String(req.token || ""));
  if (user === "") throw socError("This ticket isn't valid.", 7);
  return user;
}

/** Where a clue lies now. After a mistake, unfound things move. Things in your room and with people stay. */
function kvPlaceNow(clue: KvClue, moved: number): KvPlace {
  const list = clue.big ? KV1_BIG_PLACES : KV1_PLACES;
  for (let i = 0; i < list.length; i++) {
    if (list[i].where === clue.place.where) return list[(i + moved) % list.length];
  }
  return clue.place;
}

function rpcKvCasePlaces(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const r = kvRecord(nk, kvTicketPlayer(ctx, nk, parseJson(payload)));
  const c = kv1Build(r.number);
  const left = r.state === "open" ? c.clues.filter(function (q) { return r.found.indexOf(q.id) < 0; }) : [];
  return JSON.stringify({ board: c.board, past: c.parts.turn, watch: kvWatchClue(c), says: { who: c.liar.who, line: c.liar.says }, places: left.map(function (q) {
    return { clue_id: q.id, sense: q.sense, big: q.big, carried: q.carried, place: kvPlaceNow(q, r.moved) };
  }) });
}

function rpcKvCaseFind(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const req = parseJson(payload);
  const user = kvTicketPlayer(ctx, nk, req);
  const id = String(req.clue_id || "");
  const c = kv1Build(kvRecord(nk, user).number);
  const clue = kvClueForPlayer(c, id);
  if (clue === null) throw socError("No such clue.", 5);
  socUpdate(nk, [{ userId: user, key: KV_CASE, edit: function (v) {
    if (v.state !== "open") throw socError("This case has ended.", 9);
    if (v.found.indexOf(id) < 0) v.found = v.found.concat([id]);
  } }]);
  const seen = c.clues.filter(function (q) { return q.id === id && q.watch; })[0];
  // Which hand the figure of the past uses: told only now, when the watch is held.
  return JSON.stringify(seen ? { clue: clue, watch: { does: seen.watch, hand: seen.fact!.value } } : { clue: clue });
}
