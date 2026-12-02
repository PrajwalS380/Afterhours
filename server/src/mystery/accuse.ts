// Accusation and answer checking (SYS-M6). Decisions D-51, D-52, D-93; numbers in D-152.
//
// Groups: a case is owned by groups (player, duo, squad, crew). For a Clue Hunt every duo in the match is a group
// of the same case; group_id is the party id, or pair_<hash> for a stranger duo (mysPairGroupId), from find_match.
//
//   mystery_accuse {case_id, answer: {WHO, WHERE, WHEN, HOW}}
//     → {status: "open" | "solved" | "closed", right?, of, attempts_left, cooldown_until, wait_for_match,
//        answer?, missed?, reward?, memory_offer, already?}
//     • 3 attempts per case per group. After a wrong answer: Case Files (and World cases) wait 2 minutes, the
//       first-night ledger doesn't wait, a Clue Hunt case waits until the group has played another match.
//     • Wrong: only how many slots are right ("2 of 4"), never which.
//     • Right: solved; rewards once per case and group (idempotent); the answer is shown; a private Memory Book entry
//       is offered. Out of attempts: closed; the answer and the clues the group never secured are shown.
//     • Clue Hunt (shared case, AC8): a group earns solve rewards only if it secured at least minClues RULE clues itself
//       (the red herring doesn't count). A wrong Clue Hunt answer waits for the group's next Clue Hunt match.
//     • 10 calls a minute per player (more is refused and logged).
//   mystery_status {case_id}           → the same shape without making an attempt (plus secured clues as text)
//   mystery_memory_keep {case_id}      → {ok}   keep the solved case in your own Memory Book (private)
//   mystery_clue_drops {case_id}       → {drops: [{clueId, kind, spawnTag}]}   match servers only (runtime http key)
//
// Match report (match_result, recent.ts): top-level case_id; players may carry group_id; events
//   {type: "clue_secured", clue_id, group_id, by: <ticket>} add a clue to that group's board (by must be in it).
//
// Storage (system user, no client read or write):
//   mystery_attempts/<caseId>_<groupId> {caseId, groupId, mode, members, removed, solvers, secured, matches, used,
//                                         attempts: [{by, at, right}], cooldownUntil, waitAfter, status, rewarded}
//   mystery_case_groups/<caseId>        {groups: [groupId]}   (for refunds after a hot-fix)
//   social/<user>/mystery_cases         {items: [{caseId, groupId, at}]}   (which group I'm in, per case; last 50)
//   social/<user>/mystery_book          {items: [...]}                     (private Memory Book entries)

const MYS_ATTEMPTS = "mystery_attempts";
const MYS_GROUPS = "mystery_case_groups";
const MYS_MAX_ATTEMPTS = 3;
const MYS_COOLDOWN_MS = 2 * 60 * 1000;
const MYS_SAME_MOMENT_MS = 5000;
const MYS_MINE_KEEP = 50;
const MYS_BOOK_KEEP = 100;
const MYS_REWARDS: { [mode: string]: { xp: number; coins: number } } = {
  clue_hunt: { xp: 200, coins: 40 },
  case_file: { xp: 100, coins: 20 },
  first_night: { xp: 100, coins: 0 },
  world: { xp: 100, coins: 20 },
};
const MYS_CASE_FILE_DAILY = 5;               // rewarded Case File solves per player per day (SP-005 style cap)

function mysGroupIdOk(id: string): boolean {
  return /^[A-Za-z0-9_-]{1,64}$/.test(String(id));
}

// The stable group id of a stranger duo: the same two players always get the same id (find_match uses it).
function mysPairGroupId(a: string, b: string): string {
  const x = a < b ? a : b;
  const y = a < b ? b : a;
  const hex = function (n: number) { return ("0000000" + n.toString(16)).slice(-8); };
  return "pair_" + hex(mysHash("pair|" + x + "|" + y)) + hex(mysHash("pair2|" + y + "|" + x));
}

function mysAttemptsKey(caseId: string, groupId: string): string {
  return caseId + "_" + groupId;
}

