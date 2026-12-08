// The shared safehouse (DR-076 part 1, Lead, D-1127): partners (DR-077) pick one hidden place in a World. Its record
// lives in one World state object `<world>_safehouses` {houses: {pairKey: {...}}}; the shared stash and the two-key
// vault stay DR-077's (account-wide, AC2), and items stay their owner's.
//   safehouse_spots {world_id}                    → {spots: [{id, district, name, kind, taken}]}   the hidden places
//   safehouse_get {world_id}                      partners → {house: {...} | null}
//   safehouse_pick {world_id, spot}               partners → the first pick is free; a move costs 2,000 and waits 7
//                                                 days, except after a raid (free, AC4)
//   safehouse_fortify {world_id, upgrade}         partners → shutters / cameras / trap (World money, sink "property")
//   safehouse_sighting (servers only) {world_id, user_id, by, spot}  someone saw a partner go in: a clue for the
//                                                 watcher's crew (AC3: discovery only through in-game evidence)
//   safehouse_leads {world_id}                    → my crew's leads: spots with 2+ clues are "found" (no names, no
//                                                 search by player: AC3)
//   safehouse_raid_call {world_id, spot}          a crew member with a found lead → {raid_id, fight} — a fight when a
//                                                 partner is online; otherwise the place is tossed and burned (the
//                                                 partners move for free; nothing is taken: items are personal)
//   safehouse_raid_report (servers only) {world_id, raid_id, result: held|lost|escaped, match_id}
// Blocking: anyone either partner blocked never gets a lead on their safehouse and can't raid it. When the partnership
// ends (DR-078 block, or either leaves) the house's access ends with it (AC7): every call needs a live partnership.
// No idle rewards in the safehouse (AC8): it holds no income and no decorating.

const SH_SPOTS: { id: string; district: string; name: string; kind: string }[] = [
  { id: "ropewalk_loft", district: "docks", name: "A loft over the old ropewalk", kind: "loft" },
  { id: "net_shed", district: "docks", name: "A net shed on the slipway", kind: "loft" },
  { id: "houseboat", district: "harbour", name: "A houseboat at the far mooring", kind: "boat" },
  { id: "dredger", district: "harbour", name: "A dredger nobody uses", kind: "boat" },
  { id: "press_basement", district: "old_port", name: "A basement under a print shop", kind: "basement" },
  { id: "chapel_crypt", district: "old_port", name: "An old chapel's cellar", kind: "basement" },
  { id: "mill_attic", district: "market", name: "An attic over the flour mill", kind: "loft" },
  { id: "cold_cellar", district: "market", name: "A cellar behind the ice works", kind: "basement" },
];
const SH_UPGRADES: { [id: string]: { price: number; effect: string } } = {
  shutters: { price: 2000, effect: "Steel shutters: the door takes much longer to break." },
  cameras: { price: 1500, effect: "Cameras: you see raiders coming before they reach the door." },
  trap: { price: 2500, effect: "A trap with a warning sign: a flash-bang that stuns the first raider through." },
};
const SH_MOVE_PRICE = 2000;
const SH_MOVE_WAIT_MS = 7 * 24 * 3600000;
const SH_CLUES_TO_FIND = 2;
const SH_CLUE_MS = 14 * 24 * 3600000;       // clues go cold after two weeks
const SH_RAID_COOLDOWN_MS = 24 * 3600000;
const SH_ONLINE_MS = 10 * 60000;            // a partner seen in the last 10 minutes is "home"
const SH_REPORT_WINDOW_MS = 3 * 3600000;

function shKey(worldId: string): string {
  return worldId + "_safehouses";
}

function shAll(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: shKey(worldId), userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  v.houses = v.houses || {};
  return v;
}

function shEdit(nk: nkruntime.Nakama, worldId: string, edit: (v: { [key: string]: any }) => void): void {
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: shKey(worldId), edit: function (v) {
    v.houses = v.houses && typeof v.houses === "object" ? v.houses : {};
    edit(v);
  } }]);
}

