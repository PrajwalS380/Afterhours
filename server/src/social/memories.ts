// Memory Book and shared history (Agent B task B-21, PRO-006, DATE-009 basics). Decision D-131.
//
//   memory_book {with} → {with: {user_id, username, avatar_id}, since, chemistry: {percent, matches, extractions},
//                         matches: [{match_id, mode, at, placement, teams, extracted: {me, them}, revived_each_other}],
//                         entries: [{type, at, data}]}
//
// Only the two players can see it, and only while they are connected (never across a block). It starts when they
// connect. Entries are written by the server:
//   connected                       {matches, extractions}   what they had already played together by then
//   date                            {spot, at, first}         a date they agreed on (never why one ended)
//   chemistry                       {percent: 25 | 50 | 75 | 90}
//   matches_together                {count: 10 | 25 | 50 | 100}
//   extractions_together            {count: 1 | 10 | 25}
// Each milestone is written once. Shared matches are worked out live from both players' match history (B-8, last 50).
// Removing the connection, blocking, or deleting either account deletes the book.

const MEMORY = "memories";
const MEMORY_KEEP = 100;
const MEMORY_CHEM_STEPS = [25, 50, 75, 90];
const MEMORY_MATCH_STEPS = [10, 25, 50, 100];
const MEMORY_EXTRACT_STEPS = [1, 10, 25];

// socPairKey(a, b) is shared with chat (B-6).

// Adds an entry to a and b's book (best effort, only while they're connected). `once` = a key written only once.
function socMemoryAdd(nk: nkruntime.Nakama, a: string, b: string, type: string, data: { [key: string]: any }, once: string): void {
  try {
    if (!socAreConnected(nk, a, b) || isBlocked(nk, a, b)) {
      return;
    }
    const now = socNow();
    socUpdate(nk, [{ collection: MEMORY, userId: SYSTEM_USER, key: socPairKey(a, b), edit: function (v) {
      const entries: any[] = socIsArray(v.entries) ? v.entries : [];
      const done: string[] = socIsArray(v.once) ? v.once : [];
      if (once !== "" && done.indexOf(once) >= 0) {
        return;
      }
      if (once !== "") {
        done.push(once);
      }
      entries.push({ type: type, at: now, data: data });
      v.pair = [a < b ? a : b, a < b ? b : a];
      v.entries = entries.slice(-MEMORY_KEEP);
      v.once = done.slice(-100);
    } }]);
  } catch (e) {
    // a memory never breaks the action that caused it
  }
}

// Called by connections (B-2) right after two players connect.
function socMemoryConnected(nk: nkruntime.Nakama, a: string, b: string): void {
  const chem = socChemistryWith(nk, a, b);
  socMemoryAdd(nk, a, b, "connected", { matches: chem ? chem.matches : 0, extractions: chem ? chem.extractions : 0 }, "");
}

// Called by Chemistry (B-4) after a match together, with the pair's numbers before and after.
function socMemoryMilestones(nk: nkruntime.Nakama, a: string, b: string, before: { [key: string]: number }, after: { [key: string]: number }): void {
  const crossed = function (steps: number[], from: number, to: number): number[] {
    return steps.filter(function (s) { return from < s && to >= s; });
  };
  crossed(MEMORY_CHEM_STEPS, before.percent, after.percent).forEach(function (s) {
    socMemoryAdd(nk, a, b, "chemistry", { percent: s }, "chem_" + s);
  });
  crossed(MEMORY_MATCH_STEPS, before.matches, after.matches).forEach(function (s) {
    socMemoryAdd(nk, a, b, "matches_together", { count: s }, "matches_" + s);
  });
  crossed(MEMORY_EXTRACT_STEPS, before.extractions, after.extractions).forEach(function (s) {
    socMemoryAdd(nk, a, b, "extractions_together", { count: s }, "extractions_" + s);
  });
}

