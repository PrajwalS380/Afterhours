// Lives: XP, ranks and missions per life (DR-020, ₹0 code per D-203). Decision D-174.
//
//   lives_catalogue {world_id}          → {lives: [{id, name, ranks: [{rank, xp, title, unlocks}], available}]}
//   life_get {world_id}                 → {active, can_switch_at, lives: [{id, xp, rank, title, unlocks}]}
//   life_set_active {world_id, life}    → {ok, active}   cooldown of one city night (DR-050); never during a job or a
//                                                         crew trial (AC4)
//   life_xp_event {world_id, user_id, life, event, count?, ref}   SERVERS ONLY (http key): service events (arrests,
//                                                         articles…) (AC2). Match servers can also put
//                                                         `world_char.life_events: [{life, event, count}]` in the report.
//   life_missions {world_id}            → {daily: [...], story: {...}}   assigned and tracked on the server (AC6)
//   life_check {world_id, tool}         → {allowed}      the rank gate, for the app (every gated action calls
//                                                         socLifeGate on the server, AC3)
// The catalogue is DATA (defaults below, or remote config `lives_catalogue`): adding a life or changing ranks needs no
// code change here (AC1). XP only ever comes from servers, with a daily cap per life and source (edge case: farming),
// once per `ref`. Nothing sells XP or ranks (AC5). Lives sit on the World character (SYS-W5), so they move with it (AC7).

const LIFE_RANKS_DEFAULT = [
  { rank: 1, xp: 0, title: "Rookie", unlocks: [] }, { rank: 2, xp: 500, title: "Regular", unlocks: ["tier2"] },
  { rank: 3, xp: 1500, title: "Pro", unlocks: ["tier3"] }, { rank: 4, xp: 4000, title: "Veteran", unlocks: ["tier4"] },
  { rank: 5, xp: 9000, title: "Legend", unlocks: ["tier5"] },
];
function lifeCatalogueDefault(): any[] {
  const life = function (id: string, name: string, sources: any[], tools: string[]) {
    const ranks = LIFE_RANKS_DEFAULT.map(function (r, i) {
      return { rank: r.rank, xp: r.xp, title: r.title, unlocks: i === 0 ? [] : [id + "_" + tools[Math.min(i - 1, tools.length - 1)]] };
    });
    return { id: id, name: name, ranks: ranks, sources: sources,
      missions: { daily: sources.slice(0, 2).map(function (s: any) { return { event: s.event, target: 3, xp: 100 }; }),
        story: [{ id: id + "_story_1", event: sources[0].event, target: 5, xp: 300 }, { id: id + "_story_2", event: sources[0].event, target: 15, xp: 600 }] } };
  };
  return [
    life("crew_shooter", "Crew shooter", [{ event: "elimination", xp: 20, daily_cap: 600 }, { event: "extraction", xp: 50, daily_cap: 400 }], ["sidearm_mod", "smg_mod", "rifle_mod", "elite_kit"]),
    life("police", "Police", [{ event: "arrest", xp: 80, daily_cap: 800 }, { event: "patrol", xp: 10, daily_cap: 200 }], ["cuffs", "radio", "dog_unit", "detective_badge"]),
    life("reporter", "Reporter", [{ event: "article", xp: 120, daily_cap: 600 }, { event: "tip_verified", xp: 40, daily_cap: 300 }], ["press_pass", "camera", "editor_desk", "front_page"]),
    life("racer", "Racer", [{ event: "race_won", xp: 150, daily_cap: 750 }, { event: "race_finished", xp: 40, daily_cap: 400 }], ["tuning_kit", "nitro", "pro_chassis", "street_crown"]),
    life("fighter", "Fighter", [{ event: "fight_won", xp: 100, daily_cap: 600 }, { event: "fight_fought", xp: 30, daily_cap: 300 }], ["gloves", "corner_team", "title_shot", "belt"]),
    life("hacker", "Hacker", [{ event: "hack", xp: 90, daily_cap: 720 }, { event: "trace_avoided", xp: 30, daily_cap: 300 }], ["deck", "spoofer", "zero_day", "ghost_mode"]),
    life("medic", "Medic", [{ event: "revive", xp: 40, daily_cap: 800 }, { event: "heal", xp: 10, daily_cap: 300 }], ["field_kit", "stretcher", "trauma_bag", "clinic"]),
    life("driver", "Driver", [{ event: "delivery", xp: 60, daily_cap: 600 }, { event: "escape", xp: 80, daily_cap: 480 }], ["van_keys", "armoured_door", "fast_plates", "convoy_lead"]),
    life("detective", "Detective", [{ event: "clue_secured", xp: 60, daily_cap: 600 }, { event: "case_solved", xp: 200, daily_cap: 800 }], ["magnifier", "lab_access", "informant", "chief_desk"]),
    // DR-026: guides lead convoys over the Crossing.
    life("guide", "Guide", [{ event: "convoy_arrival", xp: 150, daily_cap: 600 }, { event: "rescue", xp: 60, daily_cap: 300 }], ["rope_kit", "map_case", "camp_kit", "summit_banner"]),
  ];
}

