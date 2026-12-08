// World history and the hall of fame (DR-024, ₹0 code per D-203). Decision D-182.
//
//   history_get {world_id}                       → {chapters: [{chapter, from, to, solver: {crew, crew_now?, members,
//                                                   street}, fame: {category: [{name, count}]}, couples, recap}]}
//   history_optin {world_id, statue?, couple?}   → {statue, couple}   your name and look on statues (default off, AC2);
//                                                   show us as a couple (both partners must say yes, AC3)
//   history_street_name {world_id, chapter, name} → {ok}   the solving crew's leader names their street (AC5)
//   history_chapter_build {world_id}  (admins)  → {ok, chapter}   also run by the nightly maintenance after the Drift
// A chapter is compiled once, from World events only (AC1): who solved the Great Mystery (final_accusation, first),
// point takes, arrests and bounty captures, sieges and heists when those events exist. Records are compact and hold
// ids only where needed (AC6). Names are filled in when read: banned players are hidden and deleted players were
// anonymised in the record (AC4); crews keep the name they had then, with today's name beside it.

const HISTORY_FAME_TOP = 5;
// Hall-of-fame categories: event type → who scores (a crew in data.crew, or a player in data.hunter).
const HISTORY_FAME: { [cat: string]: { type: string; who: string; kind?: string } } = {
  mystery_solvers: { type: "final_accusation", who: "crew" },
  turf: { type: "turf_take", who: "crew" },
  sieges: { type: "siege_won", who: "crew" },
  heists: { type: "heist_done", who: "crew" },
  police: { type: "bounty_claimed", who: "hunter", kind: "arrest" },
  hunters: { type: "bounty_claimed", who: "hunter", kind: "capture" },
  reporters: { type: "story_published", who: "user" },
};

function historyKey(worldId: string): string {
  return worldId + "_history";
}

function historyRead(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: historyKey(worldId), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : { chapters: [] };
}

