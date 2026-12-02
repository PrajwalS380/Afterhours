// The final accusation, escalating hints and the Drift date (DR-023, ₹0 code per D-203). Decision D-181.
//
//   mystery_vault_open {world_id, user_id, ref}   SERVERS ONLY: a player opened the final vault (the season's vault
//                                     point, once a final clue is out) → their crew may accuse for 30 minutes
//   mystery_final_accuse {world_id, answer: {slot: candidate}} → {correct, first?, drift_at?}
//                                     structured, compared exactly to the truth (AC2); attempts per crew per week and a
//                                     cooldown after a wrong one (data, AC3); every accusation is a World event (AC7)
//   mystery_drift_set {world_id, at?, cancel?, reason}  (admins) postpone or cancel the Drift, audited (AC6)
// The time-locks themselves are in season.ts (mysTimeLockAt, night clock: AC4).
// A wrong accusation: Heat for the crew, the cooldown, and a true hint for RIVAL crews ("it wasn't X", taken from a part
// the accuser got wrong). A correct one: the season is solved; the first server-accepted write wins and later correct
// ones get "second" recognition; the Drift is set for a weekend night at least 3 days ahead and announced.
// Hints (AC5): when the World is stuck (no clue found for `stuck_days`) or the season reaches its hint week, a level is
// added every `every_days`: louder clues (districts of free clues), NPC rumours (true "it wasn't X"), public clue drops.
// Rumours keep coming until every wrong answer is public, so every season ends.

const MYS_FINAL_DEFAULTS = { attempts_per_week: 2, cooldown_hours: 24, stuck_days: 4, every_days: 3,
  levels: ["louder", "rumour", "rumour", "public_clue", "rumour", "public_clue"] };
const MYS_VAULT_MS = 30 * 60000;
const MYS_HINT_TEXTS: { [key: string]: { [lang: string]: string } } = {
  rumour: { en: "Word on the street: {slot} wasn't {name}.", hi: "गली में चर्चा: {slot} — {name} नहीं था।", hinglish: "Gali mein charcha: {slot} — {name} nahi tha." },
  louder: { en: "Free clues are out in: {list}.", hi: "खुले सुराग यहाँ हैं: {list}।", hinglish: "Khule clues yahan hain: {list}." },
  vault: { en: "The final vault is at {place}.", hi: "आख़िरी तिजोरी {place} में है।", hinglish: "Aakhri tijori {place} mein hai." },
};

function mysFinalRules(nk: nkruntime.Nakama): { attempts: number; cooldownMs: number; stuckMs: number; everyMs: number; levels: string[] } {
  const t = socTuneObj(socTuning(nk).mystery_final);
  const lv = socIsArray(t.levels) ? t.levels.filter(function (x: any) { return ["louder", "rumour", "public_clue"].indexOf(String(x)) >= 0; }) : MYS_FINAL_DEFAULTS.levels;
  return { attempts: socTuneNum(t.attempts_per_week, MYS_FINAL_DEFAULTS.attempts_per_week, 1, 20),
    cooldownMs: socTuneNum(t.cooldown_hours, MYS_FINAL_DEFAULTS.cooldown_hours, 0, 24 * 14) * 3600000,
    stuckMs: socTuneNum(t.stuck_days, MYS_FINAL_DEFAULTS.stuck_days, 1, 60) * SOC_DAY_MS,
    everyMs: socTuneNum(t.every_days, MYS_FINAL_DEFAULTS.every_days, 1, 30) * SOC_DAY_MS, levels: lv.length > 0 ? lv : ["rumour"] };
}

// Wrong (slot, candidate) pairs in a fixed seeded order: rumours and rival hints are drawn from these.
function mysFinalWrongs(t: MysTemplate, st: { [key: string]: any }): { slot: string; id: string }[] {
  const out: { slot: string; id: string }[] = [];
  t.slots.forEach(function (s) { s.candidates.forEach(function (c) { if (c.id !== st.season.truth[s.id]) { out.push({ slot: s.id, id: c.id }); } }); });
  return mysShuffle(mysRng(mysHash("hints|" + st.season.seed)), out);
}