function lifeCatalogue(nk: nkruntime.Nakama): any[] {
  const raw = socTuning(nk).lives_catalogue;
  if (socIsArray(raw)) {
    const ok = raw.filter(function (l: any) {
      return l && /^[a-z_]{2,30}$/.test(String(l.id)) && socIsArray(l.ranks) && l.ranks.length > 0 && socIsArray(l.sources);
    });
    if (ok.length > 0) {
      return ok;
    }
  }
  return lifeCatalogueDefault();
}

function lifeOf(cat: any[], id: string): any {
  return cat.filter(function (l) { return l.id === id; })[0] || null;
}

function lifeRank(life: any, xp: number): any {
  let r = life.ranks[0];
  for (let i = 0; i < life.ranks.length; i++) {
    if (xp >= Number(life.ranks[i].xp)) { r = life.ranks[i]; }
  }
  return r;
}

// AC3: may this character use `tool`? (any life whose rank unlocks it; legacy lives keep their unlocks)
function socLifeGate(nk: nkruntime.Nakama, user: string, worldId: string, tool: string): boolean {
  const ch = wldChar(nk, user, worldId);
  if (!ch) {
    return false;
  }
  const cat = lifeCatalogue(nk);
  const xp = ((ch.lives || {}).xp || {}) as { [life: string]: number };
  for (const id in xp) {
    const life = lifeOf(cat, id);
    if (!life) { continue; }
    for (let i = 0; i < life.ranks.length; i++) {
      if (Number(xp[id]) >= Number(life.ranks[i].xp) && (life.ranks[i].unlocks || []).indexOf(tool) >= 0) {
        return true;
      }
    }
  }
  return false;
}

// Adds verified XP inside a character edit: daily cap per life + source; missions progress; once per ref.
function lifeXpInEdit(v: { [key: string]: any }, cat: any[], lifeId: string, event: string, count: number, ref: string, now: number, mult?: number): number {
  const life = lifeOf(cat, lifeId);
  const src = life ? life.sources.filter(function (s: any) { return s.event === event; })[0] : null;
  if (!src || !(count > 0)) {
    return 0;
  }
  v.lives = v.lives || {};
  const L = v.lives;
  L.xp = L.xp || {};
  const seen: string[] = socIsArray(L.refs) ? L.refs : [];
  if (ref !== "" && seen.indexOf(ref) >= 0) {
    return 0;                                     // a retried event (idempotent)
  }
  if (ref !== "") {
    L.refs = seen.concat([ref]).slice(-300);
  }
  const day = socDay(now);
  L.daily = L.daily && L.daily.day === day ? L.daily : { day: day, by: {} };
  const k = lifeId + ":" + event;
  const room = Math.max(0, Number(src.daily_cap) - Number(L.daily.by[k] || 0));
  const base = Math.min(room, Math.floor(count) * Number(src.xp));
  L.daily.by[k] = Number(L.daily.by[k] || 0) + base;
  const got = Math.floor(base * Math.max(1, Math.min(4, mult || 1)));   // DR-035: catch-up for late joiners (XP only)
  L.xp[lifeId] = Number(L.xp[lifeId] || 0) + got;
  // missions of this life progress on the same event; a finished one pays its XP once (AC6)
  const m = L.missions && L.missions[lifeId] ? L.missions[lifeId] : null;
  if (m) {
    (m.daily || []).concat(m.story ? [m.story] : []).forEach(function (x: any) {
      if (x && x.event === event && x.done !== true) {
        x.progress = Math.min(Number(x.target), Number(x.progress || 0) + Math.floor(count));
        if (x.progress >= Number(x.target)) {
          x.done = true;
          L.xp[lifeId] = Number(L.xp[lifeId]) + Number(x.xp || 0);
        }
      }
    });
  }
  return got;
}

function rpcLivesCatalogue(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  return JSON.stringify({ lives: lifeCatalogue(nk).map(function (l) {
    return { id: l.id, name: l.name, ranks: l.ranks.map(function (r: any) { return { rank: r.rank, xp: r.xp, title: r.title, unlocks: r.unlocks || [] }; }) };
  }) });
}

