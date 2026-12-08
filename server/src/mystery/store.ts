// Storing built cases on the server (SYS-M1 step 6). Collection `mystery_case`: owned by the system user, no client
// read or write. Cases are per World (D-50: many Worlds later), so every case belongs to a world id.
//
//   mysCaseCreate(nk, logger, worldId, caseNo, templateId, salt, mode?) → {caseId, templateId}
//   mysCaseForMatch(nk, matchId, templateId) → caseId   (one Clue Hunt case per match; same match → same case)
//   mode: "clue_hunt" (shared by several groups, SYS-M4), "case_file" (SYS-M7), "first_night" (DR-009), "world".
//     • seed = hash(salt, worldId, caseNo) (edge case "seed collides": an index object per World and seed is written
//       with version "*", so the same seed is never used twice in one World; a collision re-hashes, up to 5 times);
//     • the case is built (SYS-M1) and checked (SYS-M2); every player text passes text_safety.ts at build time;
//     • a broken template is logged and refused ("template flagged broken"); nothing is served.
//   mysCaseLoad(nk, caseId) → the full case (server only) or null.
//   mysCaseFixClues(nk, logger, caseId, clues) → {difficulty}   (SYS-M2 edge case "a clue was hot-fixed after launch":
//     the fixed case must pass the checker and text safety before it replaces the old one; same clue ids, versioned
//     write so a fix never overwrites a newer one. The truth can't change.)
// The case object keeps the template version it was built with, so editing a template never changes a live case.

const MYS_CASES = "mystery_case";
const MYS_INDEX = "mystery_case_index";

function mysWorldOk(worldId: string): boolean {
  return /^[a-z0-9_-]{1,40}$/.test(String(worldId));
}

// Verdicts of the strict filter per sentence, remembered (B-39: checking whole texts took ~20 ms per case; case texts
// are built from a few template sentences, so most are seen before). Pure: the word lists only change with a deploy.
// Created on first use, never at load: Nakama freezes every object that exists when the module finishes loading, and
// writing into a frozen memo threw "object is not extensible" — which broke building every case on the real server (L-5).
let mysSafeMemo: { [text: string]: boolean } | null = null;
let mysSafeMemoSize = 0;

function mysSentenceSafe(text: string): boolean {
  const known = mysSafeMemo !== null ? mysSafeMemo[text] : undefined;
  if (known !== undefined) {
    return known;
  }
  const r = safetyCheck(text, { shieldContacts: true, filter: "strict" });
  const ok = !(r.contactHidden || r.masked.length > 0 || r.review.length > 0 || r.text !== text);
  try {
    if (mysSafeMemo === null || mysSafeMemoSize >= 20000) {
      mysSafeMemo = {};
      mysSafeMemoSize = 0;
    }
    mysSafeMemo[text] = ok;
    mysSafeMemoSize++;
  } catch (e) {
    mysSafeMemo = null;                           // a memo we can't write is only slower, never wrong
  }
  return ok;
}

// A text is safe when each of its sentences is (filter phrases never span a full stop).
function mysTextOk(text: string): boolean {
  const parts = String(text).match(/[^.।:!?]+[.।:!?]?/g) || [];
  for (let i = 0; i < parts.length; i++) {
    const p = parts[i].replace(/^\s+|\s+$/g, "");
    if (p !== "" && !mysSentenceSafe(p)) {
      return false;
    }
  }
  return true;
}

// Every player-facing text of a case passes the strict chat filter with nothing masked, flagged or hidden.
function mysTextSafe(t: MysTemplate, c: MysCase): boolean {
  const texts: string[] = [];
  for (let l = 0; l < MYS_LANGS.length; l++) {
    const pub = mysPublicCase(t, "", MYS_LANGS[l]);
    texts.push(pub.title, pub.story);
    pub.slots.forEach(function (s: any) {
      texts.push(s.label);
      s.candidates.forEach(function (x: any) { texts.push(x.name); });
    });
    c.clues.forEach(function (x) { texts.push(x.text[MYS_LANGS[l]]); });
  }
  for (let i = 0; i < texts.length; i++) {
    if (!mysTextOk(texts[i])) {
      return false;
    }
  }
  return true;
}

