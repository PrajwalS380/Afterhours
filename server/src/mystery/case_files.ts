// Case Files v1, server part (SYS-M7): short seeded cases against bots, solo or duo. Decisions D-51, D-94, D-154.
//
//   case_file_templates                  → {templates: [{id, title, story}]}   (Pier 4 Break-in, The Stopped Clock,
//                                                                               and The Mehra Ledger for Night zero)
//   case_file_start {template_id, duo?}  → the offline case (below). duo: true needs a party of exactly two; both
//                                          players join the case's group (party id). Solo: a group of one.
//   case_file_get {case_id}              → the offline case again (for the duo partner, or a second device)
//   case_file_secure {case_id, clue_ids} → {secured: [clueId]}   what the player secured in the bot match
//   case_file_replay {case_id}           → a new run of a case you kept in your Memory Book: same truth and clues,
//                                          never rewarded (AC3)
// Offline case (AC6, Tech notes): {case_id, template_id, issued_at, replay, sheet: {title, story, slots},
//   clues: [{clueId, kind, spawnTag, text}], sig}
//   It has every clue's text (shown offline once found) but never the answer or rules. `sig` = HMAC of the case with
//   the server's own secret, so the app can tell a cached case wasn't edited. Accusations go through mystery_accuse
//   (solo) or the board (duo) when back online; never reconnected → no rewards.
// Every run is a fresh seed (AC3), with a difficulty from the template's band (edge case: no farming easy seeds).
// Rewards (SYS-M6): 100 XP + 20 coins a solve, at most 5 rewarded solves a day (AC4, D-152); SP-005 adds the
// weekly coin cap for bot modes. A solve also records a "fastest solve" personal best per template.

const MYS_CASE_FILE_TEMPLATES = ["pier4_breakin", "stopped_clock", "mehra_ledger"];
const MYS_CASE_FILE_BANDS: { [id: string]: number[] } = {   // leftBefore band (SYS-M2): answers left one clue short
  pier4_breakin: [3.5, 5.5],
  stopped_clock: [4, 7],
  mehra_ledger: [4, 6],
};
const MYS_CASE_FILE_TRIES = 8;

function mysCaseFileSig(nk: nkruntime.Nakama, body: { [key: string]: any }): string {
  const text = [body.case_id, body.template_id, body.issued_at, body.replay ? 1 : 0].join("|") + "|" +
    body.clues.map(function (x: any) { return x.clueId + ":" + x.kind + ":" + x.spawnTag + ":" + x.text; }).join("|");
  return nk.base64UrlEncode(nk.hmacSha256Hash(text, mysSalt(nk)), false);
}

function mysOfflineCase(nk: nkruntime.Nakama, c: { [key: string]: any }, lang: string): { [key: string]: any } {
  const t = mysTemplateById(String(c.templateId)) as MysTemplate;
  const pub = mysPublicCase(t, c.caseId, lang);
  const body: { [key: string]: any } = {
    case_id: c.caseId, template_id: t.id, issued_at: Number(c.createdAt), replay: c.replay === true,
    sheet: { title: pub.title, story: pub.story, slots: pub.slots },
    clues: (c.clues || []).map(function (x: any) {
      const p = mysPublicClue(x, lang);
      return { clueId: p.clueId, kind: p.kind, spawnTag: x.spawnTag, text: p.text };
    }),
  };
  body.sig = mysCaseFileSig(nk, body);
  return body;
}

function rpcCaseFileTemplates(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const lang = socLang();
  return JSON.stringify({ templates: MYS_CASE_FILE_TEMPLATES.map(function (id) {
    const t = mysTemplateById(id) as MysTemplate;
    const pub = mysPublicCase(t, "", lang);
    return { id: id, title: pub.title, story: pub.story };
  }) });
}

function rpcCaseFileStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "case_file_start", 20, 60 * 60 * 1000, "You've started a lot of cases. Try again later.");
  const req = parseJson(payload);
  const templateId = String(req.template_id || "");
  if (MYS_CASE_FILE_TEMPLATES.indexOf(templateId) < 0) {
    throw socError("No such case.", 5);
  }
  const band = socTuneObj(socTuneObj(socTuning(nk).mystery).bands)[templateId] || MYS_CASE_FILE_BANDS[templateId] || [0, 1e9];
  return JSON.stringify(mysCaseFileBegin(nk, logger, me, templateId, req.duo === true, band));
}

