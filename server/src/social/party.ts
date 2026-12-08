// Party up, play again, and duo forming for matchmaking (Agent B task B-9: MM-004, MM-005, MM-001). Decision D-116.
//
// RPCs (signed-in players):
//   party_invite {target}        → {ok, invite_id}       only connections or recent teammates; blocks respected
//   party_accept {invite_id}     → {ok, party}
//   party_decline {invite_id}    → {ok}                  silent: the inviter isn't told
//   party_leave                  → {ok}
//   party_ready {ready}          → {ok, party}           ready check before the leader queues (MM-004)
//   party_get                    → {party | null, invites: [...]}
//   play_again {target}          → {waiting: true} or {ok, party}   both must tap within 2 minutes (MM-005)
// Pure function for matchmaking (the Lead plugs it into find_match; don't edit main.ts for it):
//   formDuos(entries, options) → {duos: [{members: [ids], mmr}], waiting: [entry ids]}
//   socDuoEntries(nk, groups)  → builds `entries` from storage (MMR from B-8, blocks from safety.ts)
//
// Storage:
//   parties/<system>/<partyId> {id, leader, members: [ids], ready: {id: bool}, at}
//   social/<user>/party         {id}
//   social/<user>/party_invites {items: [{id, from, party, at}]}
//   social/<user>/play_again    {target, at}

const PARTIES = "parties";
const PARTY_MAX = 2;                          // LAST CALL is duos
const PARTY_INVITE_MS = 5 * 60 * 1000;        // D-116: invites run out after 5 minutes
const PLAY_AGAIN_MS = 2 * 60 * 1000;          // both must tap within 2 minutes
const PARTY_INVITES_PER_HOUR = 30;

function socPartyOf(nk: nkruntime.Nakama, userId: string): { [key: string]: any } | null {
  const id = String(socRead(nk, userId, "party").id || "");
  if (id === "") {
    return null;
  }
  const found = nk.storageRead([{ collection: PARTIES, key: id, userId: SYSTEM_USER }]);
  if (found.length === 0) {
    return null;
  }
  const p = socPlain(found[0].value);
  return socIsArray(p.members) && p.members.indexOf(userId) >= 0 ? p : null;
}

// What the app shows: members with username and ready flag. Never anything private.
function socPartyView(nk: nkruntime.Nakama, p: { [key: string]: any } | null): { [key: string]: any } | null {
  if (!p) {
    return null;
  }
  const profiles = socProfiles(nk, p.members);
  return { id: p.id, leader: p.leader, max: PARTY_MAX, members: p.members.map(function (id: string) {
    const person = socPerson(id, profiles[id]);
    person.ready = (p.ready || {})[id] === true;
    return person;
  }) };
}

// Teammates (same team) in the last 7 days, from "recently played" (B-3).
function socRecentTeammate(nk: nkruntime.Nakama, a: string, b: string): boolean {
  const now = socNow();
  return socItems(socRead(nk, a, "recent")).some(function (it: any) {
    return it.user === b && it.role === "teammate" && now - Number(it.at) < SOC_RECENT_MS;
  });
}

function rpcPartyInvite(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const target = targetFrom(payload, me);
  socRequireNoBan(nk, me, "matchmaking");   // B-11
  // MM-004 AC1: connections, recent teammates, crewmates, or someone in the same Afterparty room (match_id).
  const req = parseJson(payload);
  const myCrew = socMyCrew(nk, me);
  const fromCrew = !!myCrew && socCrewHas(myCrew, target);
  const fromRoom = req.match_id !== undefined && socAfterpartyTogether(nk, String(req.match_id), me, target);
  if (isBlocked(nk, me, target) || !(socAreConnected(nk, me, target) || socRecentTeammate(nk, me, target) || fromCrew || fromRoom)) {
    throw socError("You can invite your connections, recent teammates, crewmates and people from your Afterparty.", 7);
  }
  const mine = socPartyOf(nk, me);
  if (mine && mine.members.length >= PARTY_MAX) {
    throw socError("Your party is full.", 8);
  }
  if (mine && mine.members.indexOf(target) >= 0) {
    throw socError("Already in your party.", 7);
  }
  socRateLimit(nk, me, "party_invite", PARTY_INVITES_PER_HOUR, 60 * 60 * 1000, "Too many invites. Wait a little.");
  const now = socNow();
  const id = nk.uuidv4();
  socUpdate(nk, [{ userId: target, key: "party_invites", edit: function (v) {
    v.items = socItems(v).filter(function (it: any) { return now - Number(it.at) < PARTY_INVITE_MS && it.from !== me; });
    v.items.push({ id: id, from: me, at: now });
  } }]);
  socNotify(nk, target, "party_invite", me, {});
  return JSON.stringify({ ok: true, invite_id: id });
}