// Compiles the chapter for the current season if it ended and isn't recorded yet. Returns the chapter number or 0.
function wldHistoryBuild(nk: nkruntime.Nakama, worldId: string, now: number, force: boolean): number {
  const w = wldRecord(nk, worldId);
  const st = w ? mysSeasonLoad(nk, worldId) : null;
  if (!w || !st || st.state !== "solved") {
    return 0;
  }
  const drift = st.drift || {};
  if (!force && drift.status === "scheduled" && now < Number(drift.at) + SOC_DAY_MS) {
    return 0;                                      // the chapter ends after the Drift night
  }
  const h = historyRead(nk, worldId);
  if ((h.chapters || []).some(function (c: any) { return c.season === st.opened; })) {
    return 0;
  }
  // AC1: only World events, read in pages.
  const top = Number(w.seq || 0);
  const counts: { [cat: string]: { [who: string]: number } } = {};
  let solver = "";
  const recap: { [k: string]: number } = { accusations: 0, point_takes: 0, arrests: 0, captures: 0, bounties: 0 };
  for (let from = 1; from <= top; from += 500) {
    wldReadEvents(nk, worldId, from, Math.min(top, from + 499)).forEach(function (e) {
      if (e.rolled_back === true || Number(e.at) < Number(st.opened)) { return; }
      const d = e.data || {};
      if (e.type === "final_accusation") {
        recap.accusations++;
        if (d.correct === true && d.first === true) { solver = String(d.crew || ""); }
      }
      if (e.type === "turf_take") { recap.point_takes++; }
      if (e.type === "bounty_placed") { recap.bounties++; }
      if (e.type === "bounty_claimed") { if (d.kind === "arrest") { recap.arrests++; } else { recap.captures++; } }
      for (const cat in HISTORY_FAME) {
        const f = HISTORY_FAME[cat];
        if (e.type !== f.type || (f.kind && d.kind !== f.kind) || (cat === "mystery_solvers" && !(d.correct === true))) { continue; }
        const who = String(f.who === "crew" ? d.crew || "" : f.who === "hunter" ? d.hunter || "" : d.user || "");
        if (who === "") { continue; }
        counts[cat] = counts[cat] || {};
        counts[cat][who] = Number(counts[cat][who] || 0) + 1;
      }
    });
  }
  const fame: { [cat: string]: any[] } = {};
  for (const cat in counts) {
    fame[cat] = Object.keys(counts[cat]).map(function (id) { return { id: id, n: counts[cat][id] }; })
      .sort(function (a, b) { return b.n - a.n || (a.id < b.id ? -1 : 1); }).slice(0, HISTORY_FAME_TOP)
      .map(function (x) { const c = HISTORY_FAME[cat].who === "crew" ? socCrew(nk, x.id) : null; return c ? { id: x.id, n: x.n, then: c.name } : { id: x.id, n: x.n }; });
  }
  const crew = solver ? socCrew(nk, solver) : null;
  const vaultPoint = turfRules(nk).points.filter(function (p) { return p.id === st.season.vault; })[0];
  const members: string[] = crew ? (crew.members || []).map(function (m: any) { return String(m.id); }).slice(0, 30) : [];
  // Couples: partners (DR-078) who both played in this World this chapter; shown only with both opt-ins (read time).
  const couples: string[][] = [];
  const seen: { [k: string]: boolean } = {};
  members.concat(Object.keys(counts.police || {})).concat(Object.keys(counts.hunters || {})).forEach(function (u) {
    const p = socPartnerOf(nk, u);
    if (!p || !wldChar(nk, p.a, worldId) || !wldChar(nk, p.b, worldId)) { return; }
    const k = [p.a, p.b].sort().join("|");
    if (!seen[k]) { seen[k] = true; couples.push([p.a, p.b].sort()); }
  });
  const chapter = (h.chapters || []).length + 1;
  const record = { chapter: chapter, season: st.opened, from: st.opened, to: now,
    solver: { crew: solver, then: crew ? crew.name : "", emblem: crew ? crew.emblem : "", members: members,
      street: { name: crew ? crew.name + " Lane" : "", district: vaultPoint ? vaultPoint.district : "", set: false } },
    fame: fame, couples: couples.slice(0, 20), recap: recap };
  let added = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: historyKey(worldId), edit: function (v) {
    v.chapters = socIsArray(v.chapters) ? v.chapters : [];
    added = !v.chapters.some(function (c: any) { return c.season === st.opened; });
    if (added) { v.chapters.push(record); }
  } }]);
  return added ? chapter : 0;
}

function historyHidden(nk: nkruntime.Nakama, id: string): boolean {
  return id === "" || id === "anon" || hasBan(nk, id, "all") || !socRead(nk, id, "profile").username;
}

function rpcHistoryGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  return JSON.stringify({ chapters: historyRender(nk, me, worldId, historyRead(nk, worldId).chapters || []) });
}

// Names, statues and couples are filled in at read time, so opt-ins, bans and deletions apply to old records too
// (also used by Legend Worlds, DR-048).
function historyRender(nk: nkruntime.Nakama, me: string, worldId: string, list: any[]): any[] {
  const crewNow = function (id: string, then: string) {
    const c = socCrew(nk, id);
    return c && c.name !== then ? c.name : undefined;   // edge case: renamed later
  };
  const person = function (id: string): string | null {
    return historyHidden(nk, id) || isBlocked(nk, me, id) ? null : String(socRead(nk, id, "profile").username);
  };
  return list.map(function (c: any) {
    const statue = (c.solver.members || []).filter(function (id: string) {
      return socRead(nk, id, "history").statue === true;   // AC2: only members who opted in
    }).map(function (id: string) {
      const name = person(id);
      if (name === null) { return null; }
      const ch = wldChar(nk, id, worldId);
      return { name: name, look: ch ? ch.look || null : null };
    }).filter(function (x: any) { return x !== null; });
    const fame: { [cat: string]: any[] } = {};
    for (const cat in c.fame || {}) {
      fame[cat] = c.fame[cat].map(function (x: any) {
        if (x.then !== undefined) { return { name: x.then, now: crewNow(x.id, x.then), count: x.n }; }
        const name = person(x.id);
        return name === null ? null : { name: name, count: x.n };   // AC4: banned / deleted hidden
      }).filter(function (x: any) { return x !== null; });
    }
    const couples = (c.couples || []).filter(function (pair: string[]) {
      const p = socPartnerOf(nk, pair[0]);
      return pair.every(function (id) { return socRead(nk, id, "history").couple === true && person(id) !== null; }) &&
        p !== null && [p.a, p.b].sort().join("|") === pair.join("|");   // AC3: both said yes, and still partners
    }).map(function (pair: string[]) { return pair.map(function (id) { return person(id); }); });
    return { chapter: c.chapter, from: c.from, to: c.to,
      solver: c.solver.crew ? { crew: c.solver.then, crew_now: crewNow(c.solver.crew, c.solver.then), emblem: c.solver.emblem,
        statue: statue, street: { name: c.solver.street.name, district: c.solver.street.district } } : null,
      fame: fame, couples: couples, recap: c.recap };
  });
}

