// Tip feed, rumours, fame and public-figure mode (DR-074, ₹0 code per D-203). Decision D-191.
//
//   tips_get {world_id, district?, type?}   → {tips: [{at, type, text}]}   PUBLIC World events only (AC1)
//   rumour_start {world_id, target_kind, target, topic, district}  → {rumour_id}   costs 300 World money (sink);
//                     targets are crews, businesses or officials (judges) only, never a player's private life (AC2);
//                     text is a fixed template (no free text), so it can't be turned into an insult
//   rumours_get {world_id, district}        → rumours that have reached the district (1 district per city hour)
//   rumour_disprove {world_id, rumour_id, evidence: [{case_id, item}]}   the target's side or a reporter; needs real
//                     DR-059 evidence items; only a false rumour can be disproved; its source loses 20 reputation (AC3)
//   rumour_report {world_id, rumour_id}     3 different reporters → removed, source −10 reputation, moderators told
//   fame_get {world_id, user_id?}           → {score, tier}   from verified World events only (AC4)
// Rumour truth is worked out by the server from game state when the rumour starts and never leaves it (AC3).
// Fame: heist 20, trial win 15, escape 10, solving the Great Mystery 40; a repeat with the same other side within 7
// days counts half, then a quarter… (staged events); decays 5 % a week; tiers 1–5 at 0 / 25 / 60 / 120 / 250.
// Public-figure mode (AC5, privacy settings public_figure and stranger_limits, enforced in socPrivacy and
// connection requests): online status hidden, the strict chat filter for others' messages, connection requests only
// from people you played with and at most 10 a day. "auto" turns it on at fame tier ≥ 4 (any World); strict stranger
// limits are on by default for public figures and for players whose private identity is woman; anyone can choose them.

const PRESS_DISTRICTS = ["docks", "market", "old_port", "harbour", "rail", "temple"];
const PRESS_RUMOUR_COST = 300;
const PRESS_TOPICS: { [kind: string]: string[] } = {
  crew: ["hiding_loot", "secret_alliance", "losing_turf"],
  business: ["laundering", "behind_on_upkeep"],
  official: ["bribed_official"],
};
const PRESS_RUMOUR_TEXTS: { [topic: string]: { [lang: string]: string } } = {
  hiding_loot: { en: "Word is {target} is sitting on dirty money.", hi: "सुना है {target} के पास काला पैसा छिपा है।", hinglish: "Suna hai {target} ke paas kaala paisa chhupa hai." },
  secret_alliance: { en: "Word is {target} has a secret ally in a war.", hi: "सुना है {target} का किसी जंग में गुप्त साथी है।", hinglish: "Suna hai {target} ka kisi jung mein secret saathi hai." },
  losing_turf: { en: "Word is {target} lost ground this week.", hi: "सुना है {target} ने इस हफ़्ते ज़मीन खोई।", hinglish: "Suna hai {target} ne is hafte zameen khoi." },
  laundering: { en: "Word is {target} washes money in the back room.", hi: "सुना है {target} पीछे के कमरे में पैसा धोता है।", hinglish: "Suna hai {target} back room mein paisa dhota hai." },
  behind_on_upkeep: { en: "Word is {target} can't pay its bills.", hi: "सुना है {target} अपने बिल नहीं चुका पा रहा।", hinglish: "Suna hai {target} apne bill nahi chuka pa raha." },
  bribed_official: { en: "Word is {target} takes envelopes.", hi: "सुना है {target} लिफ़ाफ़े लेता है।", hinglish: "Suna hai {target} lifaafe leta hai." },
};
const PRESS_FAME: { [kind: string]: number } = { heist: 20, trial: 15, escape: 10, mystery: 40 };
const PRESS_TIERS = [0, 25, 60, 120, 250];

// ---------------------------------------------------------------- tip feed

function rpcTipsGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const district = String(req.district || "");
  const type = String(req.type || "");
  const top = Number(w.seq || 0);
  const names: { [id: string]: string } = {};
  const lang = socLang();
  const tips = wldReadEvents(nk, worldId, top - 499, top).filter(function (e) {
    // AC1: only public events, never rolled back, never about someone the reader blocked.
    return e.visibility === "public" && e.rolled_back !== true && (type === "" || e.type === type) &&
      (district === "" || String((e.data || {}).district || "") === district) &&
      !(e.actors || []).some(function (a: string) { return SOC_UUID.test(a) && isBlocked(nk, me, a); });
  }).map(function (e) { return { at: e.at, type: e.type, text: wldEventText(nk, e, lang, names).text }; })
    .filter(function (t) { return t.text !== ""; }).slice(-50).reverse();
  return JSON.stringify({ tips: tips });
}

// ---------------------------------------------------------------- rumours

function pressTruth(nk: nkruntime.Nakama, worldId: string, kind: string, target: string, topic: string, now: number): boolean {
  if (topic === "hiding_loot") { return Number((bankRead(nk, worldId, target) || {}).dirty || 0) > 0; }
  if (topic === "secret_alliance") {
    return (warIndex(nk, worldId).open || []).some(function (id: string) {
      const w = warRead(nk, worldId, id);
      return w && w.state !== "ended" && ((w.allies.attacker || []).indexOf(target) >= 0 || (w.allies.defender || []).indexOf(target) >= 0);
    });
  }
  if (topic === "losing_turf") {
    const w = wldRecord(nk, worldId);
    const top = Number(w ? w.seq : 0);
    return wldReadEvents(nk, worldId, top - 499, top).some(function (e) {
      return now - Number(e.at) < 7 * SOC_DAY_MS && e.type === "turf_lost" && (e.actors || []).indexOf(target) >= 0;
    });
  }
  const biz = bizState(nk, worldId).props[target];
  if (topic === "laundering") { return !!biz && Number(biz.volume || 0) > 0; }
  if (topic === "behind_on_upkeep") { return !!biz && !!biz.unpaidSince; }
  return false;                                       // there is no bribery of judges in the game: always false
}

function pressTargetName(nk: nkruntime.Nakama, worldId: string, kind: string, target: string): string {
  if (kind === "crew") { const c = socCrew(nk, target); return c ? c.name : ""; }
  if (kind === "business") { const p = bizProperty(target); return p ? p.name : ""; }
  return "Judge " + String(socRead(nk, target, "profile").username || "");
}

function pressRumours(nk: nkruntime.Nakama, worldId: string): any[] {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_rumours", userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value).items || [] : [];
}

function rpcRumourStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const kind = String(req.target_kind || "");
  const target = String(req.target || "");
  const topic = String(req.topic || "");
  const district = String(req.district || "");
  if (!wldRecord(nk, worldId) || !wldChar(nk, me, worldId) || !PRESS_TOPICS[kind] || PRESS_TOPICS[kind].indexOf(topic) < 0 ||
      PRESS_DISTRICTS.indexOf(district) < 0) {
    throw socError("Bad request.", 3);             // AC2: only these kinds and topics exist
  }
  // The target must be real; blocked people are never involved.
  let blockedWith = false;
  if (kind === "crew") {
    const c = socCrew(nk, target);
    if (!c) { throw socError("Bad request.", 3); }
    blockedWith = (c.members || []).some(function (m: any) { return isBlocked(nk, me, String(m.id)); });
  } else if (kind === "business") {
    const s = bizState(nk, worldId).props[target];
    if (!s || !s.owner) { throw socError("Bad request.", 3); }
    blockedWith = isBlocked(nk, me, s.owner);
  } else {
    const judges: string[] = (socPlain((nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_judges", userId: SYSTEM_USER }])[0] || { value: {} }).value).ids || []);
    if (judges.indexOf(target) < 0) { throw socError("Bad request.", 3); }   // only officials' public role, never a private player
    blockedWith = isBlocked(nk, me, target);
  }
  if (blockedWith) {
    throw socError("You can't start a rumour about them.", 7);
  }
  socRateLimit(nk, me, "rumour", 3, SOC_DAY_MS, "You've started a lot of rumours today.");
  wldSpend(nk, me, worldId, PRESS_RUMOUR_COST, "rumour", topic);
  const now = socNow();
  const id = nk.uuidv4();
  const truth = pressTruth(nk, worldId, kind, target, topic, now);
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_rumours", edit: function (v) {
    v.items = (socIsArray(v.items) ? v.items : []).filter(function (r: any) { return now - Number(r.at) < 7 * SOC_DAY_MS; })
      .concat([{ id: id, source: me, kind: kind, target: target, topic: topic, district: district, at: now, truth: truth, reports: [], status: "live" }]).slice(-300);
  } }]);
  return JSON.stringify({ ok: true, rumour_id: id });
}

