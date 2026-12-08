// Crew offers and the trial job (DR-014). Decisions D-125, D-160. Extends crews.ts (B-16).
//
//   crew_offers_pref {offers: "off" | "played_with" | "open"} → {ok, offers}
//       off: nobody can send you offers (AC4, at once); played_with (default): only crews whose members played with
//       you in the last 14 days; open: also any crew (you're listed in the recruit list with your level).
//   crew_recruit_list                       → {people: [{user_id, username, level, why: "played_with" | "open"}]}
//   crew_offer_send {target, pitch}         → {ok}        leader / officers
//   crew_offers_list                        → {offers: [{offer_id, crew: {crew_id, name, emblem, size}, pitch, at}], pref}
//   crew_offer_respond {offer_id, accept}   → {ok, trial?: {crew_id, expires}}   declining is silent
//   crew_trial_decide {keep, user?}         → {ok, result: "waiting" | "member" | "parted"}
//       The player decides for themself; a leader / officer passes `user`. Both "keep" → member; any "part ways" →
//       the trial ends with no penalty and no visible record (AC7).
// Rules:
//   • AC1: an offer needs the target in a crew member's recent list (last 14 days), or the target opted in ("open").
//   • AC2: at most 20 offers per crew per day and 5 received per player per day (remote config `crew_offers`).
//   • AC3: no offer if the target and the sender (or any member) blocked each other; a crew never takes a player
//     who blocked, or was blocked by, any member (also enforced in socCrewAdd for every way in).
//   • AC5: a trial member is not a member: no vault, no armoury withdrawals, plans read-only (socCrewCan); crew chat
//     is allowed (Lead answer, Round 11).
//   • AC6: a trial runs until the crew's next job (socCrewTrialJob, called by the job system); after 72 h without a
//     job it simply ends. One active trial per player at a time (edge case).
//   • AC8: the pitch (≤ 80 characters) passes safetyCheck; anything flagged for review is refused.
// Storage: social/<user>/crew_offers {items: [{id, crew, by, pitch, at}]} (7 days), social/<user>/crew_offers_pref,
//          social/<user>/crew_trial {crew, at, expires}; crews/<id>.trials [{user, at, expires, job, crewKeep, playerKeep}];
//          crew_offers_open (system) {ids} — players who chose "open".

const CREW_OFFER_PREFS = ["off", "played_with", "open"];
const CREW_OFFER_KEEP_MS = 7 * SOC_DAY_MS;
const CREW_RECENT_MS = 14 * SOC_DAY_MS;
const CREW_TRIAL_MS = 72 * 60 * 60 * 1000;
const CREW_PITCH_MAX = 80;
const CREW_OPEN_KEEP = 2000;

function socCrewOfferCaps(nk: nkruntime.Nakama): { crewDay: number; playerDay: number } {
  const o = socTuneObj(socTuning(nk).crew_offers);
  return { crewDay: socTuneNum(o.crew_day, 20, 1, 200), playerDay: socTuneNum(o.player_day, 5, 1, 50) };
}

function socCrewOfferPref(nk: nkruntime.Nakama, user: string): string {
  const p = String(socRead(nk, user, "crew_offers_pref").offers || "");
  return CREW_OFFER_PREFS.indexOf(p) >= 0 ? p : "played_with";
}

// Did any member of crew c play with `user` in the last 14 days? (Recent lists keep 7 days today: D-106.)
function socCrewPlayedWith(nk: nkruntime.Nakama, c: { [key: string]: any }, user: string, now: number): boolean {
  const ids = (c.members || []).map(function (m: any) { return String(m.id); });
  const found = nk.storageRead(ids.map(function (id: string) { return { collection: SOC, key: "recent", userId: id }; }));
  for (let i = 0; i < found.length; i++) {
    const items: any[] = socPlain(found[i].value).items || [];
    if (items.some(function (it: any) { return it.user === user && now - Number(it.at) < CREW_RECENT_MS; })) {
      return true;
    }
  }
  return false;
}

function socCrewBlockedWith(nk: nkruntime.Nakama, c: { [key: string]: any }, user: string): boolean {
  return (c.members || []).some(function (m: any) { return m.id !== user && isBlocked(nk, String(m.id), user); });
}

// AC5: what a trial member may do. Actions: "vault", "armoury_withdraw", "plan_edit" (all refused for a trial
// member), "plan_read" (allowed). Members follow their role (later stories add more rules).
function socCrewCan(nk: nkruntime.Nakama, crewId: string, user: string, action: string): boolean {
  const c = socCrew(nk, crewId);
  if (!c) {
    return false;
  }
  if (socCrewHas(c, user)) {
    return true;
  }
  const trial = (c.trials || []).filter(function (t: any) { return t.user === user && socNow() < Number(t.expires); })[0];
  return !!trial && action === "plan_read";
}

