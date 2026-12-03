// Multi-island Worlds: two regions, one World (SYS-C10, ₹0 code per D-203). Decisions D-1020, D-1021.
//
// A World has one or more regions (data); each has its own districts, status and match-server pool. A character is
// in exactly one region at a time, or travelling between two.
//   region_open {world_id, region}       (admins, audited) → {ok}   only after the owner approves the priced capacity
//                                         plan (AC1): remote config `regions.capacity_approved` (docs/ops/region-capacity-plan.md)
//   region_status_set {world_id, region, up}   (admins or servers): a region whose servers are down pauses travel into it
//   region_travel {world_id, to}         → {ok, arrives_at}   one versioned write moves the character out of its region
//                                         and books the arrival (AC2); a second trip at the same time is refused
//   region_tick {world_id}               SERVERS ONLY → {regions: {id: "ok" | "error"}}   each region's tick runs on its
//                                         own: arrivals, population; one failing never stops the others (AC3)
//   region_map {world_id}                → {regions: [...], my_region, travel}   one snapshot (AC4): full detail (district
//                                         owners and control) only for your own region; other regions show name,
//                                         status and a population band
//   region_route {world_id, user_id}     SERVERS ONLY → {region, pool} | {in_transit: true}   matchmaking by region
// Travel finishes on the server even if the player disconnects (edge case): the tick (or the next read) lands them.
// Cross-region effects only through caravans (DR-030), elections (DR-032) and the World event log.
// Storage: the World record's `regions` (ids), world_state/<world>_region_<id> {status, arrivals, pop, lastTick}.

const REGION_DEFS: { [id: string]: { name: string; districts: string[] } } = {
  kalapur: { name: "Kalapur", districts: [] },      // [] = the Kalapur districts (CAL_DISTRICTS), read when used
  al_sahra: { name: "Al Sahra", districts: ["souk", "dune_gate", "salt_flats", "oasis_quarter"] },
};
const REGION_FIRST = "kalapur";
const REGION_TRAVEL_MIN = 20;                      // real minutes by default (config `regions.travel_minutes`)

function regionList(w: { [key: string]: any }): string[] {
  const list: string[] = socIsArray(w.regions) ? w.regions.filter(function (r: any) { return !!REGION_DEFS[String(r)]; }) : [];
  return list.length > 0 ? list : [REGION_FIRST];
}

function regionKey(worldId: string, region: string): string {
  return worldId + "_region_" + region;
}

// Where a character is now: a region id, or "" while travelling. An arrival that is due counts as landed.
function regionOf(w: { [key: string]: any }, ch: { [key: string]: any }, now: number): string {
  if (ch.travel) {
    return now >= Number(ch.travel.arrives) ? String(ch.travel.to) : "";
  }
  const r = String(ch.region || "");
  return regionList(w).indexOf(r) >= 0 ? r : regionList(w)[0];
}

function regionTravelMs(nk: nkruntime.Nakama): number {
  return socTuneNum(socTuneObj(socTuning(nk).regions).travel_minutes, REGION_TRAVEL_MIN, 1, 24 * 60) * 60000;
}

function rpcRegionOpen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const region = String(req.region || "");
  const w = wldRecord(nk, worldId);
  if (!w || !REGION_DEFS[region]) {
    throw socError("Bad request.", 3);
  }
  if (socTuneObj(socTuning(nk).regions).capacity_approved !== true) {
    throw socError("Regions need an approved capacity plan first.", 9);   // AC1 (D-02)
  }
  socUpdate(nk, [{ collection: WORLDS, userId: SYSTEM_USER, key: worldId, edit: function (v) {
    const list = regionList(v);
    if (list.indexOf(region) < 0) { list.push(region); }
    v.regions = list;
  } }]);
  socAudit(nk, admin, "region_open", { world: worldId, region: region });
  return JSON.stringify({ ok: true });
}

function rpcRegionStatusSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) { socRequireAdmin(ctx, nk); }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const region = String(req.region || "");
  const w = wldRecord(nk, worldId);
  if (!w || regionList(w).indexOf(region) < 0) {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: regionKey(worldId, region), edit: function (v) {
    v.status = req.up === false ? "down" : "up";
  } }]);
  logger.info("region status " + (req.up === false ? "down" : "up"));
  return JSON.stringify({ ok: true });
}