function mysReadAttempts(nk: nkruntime.Nakama, caseId: string, groupId: string): { [key: string]: any } | null {
  const got = nk.storageRead([{ collection: MYS_ATTEMPTS, key: mysAttemptsKey(caseId, groupId), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function mysRewardsFor(nk: nkruntime.Nakama, mode: string): { xp: number; coins: number; daily: number } {
  const o = socTuneObj(socTuneObj(socTuning(nk).mystery).rewards);
  const base = MYS_REWARDS[mode] || MYS_REWARDS.world;
  const m = socTuneObj(o[mode]);
  return { xp: socTuneNum(m.xp, base.xp, 0, 1000), coins: socTuneNum(m.coins, base.coins, 0, 200),
    daily: socTuneNum(socTuneObj(socTuning(nk).mystery).case_file_daily, MYS_CASE_FILE_DAILY, 0, 50) };
}

// Adds players to a group of a case (creating the group). Players who blocked, or are blocked by, someone already in
// the group are never added (AC7); removed members never come back. Returns who was added.
function mysGroupJoin(nk: nkruntime.Nakama, c: { [key: string]: any }, groupId: string, userIds: string[], matchId: string, now: number): string[] {
  if (!mysGroupIdOk(groupId)) {
    return [];
  }
  let added: string[] = [];
  socUpdate(nk, [{ collection: MYS_ATTEMPTS, userId: SYSTEM_USER, key: mysAttemptsKey(c.caseId, groupId), edit: function (v) {
    added = [];
    if (!v.caseId) {
      v.caseId = c.caseId;
      v.groupId = groupId;
      v.mode = String(c.mode || "world");
      v.templateId = c.templateId;
      v.members = [];
      v.removed = [];
      v.solvers = [];
      v.secured = [];
      v.matches = [];
      v.used = 0;
      v.attempts = [];
      v.status = "open";
      v.createdAt = now;
      v.replay = c.replay === true;              // SYS-M7 AC3: Memory Book replays never pay
    }
    for (let i = 0; i < userIds.length; i++) {
      const u = userIds[i];
      if (v.members.indexOf(u) >= 0 || v.removed.indexOf(u) >= 0) {
        continue;
      }
      if (v.members.some(function (m: string) { return isBlocked(nk, m, u); })) {
        continue;
      }
      v.members.push(u);
      added.push(u);
    }
    if (matchId !== "" && v.matches.indexOf(matchId) < 0) {
      v.matches = v.matches.concat([matchId]).slice(-20);
    }
  } }]);
  if (added.length === 0) {
    return added;
  }
  socUpdate(nk, [{ collection: MYS_GROUPS, userId: SYSTEM_USER, key: c.caseId, edit: function (v) {
    const groups: string[] = socIsArray(v.groups) ? v.groups : [];
    if (groups.indexOf(groupId) < 0) {
      groups.push(groupId);
    }
    v.groups = groups.slice(-200);
  } }]);
  socUpdate(nk, added.map(function (u) {
    return { userId: u, key: "mystery_cases", edit: function (v: { [key: string]: any }) {
      const items: any[] = (socIsArray(v.items) ? v.items : []).filter(function (it: any) { return it.caseId !== c.caseId; });
      items.push({ caseId: c.caseId, groupId: groupId, at: now });
      v.items = items.slice(-MYS_MINE_KEEP);
    } };
  }));
  return added;
}

// The group a player is in for a case, or "".
function mysGroupOf(nk: nkruntime.Nakama, userId: string, caseId: string): string {
  const items: any[] = socRead(nk, userId, "mystery_cases").items || [];
  for (let i = items.length - 1; i >= 0; i--) {
    if (items[i].caseId === caseId) {
      return String(items[i].groupId);
    }
  }
  return "";
}

// A player left their party: they can no longer act for that party's cases (AC7). Called from socLeaveParty.
function mysPartyLeft(nk: nkruntime.Nakama, userId: string, partyId: string): void {
  try {
    const items: any[] = socRead(nk, userId, "mystery_cases").items || [];
    for (let i = 0; i < items.length; i++) {
      if (items[i].groupId !== partyId) {
        continue;
      }
      socUpdate(nk, [{ collection: MYS_ATTEMPTS, userId: SYSTEM_USER, key: mysAttemptsKey(items[i].caseId, partyId), edit: function (v) {
        if (!v.caseId) {
          return;
        }
        v.members = (v.members || []).filter(function (m: string) { return m !== userId; });
        if ((v.removed || []).indexOf(userId) < 0) {
          v.removed = (v.removed || []).concat([userId]);
        }
      } }]);
    }
  } catch (e) {
    // leaving a party never fails because of a case
  }
}

// Match report part (called from match_result with ticket-checked players and events).
// A reported group id is accepted only if it really is these players' group (SYS-M6 hand-off, Round 11b security fix):
//   pair_<hash>  a stranger duo: exactly its two players;
//   solo_<user>  one player with a bot partner: exactly that player;
//   anything else is a party id: every reported player must be a member of that party right now.
// Otherwise the group is dropped, so nobody can write clues onto another party's board.
function mysReportedGroupOk(nk: nkruntime.Nakama, gid: string, users: string[]): boolean {
  if (gid.indexOf("pair_") === 0) {
    return users.length === 2 && mysPairGroupId(users[0], users[1]) === gid;
  }
  if (gid.indexOf("solo_") === 0) {
    return users.length === 1 && gid === "solo_" + users[0];
  }
  return users.length > 0 && users.every(function (u) {
    const p = socPartyOf(nk, u);
    return p !== null && String(p.id) === gid;
  });
}

function mysFromMatch(nk: nkruntime.Nakama, logger: nkruntime.Logger, req: { [key: string]: any }, matchId: string, now: number): void {
  const caseId = String(req.case_id || "");
  if (caseId === "") {
    return;
  }
  const c = mysCaseLoad(nk, caseId) as any;
  if (!c) {
    logger.warn("match_result: unknown case");
    return;
  }
  const groups: { [gid: string]: string[] } = {};
  const players: any[] = socIsArray(req.players) ? req.players : [];
  for (let i = 0; i < players.length; i++) {
    const gid = String(players[i].group_id || "");
    if (mysGroupIdOk(gid) && SOC_UUID.test(String(players[i].user_id))) {
      groups[gid] = (groups[gid] || []).concat([String(players[i].user_id)]);
    }
  }
  const okGroups: string[] = [];
  for (const gid in groups) {
    // The group id comes from the phone's hello, so it is checked against the players the tickets prove (Round 11b):
    if (!mysReportedGroupOk(nk, gid, groups[gid])) {
      logger.warn("match_result: group does not match its players");
      continue;
    }
    okGroups.push(gid);
    mysGroupJoin(nk, c, gid, groups[gid], matchId, now);
  }
  const clueIds = (c.clues || []).map(function (x: any) { return x.clueId; });
  const events: any[] = socIsArray(req.events) ? req.events : [];
  for (let i = 0; i < events.length; i++) {
    const e = events[i];
    if (e.type !== "clue_secured" || clueIds.indexOf(String(e.clue_id)) < 0 || okGroups.indexOf(String(e.group_id)) < 0) {
      continue;
    }
    socUpdate(nk, [{ collection: MYS_ATTEMPTS, userId: SYSTEM_USER, key: mysAttemptsKey(caseId, String(e.group_id)), edit: function (v) {
      if (!v.caseId || (v.members || []).indexOf(e.by) < 0) {
        return;                                   // only a member of that group can secure for it
      }
      if (v.secured.indexOf(String(e.clue_id)) < 0) {
        v.secured.push(String(e.clue_id));
        v.securedBy = v.securedBy || {};
        v.securedBy[String(e.clue_id)] = { by: e.by, match: matchId, at: now };   // the board card shows it (SYS-M5)
      }
    } }]);
  }
}

// Hot-fix (SYS-M2 store): attempts used so far in open groups are given back.
function mysRefundAttempts(nk: nkruntime.Nakama, caseId: string): void {
  const got = nk.storageRead([{ collection: MYS_GROUPS, key: caseId, userId: SYSTEM_USER }]);
  const groups: string[] = got.length > 0 ? socPlain(got[0].value).groups || [] : [];
  for (let i = 0; i < groups.length; i++) {
    socUpdate(nk, [{ collection: MYS_ATTEMPTS, userId: SYSTEM_USER, key: mysAttemptsKey(caseId, groups[i]), edit: function (v) {
      if (v.status !== "open") {
        return;
      }
      v.refunded = Number(v.refunded || 0) + Number(v.used || 0);
      v.used = 0;
      v.cooldownUntil = 0;
      v.waitAfter = 0;
    } }]);
  }
}

function mysAnswerView(t: MysTemplate, truth: { [slot: string]: string }, lang: string): { [slot: string]: any } {
  const l = mysLang(lang);
  const out: { [slot: string]: any } = {};
  for (let i = 0; i < t.slots.length; i++) {
    const s = t.slots[i];
    const c = s.candidates.filter(function (x) { return x.id === truth[s.id]; })[0];
    out[s.id] = { id: c.id, name: (c.name as any)[l] };
  }
  return out;
}

// Has any member played a match since `after`? (Clue Hunt cooldown: "until the next match".)
// Lead answer (Round 11): the Clue Hunt cooldown lasts until the group's next CLUE HUNT match; other modes don't count.
function mysPlayedSince(nk: nkruntime.Nakama, members: string[], after: number): boolean {
  for (let i = 0; i < members.length; i++) {
    const h: any[] = socRead(nk, members[i], "progress").history || [];
    if (h.some(function (x: any) { return x.mode === "clue_hunt" && Number(x.at) > after; })) {
      return true;
    }
  }
  return false;
}

// AC8 (Lead answer, Round 11): only RULE clues count as own evidence, never the red herring.
function mysRuleCluesSecured(c: { [key: string]: any }, a: { [key: string]: any }): number {
  const real = (c.clues || []).filter(function (x: any) { return !x.herring; }).map(function (x: any) { return x.clueId; });
  return (a.secured || []).filter(function (id: string) { return real.indexOf(id) >= 0; }).length;
}

// What a member may see about their group's case. The answer only once solved or closed (AC1).
function mysView(nk: nkruntime.Nakama, t: MysTemplate, c: { [key: string]: any }, a: { [key: string]: any }, lang: string, now: number): { [key: string]: any } {
  const out: { [key: string]: any } = {
    case_id: c.caseId, status: a.status, of: t.slots.length, attempts_left: Math.max(MYS_MAX_ATTEMPTS - Number(a.used || 0), 0),
    cooldown_until: Number(a.cooldownUntil || 0) > now ? Number(a.cooldownUntil) : 0,
    wait_for_match: a.status === "open" && Number(a.waitAfter || 0) > 0 && !mysPlayedSince(nk, a.members || [], Number(a.waitAfter)),
    secured: (c.clues || []).filter(function (x: any) { return (a.secured || []).indexOf(x.clueId) >= 0; })
      .map(function (x: any) { return mysPublicClue(x, lang); }),
  };
  if (a.status === "solved" || a.status === "closed") {
    out.answer = mysAnswerView(t, c.truth, lang);
  }
  if (a.status === "closed") {
    out.missed = (c.clues || []).filter(function (x: any) { return (a.secured || []).indexOf(x.clueId) < 0; })
      .map(function (x: any) { return mysPublicClue(x, lang); });
  }
  return out;
}

// Pays each solver once per case and group (AC4). AC8: a shared case pays only groups that secured minClues clues.
// AC6: XP and soft coins only; Case Files at most `daily` rewarded solves per player per day.
// Returns what `me` gets: {xp, coins, reason} with reason "" | "not_enough_evidence" | "daily_cap" | "replay" |
// "sp_cap" (SP-005: single-player caps cut the reward, maybe to 0).
function mysPayRewards(nk: nkruntime.Nakama, t: MysTemplate, c: { [key: string]: any }, a: { [key: string]: any }, me: string, now: number, logger?: nkruntime.Logger): { xp: number; coins: number; reason: string } {
  const r = mysRewardsFor(nk, String(a.mode));
  if (a.replay === true) {
    return { xp: 0, coins: 0, reason: "replay" };
  }
  if (a.mode === "clue_hunt" && mysRuleCluesSecured(c, a) < t.minClues) {
    return { xp: 0, coins: 0, reason: "not_enough_evidence" };
  }
  const key = a.caseId + ":" + a.groupId;
  const day = Math.floor(now / SOC_DAY_MS);
  const solvers: string[] = a.solvers || [];
  const single = SP_MODES.indexOf(String(a.mode)) >= 0;   // SP-005: bot / offline modes count against the caps
  const caps = socSpCaps(nk);
  let mine = { xp: 0, coins: 0, reason: "" };
  for (let i = 0; i < solvers.length; i++) {
    const u = solvers[i];
    let fresh = false;
    let capped = false;
    let got = { xp: r.xp, coins: r.coins, capped: false };
    socUpdate(nk, [{ userId: u, key: "progress", edit: function (v) {
      fresh = false;
      got = { xp: r.xp, coins: r.coins, capped: false };
      const paid: string[] = socIsArray(v.mystery_paid) ? v.mystery_paid : [];
      const capList: string[] = socIsArray(v.mystery_capped) ? v.mystery_capped : [];
      capped = capList.indexOf(key) >= 0;
      if (paid.indexOf(key) >= 0 || capped) {
        return;                                   // already settled: a retry pays nothing
      }
      const daily = v.mystery_day === day ? Number(v.mystery_day_count || 0) : 0;
      if (a.mode === "case_file" && daily >= r.daily) {
        capped = true;
        v.mystery_capped = capList.concat([key]).slice(-200);
        return;
      }
      if (single) {
        got = socSpGrant(v, caps, r.xp, r.coins, now);
      }
      v.xp = Number(v.xp || 0) + got.xp;
      v.mystery_paid = paid.concat([key]).slice(-200);
      if (a.mode === "case_file") {
        v.mystery_day = day;
        v.mystery_day_count = daily + 1;
      }
      fresh = true;
    } }]);
    if (fresh && got.coins > 0) {
      socCoins(nk, u, got.coins, "mystery", key);
    }
    if (fresh && got.capped && logger) {
      logger.info("sp cap hit mode=" + a.mode);   // SP-005 telemetry: cap hits (no ids)
    }
    if (u === me) {
      mine = capped ? { xp: 0, coins: 0, reason: "daily_cap" } : { xp: got.xp, coins: got.coins, reason: got.capped ? "sp_cap" : "" };
    }
  }
  return mine;
}

function mysLoadForMember(nk: nkruntime.Nakama, me: string, caseId: string): { c: any; t: MysTemplate; gid: string } {
  const c = mysCaseLoad(nk, caseId) as any;
  const t = c ? mysTemplateById(String(c.templateId)) : null;
  if (!c || !t) {
    throw socError("No such case.", 5);
  }
  const gid = mysGroupOf(nk, me, caseId);
  if (gid === "") {
    throw socError("You're not in a group for this case.", 7);
  }
  return { c: c, t: t, gid: gid };
}

// A whole answer with one valid candidate per slot, or throws.
function mysCheckAnswer(t: MysTemplate, raw: any): { [slot: string]: string } {
  const answer = raw && typeof raw === "object" ? raw : {};
  const out: { [slot: string]: string } = {};
  for (let i = 0; i < t.slots.length; i++) {
    const v = String(answer[t.slots[i].id] || "");
    if (!t.slots[i].candidates.some(function (x) { return x.id === v; })) {
      throw socError("Pick one answer for every question.", 3);
    }
    out[t.slots[i].id] = v;
  }
  return out;
}

function mysActiveMembers(a: { [key: string]: any } | null): string[] {
  return a ? (a.members || []).filter(function (m: string) { return (a.removed || []).indexOf(m) < 0; }) : [];
}

function rpcMysteryAccuse(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  try {
    socRateLimit(nk, me, "mystery_accuse", 10, 60 * 1000, "Too many tries. Wait a minute.");
  } catch (e) {
    logger.warn("mystery_accuse rate limited");   // AC5: abuse logged (no ids)
    throw e;
  }
  const req = parseJson(payload);
  const found = mysLoadForMember(nk, me, String(req.case_id || ""));
  const answer = mysCheckAnswer(found.t, req.answer);
  // SYS-M5 AC4: a group of two or more agrees on the board first (board_propose / board_vote). Solo players accuse
  // directly. A solved or closed case still answers with its result.
  const a = mysReadAttempts(nk, found.c.caseId, found.gid);
  if (a && a.status === "open" && mysActiveMembers(a).length > 1) {
    throw socError("Agree on the answer on your board first.", 9);
  }
  return JSON.stringify(mysAccuse(nk, logger, me, found, answer));
}

// The accusation itself (SYS-M6), used by mystery_accuse (solo) and by board_vote once the group agreed (SYS-M5).
function mysAccuse(nk: nkruntime.Nakama, logger: nkruntime.Logger, me: string, found: { c: any; t: MysTemplate; gid: string },
  answer: { [slot: string]: string }): { [key: string]: any } {
  const c = found.c;
  const t = found.t;
  const now = socNow();
  let problem = "";
  let wait = 0;
  let right = -1;
  let already = false;
  let solvedNow = false;
  let closedNow = false;
  let state: { [key: string]: any } = {};
  socUpdate(nk, [{ collection: MYS_ATTEMPTS, userId: SYSTEM_USER, key: mysAttemptsKey(c.caseId, found.gid), edit: function (v) {
    problem = "";
    right = -1;
    already = false;
    solvedNow = false;
    closedNow = false;
    state = v;
    if (!v.caseId || (v.members || []).indexOf(me) < 0 || (v.removed || []).indexOf(me) >= 0) {
      problem = "You're not in a group for this case.";
      return;
    }
    if (v.status !== "open") {
      already = true;                             // solved or closed: answer again with the result, change nothing
      return;
    }
    const last = v.attempts.length > 0 ? v.attempts[v.attempts.length - 1] : null;
    if (last && last.by !== me && now - Number(last.at) < MYS_SAME_MOMENT_MS) {
      problem = "Someone in your group just answered.";
      return;
    }
    if (Number(v.cooldownUntil || 0) > now) {
      problem = "Try again in {n} seconds.";
      wait = Math.ceil((Number(v.cooldownUntil) - now) / 1000);
      return;
    }
    if (Number(v.waitAfter || 0) > 0 && !mysPlayedSince(nk, v.members, Number(v.waitAfter))) {
      problem = "Play another match before the next try.";
      return;
    }
    right = 0;
    for (let i = 0; i < t.slots.length; i++) {
      if (String(answer[t.slots[i].id]) === c.truth[t.slots[i].id]) {
        right++;
      }
    }
    v.used = Number(v.used || 0) + 1;
    v.attempts = v.attempts.concat([{ by: me, at: now, right: right }]);
    v.waitAfter = 0;
    v.cooldownUntil = 0;
    if (right === t.slots.length) {
      v.status = "solved";
      v.solvedAt = now;
      v.solvers = v.members.slice();             // leavers after this keep their entry; earlier leavers don't
      solvedNow = true;
    } else if (v.used >= MYS_MAX_ATTEMPTS) {
      v.status = "closed";
      v.closedAt = now;
      closedNow = true;
    } else if (v.mode === "clue_hunt") {
      v.waitAfter = now;                         // until the group plays another match
    } else if (v.mode !== "first_night") {
      v.cooldownUntil = now + MYS_COOLDOWN_MS;
    }
  } }]);
  if (problem !== "") {
    throw socError(problem.replace("{n}", String(wait)), problem === "You're not in a group for this case." ? 7 : 8);
  }
  const lang = socLang();
  const out = mysView(nk, t, c, state, lang, now);
  if (right >= 0 && !solvedNow) {
    out.right = right;                            // AC3: only how many are right, never which
  }
  if (already) {
    out.already = true;
  }
  out.memory_offer = state.status === "solved" && (state.solvers || []).indexOf(me) >= 0;
  if (state.status === "solved") {
    out.reward = mysPayRewards(nk, t, c, state, me, now, logger);
  }
  if (solvedNow && state.mode === "case_file" && state.replay !== true) {
    out.personal_best = mysCaseFileBest(nk, state.solvers || [], me, t.id, now - Number(c.createdAt || now));
  }
  if (solvedNow) {
    // PRG-004: a checked accusation is a verified stat (group cases count as teamwork; Case Files as single-player).
    (state.solvers || []).forEach(function (u: string) {
      socAchAdd(nk, u, state.mode === "case_file" ? { case_files_solved: state.replay === true ? 0 : 1 } : { cases_solved: 1 });
    });
  }
  if (solvedNow || closedNow) {
    const took = Math.round((now - Number(state.createdAt || now)) / 1000);
    logger.info("mystery " + (solvedNow ? "solved" : "closed") + " template=" + t.id + " mode=" + state.mode +
      " attempts=" + state.used + " seconds=" + took);   // telemetry, no ids
  }
  return out;
}

function rpcMysteryStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const found = mysLoadForMember(nk, me, String(req.case_id || ""));
  const a = mysReadAttempts(nk, found.c.caseId, found.gid);
  if (!a || (a.members || []).indexOf(me) < 0) {
    throw socError("You're not in a group for this case.", 7);
  }
  const out = mysView(nk, found.t, found.c, a, socLang(), socNow());
  out.memory_offer = a.status === "solved" && (a.solvers || []).indexOf(me) >= 0;
  return JSON.stringify(out);
}

function rpcMysteryMemoryKeep(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const found = mysLoadForMember(nk, me, String(req.case_id || ""));
  const a = mysReadAttempts(nk, found.c.caseId, found.gid);
  if (!a || a.status !== "solved" || (a.solvers || []).indexOf(me) < 0) {
    throw socError("Only a case your group solved can go in your Memory Book.", 3);
  }
  socUpdate(nk, [{ userId: me, key: "mystery_book", edit: function (v) {
    const items: any[] = (socIsArray(v.items) ? v.items : []).filter(function (it: any) { return it.case_id !== a.caseId; });
    items.push({ case_id: a.caseId, template_id: found.t.id, solved_at: a.solvedAt, attempts: a.used, shared: false });
    v.items = items.slice(-MYS_BOOK_KEEP);
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcMysteryClueDrops(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const c = mysCaseLoad(nk, String(req.case_id || ""));
  if (!c) {
    throw socError("No such case.", 5);
  }
  // Round 11b: game servers drop at most 5 objects of these kinds (anything else is ignored there). Real clues first.
  const drops = mysClueDrops(c).filter(function (d) { return MYS_DROP_KINDS.indexOf(d.kind) >= 0; });
  const real = (c.clues || []).filter(function (x: any) { return !x.herring; }).map(function (x: any) { return x.clueId; });
  drops.sort(function (a, b) { return (real.indexOf(a.clueId) < 0 ? 1 : 0) - (real.indexOf(b.clueId) < 0 ? 1 : 0); });
  if (drops.length > MYS_MAX_DROPS) {
    logger.warn("mystery_clue_drops: case has more than 5 drops");
  }
  return JSON.stringify({ drops: drops.slice(0, MYS_MAX_DROPS) });
}

const MYS_DROP_KINDS = ["document", "phone", "key", "footage", "witness"];
const MYS_MAX_DROPS = 5;

// Account deletion (B-5): the player's id leaves every case group and board they were in. Group attempts stay (they
// belong to the group); notes stay as "former member".
function mysForget(nk: nkruntime.Nakama, userId: string): void {
  const items: any[] = socRead(nk, userId, "mystery_cases").items || [];
  const strip = function (list: any): string[] { return (socIsArray(list) ? list : []).filter(function (m: string) { return m !== userId; }); };
  for (let i = 0; i < items.length; i++) {
    try {
      socUpdate(nk, [{ collection: MYS_ATTEMPTS, userId: SYSTEM_USER, key: mysAttemptsKey(items[i].caseId, items[i].groupId), edit: function (v) {
        if (!v.caseId) {
          return;
        }
        v.members = strip(v.members);
        v.removed = strip(v.removed);
        v.solvers = strip(v.solvers);
        (v.attempts || []).forEach(function (x: any) { if (x.by === userId) { x.by = "deleted"; } });
        for (const k in (v.securedBy || {})) {
          if (v.securedBy[k].by === userId) { v.securedBy[k].by = "deleted"; }
        }
      } }, { collection: "mystery_board", userId: SYSTEM_USER, key: items[i].caseId + "_" + items[i].groupId, edit: function (b) {
        (b.notes || []).forEach(function (n: any) { if (n.by === userId) { n.by = "deleted"; } });
        (b.lines || []).forEach(function (l: any) { if (l.by === userId) { l.by = "deleted"; } });
        if (b.proposal && (b.proposal.by === userId || (b.proposal.votes || {})[userId] !== undefined)) {
          b.proposal = null;
        }
      } }]);
    } catch (e) {
      // best effort per case; the account deletion goes on
    }
  }
}

// Round 11c: every case of the player for the app's case list (newest first, max 50).
//   mystery_my_cases {} → {cases: [{case_id, group_id, mode, title, status, secured, of, at}]}
function rpcMysteryMyCases(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const lang = socLang();
  const items: any[] = (socRead(nk, me, "mystery_cases").items || []).slice().sort(function (a: any, b: any) { return Number(b.at) - Number(a.at); }).slice(0, 50);
  const cases = items.map(function (it: any) {
    const c = mysCaseLoad(nk, String(it.caseId)) as any;
    const t = c ? mysTemplateById(c.templateId) : null;
    const a = c ? mysReadAttempts(nk, c.caseId, String(it.groupId)) : null;
    if (!c || !t || !a || (a.removed || []).indexOf(me) >= 0) {
      return null;
    }
    return { case_id: c.caseId, group_id: String(it.groupId), mode: String(c.mode || "world"), title: (t.title as any)[mysLang(lang)],
      status: String(a.status || "open"), secured: (a.secured || []).length,
      of: (c.clues || []).filter(function (x: any) { return !x.herring; }).length, at: Number(it.at) };
  }).filter(function (x: any) { return x !== null; });
  return JSON.stringify({ cases: cases });
}