function shSpot(id: string): { id: string; district: string; name: string; kind: string } | null {
  return SH_SPOTS.filter(function (s) { return s.id === id; })[0] || null;
}

// The caller's partnership in a World they both live in: {me, worldId, key, pair, req}.
function shCtx(ctx: nkruntime.Context, nk: nkruntime.Nakama, payload: string): { me: string; other: string; worldId: string; key: string; req: any } {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  if (!wldRecord(nk, worldId) || !wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  const p = socPartnerOf(nk, me);
  if (!p) {
    throw socError("A safehouse is for partners.", 9);
  }
  const other = socPartnerOther(p, me);
  if (isBlocked(nk, me, other) || isBlocked(nk, other, me)) {
    throw socError("A safehouse is for partners.", 9);   // AC7: a block ends access at once
  }
  return { me: me, other: other, worldId: worldId, key: socPartnerKeyOf(nk, me), req: req };
}

function shView(h: any, me: string, now: number): { [key: string]: any } {
  if (!h || !h.spot) { return {}; }
  const s = shSpot(String(h.spot));
  const burned = h.burned === true;
  return {
    spot: h.spot, name: s ? s.name : "", kind: s ? s.kind : "", district: s ? s.district : "",
    fortify: h.fortify || {}, upgrades: Object.keys(SH_UPGRADES).map(function (u) { return { id: u, price: SH_UPGRADES[u].price, effect: SH_UPGRADES[u].effect }; }),
    burned: burned, watched: shWatched(h, now), move_free: burned,
    move_after: burned ? 0 : Number(h.movedAt || 0) + SH_MOVE_WAIT_MS,
    raids: (h.raids || []).slice(-5).reverse().map(function (r: any) { return { at: r.at, status: r.status }; }),
  };
}

// How many crews hold a live clue on it (the partners see that someone is watching, never who).
function shWatched(h: any, now: number): number {
  const crews: { [c: string]: boolean } = {};
  (h.clues || []).forEach(function (c: any) { if (now - Number(c.at) < SH_CLUE_MS) { crews[c.crew] = true; } });
  return Object.keys(crews).length;
}

function rpcSafehouseSpots(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = shCtx(ctx, nk, payload);
  const all = shAll(nk, s.worldId).houses;
  const taken: { [spot: string]: boolean } = {};
  Object.keys(all).forEach(function (k) { if (all[k].spot && k !== s.key) { taken[all[k].spot] = true; } });
  return JSON.stringify({ spots: SH_SPOTS.map(function (p) { return { id: p.id, district: p.district, name: p.name, kind: p.kind, taken: !!taken[p.id] }; }) });
}

function rpcSafehouseGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = shCtx(ctx, nk, payload);
  const h = shAll(nk, s.worldId).houses[s.key];
  return JSON.stringify({ house: h && h.spot ? shView(h, s.me, socNow()) : null });
}

function rpcSafehousePick(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = shCtx(ctx, nk, payload);
  const spot = shSpot(String(s.req.spot || ""));
  if (!spot) {
    throw socError("Bad request.", 3);
  }
  if (!wldChar(nk, s.other, s.worldId)) {
    throw socError("Your partner needs a character in this World first.", 9);
  }
  const now = socNow();
  const all = shAll(nk, s.worldId).houses;
  if (Object.keys(all).some(function (k) { return k !== s.key && all[k].spot === spot.id; })) {
    throw socError("Someone already uses that place.", 7);
  }
  const cur = all[s.key];
  let price = 0;
  if (cur && cur.spot) {
    if (cur.spot === spot.id) {
      throw socError("You're already there.", 9);
    }
    if (cur.burned !== true) {
      if (now < Number(cur.movedAt || 0) + SH_MOVE_WAIT_MS) {
        throw socError("You moved recently. Moving again is free only after a raid.", 8);
      }
      price = SH_MOVE_PRICE;
    }
  }
  if (price > 0) {
    wldSpend(nk, s.me, s.worldId, price, "property", "safehouse_move:" + spot.id);
  }
  let out: any = null;
  shEdit(nk, s.worldId, function (v) {
    Object.keys(v.houses).forEach(function (k) {
      if (k !== s.key && v.houses[k].spot === spot.id) { throw socError("Someone already uses that place.", 7); }
    });
    const h = v.houses[s.key] || { fortify: {}, raids: [] };
    h.spot = spot.id;
    h.pair = [s.me, s.other];
    h.movedAt = now;
    h.burned = false;
    h.clues = [];                                    // a new place: every lead on the old one is worthless
    v.houses[s.key] = h;
    out = shView(h, s.me, now);
  });
  return JSON.stringify({ house: out, paid: price });
}

