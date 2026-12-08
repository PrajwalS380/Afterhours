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
//   photo                           {id, spot, filter, cam, people: [{id, spot}]}   DATE-008: a date photo both kept
//   challenge                       {kind, score}             DATE-005: a duo date challenge they finished
//   chemistry                       {percent: 25 | 50 | 75 | 90}
//   matches_together                {count: 10 | 25 | 50 | 100}
//   extractions_together            {count: 1 | 10 | 25}
//   wins_together                   {count: 1 | 5 | 10 | 25}   (TRU-004: 1st place as teammates)
// TRU-004: the milestone steps are data (remote config `milestones: {chemistry, matches, extractions, wins}`), and
// every milestone also gives the pair a cosmetic DUO BADGE ("duo_<kind>_<step>"), shown only in their Memory Book.
// PRO-006: each shared match comes with a `highlight`: won | extracted_together | revived_each_other | extracted |
// fought_together.
// Each milestone is written once. Shared matches are worked out live from both players' match history (B-8, last 50).
// Removing the connection, blocking, or deleting either account deletes the book.

const MEMORY = "memories";
const MEMORY_KEEP = 100;
const MEMORY_CHEM_STEPS = [25, 50, 75, 90];
const MEMORY_MATCH_STEPS = [10, 25, 50, 100];
const MEMORY_EXTRACT_STEPS = [1, 10, 25];
const MEMORY_WIN_STEPS = [1, 5, 10, 25];

// TRU-004 AC1: milestone steps as data (remote config), each list clamped to 1…10 whole numbers between 1 and 10,000.
function socMilestoneSteps(nk: nkruntime.Nakama, kind: string, fallback: number[]): number[] {
  const raw = socTuneObj(socTuning(nk).milestones)[kind];
  if (!socIsArray(raw)) {
    return fallback;
  }
  const out: number[] = [];
  raw.slice(0, 10).forEach(function (x: any) {
    const n = Math.floor(Number(x));
    if (n >= 1 && n <= 10000 && out.indexOf(n) < 0) { out.push(n); }
  });
  return out.length > 0 ? out.sort(function (a, b) { return a - b; }) : fallback;
}

// A milestone: the Memory Book entry plus the pair's cosmetic duo badge (TRU-004 AC2/AC3).
function socMemoryMilestone(nk: nkruntime.Nakama, a: string, b: string, kind: string, data: { [key: string]: any }, step: number): void {
  socMemoryAdd(nk, a, b, kind, data, kind + "_" + step);
  try {
    if (!socAreConnected(nk, a, b) || isBlocked(nk, a, b)) {
      return;
    }
    socUpdate(nk, [{ collection: MEMORY, userId: SYSTEM_USER, key: socPairKey(a, b), edit: function (v) {
      const badges: string[] = socIsArray(v.badges) ? v.badges : [];
      const id = "duo_" + kind.replace(/_together$/, "") + "_" + step;
      if (badges.indexOf(id) < 0) {
        badges.push(id);
      }
      v.badges = badges;
    } }]);
  } catch (e) {
    // a badge never breaks the match report
  }
}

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

// TRU-004: a connected pair who finished 1st as teammates. Called from match_result with the report's players.
function socMemoryWins(nk: nkruntime.Nakama, players: any[], matchId: string): void {
  const winners = players.filter(function (p: any) { return Number(p.placement) === 1 && SOC_UUID.test(String(p.user_id)); });
  for (let i = 0; i < winners.length; i++) {
    for (let j = i + 1; j < winners.length; j++) {
      const a = String(winners[i].user_id);
      const b = String(winners[j].user_id);
      if (winners[i].team !== winners[j].team || !socAreConnected(nk, a, b) || isBlocked(nk, a, b)) {
        continue;
      }
      let before = 0;
      let after = 0;
      try {
        socUpdate(nk, [{ collection: MEMORY, userId: SYSTEM_USER, key: socPairKey(a, b), edit: function (v) {
          const seen: string[] = socIsArray(v.winsSeen) ? v.winsSeen : [];
          before = Number(v.wins || 0);
          after = before;
          if (seen.indexOf(matchId) >= 0) {
            return;                                // a retried report
          }
          after = before + 1;
          v.wins = after;
          v.winsSeen = seen.concat([matchId]).slice(-10);
          v.pair = [a < b ? a : b, a < b ? b : a];
        } }]);
      } catch (e) {
        continue;
      }
      socMilestoneSteps(nk, "wins", MEMORY_WIN_STEPS).filter(function (s) { return before < s && after >= s; }).forEach(function (s) {
        socMemoryMilestone(nk, a, b, "wins_together", { count: s }, s);
      });
    }
  }
}

// PRO-006 AC3: one highlight per shared match.
function socMatchHighlight(placement: number, extractedMe: boolean, extractedThem: boolean, revMe: number, revThem: number): string {
  if (placement === 1) { return "won"; }
  if (extractedMe && extractedThem) { return "extracted_together"; }
  if (revMe > 0 && revThem > 0) { return "revived_each_other"; }
  if (extractedMe || extractedThem) { return "extracted"; }
  return "fought_together";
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
  crossed(socMilestoneSteps(nk, "chemistry", MEMORY_CHEM_STEPS), before.percent, after.percent).forEach(function (s) {
    socMemoryMilestone(nk, a, b, "chemistry", { percent: s }, s);
  });
  crossed(socMilestoneSteps(nk, "matches", MEMORY_MATCH_STEPS), before.matches, after.matches).forEach(function (s) {
    socMemoryMilestone(nk, a, b, "matches_together", { count: s }, s);
  });
  crossed(socMilestoneSteps(nk, "extractions", MEMORY_EXTRACT_STEPS), before.extractions, after.extractions).forEach(function (s) {
    socMemoryMilestone(nk, a, b, "extractions_together", { count: s }, s);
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
  socMeetForget(nk, a, b);   // DATE-011: a plan to meet goes with the connection
  const key = { collection: MEMORY, key: socPairKey(a, b), userId: SYSTEM_USER };
  if (nk.storageRead([key]).length > 0) {
    nk.storageDelete([key]);
  }
}

function rpcMemoryBook(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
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
      revives: { me: Number(h.revives || 0), them: Number(t.revives || 0) },
      highlight: socMatchHighlight(Number(h.placement), h.extracted === true, t.extracted === true, Number(h.revives || 0), Number(t.revives || 0)) };
  });
  const meta = (socRead(nk, me, "connections").meta || {})[other] || {};
  const chem = socChemistryWith(nk, me, other);
  return JSON.stringify({
    with: socPerson(other, profile), since: Number(meta.since || 0),
    chemistry: chem ? { percent: chem.percent, matches: chem.matches, extractions: chem.extractions } : { percent: 0, matches: 0, extractions: 0 },
    matches: matches,
    entries: (socIsArray(book.entries) ? book.entries : []).slice().reverse(),
    badges: socIsArray(book.badges) ? book.badges : [],     // TRU-004: cosmetic duo badges, only the pair sees them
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
