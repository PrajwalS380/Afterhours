// Prison breakouts on the city server (DR-063 part 2, Lead, D-1120). The phone plays the night (part 1); the
// server decides what is allowed and what it costs.
//   escape_plan {world_id}   → {in_jail, routes: [{id, open, sealed_s}], approaches, bribes: [{id, price, rule}],
//                               cooldown_s, security}   everything shown before choosing (AC1, AC7)
//   escape_start {world_id, route, approach, bribe?} → {escape_id, seed, routes_open, money}
//                               needs a sentence being served, an open and unsealed route, the prison's cooldown over
//                               (AC3); a bribe is paid here in World money (AC7: the type's price and rule were shown)
//   escape_finish {world_id, escape_id, result: "free" | "caught", how}
//                               caught → +10 minutes, never past the 60-minute cap (AC6, DR-062)
//                               free   → out of jail; the manhunt: Heat raised to at least 4★, a city bounty, a public
//                               "manhunt" World event (AC5); the route used is sealed for 3 days (AC2) and the
//                               prison's 1-hour cooldown starts (AC3); security rises by one
// A "free" report is checked against the server's clock: never faster than the quickest real run (ESCAPE_MIN_MS),
// never after the morning count (12 minutes + grace). Reports against your own interest (caught) are trusted.

const ESCAPE_ROUTES = ["tunnel", "laundry", "infirmary", "roof"];
const ESCAPE_APPROACHES = ["ambulance", "blackout", "breach", "bribe"];
const ESCAPE_BRIBES: { [id: string]: { price: number; rule: string } } = {
  new_hire: { price: 2500, rule: "Never reports. Doesn't help once the prison locks down." },
  old_hand: { price: 1500, rule: "Looks away while the prison is calm; reports you the moment it locks down." },
};
const ESCAPE_OPEN = 3;                         // AC1: the World's seed leaves 3 of the 4 routes open
const ESCAPE_COOLDOWN_MS = 60 * 60 * 1000;     // AC3: one real hour per prison after a breakout
const ESCAPE_SEAL_MS = 3 * 24 * 60 * 60 * 1000;
const ESCAPE_MIN_MS = 40 * 1000;               // the quickest real run (walk + hold times) with network grace
const ESCAPE_MAX_MS = (720 + 60) * 1000;
const ESCAPE_CAUGHT_MIN = 10;
const ESCAPE_MANHUNT_POINTS = 200;             // 4★ (heat.ts HEAT_STARS)
const ESCAPE_MANHUNT_MS = 30 * 60 * 1000;
const ESCAPE_BOUNTY = 1500;                    // the city's bounty on an escaped prisoner (D-200: a fixed amount)

function escapeKey(worldId: string): string {
  return worldId + "_prison";
}

// AC1: which routes this World's prison has, from the World id (stable, no chance at play time).
function escapeOpenRoutes(worldId: string): string[] {
  let h = 7;
  for (let i = 0; i < worldId.length; i++) {
    h = (h * 31 + worldId.charCodeAt(i)) % 1000003;
  }
  const closed = ESCAPE_ROUTES[h % ESCAPE_ROUTES.length];
  return ESCAPE_ROUTES.filter(function (r) { return r !== closed; }).slice(0, ESCAPE_OPEN);
}

function escapeState(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: escapeKey(worldId), userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  v.sealed = v.sealed && typeof v.sealed === "object" ? v.sealed : {};   // route → sealed until (ms)
  v.cooldown_until = Number(v.cooldown_until || 0);
  v.security = Number(v.security || 0);
  return v;
}

function escapeWorld(ctx: nkruntime.Context, nk: nkruntime.Nakama, payload: string): { me: string; worldId: string; w: any; req: any } {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w || !wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  return { me: me, worldId: worldId, w: w, req: req };
}

function rpcEscapePlan(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = escapeWorld(ctx, nk, payload);
  const now = socNow();
  const st = escapeState(nk, s.worldId);
  const open = escapeOpenRoutes(s.worldId);
  let inJail = false;
  socCharEdit(nk, s.me, s.worldId, function (v) {
    justiceTick(s.w, v, now);
    inJail = !!v.jail;
  });
  return JSON.stringify({
    in_jail: inJail,
    routes: ESCAPE_ROUTES.map(function (r) {
      const until = Number(st.sealed[r] || 0);
      return { id: r, open: open.indexOf(r) >= 0, sealed_s: until > now ? Math.ceil((until - now) / 1000) : 0 };
    }),
    approaches: ESCAPE_APPROACHES,
    bribes: Object.keys(ESCAPE_BRIBES).map(function (id) { return { id: id, price: ESCAPE_BRIBES[id].price, rule: ESCAPE_BRIBES[id].rule }; }),
    cooldown_s: st.cooldown_until > now ? Math.ceil((st.cooldown_until - now) / 1000) : 0,
    security: st.security,
  });
}

function rpcEscapeStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = escapeWorld(ctx, nk, payload);
  const now = socNow();
  const route = String(s.req.route || "");
  const approach = String(s.req.approach || "");
  const bribe = String(s.req.bribe || "");
  if (ESCAPE_ROUTES.indexOf(route) < 0 || ESCAPE_APPROACHES.indexOf(approach) < 0 || (approach === "bribe" && !ESCAPE_BRIBES[bribe])) {
    throw socError("Bad request.", 3);
  }
  const st = escapeState(nk, s.worldId);
  if (escapeOpenRoutes(s.worldId).indexOf(route) < 0) {
    throw socError("That way out doesn't exist in this prison.", 9);
  }
  if (Number(st.sealed[route] || 0) > now) {
    throw socError("That way out was sealed after the last breakout.", 9);
  }
  if (st.cooldown_until > now) {
    throw socError("The prison is on high alert after a breakout. Try again later.", 9);
  }
  let inJail = false;
  socCharEdit(nk, s.me, s.worldId, function (v) {
    justiceTick(s.w, v, now);
    inJail = !!v.jail;
  });
  if (!inJail) {
    throw socError("You're not serving a sentence.", 9);
  }
  socRateLimit(nk, s.me, "escape_start", 4, 60 * 60 * 1000, "That's a lot of breakouts for one hour.");
  let money = -1;
  if (approach === "bribe") {
    money = wldSpend(nk, s.me, s.worldId, ESCAPE_BRIBES[bribe].price, "fine", "escape_bribe_" + bribe);   // AC7
  }
  const id = nk.uuidv4();
  const seed = Math.floor(now / 1000) % 1000000 + 1;
  socCharEdit(nk, s.me, s.worldId, function (v) {
    v.escape = { id: id, at: now, route: route, approach: approach, sentence: v.jail ? Number(v.jail.from) : 0 };
  });
  return JSON.stringify({ escape_id: id, seed: seed, routes_open: escapeOpenRoutes(s.worldId), money: money });
}

function rpcEscapeFinish(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = escapeWorld(ctx, nk, payload);
  const now = socNow();
  const id = String(s.req.escape_id || "");
  const result = String(s.req.result || "");
  const how = String(s.req.how || "");
  if (result !== "free" && result !== "caught") {
    throw socError("Bad request.", 3);
  }
  let problem: any = null;
  let route = "";
  let out: any = {};
  socCharEdit(nk, s.me, s.worldId, function (v) {
    problem = null;
    out = {};
    justiceTick(s.w, v, now);
    const e = v.escape;
    if (!e || String(e.id) !== id) {
      problem = socError("That breakout isn't yours.", 9);
      return;
    }
    if (!v.jail || Number(v.jail.from) !== Number(e.sentence)) {
      v.escape = null;
      problem = socError("You're not serving that sentence any more.", 9);
      return;
    }
    const took = now - Number(e.at);
    if (result === "free") {
      const fair = how === e.route || (how === "breach" && e.approach === "breach");
      if (!fair || took < ESCAPE_MIN_MS || took > ESCAPE_MAX_MS) {
        problem = socError("The city doesn't believe that breakout.", 9);
        return;
      }
      v.escape = null;
      v.jail = null;
      v.safe_until = now;
      heatApply(nk, s.w, v, Math.max(HEAT_CRIMES.escape, ESCAPE_MANHUNT_POINTS - heatNow(nk, s.w, v, now).points), "escape", now, true);
      if (v.redemption) { v.redemption = { fromNight: nightAt(s.w, now).night, jobs: 0 }; }   // a new crime (DR-062 AC5)
      v.manhunt_until = now + ESCAPE_MANHUNT_MS;
      route = how === "breach" ? "" : String(e.route);
      out = { result: "free", stars: v.heat, manhunt_s: ESCAPE_MANHUNT_MS / 1000 };
    } else {
      v.escape = null;
      // AC6: +10 minutes, never past the 60-minute cap of the whole sentence (DR-062).
      const capUntil = Number(v.jail.from) + JUSTICE_CAP_MIN * 60000;
      v.jail.until = Math.min(capUntil, Number(v.jail.until) + ESCAPE_CAUGHT_MIN * 60000);
      v.jail.minutes = Math.round((v.jail.until - v.jail.from) / 60000);
      v.safe_until = v.jail.until;
      out = { result: "caught", remaining_s: Math.max(0, Math.ceil((v.jail.until - now) / 1000)), minutes: v.jail.minutes };
    }
  });
  if (problem) {
    throw problem;
  }
  if (out.result === "free") {
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: escapeKey(s.worldId), edit: function (v) {
      v.sealed = v.sealed && typeof v.sealed === "object" ? v.sealed : {};
      if (route !== "") { v.sealed[route] = now + ESCAPE_SEAL_MS; }   // AC2: that way out is closed
      v.cooldown_until = now + ESCAPE_COOLDOWN_MS;                     // AC3
      v.security = Number(v.security || 0) + 1;
      v.escapes = Number(v.escapes || 0) + 1;
    } }, { collection: WORLD_STATE, userId: SYSTEM_USER, key: s.worldId + "_wanted", edit: function (v) {
      v.players = v.players || {};
      if (Number(out.stars) >= 3) { v.players[s.me] = { at: now }; }
    } }, { collection: WORLD_STATE, userId: SYSTEM_USER, key: s.worldId + "_bounties", edit: function (v) {
      v.items = (v.items || []).concat([{ id: nk.uuidv4(), target: s.me, placer: "city", amount: ESCAPE_BOUNTY, at: now,
        expires: now + BOUNTY_DAYS * SOC_DAY_MS, status: "open" }]);
    } }]);
    heatLog(nk, s.worldId, "player_heat", "private", [s.me], { crime: "escape", stars: out.stars, district: "" });
    heatLog(nk, s.worldId, "bounty_placed", "public", [s.me], { amount: ESCAPE_BOUNTY, city: true });
    heatLog(nk, s.worldId, "manhunt", "public", [s.me], { until: now + ESCAPE_MANHUNT_MS, how: how });   // AC5: police see it
  }
  return JSON.stringify(out);
}