// Drops trials that ran 72 h with no job (AC6); returns the crew's live trials.
function socCrewLiveTrials(c: { [key: string]: any }, now: number): any[] {
  return (c.trials || []).filter(function (t: any) { return t.job === true || now < Number(t.expires); });
}

function rpcCrewOffersPref(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const pref = String(parseJson(payload).offers || "");
  if (CREW_OFFER_PREFS.indexOf(pref) < 0) {
    throw socError("Bad request.", 3);
  }
  socWrite(nk, me, "crew_offers_pref", { offers: pref });
  socUpdate(nk, [{ collection: "crew_offers_open", userId: SYSTEM_USER, key: "ids", edit: function (v) {
    const ids: string[] = (socIsArray(v.ids) ? v.ids : []).filter(function (id: string) { return id !== me; });
    if (pref === "open") {
      ids.push(me);
    }
    v.ids = ids.slice(-CREW_OPEN_KEEP);
  } }]);
  if (pref === "off") {
    socWrite(nk, me, "crew_offers", { items: [] });   // AC4: every pending offer disappears at once
  }
  return JSON.stringify({ ok: true, offers: pref });
}

function rpcCrewRecruitList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const c = socCrewManager(nk, me);
  const now = socNow();
  const why: { [id: string]: string } = {};
  const ids = (c.members || []).map(function (m: any) { return String(m.id); });
  const found = nk.storageRead(ids.map(function (id: string) { return { collection: SOC, key: "recent", userId: id }; }));
  found.forEach(function (o) {
    (socPlain(o.value).items || []).forEach(function (it: any) {
      if (now - Number(it.at) < CREW_RECENT_MS) { why[String(it.user)] = "played_with"; }
    });
  });
  const open = nk.storageRead([{ collection: "crew_offers_open", key: "ids", userId: SYSTEM_USER }]);
  (open.length > 0 ? socPlain(open[0].value).ids || [] : []).slice(-200).forEach(function (id: string) {
    if (!why[id]) { why[id] = "open"; }
  });
  const people = Object.keys(why).filter(function (id) {
    return ids.indexOf(id) < 0 && socCrewOfferPref(nk, id) !== "off" && !socMyCrew(nk, id) && !socCrewBlockedWith(nk, c, id) &&
      (why[id] === "played_with" || socCrewOfferPref(nk, id) === "open");
  }).slice(0, 50);
  const profiles = socProfiles(nk, people);
  return JSON.stringify({ people: people.filter(function (id) { return profiles[id]; }).map(function (id) {
    return socWithLevel(nk, id, { user_id: id, username: String(profiles[id].username || ""), why: why[id] });
  }) });
}

function rpcCrewOfferSend(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  socRequireNoBan(nk, me, "connections");
  const c = socCrewManager(nk, me);
  const req = parseJson(payload);
  const target = targetFrom(payload, me);
  const now = socNow();
  const pref = socCrewOfferPref(nk, target);
  // One plain refusal for every "not possible" case, so the sender learns nothing about the target's settings or blocks.
  const refuse = function () { return socError("You can't send this player an offer.", 7); };
  if (pref === "off" || socCrewHas(c, target) || socMyCrew(nk, target) || socCrewBlockedWith(nk, c, target)) {
    throw refuse();
  }
  if (pref !== "open" && !socCrewPlayedWith(nk, c, target, now)) {
    throw refuse();                               // AC1
  }
  const raw = String(req.pitch || "").replace(/\s+/g, " ").trim();
  if (raw === "" || raw.length > CREW_PITCH_MAX) {
    throw socError("Write a short pitch (up to 80 characters).", 3);
  }
  const safe = safetyCheck(raw, { shieldContacts: true, filter: "standard" });
  if (safe.review.length > 0 || safe.scam.length > 0) {
    throw socError("That pitch can't be sent.", 3);   // AC8
  }
  const caps = socCrewOfferCaps(nk);
  // AC2: offers per crew per day, counted in the crew record (storage rows must belong to a real user).
  let crewFull = false;
  const day = Math.floor(now / SOC_DAY_MS);
  socCrewEdit(nk, c.id, function (v) {
    const count = v.offerDay === day ? Number(v.offerCount || 0) : 0;
    crewFull = count >= caps.crewDay;
    if (!crewFull) {
      v.offerDay = day;
      v.offerCount = count + 1;
    }
  });
  if (crewFull) {
    throw socError("Your crew has sent a lot of offers today.", 8);
  }
  let full = false;
  socUpdate(nk, [{ userId: target, key: "crew_offers", edit: function (v) {
    const items: any[] = socItems(v).filter(function (o: any) { return now - Number(o.at) < CREW_OFFER_KEEP_MS && o.crew !== c.id; });
    const today = socItems(v).filter(function (o: any) { return now - Number(o.at) < SOC_DAY_MS; }).length;
    full = today >= caps.playerDay;
    if (!full) {
      items.push({ id: nk.uuidv4(), crew: c.id, by: me, pitch: safe.text, at: now });
    }
    v.items = items.slice(-20);
  } }]);
  if (full) {
    throw refuse();                               // AC2: the player already got enough offers today
  }
  logger.info("crew offer sent");                 // telemetry, no ids
  return JSON.stringify({ ok: true });
}