function rpcSafehouseFortify(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = shCtx(ctx, nk, payload);
  const up = String(s.req.upgrade || "");
  const h = shAll(nk, s.worldId).houses[s.key];
  if (!SH_UPGRADES[up]) {
    throw socError("Bad request.", 3);
  }
  if (!h || !h.spot) {
    throw socError("Pick a place first.", 9);
  }
  if ((h.fortify || {})[up]) {
    throw socError("Already built.", 9);
  }
  wldSpend(nk, s.me, s.worldId, SH_UPGRADES[up].price, "property", "safehouse_fortify:" + up);
  let out: any = null;
  shEdit(nk, s.worldId, function (v) {
    const x = v.houses[s.key];
    x.fortify = x.fortify || {};
    x.fortify[up] = true;                            // upgrades move with the pair (they're built into the next place too)
    out = x.fortify;
  });
  return JSON.stringify({ fortify: out });
}

function rpcSafehouseSighting(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const seen = socUserIdFrom(req, "user_id");
  const by = socUserIdFrom(req, "by");
  const spot = String(req.spot || "");
  if (!wldRecord(nk, worldId) || seen === "" || by === "" || seen === by || !shSpot(spot)) {
    throw socError("Bad request.", 3);
  }
  const crew = socMyCrew(nk, by);
  const all = shAll(nk, worldId).houses;
  const key = Object.keys(all).filter(function (k) { return all[k].spot === spot && (all[k].pair || []).indexOf(seen) >= 0; })[0] || "";
  if (!crew || key === "") {
    return JSON.stringify({ clue: false });          // nobody's safehouse there, or a lone watcher: nothing to note
  }
  const pair: string[] = all[key].pair || [];
  if (pair.indexOf(by) >= 0 || pair.some(function (u) { return isBlocked(nk, u, by) || isBlocked(nk, by, u); })) {
    return JSON.stringify({ clue: false });          // blocked people never get a lead (edge case)
  }
  const now = socNow();
  shEdit(nk, worldId, function (v) {
    const h = v.houses[key];
    if (!h || h.spot !== spot) { return; }
    h.clues = (h.clues || []).filter(function (c: any) { return now - Number(c.at) < SH_CLUE_MS; }).slice(-40);
    h.clues.push({ crew: String(crew.id), at: now, by: by });
  });
  return JSON.stringify({ clue: true });
}

function shCrewClues(h: any, crewId: string, now: number): number {
  return (h.clues || []).filter(function (c: any) { return c.crew === crewId && now - Number(c.at) < SH_CLUE_MS; }).length;
}

function rpcSafehouseLeads(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const crew = socMyCrew(nk, me);
  if (!crew) {
    return JSON.stringify({ leads: [] });
  }
  const now = socNow();
  const all = shAll(nk, worldId).houses;
  const leads: any[] = [];
  Object.keys(all).forEach(function (k) {
    const h = all[k];
    const pair: string[] = h.pair || [];
    if (!h.spot || pair.indexOf(me) >= 0 || pair.some(function (u) { return isBlocked(nk, u, me) || isBlocked(nk, me, u); })) { return; }
    const n = shCrewClues(h, String(crew.id), now);
    if (n > 0) {
      const s = shSpot(h.spot);
      leads.push({ spot: h.spot, name: s ? s.name : "", district: s ? s.district : "", clues: n, found: n >= SH_CLUES_TO_FIND });
    }
  });
  return JSON.stringify({ leads: leads });
}