// How far a rumour has spread: its district, then one more each way per city hour (8 city hours per night).
function pressReach(nk: nkruntime.Nakama, w: any, r: any, now: number): string[] {
  const n = nightAt(w, Number(r.at));
  const cityHourMs = Math.max(60000, (n.end - n.start) / 8);
  const steps = Math.floor((now - Number(r.at)) / cityHourMs);
  const i = PRESS_DISTRICTS.indexOf(r.district);
  const out: string[] = [];
  for (let k = -steps; k <= steps && out.length < PRESS_DISTRICTS.length; k++) {
    const d = PRESS_DISTRICTS[((i + k) % PRESS_DISTRICTS.length + PRESS_DISTRICTS.length) % PRESS_DISTRICTS.length];
    if (out.indexOf(d) < 0) { out.push(d); }
  }
  return out;
}

function rpcRumoursGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const district = String(req.district || "");
  const now = socNow();
  const lang = mysLang(socLang());
  return JSON.stringify({ rumours: pressRumours(nk, worldId).filter(function (r: any) {
    return r.status === "live" && pressReach(nk, w, r, now).indexOf(district) >= 0 && !isBlocked(nk, me, r.source);
  }).map(function (r: any) {
    return { rumour_id: r.id, at: r.at, text: PRESS_RUMOUR_TEXTS[r.topic][lang].replace("{target}", pressTargetName(nk, worldId, r.kind, r.target)) };   // never truth or source
  }) });
}

function rpcRumourDisprove(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const r = pressRumours(nk, worldId).filter(function (x: any) { return x.id === String(req.rumour_id || ""); })[0];
  if (!r || r.status !== "live") {
    throw socError("Bad request.", 3);
  }
  const ch = wldChar(nk, me, worldId);
  const reporter = ch && ch.lives && ch.lives.active === "reporter";
  const myCrew = socMyCrew(nk, me);
  const side = (r.kind === "crew" && myCrew && myCrew.id === r.target) || (r.kind === "business" && (bizState(nk, worldId).props[r.target] || {}).owner === me) ||
    (r.kind === "official" && r.target === me);
  if (!side && !reporter) {
    throw socError("Only the people it's about, or a reporter, can disprove a rumour.", 7);
  }
  // AC3: evidence items that exist in DR-059 cases the caller can see.
  const ev = (socIsArray(req.evidence) ? req.evidence : []).slice(0, 5).filter(function (x: any) {
    const c = x ? caseRead(nk, worldId, String(x.case_id || "")) : null;
    return !!c && (c.detective === me || c.suspect === me) && (c.items || []).some(function (it: any) { return it.id === String(x.item || ""); });
  });
  if (ev.length === 0) {
    throw socError("Disproving a rumour needs evidence.", 8);
  }
  if (r.truth === true) {
    throw socError("This rumour can't be disproved with that evidence.", 7);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_rumours", edit: function (v) {
    (v.items || []).forEach(function (x: any) { if (x.id === r.id) { x.status = "disproved"; x.disprovedBy = me; } });
  } }]);
  if (wldChar(nk, r.source, worldId)) {
    socCharEdit(nk, r.source, worldId, function (v) { v.reputation = Math.max(-1000, Number(v.reputation || 0) - 20); });   // the source pays
  }
  return JSON.stringify({ ok: true });
}

function rpcRumourReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.rumour_id || "");
  let removed: any = null;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_rumours", edit: function (v) {
    removed = null;
    (v.items || []).forEach(function (x: any) {
      if (x.id !== id || x.status !== "live" || x.source === me) { return; }
      x.reports = (x.reports || []).filter(function (u: string) { return u !== me; }).concat([me]);
      if (x.reports.length >= 3) { x.status = "removed"; removed = JSON.parse(JSON.stringify(x)); }
    });
  } }]);
  if (removed) {
    if (wldChar(nk, removed.source, worldId)) {
      socCharEdit(nk, removed.source, worldId, function (v) { v.reputation = Math.max(-1000, Number(v.reputation || 0) - 10); });
    }
    const rid = nk.uuidv4();
    nk.storageWrite([{ collection: REPORTS, key: rid, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
      id: rid, reporter: me, target: removed.source, category: "harassment", priority: "normal", matchId: "", note: "Rumour removed after 3 reports: " + removed.topic,
      source: "rumour", createdAt: socNow(), status: "open" } }]);
  }
  return JSON.stringify({ ok: true, removed: removed !== null });
}

// ---------------------------------------------------------------- fame

// Fame from verified World events (AC4), with repeats against the same other side discounted and 5 % weekly decay.
function pressFame(nk: nkruntime.Nakama, worldId: string, user: string, now: number): { score: number; tier: number } {
  const w = wldRecord(nk, worldId);
  if (!w) {
    return { score: 0, tier: 1 };
  }
  const top = Number(w.seq || 0);
  const crew = socMyCrew(nk, user);
  const seen: { [k: string]: number[] } = {};
  let score = 0;
  wldReadEvents(nk, worldId, top - 1999, top).forEach(function (e) {
    if (e.rolled_back === true) { return; }
    const d = e.data || {};
    let kind = "";
    let other = "";
    if (e.type === "heist_done" && (d.players || []).indexOf(user) >= 0) { kind = "heist"; other = String(d.target || ""); }
    else if (e.type === "trial" && d.stage === "verdict" && d.winner === user) { kind = "trial"; other = String(d.loser || ""); }
    else if (e.type === "player_heat" && d.crime === "escape" && (e.actors || []).indexOf(user) >= 0) { kind = "escape"; other = "escape"; }
    else if (e.type === "final_accusation" && d.correct === true && d.first === true && crew && d.crew === crew.id) { kind = "mystery"; other = "mystery"; }
    if (kind === "") { return; }
    const key = kind + "|" + other;
    const recent = (seen[key] || []).filter(function (t) { return Number(e.at) - t < 7 * SOC_DAY_MS; });
    const weeks = Math.max(0, (now - Number(e.at)) / (7 * SOC_DAY_MS));
    score += PRESS_FAME[kind] * Math.pow(0.5, recent.length) * Math.pow(0.95, weeks);   // staged repeats count less
    seen[key] = recent.concat([Number(e.at)]);
  });
  score = Math.round(score);
  let tier = 1;
  PRESS_TIERS.forEach(function (t, i) { if (score >= t) { tier = i + 1; } });
  return { score: score, tier: tier };
}

function rpcFameGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user_id") || me;
  if (user !== me && isBlocked(nk, me, user)) {
    throw socError("Unknown player.", 5);
  }
  const f = pressFame(nk, worldId, user, socNow());
  socUpdate(nk, [{ userId: user, key: "fame", edit: function (v) {
    v.worlds = v.worlds || {};
    v.worlds[worldId] = f.tier;
    v.top = Math.max.apply(null, Object.keys(v.worlds).map(function (k) { return Number(v.worlds[k]); }));
  } }]);
  return JSON.stringify(f);
}

// ---------------------------------------------------------------- public-figure mode (AC5)

function socPublicFigure(nk: nkruntime.Nakama, user: string): boolean {
  const s = String(socRead(nk, user, "privacy").public_figure || "auto");
  if (s === "on") { return true; }
  if (s === "off") { return false; }
  const f = socRead(nk, user, "fame");
  return Number(f.top || 0) >= 4 || f.league === true;
}

function socStrictStrangers(nk: nkruntime.Nakama, user: string): boolean {
  const s = String(socRead(nk, user, "privacy").stranger_limits || "auto");
  if (s === "strict") { return true; }
  if (s === "normal") { return false; }
  return socPublicFigure(nk, user) || String((socRead(nk, user, "discovery").prefs || {}).gender || "") === "woman";
}