// The server's own secret salt for seeds: made once (a random id) and kept in server-only storage. No env value
// or cost needed (D-151); never logged or returned.
function mysSalt(nk: nkruntime.Nakama): string {
  for (let i = 0; i < 3; i++) {
    const got = nk.storageRead([{ collection: MYS_INDEX, key: "salt", userId: SYSTEM_USER }]);
    if (got.length > 0) {
      return String((got[0].value as any).salt || "");
    }
    try {
      nk.storageWrite([{ collection: MYS_INDEX, key: "salt", userId: SYSTEM_USER, value: { salt: nk.uuidv4() },
        permissionRead: 0, permissionWrite: 0, version: "*" }]);
    } catch (e) {
      // another server made it at the same moment: read theirs
    }
  }
  throw new Error("no mystery salt");
}

function mysCaseCreate(nk: nkruntime.Nakama, logger: nkruntime.Logger | null, worldId: string, caseNo: number,
  templateId: string, salt: string, mode?: string): { caseId: string; templateId: string } {
  if (!mysWorldOk(worldId) || !(caseNo >= 0) || Math.floor(caseNo) !== caseNo) {
    throw new Error("bad world id or case number");
  }
  return mysCaseWrite(nk, logger, "w_" + worldId + "_n_" + caseNo, worldId, caseNo, mysSeedFor(worldId, caseNo, salt),
    templateId, mode || "world");
}

// SYS-M6 hand-off: one Clue Hunt case per match. find_match (Lead) calls this and puts case_id in the allocation.
// Calling it again for the same match gives the same case.
function mysCaseForMatch(nk: nkruntime.Nakama, matchId: string, templateId: string): string {
  if (!/^[A-Za-z0-9._-]{1,80}$/.test(String(matchId))) {
    throw new Error("bad match id");
  }
  const key = "m_" + matchId;
  let last = "";
  for (let i = 0; i < 2; i++) {
    const got = nk.storageRead([{ collection: MYS_INDEX, key: key, userId: SYSTEM_USER }]);
    if (got.length > 0) {
      return String((got[0].value as any).caseId);
    }
    try {
      return mysCaseWrite(nk, null, key, "match", 0, mysHash(mysSalt(nk) + "|match|" + matchId), templateId, "clue_hunt").caseId;
    } catch (e) {
      last = String((e as any).message || e);
      if (last.indexOf("flagged broken") >= 0) {
        throw e;
      }
      // the same match was created at the same moment by another call: read it
    }
  }
  throw new Error("case for match not created: " + last.substring(0, 200));
}