// Starts a Case File run (also used for community cases, SYS-D8): a fresh seed, the solo or duo group, the offline case.
function mysCaseFileBegin(nk: nkruntime.Nakama, logger: nkruntime.Logger, me: string, templateId: string, duo: boolean, band: number[]): { [key: string]: any } {
  const req = { duo: duo };
  let members = [me];
  let groupId = "solo_" + nk.uuidv4().replace(/-/g, "").substring(0, 20);
  if (req.duo === true) {
    const party = socPartyOf(nk, me);
    if (!party || party.members.length !== 2) {
      throw socError("Team up with one friend in a party first.", 9);
    }
    members = party.members.slice();
    if (isBlocked(nk, members[0], members[1])) {
      throw socError("Your partner can't play right now.", 9);
    }
    groupId = party.id;
  }
  // A fresh seed each run (AC3), from the template's difficulty band when possible.
  const run = nk.uuidv4();
  const salt = mysSalt(nk);
  let seed = 0;
  for (let k = 0; k < MYS_CASE_FILE_TRIES; k++) {
    seed = mysHash(salt + "|cf|" + run + "|" + k);
    const b = mysBuildCase(templateId, seed);
    if (b.ok && b.leftBefore >= Number(band[0]) && b.leftBefore <= Number(band[1])) {
      break;
    }
  }
  const made = mysCaseWrite(nk, logger, "cf_" + run, "casefile", 0, seed, templateId, "case_file");
  const c = mysCaseLoad(nk, made.caseId) as any;
  mysGroupJoin(nk, c, groupId, members, "", socNow());
  logger.info("case file started template=" + templateId + (members.length > 1 ? " duo" : " solo"));   // telemetry, no ids
  return mysOfflineCase(nk, c, socLang());
}

function rpcCaseFileGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const found = mysLoadForMember(nk, me, String(parseJson(payload).case_id || ""));
  if (found.c.mode !== "case_file") {
    throw socError("No such case.", 5);
  }
  const a = mysReadAttempts(nk, found.c.caseId, found.gid);
  if (mysActiveMembers(a).indexOf(me) < 0) {
    throw socError("You're not in a group for this case.", 7);
  }
  return JSON.stringify(mysOfflineCase(nk, found.c, socLang()));
}

// The bot match is played on the phone (offline allowed), so the app reports what was secured. Case Files are
// single-player practice: the worst a faked report can do is a capped single-player reward (AC4, SP-005).
function rpcCaseFileSecure(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const found = mysLoadForMember(nk, me, String(req.case_id || ""));
  if (found.c.mode !== "case_file") {
    throw socError("No such case.", 5);
  }
  const ids = (found.c.clues || []).map(function (x: any) { return x.clueId; });
  const wanted: string[] = (socIsArray(req.clue_ids) ? req.clue_ids : []).slice(0, 10).map(function (x: any) { return String(x); })
    .filter(function (x: string) { return ids.indexOf(x) >= 0; });
  const now = socNow();
  let secured: string[] = [];
  socUpdate(nk, [{ collection: MYS_ATTEMPTS, userId: SYSTEM_USER, key: mysAttemptsKey(found.c.caseId, found.gid), edit: function (v) {
    if (!v.caseId || mysActiveMembers(v).indexOf(me) < 0) {
      throw socError("You're not in a group for this case.", 7);
    }
    v.securedBy = v.securedBy || {};
    for (let i = 0; i < wanted.length; i++) {
      if (v.secured.indexOf(wanted[i]) < 0) {
        v.secured.push(wanted[i]);
        v.securedBy[wanted[i]] = { by: me, match: "case_file", at: now };
      }
    }
    secured = v.secured.slice();
  } }]);
  return JSON.stringify({ secured: secured });
}

function rpcCaseFileReplay(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "case_file_start", 20, 60 * 60 * 1000, "You've started a lot of cases. Try again later.");
  const caseId = String(parseJson(payload).case_id || "");
  const kept: any[] = socRead(nk, me, "mystery_book").items || [];
  if (!kept.some(function (it: any) { return it.case_id === caseId; })) {
    throw socError("Only a case in your Memory Book can be replayed.", 9);
  }
  const old = mysCaseLoad(nk, caseId) as any;
  if (!old) {
    throw socError("No such case.", 5);
  }
  const run = nk.uuidv4();
  const made = mysCaseWrite(nk, logger, "rp_" + run, "r" + run.replace(/-/g, ""), 0, Number(old.seed), String(old.templateId),
    "case_file", { replay: true, replayOf: caseId });
  const c = mysCaseLoad(nk, made.caseId) as any;
  // The same seed must give the same case; if the template changed since, the old case can't be replayed.
  if (JSON.stringify(c.truth) !== JSON.stringify(old.truth) || c.clues.length !== old.clues.length) {
    throw socError("This case can't be replayed any more.", 9);
  }
  mysGroupJoin(nk, c, "solo_" + run.replace(/-/g, "").substring(0, 20), [me], "", socNow());
  return JSON.stringify(mysOfflineCase(nk, c, socLang()));
}

// "Fastest solve" personal best per template (SYS-M7 step 5), for every solver; returns the caller's.
function mysCaseFileBest(nk: nkruntime.Nakama, solvers: string[], me: string, templateId: string, ms: number): { ms: number; best: number; new_best: boolean } {
  let mine = { ms: ms, best: ms, new_best: false };
  for (let i = 0; i < solvers.length; i++) {
    let best = 0;
    let improved = false;
    socUpdate(nk, [{ userId: solvers[i], key: "mystery_best", edit: function (v) {
      const old = Number(v[templateId] || 0);
      improved = old === 0 || ms < old;
      if (improved) {
        v[templateId] = ms;
      }
      best = improved ? ms : old;
    } }]);
    if (solvers[i] === me) {
      mine = { ms: ms, best: best, new_best: improved };
    }
  }
  return mine;
}