function mysFinalHintText(t: MysTemplate, h: { slot: string; id: string }, lang: string): string {
  const s = t.slots.filter(function (x) { return x.id === h.slot; })[0];
  const c = s ? s.candidates.filter(function (x) { return x.id === h.id; })[0] : null;
  if (!s || !c) { return ""; }
  return MYS_HINT_TEXTS.rumour[mysLang(lang)].replace("{slot}", (s.label as any)[mysLang(lang)]).replace("{name}", (c.name as any)[mysLang(lang)]);
}

// The next weekend night (Saturday 8 PM IST) at least 3 days ahead.
function mysDriftDate(now: number): number {
  const ist = now + 330 * 60000;
  let d = Math.floor(ist / SOC_DAY_MS) * SOC_DAY_MS + 20 * 3600000;
  while (new Date(d).getUTCDay() !== 6 || d - ist < 3 * SOC_DAY_MS) {
    d += SOC_DAY_MS;
  }
  return d - 330 * 60000;
}

function rpcMysteryVaultOpen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user_id");
  const st = mysSeasonLoad(nk, worldId);
  const w = wldRecord(nk, worldId);
  const crew = user ? socMyCrew(nk, user) : null;
  if (!st || !w || !crew || st.state !== "open") {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  const finalOut = (st.season.clues || []).some(function (c: any) { return c.tier === "final" && mysSeasonUnlocked(w, st, c, now); });
  if (!finalOut) {
    return JSON.stringify({ ok: false });           // the vault stays shut until a final clue is out
  }
  socUpdate(nk, [{ collection: MYS_SEASONS, userId: SYSTEM_USER, key: worldId, edit: function (v) {
    v.vaultOpen = v.vaultOpen || {};
    v.vaultOpen[crew.id] = now + MYS_VAULT_MS;
  } }]);
  return JSON.stringify({ ok: true, until: now + MYS_VAULT_MS });
}