function rpcCrewOffersList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const now = socNow();
  const pref = socCrewOfferPref(nk, me);
  if (pref === "off") {
    return JSON.stringify({ offers: [], pref: pref });
  }
  const out: any[] = [];
  socItems(socRead(nk, me, "crew_offers")).forEach(function (o: any) {
    const c = socCrew(nk, String(o.crew));
    if (!c || now - Number(o.at) >= CREW_OFFER_KEEP_MS || socCrewBlockedWith(nk, c, me)) {
      return;
    }
    out.push({ offer_id: o.id, crew: { crew_id: c.id, name: c.name, emblem: c.emblem, size: (c.members || []).length }, pitch: o.pitch, at: o.at });
  });
  return JSON.stringify({ offers: out, pref: pref });
}

function rpcCrewOfferRespond(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const id = String(req.offer_id || "");
  const now = socNow();
  const offer = socItems(socRead(nk, me, "crew_offers")).filter(function (o: any) { return o.id === id && now - Number(o.at) < CREW_OFFER_KEEP_MS; })[0];
  socUpdate(nk, [{ userId: me, key: "crew_offers", edit: function (v) {
    v.items = socItems(v).filter(function (o: any) { return o.id !== id; });
  } }]);
  if (!offer) {
    throw socError("This offer has expired.", 5);
  }
  if (req.accept !== true) {
    return JSON.stringify({ ok: true });          // declined: silent, no record
  }
  const c = socCrew(nk, String(offer.crew));
  if (!c || socCrewBlockedWith(nk, c, me)) {
    throw socError("This crew isn't available.", 7);
  }
  if (socMyCrew(nk, me)) {
    throw socError("Leave your crew first.", 7);
  }
  const mine = socRead(nk, me, "crew_trial");
  if (mine.crew && now < Number(mine.expires || 0)) {
    throw socError("Finish your current trial first.", 8);   // one active trial at a time
  }
  const expires = now + CREW_TRIAL_MS;
  socCrewEdit(nk, c.id, function (v) {
    v.trials = socCrewLiveTrials(v, now).filter(function (t: any) { return t.user !== me; })
      .concat([{ user: me, at: now, expires: expires, job: false, crewKeep: null, playerKeep: null }]);
  });
  socWrite(nk, me, "crew_trial", { crew: c.id, at: now, expires: expires });
  logger.info("crew offer accepted");
  return JSON.stringify({ ok: true, trial: { crew_id: c.id, expires: expires } });
}

// Called by the crew job system (DR-015) when a job with this trial member ends. Keeps the trial open for the
// decision (no 72-hour end once a job happened).
function socCrewTrialJob(nk: nkruntime.Nakama, crewId: string, user: string): void {
  socCrewEdit(nk, crewId, function (v) {
    (v.trials || []).forEach(function (t: any) { if (t.user === user && socNow() < Number(t.expires)) { t.job = true; } });
  });
}

function rpcCrewTrialDecide(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const keep = req.keep === true;
  const now = socNow();
  let crewId = "";
  let user = "";
  let side = "";
  if (req.user) {
    const c = socCrewManager(nk, me);
    crewId = c.id;
    user = socUserIdFrom(req, "user");
    side = "crew";
  } else {
    crewId = String(socRead(nk, me, "crew_trial").crew || "");
    user = me;
    side = "player";
  }
  let result = "";
  let problem = "";
  socCrewEdit(nk, crewId, function (v) {
    result = "";
    problem = "";
    const live = socCrewLiveTrials(v, now);
    const t = live.filter(function (x: any) { return x.user === user; })[0];
    if (!t) {
      problem = "There's no trial to decide.";
      return;
    }
    if (t.job !== true) {
      problem = "Decide after the trial job.";
      return;
    }
    if (side === "crew") { t.crewKeep = keep; } else { t.playerKeep = keep; }
    if (t.crewKeep === false || t.playerKeep === false) {
      result = "parted";                          // no penalty, no visible record (AC7)
    } else if (t.crewKeep === true && t.playerKeep === true) {
      result = "member";
    } else {
      result = "waiting";
    }
    v.trials = live.filter(function (x: any) { return result === "waiting" || x.user !== user; });
  });
  if (problem !== "") {
    throw socError(problem, 9);
  }
  if (result !== "waiting") {
    socEditIfExists(nk, user, "crew_trial", function (v) { if (v.crew === crewId) { v.crew = ""; v.expires = 0; } });
  }
  if (result === "member") {
    socCrewAdd(nk, crewId, user);                 // checks blocks and room again
  }
  logger.info("crew trial " + result);            // telemetry: trial outcomes, no ids
  return JSON.stringify({ ok: true, result: result });
}
