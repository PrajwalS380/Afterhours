// Port Verona's five families and the hidden faction choice (DR-041, ₹0 code per D-203). Decision D-1008.
//
//   family_event {world_id, crew_id, family, kind, ref}   SERVERS ONLY (AC1): a validated quest, gift, betrayal or
//                                     fight changes a crew's favour and fear (−100…100). Crews only, never one player
//                                     (AC6). Diminishing returns, daily caps and an ally limit are data (AC2)
//   family_standing {world_id}        → your crew's favour, fear and unlocks with each family (members only)
//   family_access {world_id, crew_id, family, access}   SERVERS ONLY → {allowed}: every gated action asks (AC3)
//   faction_choose {world_id, choice: syndicate | resistance | neither}   once per character, secret (AC4)
//   faction_get {world_id}            → your own choice (only you)
//   faction_change {world_id, choice} once per season, with story consequences (AC5)
//   faction_audit {world_id, user_id} (admins) the choice and its history
// The choice lives in the character record (server-read only) and is never put in any other player's payload,
// World event or profile. Out-of-game leaks are not evidence: nothing in-game reads them.

const FAMILIES = ["valcourt", "serrano", "arden", "mirelli", "okonkwo"];   // fictional
const FAMILY_KINDS: { [kind: string]: { favour: number; fear: number } } = {
  quest: { favour: 10, fear: 0 }, gift: { favour: 5, fear: 0 }, betrayal: { favour: -25, fear: 10 }, fight: { favour: -10, fear: 15 },
};
// AC2: caps and diminishing returns, as data.
const FAMILY_RULES = { min: -100, max: 100, dailyGain: 30, giftsPerDay: 2, allyAt: 60, maxAllies: 3, smallCrew: 4 };
// AC3: what each family opens.
const FAMILY_ACCESS: { [access: string]: { favour?: number; fear?: number; small?: boolean } } = {
  district: { favour: 20 }, safehouse: { favour: 40 }, clues: { favour: 60 }, protection: { fear: 60 }, unique_job: { favour: 30, small: true },
};
const FACTIONS = ["syndicate", "resistance", "neither"];

function famKey(worldId: string, crew: string): string {
  return worldId + "_families_" + crew;
}

function famRead(nk: nkruntime.Nakama, worldId: string, crew: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: famKey(worldId, crew), userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  v.fam = v.fam || {}; v.refs = v.refs || {}; v.day = v.day || {};
  return v;
}

// Diminishing returns: within 50 of the edge, the closer to it, the smaller the step (never below a fifth).
function famStep(current: number, change: number): number {
  if (change === 0) { return 0; }
  const room = change > 0 ? FAMILY_RULES.max - current : current - FAMILY_RULES.min;
  return Math.round(change * Math.max(0.2, Math.min(1, room / 50)));
}

function famAllies(v: { [key: string]: any }): string[] {
  return FAMILIES.filter(function (f) { return Number((v.fam[f] || {}).favour || 0) >= FAMILY_RULES.allyAt; });
}

function famApply(v: { [key: string]: any }, family: string, kind: string, today: string): { favour: number; fear: number } {
  const k = FAMILY_KINDS[kind];
  const cur = v.fam[family] = v.fam[family] || { favour: 0, fear: 0 };
  const day = v.day[today] = v.day[today] || {};
  const used = day[family] = day[family] || { gain: 0, gifts: 0 };
  let df = famStep(Number(cur.favour), k.favour);
  const dr = famStep(Number(cur.fear), k.fear);
  if (df > 0) {
    if (kind === "gift" && used.gifts >= FAMILY_RULES.giftsPerDay) { df = 0; }        // edge case: gift farming
    df = Math.min(df, Math.max(0, FAMILY_RULES.dailyGain - used.gain));
    const allies = famAllies(v);
    if (allies.indexOf(family) < 0 && allies.length >= FAMILY_RULES.maxAllies) {       // big crews can't own every family
      df = Math.min(df, Math.max(0, FAMILY_RULES.allyAt - 1 - Number(cur.favour)));
    }
    used.gain += df;
  }
  if (kind === "gift") { used.gifts++; }
  cur.favour = Math.max(FAMILY_RULES.min, Math.min(FAMILY_RULES.max, Number(cur.favour) + df));
  cur.fear = Math.max(FAMILY_RULES.min, Math.min(FAMILY_RULES.max, Number(cur.fear) + dr));
  return { favour: df, fear: dr };
}

function rpcFamilyEvent(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);   // AC1
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const crewId = String(req.crew_id || "");
  const family = String(req.family || "");
  const kind = String(req.kind || "");
  const ref = String(req.ref || "").substring(0, 80);
  if (!wldRecord(nk, worldId) || !socCrew(nk, crewId) || FAMILIES.indexOf(family) < 0 || !FAMILY_KINDS[kind] || ref === "" ||
      req.user_id !== undefined || req.target !== undefined) {
    throw socError("Bad request.", 3);   // AC6: a crew, never one player
  }
  const now = socNow();
  const today = socDay(now);
  let change: { favour: number; fear: number } | null = null;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: famKey(worldId, crewId), edit: function (v) {
    v.fam = v.fam || {}; v.refs = v.refs || {}; v.day = v.day || {};
    change = null;
    if (v.refs[ref]) { return; }
    v.refs[ref] = now;
    const keep = Object.keys(v.refs).sort(function (a, b) { return v.refs[b] - v.refs[a]; }).slice(0, 300);
    const refs: { [r: string]: number } = {};
    keep.forEach(function (r) { refs[r] = v.refs[r]; });
    v.refs = refs;
    Object.keys(v.day).forEach(function (d) { if (d !== today) { delete v.day[d]; } });
    change = famApply(v, family, kind, today);
  } }]);
  if (change) {
    wldAppend(nk, worldId, [{ type: "family_standing", at: now, by: "families", visibility: "crew", actors: [crewId], data: { crew: crewId, family: family, kind: kind } }]);
  }
  return JSON.stringify({ ok: true, applied: !!change, change: change });
}