function rpcMysteryFinalAccuse(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const st = mysSeasonLoad(nk, worldId);
  const t = st ? mysSeasonTemplateById(st.season.templateId) : null;
  const crew = socMyCrew(nk, me);
  if (!st || !t) {
    throw socError("No such World.", 5);
  }
  if (!crew) {
    throw socError("You're not in a crew.", 7);
  }
  const answer = mysCheckAnswer(t, req.answer);      // AC2: every slot, a real candidate, no free text
  const now = socNow();
  const rules = mysFinalRules(nk);
  if (Number((st.vaultOpen || {})[crew.id] || 0) < now) {
    throw socError("Open the final vault first.", 7);
  }
  const correct = t.slots.every(function (s) { return answer[s.id] === st.season.truth[s.id]; });
  let result: { [key: string]: any } = {};
  let problem = "";
  socUpdate(nk, [{ collection: MYS_SEASONS, userId: SYSTEM_USER, key: worldId, edit: function (v) {
    problem = "";
    result = {};
    const tries: any[] = (socIsArray(v.accusations) ? v.accusations : []).filter(function (a: any) { return a.crew === crew.id; });
    const week = tries.filter(function (a: any) { return now - Number(a.at) < 7 * SOC_DAY_MS; });
    const lastWrong = tries.filter(function (a: any) { return !a.correct; }).map(function (a: any) { return Number(a.at); }).sort().pop() || 0;
    if (v.state === "solved" && v.solvedBy === crew.id) { problem = "done"; return; }
    if (week.length >= rules.attempts) { problem = "limit"; return; }               // AC3
    if (now - lastWrong < rules.cooldownMs) { problem = "cooldown"; return; }
    v.accusations = (socIsArray(v.accusations) ? v.accusations : []).concat([{ crew: crew.id, by: me, at: now, correct: correct }]).slice(-200);
    if (correct && v.state === "open") {
      v.state = "solved"; v.solvedBy = crew.id; v.solvedAt = now;
      v.drift = { at: mysDriftDate(now), status: "scheduled" };
      result = { correct: true, first: true, drift_at: v.drift.at };
    } else if (correct) {
      v.seconds = (socIsArray(v.seconds) ? v.seconds : []).filter(function (c: string) { return c !== crew.id; }).concat([crew.id]);
      result = { correct: true, first: false };       // edge case: second recognition
    } else {
      // A true hint for rivals, from a part this crew got wrong (never says which parts were right).
      const wrongPart = t.slots.filter(function (s) { return answer[s.id] !== v.season.truth[s.id]; })
        .map(function (s) { return { slot: s.id, id: answer[s.id] }; });
      const pick = wrongPart[mysPick(mysRng(mysHash(crew.id + "|" + now)), wrongPart.length)];
      v.rivalHints = (socIsArray(v.rivalHints) ? v.rivalHints : []).concat([{ not: crew.id, slot: pick.slot, id: pick.id, at: now }]).slice(-50);
      result = { correct: false };
    }
  } }]);
  if (problem === "done") {
    throw socError("Your crew already solved it.", 7);
  }
  if (problem === "limit") {
    throw socError("Your crew has used this week's accusations.", 8);
  }
  if (problem === "cooldown") {
    throw socError("Your crew has to wait before accusing again.", 8);
  }
  const events: any[] = [{ type: "final_accusation", at: now, by: "mystery", visibility: "public", actors: [crew.id],
    data: { crew: crew.id, correct: result.correct === true, first: result.first === true } }];   // AC7: no answer content
  if (!result.correct) {
    events.push({ type: "heat", at: now, by: "mystery", visibility: "crew", actors: [crew.id], data: { crew: crew.id, delta: 15 } });
  }
  if (result.first) {
    events.push({ type: "drift_scheduled", at: now, by: "mystery", visibility: "public", actors: [crew.id], data: { crew: crew.id, drift_at: result.drift_at } });
  }
  wldAppend(nk, worldId, events);
  wldApplyPending(nk, worldId);
  logger.info("final accusation correct=" + (result.correct === true));   // telemetry, no ids
  return JSON.stringify(result);
}

function rpcMysteryDriftSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const reason = String(req.reason || "").trim().substring(0, 200);
  const st = mysSeasonLoad(nk, worldId);
  const at = Number(req.at || 0);
  if (!st || st.state !== "solved" || reason === "" || (req.cancel !== true && !(at > socNow()))) {
    throw socError("Bad request.", 3);
  }
  let drift: any = null;
  socUpdate(nk, [{ collection: MYS_SEASONS, userId: SYSTEM_USER, key: worldId, edit: function (v) {
    v.drift = req.cancel === true ? { at: Number((v.drift || {}).at || 0), status: "cancelled" } : { at: at, status: "scheduled" };
    drift = v.drift;
  } }]);
  socAudit(nk, admin, "drift_set", { world: worldId, at: drift.at, status: drift.status, reason: reason });
  wldAppend(nk, worldId, [{ type: "drift_changed", at: socNow(), by: "staff", visibility: "public", actors: [], data: { drift_at: drift.at, status: drift.status } }]);
  return JSON.stringify({ ok: true, drift: drift });
}