function rpcHistoryOptin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  let out = { statue: false, couple: false };
  socUpdate(nk, [{ userId: me, key: "history", edit: function (v) {
    if (req.statue !== undefined) { v.statue = req.statue === true; }
    if (req.couple !== undefined) { v.couple = req.couple === true; }   // either partner can turn it off any time
    out = { statue: v.statue === true, couple: v.couple === true };
  } }]);
  return JSON.stringify(out);
}

function rpcHistoryStreetName(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const n = Math.floor(Number(req.chapter) || 0);
  const raw = String(req.name || "").replace(/\s+/g, " ").trim();
  const h = historyRead(nk, worldId);
  const c = (h.chapters || []).filter(function (x: any) { return x.chapter === n; })[0];
  const crew = c ? socCrew(nk, String(c.solver.crew)) : null;
  if (!c || !crew || crew.leader !== me) {
    throw socError("Only the crew leader can do that.", 7);
  }
  if (c.solver.street.set === true) {
    throw socError("Your crew already named its street.", 7);
  }
  const safe = safetyCheck(raw, { shieldContacts: true, filter: "strict" });
  if (raw.length < 3 || raw.length > 30 || !/^[A-Za-z0-9\u0900-\u097F '.-]+$/.test(raw) || safe.review.length > 0 || safe.scam.length > 0 ||
      safe.text !== raw || safe.contactHidden) {
    throw socError("That street name can't be used.", 3);   // AC5
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: historyKey(worldId), edit: function (v) {
    (v.chapters || []).forEach(function (x: any) {
      if (x.chapter === n && x.solver.street.set !== true) { x.solver.street.name = raw; x.solver.street.set = true; }
    });
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcHistoryChapterBuild(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const chapter = wldHistoryBuild(nk, worldId, socNow(), true);
  socAudit(nk, admin, "history_chapter_build", { world: worldId, chapter: chapter });
  return JSON.stringify({ ok: chapter > 0, chapter: chapter });
}

// Account deletion: anonymise every record (the record stays, without the id).
function socHistoryForget(nk: nkruntime.Nakama, userId: string): void {
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 50; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(SYSTEM_USER, WORLD_STATE, 100, cursor);
    (listed.objects || []).forEach(function (o) {
      if (!/_history$/.test(o.key) || JSON.stringify(o.value).indexOf(userId) < 0) { return; }
      socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: o.key, edit: function (v) {
        (v.chapters || []).forEach(function (c: any) {
          c.solver.members = (c.solver.members || []).map(function (id: string) { return id === userId ? "anon" : id; });
          for (const cat in c.fame || {}) {
            c.fame[cat].forEach(function (x: any) { if (x.id === userId) { x.id = "anon"; } });
          }
          c.couples = (c.couples || []).filter(function (p: string[]) { return p.indexOf(userId) < 0; });
        });
      } }]);
    });
    if (!listed.cursor || (listed.objects || []).length === 0) { break; }
    cursor = listed.cursor;
  }
}