function rpcSafehouseRaidCall(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  socRateLimit(nk, me, "sh_raid", 6, 3600000, "Too many raids called. Try later.");
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const spot = String(req.spot || "");
  if (!wldRecord(nk, worldId) || !wldChar(nk, me, worldId) || !shSpot(spot)) {
    throw socError("Bad request.", 3);
  }
  const crew = socMyCrew(nk, me);
  const now = socNow();
  const all = shAll(nk, worldId).houses;
  const key = Object.keys(all).filter(function (k) { return all[k].spot === spot; })[0] || "";
  const h = key !== "" ? all[key] : null;
  const pair: string[] = h ? (h.pair || []) : [];
  // Same answer for "nobody there", "you're blocked" and "not enough clues": nothing leaks (AC3).
  if (!crew || !h || pair.indexOf(me) >= 0 || pair.some(function (u) { return isBlocked(nk, u, me) || isBlocked(nk, me, u); })
    || shCrewClues(h, String(crew.id), now) < SH_CLUES_TO_FIND) {
    throw socError("You don't know enough about that place yet.", 9);
  }
  if (h.lastRaidAt && now - Number(h.lastRaidAt) < SH_RAID_COOLDOWN_MS) {
    throw socError("That place was hit in the last day.", 8);
  }
  const home = pair.some(function (u) { return now - Number(socRead(nk, u, "presence").lastSeen || 0) < SH_ONLINE_MS; });
  const raidId = nk.uuidv4();
  shEdit(nk, worldId, function (v) {
    const x = v.houses[key];
    x.lastRaidAt = now;
    x.raids = (x.raids || []).slice(-9);
    x.raids.push({ id: raidId, crew: String(crew.id), by: me, at: now, status: home ? "fight" : "tossed" });
    if (!home) {
      x.burned = true;                              // nobody home: the place is tossed; they move for free (AC4)
      x.clues = [];
    }
  });
  wldAppend(nk, worldId, [{ type: home ? "safehouse_raid" : "safehouse_tossed", at: now, by: "safehouse", visibility: "private", actors: pair, data: { spot: spot } }]);
  return JSON.stringify({ raid_id: raidId, fight: home });
}

function rpcSafehouseRaidReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const raidId = String(req.raid_id || "");
  const result = String(req.result || "");
  if (!wldRecord(nk, worldId) || ["held", "lost", "escaped"].indexOf(result) < 0 || !/^[A-Za-z0-9:_-]{1,80}$/.test(String(req.match_id || ""))) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  let done = false;
  let pair: string[] = [];
  shEdit(nk, worldId, function (v) {
    done = false;
    Object.keys(v.houses).forEach(function (k) {
      const h = v.houses[k];
      (h.raids || []).forEach(function (r: any) {
        if (r.id !== raidId || r.status !== "fight" || now - Number(r.at) > SH_REPORT_WINDOW_MS) { return; }
        r.status = result;
        r.match = String(req.match_id);
        done = true;
        pair = h.pair || [];
        if (result === "held") {
          h.clues = (h.clues || []).filter(function (c: any) { return c.crew !== r.crew; });   // they were seen off: start again
        } else {
          h.burned = true;                          // found and hit (or fled): free move (AC4)
          h.clues = [];
        }
      });
    });
  });
  if (!done) {
    throw socError("That raid is already settled.", 9);
  }
  wldAppend(nk, worldId, [{ type: "safehouse_raid_over", at: now, by: "safehouse", visibility: "private", actors: pair, data: { result: result } }]);
  return JSON.stringify({ result: result });
}