// Hourly (from mysSeasonTick): stuck detection and the next hint level (AC5).
function mysFinalHintTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  const st = mysSeasonLoad(nk, worldId);
  const t = st ? mysSeasonTemplateById(st.season.templateId) : null;
  if (!st || !t || st.state !== "open") {
    return;
  }
  const rules = mysFinalRules(nk);
  const found = Object.keys(wldPart(nk, worldId, "clues").clues || {}).filter(function (id) { return /^gm\d+$/.test(id); }).length;
  socUpdate(nk, [{ collection: MYS_SEASONS, userId: SYSTEM_USER, key: worldId, edit: function (v) {
    if (Number(v.found || 0) !== found) {
      v.found = found;
      v.progressAt = now;                            // progress resets the stuck clock
    }
    const quietFor = now - Number(v.progressAt || v.opened);
    const late = mysSeasonWeek(v, now) >= t.hintsFromWeek;
    const level = Number(v.hintLevel || 0);
    const due = level === 0 ? (late || quietFor >= rules.stuckMs) : now - Number(v.hintAt || 0) >= rules.everyMs && (late || quietFor >= rules.stuckMs);
    if (!due) { return; }
    v.hintLevel = level + 1;
    v.hintAt = now;
    const kind = level < rules.levels.length ? rules.levels[level] : "rumour";   // past the list: rumours until the end
    v.hints = socIsArray(v.hints) ? v.hints : [];
    if (kind === "rumour") {
      const used = v.hints.filter(function (h: any) { return h.kind === "rumour"; }).length;
      const w = mysFinalWrongs(t, v)[used];
      if (w) { v.hints.push({ kind: "rumour", slot: w.slot, id: w.id, at: now }); }
    } else if (kind === "public_clue") {
      const pub = v.hints.filter(function (h: any) { return h.kind === "public_clue"; }).map(function (h: any) { return h.clue; });
      const order = ["final", "faction", "district", "street"];
      const next = (v.season.clues || []).filter(function (c: any) { return !c.herring && pub.indexOf(c.clueId) < 0; })
        .sort(function (a: any, b: any) { return order.indexOf(a.tier) - order.indexOf(b.tier) || a.clueId.localeCompare(b.clueId); })[0];
      if (next) { v.hints.push({ kind: "public_clue", clue: next.clueId, at: now }); }
    } else {
      v.hints.push({ kind: "louder", at: now });
    }
  } }]);
}

// Extra lines for mystery_progress (called from season.ts): the vault, hints, rival hints, the Drift.
function mysFinalProgress(nk: nkruntime.Nakama, me: string, worldId: string, st: { [key: string]: any }, out: { [key: string]: any }, now: number): void {
  const t = mysSeasonTemplateById(st.season.templateId);
  const w = wldRecord(nk, worldId);
  if (!t || !w) { return; }
  const lang = socLang();
  const crew = socMyCrew(nk, me);
  const lines: string[] = [];
  const finalOut = (st.season.clues || []).some(function (c: any) { return c.tier === "final" && mysSeasonUnlocked(w, st, c, now); });
  if (finalOut) {
    const p = turfRules(nk).points.filter(function (x) { return x.id === st.season.vault; })[0];
    lines.push(MYS_HINT_TEXTS.vault[mysLang(lang)].replace("{place}", p ? p.name : st.season.vault));
  }
  const held = wldPart(nk, worldId, "clues").clues || {};
  (socIsArray(st.hints) ? st.hints : []).forEach(function (h: any) {
    if (h.kind === "rumour") {
      lines.push(mysFinalHintText(t, h, lang));
    } else if (h.kind === "public_clue") {
      const c = (st.season.clues || []).filter(function (x: any) { return x.clueId === h.clue; })[0];
      if (c) { lines.push(mysPublicClue(c, lang).text); }
    } else {
      const districts: string[] = [];
      (st.season.clues || []).forEach(function (c: any) {
        if (!(held[c.clueId] && held[c.clueId].holder) && mysSeasonUnlocked(w, st, c, now) && districts.indexOf(c.spawnTag) < 0) { districts.push(c.spawnTag); }
      });
      if (districts.length > 0) { lines.push(MYS_HINT_TEXTS.louder[mysLang(lang)].replace("{list}", districts.join(", "))); }
    }
  });
  if (crew) {
    (socIsArray(st.rivalHints) ? st.rivalHints : []).filter(function (h: any) { return h.not !== crew.id; }).forEach(function (h: any) {
      lines.push(mysFinalHintText(t, h, lang));
    });
  }
  out.hint_level = Number(st.hintLevel || 0);
  out.hints = lines.filter(function (x) { return x !== ""; });
  if (st.state === "solved") {
    const names: { [id: string]: string } = {};
    out.solved_by = wldCrewName(nk, String(st.solvedBy), names);
    out.drift = st.drift ? { at: st.drift.at, status: st.drift.status } : null;
  }
}