// Called by dates (B-14) when a date is agreed.
function socMemoryDate(nk: nkruntime.Nakama, a: string, b: string, spot: string, at: number): void {
  const found = nk.storageRead([{ collection: MEMORY, key: socPairKey(a, b), userId: SYSTEM_USER }]);
  const entries: any[] = found.length > 0 && socIsArray(socPlain(found[0].value).entries) ? socPlain(found[0].value).entries : [];
  const first = !entries.some(function (e: any) { return e.type === "date"; });
  socMemoryAdd(nk, a, b, "date", { spot: spot, at: at, first: first }, "");
}

function socMemoryForget(nk: nkruntime.Nakama, a: string, b: string): void {
  const key = { collection: MEMORY, key: socPairKey(a, b), userId: SYSTEM_USER };
  if (nk.storageRead([key]).length > 0) {
    nk.storageDelete([key]);
  }
}

function rpcMemoryBook(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);
  socRequireReady(nk, me);   // B-0
  const other = socUserIdFrom(parseJson(payload), "with");
  if (other === "" || other === me || isBlocked(nk, me, other) || !socAreConnected(nk, me, other)) {
    throw socError("Not found.", 5);           // same answer whatever the reason
  }
  const found = nk.storageRead([
    { collection: MEMORY, key: socPairKey(me, other), userId: SYSTEM_USER },
    { collection: SOC, key: "profile", userId: other },
    { collection: SOC, key: "progress", userId: me },
    { collection: SOC, key: "progress", userId: other },
  ]);
  let book: { [key: string]: any } = {};
  let profile: { [key: string]: any } = {};
  let mine: any[] = [];
  let theirs: any[] = [];
  for (let i = 0; i < found.length; i++) {
    const o = found[i];
    const v = socPlain(o.value);
    if (o.collection === MEMORY) {
      book = v;
    } else if (o.key === "profile") {
      profile = v;
    } else if (o.userId === me) {
      mine = socIsArray(v.history) ? v.history : [];
    } else {
      theirs = socIsArray(v.history) ? v.history : [];
    }
  }
  const theirsById: { [id: string]: any } = {};
  for (let i = 0; i < theirs.length; i++) {
    theirsById[String(theirs[i].match_id)] = theirs[i];
  }
  const matches = mine.filter(function (h: any) {
    return socIsArray(h.teammates) && h.teammates.indexOf(other) >= 0;
  }).reverse().map(function (h: any) {
    const t = theirsById[String(h.match_id)] || {};
    return { match_id: h.match_id, mode: h.mode, at: h.at, placement: h.placement, teams: h.teams,
      extracted: { me: h.extracted === true, them: t.extracted === true },
      revives: { me: Number(h.revives || 0), them: Number(t.revives || 0) } };
  });
  const meta = (socRead(nk, me, "connections").meta || {})[other] || {};
  const chem = socChemistryWith(nk, me, other);
  return JSON.stringify({
    with: socPerson(other, profile), since: Number(meta.since || 0),
    chemistry: chem ? { percent: chem.percent, matches: chem.matches, extractions: chem.extractions } : { percent: 0, matches: 0, extractions: 0 },
    matches: matches,
    entries: (socIsArray(book.entries) ? book.entries : []).slice().reverse(),
  });
}

// For the data export (B-17): the books of the player's current connections, in one storage read.
function socExportMemories(nk: nkruntime.Nakama, me: string): any[] {
  const ids: string[] = (socRead(nk, me, "connections").ids || []).slice(0, 1000);
  if (ids.length === 0) {
    return [];
  }
  const found = nk.storageRead(ids.map(function (id) { return { collection: MEMORY, key: socPairKey(me, id), userId: SYSTEM_USER }; }));
  return found.map(function (o) {
    const v = socPlain(o.value);
    const pair: string[] = socIsArray(v.pair) ? v.pair : [];
    return { with: pair[0] === me ? pair[1] : pair[0], entries: socIsArray(v.entries) ? v.entries : [] };
  });
}