function mysCaseWrite(nk: nkruntime.Nakama, logger: nkruntime.Logger | null, caseKey: string, worldId: string, caseNo: number,
  firstSeed: number, templateId: string, mode: string, extra?: { [key: string]: any }): { caseId: string; templateId: string } {
  if (nk.storageRead([{ collection: MYS_INDEX, key: caseKey, userId: SYSTEM_USER }]).length > 0) {
    throw new Error("case already exists");
  }
  let seed = firstSeed;
  for (let k = 0; k < 5; k++) {
    if (nk.storageRead([{ collection: MYS_INDEX, key: "w_" + worldId + "_s_" + seed, userId: SYSTEM_USER }]).length === 0) {
      break;
    }
    seed = mysHash(seed + "|" + (k + 1));
  }
  const t = mysTemplateById(templateId);
  const built = mysBuildCase(templateId, seed);
  if (!t || !built.ok || !built.case || !mysTextSafe(t, built.case)) {
    if (logger) {
      logger.warn("mystery template flagged broken: " + String(templateId).substring(0, 40));
    }
    throw new Error("template flagged broken");
  }
  const caseId = nk.uuidv4();
  const now = socNow();
  const value: { [key: string]: any } = { caseId: caseId, worldId: worldId, caseNo: caseNo, mode: mode, createdAt: now };
  for (const x in (extra || {})) {
    value[x] = (extra as any)[x];                 // e.g. replay: true (SYS-M7)
  }
  const c = built.case as any;
  for (const f in c) {
    value[f] = c[f];
  }
  // One write: the case, its index and its (world, seed) index. Version "*" means "only if new", so two servers
  // creating the same case at once can't both succeed.
  nk.storageWrite([
    { collection: MYS_CASES, key: caseId, userId: SYSTEM_USER, value: value, permissionRead: 0, permissionWrite: 0, version: "*" },
    { collection: MYS_INDEX, key: caseKey, userId: SYSTEM_USER, value: { caseId: caseId }, permissionRead: 0, permissionWrite: 0, version: "*" },
    { collection: MYS_INDEX, key: "w_" + worldId + "_s_" + seed, userId: SYSTEM_USER, value: { caseId: caseId }, permissionRead: 0, permissionWrite: 0, version: "*" },
  ]);
  if (logger) {
    logger.info("mystery case built template=" + t.id + " tries=" + built.tries + " difficulty=" + built.difficulty);   // no player ids
  }
  return { caseId: caseId, templateId: t.id };
}

function mysCaseLoad(nk: nkruntime.Nakama, caseId: string): MysCase | null {
  if (!/^[0-9a-f-]{36}$/.test(String(caseId))) {
    return null;
  }
  const got = nk.storageRead([{ collection: MYS_CASES, key: caseId, userId: SYSTEM_USER }]);
  const c = got.length > 0 ? (got[0].value as any) : null;
  if (c && String(c.templateId).indexOf("cc_") === 0) {
    mysCommunityWarm(nk, String(c.templateId));    // SYS-D8: a community case's template lives in storage
  }
  return c;
}

function mysCaseFixClues(nk: nkruntime.Nakama, logger: nkruntime.Logger | null, caseId: string, clues: MysClue[]): { difficulty: number } {
  if (!/^[0-9a-f-]{36}$/.test(String(caseId))) {
    throw new Error("bad case id");
  }
  const got = nk.storageRead([{ collection: MYS_CASES, key: caseId, userId: SYSTEM_USER }]);
  if (got.length === 0) {
    throw new Error("no such case");
  }
  const old = got[0].value as any;
  const t = mysTemplateById(String(old.templateId));
  const ids = function (list: MysClue[]) { return list.map(function (x) { return x.clueId; }).sort().join(","); };
  if (!t || ids(clues) !== ids(old.clues)) {
    throw new Error("a fix must keep the same clues");
  }
  const fixed: MysCase = { templateId: old.templateId, templateVersion: old.templateVersion, seed: old.seed, subSeed: old.subSeed,
    truth: old.truth, clues: clues };
  const verdict = mysCheckCase(t, fixed, { clueHunt: true });
  if (!verdict.ok || !mysTextSafe(t, fixed)) {
    if (logger) {
      logger.warn("mystery clue fix refused: " + (verdict.failedRule || "text"));
    }
    throw new Error("fix refused: " + (verdict.failedRule || "text safety"));
  }
  const value: { [key: string]: any } = {};
  for (const f in old) {
    value[f] = old[f];
  }
  value.clues = clues;
  value.fixedAt = socNow();
  value.fixes = Number(old.fixes || 0) + 1;
  nk.storageWrite([{ collection: MYS_CASES, key: caseId, userId: SYSTEM_USER, value: value, permissionRead: 0, permissionWrite: 0,
    version: got[0].version }]);
  mysRefundAttempts(nk, caseId);   // SYS-M6 edge case: attempts used so far are refunded
  return { difficulty: verdict.difficulty };
}