function rpcRegionTravel(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const to = String(req.to || "");
  const w = wldRecord(nk, worldId);
  if (!w || regionList(w).indexOf(to) < 0) {
    throw socError("Bad request.", 3);
  }
  if (w.legend) {
    throw socError(LEGEND_READ_ONLY, 9);
  }
  if (!wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  const st = nk.storageRead([{ collection: WORLD_STATE, key: regionKey(worldId, to), userId: SYSTEM_USER }]);
  if (st.length > 0 && socPlain(st[0].value).status === "down") {
    throw socError("Travel to this region is paused while its servers are down.", 14);   // edge case
  }
  const now = socNow();
  const arrives = now + regionTravelMs(nk);
  let from = "";
  // AC2: one versioned write for the character and the arrival booking. Retries re-run the checks on fresh data,
  // so two trips at once can never both start.
  socUpdate(nk, [
    { collection: WORLD_CHARS, userId: me, key: worldId, edit: function (v) {
      const here = regionOf(w, v, now);
      if (here === "") { throw socError("You're already travelling.", 9); }
      if (here === to) { throw socError("You're already there.", 9); }
      from = here;
      v.region = "";
      v.travel = { from: here, to: to, departs: now, arrives: arrives };
    } },
    { collection: WORLD_STATE, userId: SYSTEM_USER, key: regionKey(worldId, to), edit: function (v) {
      v.arrivals = (socIsArray(v.arrivals) ? v.arrivals : []).filter(function (a: any) { return a.user !== me; })
        .concat([{ user: me, at: arrives }]).slice(-5000);
    } },
  ]);
  logger.info("region travel");                    // telemetry: travel counts, no ids
  return JSON.stringify({ ok: true, from: from, to: to, arrives_at: arrives });
}

// One region's tick: land due arrivals, record the time. Throws on its own failure only.
function regionTickOne(nk: nkruntime.Nakama, w: { [key: string]: any }, region: string, now: number): void {
  const worldId = String(w.worldId);
  const got = nk.storageRead([{ collection: WORLD_STATE, key: regionKey(worldId, region), userId: SYSTEM_USER }]);
  const due: string[] = (got.length > 0 ? socPlain(got[0].value).arrivals || [] : [])
    .filter(function (a: any) { return Number(a.at) <= now; }).map(function (a: any) { return String(a.user); });
  due.forEach(function (u) {
    if (!wldChar(nk, u, worldId)) { return; }
    socUpdate(nk, [{ collection: WORLD_CHARS, userId: u, key: worldId, edit: function (v) {
      if (v.travel && v.travel.to === region && Number(v.travel.arrives) <= now) { v.region = region; delete v.travel; }
    } }]);
  });
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: regionKey(worldId, region), edit: function (v) {
    v.arrivals = (socIsArray(v.arrivals) ? v.arrivals : []).filter(function (a: any) { return due.indexOf(String(a.user)) < 0; });
    v.lastTick = now;
    v.status = v.status || "up";
  } }]);
}

function rpcRegionTick(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const now = socNow();
  const out: { [r: string]: string } = {};
  regionList(w).forEach(function (r) {
    try {
      regionTickOne(nk, w, r, now);                 // AC3: independent; a failure is contained here
      out[r] = "ok";
    } catch (e) {
      out[r] = "error";
      logger.warn("region tick failed region=" + r);
    }
  });
  // Population per region (telemetry and the map's band), counted once for all regions.
  try {
    const pop: { [r: string]: number } = {};
    let cursor: string | undefined = undefined;
    for (let page = 0; page < 200; page++) {
      const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(undefined as any, WORLD_CHARS, 100, cursor);
      (listed.objects || []).forEach(function (o) {
        if (o.key !== worldId) { return; }
        const r = regionOf(w, socPlain(o.value), now);
        if (r) { pop[r] = Number(pop[r] || 0) + 1; }
      });
      if (!listed.cursor || (listed.objects || []).length === 0) { break; }
      cursor = listed.cursor;
    }
    regionList(w).forEach(function (r) {
      if (out[r] !== "ok") { return; }
      socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: regionKey(worldId, r), edit: function (v) { v.pop = Number(pop[r] || 0); } }]);
    });
  } catch (e) {
    logger.warn("region population count failed");
  }
  return JSON.stringify({ regions: out });
}

function regionBand(pop: number): string {
  return pop >= 500 ? "busy" : pop >= 50 ? "lively" : "quiet";
}

function rpcRegionMap(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const now = socNow();
  const regions = regionList(w);
  // AC4: one snapshot: every region's state, the districts and my character in a single read.
  const reads: nkruntime.StorageReadRequest[] = regions.map(function (r) { return { collection: WORLD_STATE, key: regionKey(worldId, r), userId: SYSTEM_USER }; });
  reads.push({ collection: WORLD_STATE, key: worldId + "_districts", userId: SYSTEM_USER });
  reads.push({ collection: WORLD_CHARS, key: worldId, userId: me });
  const found: { [k: string]: any } = {};
  nk.storageRead(reads).forEach(function (o) { found[o.collection + "/" + o.key] = socPlain(o.value); });
  const ch = found[WORLD_CHARS + "/" + worldId] || null;
  const mine = ch ? regionOf(w, ch, now) : "";
  const districts = (found[WORLD_STATE + "/" + worldId + "_districts"] || {}).districts || {};
  const crewName = function (id: string) { const c = id ? socCrew(nk, id) : null; return c ? String(c.name) : ""; };
  const out = regions.map(function (r) {
    const s = found[WORLD_STATE + "/" + regionKey(worldId, r)] || {};
    const row: { [key: string]: any } = { id: r, name: REGION_DEFS[r].name, status: s.status || "up", population: regionBand(Number(s.pop || 0)) };
    if (r === mine) {
      const ds = REGION_DEFS[r].districts.length > 0 ? REGION_DEFS[r].districts : CAL_DISTRICTS;
      row.districts = ds.map(function (d) {
        const x = districts[d] || {};
        return { district: d, owner: crewName(String(x.owner || "")), control: Number(x.control || 0) };
      });
    }
    return row;
  });
  return JSON.stringify({ regions: out, my_region: mine, travel: ch && ch.travel && mine === "" ? { from: ch.travel.from, to: ch.travel.to, arrives_at: ch.travel.arrives } : null });
}

function rpcRegionRoute(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = String(req.user_id || "");
  const w = wldRecord(nk, worldId);
  const ch = w && SOC_UUID.test(user) ? wldChar(nk, user, worldId) : null;
  if (!w || !ch) {
    throw socError("Bad request.", 3);
  }
  const r = regionOf(w, ch, socNow());
  return JSON.stringify(r === "" ? { in_transit: true } : { region: r, pool: worldId + ":" + r });
}