// Puts a and b in one party (a = leader). Each leaves any party they were in first.
function socFormParty(nk: nkruntime.Nakama, a: string, b: string, now: number): { [key: string]: any } {
  socLeaveParty(nk, a);
  socLeaveParty(nk, b);
  const id = nk.uuidv4();
  const party = { id: id, leader: a, members: [a, b], ready: {}, at: now };
  socUpdate(nk, [
    { collection: PARTIES, userId: SYSTEM_USER, key: id, edit: function (v) {
      v.id = id; v.leader = a; v.members = [a, b]; v.ready = {}; v.at = now;
    } },
    { userId: a, key: "party", edit: function (v) { v.id = id; } },
    { userId: b, key: "party", edit: function (v) { v.id = id; } },
  ]);
  return party;
}

// Leaves the current party. A party of one isn't a party: it's dissolved.
function socLeaveParty(nk: nkruntime.Nakama, me: string): void {
  const p = socPartyOf(nk, me);
  socEditIfExists(nk, me, "party", function (v) { v.id = ""; });
  if (!p) {
    return;
  }
  mysPartyLeft(nk, me, p.id);   // SYS-M6 AC7: a leaver can't accuse for the party's cases any more
  const rest: string[] = p.members.filter(function (id: string) { return id !== me; });
  if (rest.length < 2) {
    nk.storageDelete([{ collection: PARTIES, key: p.id, userId: SYSTEM_USER }]);
    for (let i = 0; i < rest.length; i++) {
      socEditIfExists(nk, rest[i], "party", function (v) { if (v.id === p.id) { v.id = ""; } });
    }
    return;
  }
  socUpdate(nk, [{ collection: PARTIES, userId: SYSTEM_USER, key: p.id, edit: function (v) {
    v.members = rest;
    v.leader = v.leader === me ? rest[0] : v.leader;
    v.ready = {};
  } }]);
}

function rpcPartyAccept(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const id = String(parseJson(payload).invite_id || "");
  socRequireNoBan(nk, me, "matchmaking");   // B-11
  const now = socNow();
  const inv = socItems(socRead(nk, me, "party_invites")).filter(function (it: any) {
    return it.id === id && now - Number(it.at) < PARTY_INVITE_MS;
  })[0];
  socUpdate(nk, [{ userId: me, key: "party_invites", edit: function (v) {
    v.items = socItems(v).filter(function (it: any) { return it.id !== id; });
  } }]);
  if (!inv || isBlocked(nk, me, inv.from)) {
    throw socError("This invite has expired.", 5);
  }
  const theirs = socPartyOf(nk, inv.from);
  if (theirs && theirs.members.length >= PARTY_MAX) {
    throw socError("That party is full now.", 8);
  }
  socFormParty(nk, inv.from, me, now);
  return JSON.stringify({ ok: true, party: socPartyView(nk, socPartyOf(nk, me)) });
}