function lifeView(nk: nkruntime.Nakama, w: any, ch: any): { [key: string]: any } {
  const cat = lifeCatalogue(nk);
  const L = ch.lives || {};
  const xp = L.xp || {};
  const ids = Object.keys(xp);
  if (L.active && ids.indexOf(L.active) < 0) { ids.push(L.active); }
  return {
    active: L.active || "", can_switch_at: L.switchedNight !== undefined ? nightStartOf(w, Number(L.switchedNight) + 1) : 0,
    lives: ids.map(function (id) {
      const life = lifeOf(cat, id);
      if (!life) {
        return { id: id, xp: Number(xp[id] || 0), legacy: true };   // edge case: a life removed later keeps its XP
      }
      const r = lifeRank(life, Number(xp[id] || 0));
      return { id: id, xp: Number(xp[id] || 0), rank: r.rank, title: r.title, unlocks: r.unlocks || [] };
    }),
  };
}

function rpcLifeGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  const ch = wldChar(nk, me, worldId);
  if (!w || !ch) {
    throw socError("You don't have a character in this World.", 5);
  }
  return JSON.stringify(lifeView(nk, w, ch));
}

function rpcLifeSetActive(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  const lifeId = String(req.life || "");
  if (!w || !lifeOf(lifeCatalogue(nk), lifeId)) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  const night = nightAt(w, now).night;
  const trial = socRead(nk, me, "crew_trial");
  if (trial.crew && now < Number(trial.expires || 0)) {
    throw socError("Finish your current trial first.", 8);   // AC4
  }
  socCharEdit(nk, me, worldId, function (v) {
    const L = v.lives = v.lives || {};
    if (Number(v.busy_until || 0) > now) {
      throw socError("Finish your current job first.", 8);    // AC4: never during an active job
    }
    if (L.active === lifeId) {
      return;
    }
    if (L.active && L.switchedNight !== undefined && night <= Number(L.switchedNight)) {
      throw socError("You can switch lives again next night.", 8);   // AC4: one city night
    }
    L.active = lifeId;
    L.switchedNight = night;
    L.xp = L.xp || {};
    if (L.xp[lifeId] === undefined) { L.xp[lifeId] = 0; }
  });
  logger.info("life switched to " + lifeId);       // telemetry: life distribution, no ids
  return JSON.stringify({ ok: true, active: lifeId });
}

function rpcLifeXpEvent(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);            // AC2: never a client claim
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user_id");
  const ref = String(req.ref || "");
  if (user === "" || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref)) {
    throw socError("Bad request.", 3);
  }
  const cat = lifeCatalogue(nk);
  let got = 0;
  socCharEdit(nk, user, worldId, function (v) {
    got = lifeXpInEdit(v, cat, String(req.life || ""), String(req.event || ""), Math.min(Math.floor(Number(req.count) || 1), 100), ref, socNow(),
      catchupMultFor(nk, worldId, v));
  });
  return JSON.stringify({ ok: true, xp: got });
}

// Life events in a checked match report (called by wldCharactersFromMatch).
function lifeFromMatch(nk: nkruntime.Nakama, v: { [key: string]: any }, events: any, matchId: string, now: number): void {
  if (!socIsArray(events)) {
    return;
  }
  const cat = lifeCatalogue(nk);
  events.slice(0, 20).forEach(function (e: any, i: number) {
    if (e && typeof e === "object") {
      lifeXpInEdit(v, cat, String(e.life || ""), String(e.event || ""), Math.min(Math.floor(Number(e.count) || 1), 100), "m:" + matchId + ":" + i, now,
        catchupMultFor(nk, String(v.worldId || ""), v));
    }
  });
}

// AC6: missions for the active life: 2 daily ones (new each real day) and the next story mission of the chain.
function rpcLifeMissions(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const cat = lifeCatalogue(nk);
  let out: { [key: string]: any } = {};
  socCharEdit(nk, me, worldId, function (v) {
    const L = v.lives = v.lives || {};
    const life = lifeOf(cat, String(L.active || ""));
    if (!life) {
      throw socError("Pick a life first.", 9);
    }
    L.missions = L.missions || {};
    const m = L.missions[life.id] || { day: "", daily: [], storyIndex: 0, story: null };
    const day = socDay(socNow());
    if (m.day !== day) {
      m.day = day;
      m.daily = (life.missions.daily || []).map(function (d: any, i: number) {
        return { id: life.id + "_d_" + day + "_" + i, event: d.event, target: d.target, xp: d.xp, progress: 0, done: false };
      });
    }
    if (!m.story || m.story.done === true) {
      if (m.story && m.story.done === true) { m.storyIndex = Number(m.storyIndex || 0) + 1; }
      const s = (life.missions.story || [])[Number(m.storyIndex || 0)];
      m.story = s ? { id: s.id, event: s.event, target: s.target, xp: s.xp, progress: 0, done: false } : null;
    }
    L.missions[life.id] = m;
    out = { life: life.id, daily: m.daily, story: m.story };
  });
  return JSON.stringify(out);
}

function rpcLifeCheck(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  return JSON.stringify({ allowed: socLifeGate(nk, me, String(req.world_id || ""), String(req.tool || "")) });
}