// AC3: the check every gated action uses.
function famAllowed(nk: nkruntime.Nakama, worldId: string, crewId: string, family: string, access: string): boolean {
  const rule = FAMILY_ACCESS[access];
  const crew = socCrew(nk, crewId);
  if (!rule || !crew || FAMILIES.indexOf(family) < 0) { return false; }
  const f = famRead(nk, worldId, crewId).fam[family] || { favour: 0, fear: 0 };
  if (rule.small && (crew.members || []).length > FAMILY_RULES.smallCrew) { return false; }   // small crews' unique jobs
  return (rule.favour === undefined || Number(f.favour) >= rule.favour) && (rule.fear === undefined || Number(f.fear) >= rule.fear);
}

function rpcFamilyAccess(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  return JSON.stringify({ allowed: famAllowed(nk, String(req.world_id || ""), String(req.crew_id || ""), String(req.family || ""), String(req.access || "")) });
}

function rpcFamilyStanding(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const crew = socMyCrew(nk, me);
  if (!crew) {
    throw socError("You're not in a crew.", 7);
  }
  const v = famRead(nk, worldId, crew.id);
  return JSON.stringify({ families: FAMILIES.map(function (f) {
    const s = v.fam[f] || { favour: 0, fear: 0 };
    return { family: f, favour: s.favour, fear: s.fear, unlocks: Object.keys(FAMILY_ACCESS).filter(function (a) { return famAllowed(nk, worldId, crew.id, f, a); }) };
  }), allies: famAllies(v).length, max_allies: FAMILY_RULES.maxAllies });
}

// The season a faction change is counted in: the World's mystery season, else the calendar quarter.
function famSeasonId(nk: nkruntime.Nakama, worldId: string, now: number): string {
  const st = mysSeasonLoad(nk, worldId);
  if (st && st.state === "open") { return "m" + String(st.opened); }
  const d = new Date(now);
  return "q" + d.getUTCFullYear() + "_" + Math.floor(d.getUTCMonth() / 3);
}

function rpcFactionChoose(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const choice = String(req.choice || "");
  if (FACTIONS.indexOf(choice) < 0) {
    throw socError("Bad request.", 3);
  }
  let done = false;
  socCharEdit(nk, me, worldId, function (v) {
    done = !v.faction;
    if (done) { v.faction = { choice: choice, at: socNow(), changedSeason: "", history: [{ choice: choice, at: socNow() }] }; }
  });
  if (!done) {
    throw socError("You've already made this choice.", 6);
  }
  if (choice === "syndicate") {
    syndEdit(nk, worldId, function (v) { if (!v.members[me] && !v.resistance[me]) { v.pending[me] = socNow(); } });   // DR-079: a handler gives a test
  }
  return JSON.stringify({ ok: true });
}

function rpcFactionGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const ch = wldChar(nk, me, worldId);
  const f = ch ? ch.faction : null;
  return JSON.stringify({ choice: f ? f.choice : "", can_change: !!f && f.changedSeason !== famSeasonId(nk, worldId, socNow()) });
}

function rpcFactionChange(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const choice = String(req.choice || "");
  const now = socNow();
  const season = famSeasonId(nk, worldId, now);
  let from = "";
  let problem = "";
  socCharEdit(nk, me, worldId, function (v) {
    const f = v.faction;
    problem = !f || FACTIONS.indexOf(choice) < 0 || f.choice === choice ? "bad" : f.changedSeason === season ? "season" : "";
    if (problem !== "") { return; }
    from = f.choice;
    f.choice = choice; f.changedSeason = season; f.at = now;
    f.history = (f.history || []).concat([{ choice: choice, at: now }]).slice(-20);
    // AC5: story consequences: the old side remembers (an in-game debt, never anything outside the game).
    v.factionScar = { from: from, at: now };
    if (from === "syndicate") { heatApply(nk, wldRecord(nk, worldId), v, 30, "turned_on_syndicate", now, false); }
  });
  if (problem === "season") {
    throw socError("You can change sides once a season.", 9);
  }
  if (problem !== "") {
    throw socError("Bad request.", 3);
  }
  syndEdit(nk, worldId, function (v) {
    delete v.pending[me];
    const m = v.members[me];
    if (m && choice !== "syndicate") {               // leaving the Syndicate: the rank is lost and the cell moves on
      const cell = m.cell ? v.cells[m.cell] : null;
      if (cell) { cell.members = cell.members.filter(function (u: string) { return u !== me; }); if (cell.leader === me) { syndPassLeadership(v, cell); } }
      delete v.members[me];
      v.log.push({ at: now, kind: "faction_change", user: me });
    }
    if (choice === "syndicate" && !v.members[me] && !v.resistance[me]) { v.pending[me] = now; }
  });
  wldAppend(nk, worldId, [{ type: "faction_turned", at: now, by: "families", visibility: "private", actors: [me], data: { from: from, to: choice } }]);
  return JSON.stringify({ ok: true });
}

function rpcFactionAudit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const ch = wldChar(nk, socUserIdFrom(req, "user_id"), String(req.world_id || ""));
  return JSON.stringify({ faction: ch ? ch.faction || null : null });
}