function rpcPartyDecline(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const id = String(parseJson(payload).invite_id || "");
  socUpdate(nk, [{ userId: me, key: "party_invites", edit: function (v) {
    v.items = socItems(v).filter(function (it: any) { return it.id !== id; });
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcPartyLeave(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socLeaveParty(nk, socMe(ctx, nk));
  return JSON.stringify({ ok: true });
}

function rpcPartyReady(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const p = socPartyOf(nk, me);
  if (!p) {
    throw socError("You're not in a party.", 7);
  }
  const ready = parseJson(payload).ready === true;
  socUpdate(nk, [{ collection: PARTIES, userId: SYSTEM_USER, key: p.id, edit: function (v) {
    v.ready = v.ready || {};
    v.ready[me] = ready;
  } }]);
  return JSON.stringify({ ok: true, party: socPartyView(nk, socPartyOf(nk, me)) });
}

function rpcPartyGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const now = socNow();
  const open = socItems(socRead(nk, me, "party_invites")).filter(function (it: any) {
    return now - Number(it.at) < PARTY_INVITE_MS && !isBlocked(nk, me, it.from);
  });
  const profiles = socProfiles(nk, open.map(function (it: any) { return String(it.from); }));
  const invites = open.filter(function (it: any) { return profiles[it.from] !== undefined; }).map(function (it: any) {
    return { invite_id: it.id, from: socPerson(it.from, profiles[it.from]), at: it.at, expires_at: Number(it.at) + PARTY_INVITE_MS };
  });
  return JSON.stringify({ party: socPartyView(nk, socPartyOf(nk, me)), invites: invites });
}

// MM-005: "play again" with your last duo partner. Nothing is sent to the other player: when BOTH have tapped
// within 2 minutes, they're put in a party. If only one taps, nothing happens (no notification spam).
function rpcPlayAgain(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const target = targetFrom(payload, me);
  socRequireNoBan(nk, me, "matchmaking");   // B-11
  const history: any[] = socRead(nk, me, "progress").history || [];
  const last = history.length > 0 ? history[history.length - 1] : null;
  const lastMates: string[] = last && socIsArray(last.teammates) ? last.teammates : [];
  if (isBlocked(nk, me, target) || lastMates.indexOf(target) < 0) {
    throw socError("You can only play again with your last partner.", 7);
  }
  const now = socNow();
  const theirs = socRead(nk, target, "play_again");
  if (theirs.target === me && now - Number(theirs.at) < PLAY_AGAIN_MS) {
    socEditIfExists(nk, target, "play_again", function (v) { v.target = ""; });
    socFormParty(nk, target, me, now);
    return JSON.stringify({ ok: true, party: socPartyView(nk, socPartyOf(nk, me)) });
  }
  socWrite(nk, me, "play_again", { target: target, at: now });
  return JSON.stringify({ waiting: true });
}

// ---------------------------------------------------------------- duo forming for matchmaking (MM-001/002/004)

interface SocQueueEntry {
  id: string;                       // party id or user id
  members: string[];                // 1 (solo) or 2 (party)
  mmr: number;                      // party: weighted toward the stronger player (MM-002 AC3)
  waited_s: number;                 // seconds in the queue (widens the MMR band)
  blocked: string[];                // everyone any member has blocked or is blocked by
  // Soft preferences (MM-001, MM-002, MM-008). They only choose AMONG partners the MMR band already allows, so
  // they never make anyone wait longer.
  level?: number;
  lang?: string;                    // en | hi | hinglish
  discovery?: string;               // just_play | friends | dating
  newcomer?: boolean;               // fewer than 10 matches played (MM-002 newcomer pool)
  dating?: string[];                // queued players whose dating preferences match this one's both ways (MM-008)
  ping?: number;                    // ms, the phone's own round trip to the server (MM-001, D-1133); unknown = absent
}

// Pure: forms LAST CALL duos. Parties of 2 stay together. Solos are paired with a stranger of similar MMR: closest
// first, never two players where one blocked the other, and the allowed gap widens with waiting time
// (options.band_s: [[seconds, max gap], …], default 0 s → 150, 30 s → 300, 60 s → 500, 90 s → any).
// Players nobody fits yet stay waiting (the caller can give them a bot partner after a while).
// Pairs the queue. Soft preferences (MM-001/002/008) are used only if they pair as many players as the plain MMR
// pairing AND nobody who has already waited 20 s is left out who would have been paired (MM-008 AC2: never longer
// than the normal bands, which first widen at 30 s). Otherwise the plain MMR pairing is used.
function formDuos(entries: SocQueueEntry[], options?: { [key: string]: any }): { duos: { members: string[]; mmr: number }[]; waiting: string[] } {
  const plainPairs = socFormDuos(entries, options, false);
  const hasSoft = entries.some(function (e) {
    return e.level !== undefined || e.lang !== undefined || e.discovery !== undefined || e.newcomer !== undefined ||
      e.ping !== undefined;
  });
  if (!hasSoft) {
    return plainPairs;
  }
  const softPairs = socFormDuos(entries, options, true);
  const waited: { [id: string]: number } = {};
  entries.forEach(function (e) { waited[e.id] = e.waited_s; });
  const worse = softPairs.duos.length < plainPairs.duos.length || softPairs.waiting.some(function (id) {
    return plainPairs.waiting.indexOf(id) < 0 && waited[id] >= 20;
  });
  return worse ? plainPairs : softPairs;
}

function socFormDuos(entries: SocQueueEntry[], options: { [key: string]: any } | undefined, useSoft: boolean): { duos: { members: string[]; mmr: number }[]; waiting: string[] } {
  const bands: number[][] = options && socIsArray(options.band_s) ? options.band_s : [[0, 150], [30, 300], [60, 500], [90, 100000]];
  const gapFor = function (waited: number): number {
    let gap = bands[0][1];
    for (let i = 0; i < bands.length; i++) {
      if (waited >= bands[i][0]) {
        gap = bands[i][1];
      }
    }
    return gap;
  };
  const duos: { members: string[]; mmr: number }[] = [];
  const solos: SocQueueEntry[] = [];
  for (let i = 0; i < entries.length; i++) {
    const e = entries[i];
    if (e.members.length >= 2) {
      duos.push({ members: e.members.slice(0, 2), mmr: e.mmr });
    } else if (e.members.length === 1) {
      solos.push(e);
    }
  }
  // Longest-waiting first, so nobody waits forever; each takes the closest allowed partner.
  // Fast for big queues (10,000 players): solos are sorted by rating once and kept in a linked list, so each search
  // only walks outward from the player's own place, over players still waiting, until the allowed gap is passed.
  const order = solos.slice().sort(function (a, b) { return b.waited_s - a.waited_s || a.mmr - b.mmr; });
  const byMmr = solos.slice().sort(function (a, b) { return a.mmr - b.mmr; });
  const pos: { [id: string]: number } = {};
  const prev: number[] = [];
  const next: number[] = [];
  for (let i = 0; i < byMmr.length; i++) {
    pos[byMmr[i].id] = i;
    prev.push(i - 1);
    next.push(i + 1 < byMmr.length ? i + 1 : -1);
  }
  const unlink = function (i: number) {
    if (prev[i] >= 0) { next[prev[i]] = next[i]; }
    if (next[i] >= 0) { prev[next[i]] = prev[i]; }
  };
  const used: { [id: string]: boolean } = {};
  const fits = function (a: SocQueueEntry, b: SocQueueEntry): boolean {
    return Math.abs(a.mmr - b.mmr) <= Math.min(gapFor(a.waited_s), gapFor(b.waited_s)) &&
      a.blocked.indexOf(b.members[0]) < 0 && b.blocked.indexOf(a.members[0]) < 0;
  };
  // Soft preferences (lower = better). Only used to choose among partners that already fit, so never a longer wait.
  const soft = function (a: SocQueueEntry, b: SocQueueEntry, limit: number): number {
    let score = Math.abs(a.mmr - b.mmr) / Math.max(limit, 1);
    if (!useSoft) {
      return score;
    }
    const waited = Math.min(a.waited_s, b.waited_s);
    if (a.newcomer !== undefined && b.newcomer !== undefined && a.newcomer !== b.newcomer && waited < 30) {
      score += 0.6;                               // MM-002: newcomers with newcomers for their first ~10 matches
    }
    if (a.level !== undefined && b.level !== undefined && Math.abs(a.level - b.level) > 10) {
      score += 0.3;                               // MM-001: a similar level
    }
    if (a.lang && b.lang && a.lang !== b.lang) {
      score += 0.2;                               // MM-001: the same language
    }
    if (a.discovery && b.discovery && a.discovery !== b.discovery) {
      score += 0.15;                              // MM-001: the same discovery mode
    }
    if (a.ping !== undefined && b.ping !== undefined) {
      score += socPingPenalty(a.ping, b.ping);    // MM-001 (D-1133): partners on a similar connection
    }
    if (a.discovery === "dating" && b.discovery === "dating" && (a.dating || []).indexOf(b.members[0]) >= 0 &&
        (b.dating || []).indexOf(a.members[0]) >= 0) {
      score -= 0.35;                              // MM-008: both open to dating and a match both ways
    }
    return score;
  };
  const CANDIDATES = useSoft ? 8 : 1;          // without preferences: the closest fitting partner, as before
  for (let i = 0; i < order.length; i++) {
    const a = order[i];
    if (used[a.id]) {
      continue;
    }
    const me = pos[a.id];
    const limit = gapFor(a.waited_s);
    let left = prev[me];
    let right = next[me];
    let best: SocQueueEntry | null = null;
    let bestScore = Infinity;
    let seen = 0;
    // Walk outward, nearer side first, over the closest fitting players (at most 8), and take the best soft score.
    while ((left >= 0 || right >= 0) && seen < CANDIDATES) {
      const gl = left >= 0 ? a.mmr - byMmr[left].mmr : Infinity;
      const gr = right >= 0 ? byMmr[right].mmr - a.mmr : Infinity;
      if (Math.min(gl, gr) > limit) {
        break;
      }
      const pick = gl <= gr ? left : right;
      if (fits(a, byMmr[pick])) {
        seen++;
        const sc = soft(a, byMmr[pick], limit);
        if (sc < bestScore) {
          best = byMmr[pick];
          bestScore = sc;
        }
      }
      if (pick === left) { left = prev[left]; } else { right = next[right]; }
    }
    if (best) {
      used[a.id] = true;
      used[best.id] = true;
      unlink(me);
      unlink(pos[best.id]);
      duos.push({ members: [a.members[0], best.members[0]], mmr: (a.mmr + best.mmr) / 2 });
    }
  }
  const waiting = solos.filter(function (s) { return !used[s.id]; }).map(function (s) { return s.id; });
  duos.sort(function (a, b) { return a.mmr - b.mmr; });   // neighbours in this list make fair lobbies
  return { duos: duos, waiting: waiting };
}

// Builds formDuos entries from storage. `groups`: [{id, members: [user ids], waited_s}].
const NEWCOMER_MMR_EXIT = 150;   // MM-002: this far above the start MMR → out of the newcomer pool early

// MM-001 (D-1133): how much a ping gap counts against a partner. Up to 60 ms apart is the same; then it grows to
// 0.3 at 210 ms apart (as much as a big level gap), never more. Soft: it only chooses among partners in the band.
function socPingPenalty(a: number, b: number): number {
  return Math.min(0.3, Math.max(0, Math.abs(a - b) - 60) / 500);
}

// MM-001: a phone's reported round trip, kept only when it's a sane number (0–2000 ms), else undefined.
function socCleanPing(v: any): number | undefined {
  const n = Math.round(Number(v));
  return typeof v === "number" && isFinite(n) && n >= 0 && n <= 2000 ? n : undefined;
}

function socDuoEntries(nk: nkruntime.Nakama, groups: any[]): SocQueueEntry[] {
  return groups.map(function (g: any) {
    const members: string[] = (g.members || []).slice(0, 2);
    const mmrs: number[] = [];
    let blocked: string[] = [];
    for (let i = 0; i < members.length; i++) {
      mmrs.push(socMmrOf(nk, members[i]).mmr);
      blocked = blocked.concat(readList(nk, members[i], "blocks"));
    }
    // MM-002 AC3: a party counts as weighted toward its stronger player, so a strong player can't carry a friend
    // into easy lobbies.
    const hi = mmrs.length > 0 ? Math.max.apply(null, mmrs) : MMR_START;
    const lo = mmrs.length > 0 ? Math.min.apply(null, mmrs) : MMR_START;
    const e: SocQueueEntry = { id: String(g.id), members: members, mmr: mmrs.length > 1 ? 0.6 * hi + 0.4 * lo : hi,
      waited_s: Number(g.waited_s || 0), blocked: blocked };
    if (members.length === 1) {
      const u = members[0];
      const prog = socRead(nk, u, "progress");
      e.level = socLevelFromXp(Number(prog.xp || 0), socXpCurve(socTuning(nk))).level;
      // MM-002: the first ~10 matches; edge case: a fast MMR rise (a smurf) moves them out of the newcomer pool.
      e.newcomer = Number(prog.matches || 0) < 10 && mmrs[0] < MMR_START + NEWCOMER_MMR_EXIT;
      e.lang = String(socRead(nk, u, "settings").lang || "en");
      e.discovery = socDiscovery(nk, u).mode;
      const ping = socCleanPing(g.ping);
      if (ping !== undefined) {
        e.ping = ping;
      }
    }
    return e;
  }).map(function (e: SocQueueEntry, idx: number, all: SocQueueEntry[]) {
    // MM-008: who in the queue fits this player's dating preferences both ways (only between Open to Dating solos).
    if (e.discovery === "dating") {
      const mine = socDiscovery(nk, e.members[0]).prefs;
      e.dating = all.filter(function (o, j) { return j !== idx && o.discovery === "dating" && o.members.length === 1; })
        .slice(0, 200).filter(function (o) {
          return socDatingFits(nk, e.members[0], mine, o.members[0], socDiscovery(nk, o.members[0]).prefs);
        }).map(function (o) { return o.members[0]; });
    }
    return e;
  }).map(function (e: SocQueueEntry, idx: number, all: SocQueueEntry[]) {
    // "Blocked by": add everyone who blocked one of my members (isBlocked works both ways).
    for (let j = 0; j < all.length; j++) {
      if (j === idx) { continue; }
      for (let m = 0; m < all[j].members.length; m++) {
        for (let n = 0; n < e.members.length; n++) {
          if (isBlocked(nk, e.members[n], all[j].members[m]) && e.blocked.indexOf(all[j].members[m]) < 0) {
            e.blocked.push(all[j].members[m]);
          }
        }
      }
    }
    return e;
  });
}
