// Heat, the wanted board and bounties (DR-017, ₹0 code per D-203). Decision D-175. D-93 / D-200: no chance, no bets.
//
//   heat_event {world_id, user_id, crime, district?, ref}   SERVERS ONLY: a crime → Heat points (data × the night
//                                         phase's heat factor); once per ref (AC1)
//   heat_get {world_id}                 → {stars, points, quiet_nights, recent: [{at, change, reason}], recognition}
//   heat_bribe_quote {world_id, officer} → {officer, price_per_star, max_stars, stars}   the rule shown BEFORE paying
//   heat_bribe {world_id, officer, amount} → {ok, stars, removed, paid}   the same rule; never a chance (D-200)
//   heat_change_look {world_id}         → {ok}   an outfit change at a safehouse lowers witness recognition, not stars
//   wanted_board {world_id}             → {players: [{name, crew, stars, district?}], crews: [{name, stars}]}  3★+ only;
//                                         the district only for 4★+ (AC3)
//   bounty_place {world_id, target, amount} → {ok, bounty_id}   World money, escrowed; refunded after 3 real days (AC4)
//   bounty_city {world_id, target, amount}  SERVERS ONLY: the police budget's bounty
//   bounty_claim {world_id, target, hunter, kind: "arrest" | "capture", ref}  SERVERS ONLY: pays the open bounties
//   heat_reset {world_id, user_id, reason} (admins) → {ok}   for a stuck Heat, logged
// Stars: 0–5 from points (thresholds 0/20/50/100/200/350). Each city night without a crime drops one star (lying low).
// Rules on bounties: 3★+ targets only; never yourself, your crew, a same-device account (B-29 alt signal), anyone you
// blocked or who blocked you (AC5, AC7); never newcomers in their first 7 days or players in safe status (AC8);
// 3 a day per player, one open per target per player, at most 3 open per target (AC6); a payout to a hunter in the
// placer's or target's crew, or on the same device, is withheld for moderators (edge case: self-dealing).
// Every Heat and bounty change is a World event (AC9).

const HEAT_STARS = [0, 20, 50, 100, 200, 350];
const HEAT_CRIMES: { [crime: string]: number } = { robbery: 15, assault_police: 30, heist: 60, escape: 20, outlaw_race: 10, laundering: 15 };
const HEAT_OFFICERS: { [officer: string]: { price: number; max: number } } = {
  beat_cop: { price: 300, max: 1 }, sergeant: { price: 800, max: 2 }, inspector: { price: 2000, max: 3 },
};
const BOUNTY_DAYS = 3;
const BOUNTY_MIN = 200;
const BOUNTY_MAX = 50000;

function heatStarsOf(points: number): number {
  let s = 0;
  for (let i = 0; i < HEAT_STARS.length; i++) {
    if (points >= HEAT_STARS[i]) { s = i; }
  }
  return s;
}

// Heat after lying low: one star less per quiet city night (points drop to that star's threshold).
function heatNow(nk: nkruntime.Nakama, w: any, ch: any, now: number): { points: number; stars: number; quiet: number } {
  const h = ch.heat_p || {};
  const points = Number(h.points || 0);
  const quiet = h.lastNight === undefined ? 0 : Math.max(0, nightAt(w, now).night - Number(h.lastNight));
  const stars = Math.max(0, heatStarsOf(points) - quiet);
  return { points: quiet > 0 ? Math.min(points, HEAT_STARS[stars]) : points, stars: stars, quiet: quiet };
}

function heatLog(nk: nkruntime.Nakama, worldId: string, type: string, visibility: string, actors: string[], data: { [key: string]: any }): void {
  try {
    wldAppend(nk, worldId, [{ type: type, at: socNow(), by: "heat", visibility: visibility, actors: actors, data: data }]);
  } catch (e) {
    // the change itself is stored; the log is retried by the next change
  }
}

// Applies a Heat change in a character edit (decay first), keeping the reason (AC2).
function heatApply(nk: nkruntime.Nakama, w: any, v: { [key: string]: any }, change: number, reason: string, now: number, crime: boolean): void {
  const cur = heatNow(nk, w, v, now);
  const h = v.heat_p || {};
  h.points = Math.max(0, Math.min(1000, cur.points + change));
  // The decay so far is now in the points, so the quiet-night count restarts from tonight (a crime restarts it too).
  h.lastNight = nightAt(w, now).night;
  h.recent = (socIsArray(h.recent) ? h.recent : []).concat([{ at: now, change: change, reason: reason }]).slice(-10);
  v.heat_p = h;
  v.heat = heatStarsOf(h.points);
}

function rpcHeatEvent(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);            // AC1: the server is the only writer
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  const user = socUserIdFrom(req, "user_id");
  const crime = String(req.crime || "");
  const ref = String(req.ref || "");
  const base = socTuneObj(socTuning(nk).heat_crimes)[crime] !== undefined ? socTuneNum(socTuneObj(socTuning(nk).heat_crimes)[crime], 0, 0, 200)
    : HEAT_CRIMES[crime];
  if (!w || user === "" || base === undefined || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref)) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  const n = nightAt(w, now);
  const factor = Math.max(0, Math.min(5, Number(nightPhase(n.cfg, nightCityTime(n, now).minutes).heat || 1)));
  const reformed = (wldChar(nk, user, worldId) || {}).reformed === true;
  const points = Math.round(base * factor * (reformed ? 0.5 : 1));   // DR-062: a redeemed character's Heat counts half
  let fresh = false;
  let stars = 0;
  socCharEdit(nk, user, worldId, function (v) {
    const refs: string[] = socIsArray(v.heat_refs) ? v.heat_refs : [];
    fresh = refs.indexOf(ref) < 0;
    if (!fresh) { return; }
    v.heat_refs = refs.concat([ref]).slice(-300);
    heatApply(nk, w, v, points, crime, now, true);
    if (v.redemption) { v.redemption = { fromNight: nightAt(w, now).night, jobs: 0 }; }   // DR-062 AC5: a new crime resets redemption
    v.heat_district = /^[a-z0-9_]{1,30}$/.test(String(req.district || "")) ? String(req.district) : v.heat_district;
    stars = v.heat;
  });
  if (fresh) {
    heatLog(nk, worldId, "player_heat", "private", [user], { crime: crime, points: points, stars: stars,
      district: /^[a-z0-9_]{1,30}$/.test(String(req.district || "")) ? String(req.district) : "" });   // DR-058 dispatch   // AC9
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_wanted", edit: function (v) {
      v.players = v.players || {};
      if (stars >= 3) { v.players[user] = { at: now }; } else { delete v.players[user]; }
    } }]);
  }
  return JSON.stringify({ ok: true, points: fresh ? points : 0, stars: stars });
}

function rpcHeatGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  const ch = wldChar(nk, me, worldId);
  if (!w || !ch) {
    throw socError("You don't have a character in this World.", 5);
  }
  const h = heatNow(nk, w, ch, socNow());
  return JSON.stringify({ stars: h.stars, points: h.points, quiet_nights: h.quiet, recent: (ch.heat_p || {}).recent || [],
    recognition: Number(ch.recognition === undefined ? 1 : ch.recognition) });
}

// The bribe rule, visible before paying (D-200): price per star = officer price × (1 + current stars); at most the
// officer's max stars; the amount decides how many stars go, nothing else.
function heatBribeRule(officer: string, stars: number): { price: number; max: number } | null {
  const o = HEAT_OFFICERS[officer];
  return o ? { price: o.price * (1 + stars), max: o.max } : null;
}

function rpcHeatBribeQuote(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  const ch = wldChar(nk, me, worldId);
  const officer = String(req.officer || "");
  const stars = w && ch ? heatNow(nk, w, ch, socNow()).stars : 0;
  const rule = heatBribeRule(officer, stars);
  if (!w || !ch || !rule) {
    throw socError("Bad request.", 3);
  }
  return JSON.stringify({ officer: officer, price_per_star: rule.price, max_stars: rule.max, stars: stars });
}

function rpcHeatBribe(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  const ch = wldChar(nk, me, worldId);
  const officer = String(req.officer || "");
  const amount = Math.floor(Number(req.amount) || 0);
  if (!w || !ch) {
    throw socError("You don't have a character in this World.", 5);
  }
  const now = socNow();
  const h = heatNow(nk, w, ch, now);
  const rule = heatBribeRule(officer, h.stars);
  if (!rule || amount <= 0) {
    throw socError("Bad request.", 3);
  }
  const remove = Math.min(rule.max, h.stars, Math.floor(amount / rule.price));
  if (remove <= 0) {
    throw socError("That's not enough for this officer.", 9);   // nothing is taken: the rule was shown first
  }
  const paid = remove * rule.price;                // only what the stars cost; the rest stays in your pocket
  wldSpend(nk, me, worldId, paid, "fine", "bribe_" + officer);
  let stars = 0;
  socCharEdit(nk, me, worldId, function (v) {
    const cur = heatNow(nk, w, v, now);
    const target = Math.max(0, cur.stars - remove);
    heatApply(nk, w, v, HEAT_STARS[target] - cur.points, "bribe", now, false);
    stars = v.heat;
  });
  heatLog(nk, worldId, "player_heat", "private", [me], { bribe: officer, removed: remove, stars: stars });
  return JSON.stringify({ ok: true, stars: stars, removed: remove, paid: paid });
}

function rpcHeatChangeLook(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  socCharEdit(nk, me, worldId, function (v) {
    v.recognition = 0.5;                           // witnesses recognise you less; stars don't change
    v.recognitionAt = socNow();
  });
  return JSON.stringify({ ok: true });
}

function rpcWantedBoard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const now = socNow();
  const idx = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_wanted", userId: SYSTEM_USER }]);
  const ids = Object.keys(idx.length > 0 ? socPlain(idx[0].value).players || {} : {}).slice(0, 200);
  const profiles = socProfiles(nk, ids);
  const players: any[] = [];
  ids.forEach(function (id) {
    const ch = wldChar(nk, id, worldId);
    if (!ch || isBlocked(nk, me, id)) { return; }
    const h = heatNow(nk, w, ch, now);
    if (h.stars < 3) { return; }
    const crew = socMyCrew(nk, id);
    const row: { [key: string]: any } = { name: profiles[id] ? String(profiles[id].username || "") : "", crew: crew ? crew.name : "", stars: h.stars };
    if (h.stars >= 4 && ch.heat_district) { row.district = ch.heat_district; }   // AC3: only a district, only at 4★+
    players.push(row);
  });
  const crews = wldPart(nk, worldId, "crews").crews || {};
  const crewRows = Object.keys(crews).map(function (cid) {
    const c = socCrew(nk, cid);
    return { name: c ? c.name : "", stars: Math.min(5, Math.floor(Number(crews[cid].heat || 0) / 20)) };
  }).filter(function (c) { return c.stars >= 3 && c.name !== ""; });
  players.sort(function (a, b) { return b.stars - a.stars; });
  return JSON.stringify({ players: players, crews: crewRows });
}

function bountyOpen(list: any[], now: number): any[] {
  return list.filter(function (b: any) { return b.status === "open" && now < Number(b.expires); });
}

// Refunds expired player bounties (lazily, whenever bounties are touched): escrow back to the placer (AC4).
function bountyRefundExpired(nk: nkruntime.Nakama, worldId: string, now: number): void {
  let refunds: any[] = [];
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_bounties", edit: function (v) {
    refunds = [];
    (v.items || []).forEach(function (b: any) {
      if (b.status === "open" && now >= Number(b.expires)) {
        b.status = "refunded";
        if (b.placer !== "city") { refunds.push(b); }
      }
    });
  } }]);
  refunds.forEach(function (b) {
    if (!wldChar(nk, String(b.placer), worldId)) { return; }   // the placer deleted their character: nobody to refund
    wldPayTo(nk, String(b.placer), worldId, Number(b.amount), "bounty_refund:" + b.id, "bounty_refund");
    heatLog(nk, worldId, "bounty_refunded", "private", [String(b.placer)], { bounty: b.id, amount: b.amount });
  });
}

// A transfer to a character (escrow back, payouts): not a capped source, because the money already exists.
function wldPayTo(nk: nkruntime.Nakama, user: string, worldId: string, amount: number, source: string, reason: string): void {
  let balance = 0;
  socCharEdit(nk, user, worldId, function (v) { v.money = Number(v.money || 0) + amount; balance = v.money; });
  wldLedgerAdd(nk, user, worldId, [{ at: socNow(), change: amount, balance: balance, source: source, reason: reason }]);
}

function rpcBountyPlace(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  const target = targetFrom(payload, me);
  const amount = Math.floor(Number(req.amount) || 0);
  if (!w || amount < BOUNTY_MIN || amount > BOUNTY_MAX) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  bountyRefundExpired(nk, worldId, now);
  const ch = wldChar(nk, target, worldId);
  const myCrew = socMyCrew(nk, me);
  const theirCrew = socMyCrew(nk, target);
  const joined = Number(socRead(nk, target, "profile").joinedAt || 0);
  // One answer for every "no", so nobody learns about blocks, crews or protection.
  const refuse = function () { return socError("You can't place a bounty on this player.", 7); };
  if (!ch || heatNow(nk, w, ch, now).stars < 3 || isBlocked(nk, me, target) || socSameDevice(nk, me, target) ||
      (myCrew && theirCrew && myCrew.id === theirCrew.id) || now - joined < 7 * SOC_DAY_MS || Number(ch.safe_until || 0) > now) {
    throw refuse();
  }
  socRateLimit(nk, me, "bounty_place", 3, SOC_DAY_MS, "You've placed a lot of bounties today.");   // AC6
  const id = nk.uuidv4();
  let problem = "";
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_bounties", edit: function (v) {
    problem = "";
    const open = bountyOpen(v.items || [], now).filter(function (b: any) { return b.target === target; });
    if (open.some(function (b: any) { return b.placer === me; }) || open.length >= 3) {
      problem = "x";                                // AC6: one per placer per target, three per target
      return;
    }
    v.items = (v.items || []).filter(function (b: any) { return b.status === "open" || now - Number(b.at) < 30 * SOC_DAY_MS; })
      .concat([{ id: id, target: target, placer: me, amount: amount, at: now, expires: now + BOUNTY_DAYS * SOC_DAY_MS, status: "open" }]);
  } }]);
  if (problem !== "") {
    throw refuse();
  }
  wldSpend(nk, me, worldId, amount, "fine", "bounty_escrow:" + id);   // escrowed (AC4)
  heatLog(nk, worldId, "bounty_placed", "public", [target], { bounty: id, amount: amount });
  return JSON.stringify({ ok: true, bounty_id: id });
}

function rpcBountyCity(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const target = socUserIdFrom(req, "target");
  const amount = Math.floor(Number(req.amount) || 0);
  if (!wldRecord(nk, worldId) || target === "" || amount < BOUNTY_MIN || amount > BOUNTY_MAX) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  const id = nk.uuidv4();
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_bounties", edit: function (v) {
    v.items = (v.items || []).concat([{ id: id, target: target, placer: "city", amount: amount, at: now, expires: now + BOUNTY_DAYS * SOC_DAY_MS, status: "open" }]);
  } }]);
  heatLog(nk, worldId, "bounty_placed", "public", [target], { bounty: id, amount: amount, city: true });
  return JSON.stringify({ ok: true, bounty_id: id });
}

function rpcBountyClaim(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const target = socUserIdFrom(req, "target");
  const hunter = socUserIdFrom(req, "hunter");
  const kind = String(req.kind || "");
  const ref = String(req.ref || "");
  if (!wldRecord(nk, worldId) || target === "" || hunter === "" || hunter === target || ["arrest", "capture"].indexOf(kind) < 0 || ref === "") {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  bountyRefundExpired(nk, worldId, now);
  let paid: any[] = [];
  let held: any[] = [];
  const hunterCrew = socMyCrew(nk, hunter);
  const targetCrew = socMyCrew(nk, target);
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_bounties", edit: function (v) {
    paid = [];
    held = [];
    bountyOpen(v.items || [], now).forEach(function (b: any) {
      if (b.target !== target || b.claimRef === ref) { return; }
      // Police arrests collect the city's bounties; bounty hunters' captures collect players' bounties.
      if ((kind === "arrest") !== (b.placer === "city")) { return; }
      const placerCrew = b.placer !== "city" ? socMyCrew(nk, String(b.placer)) : null;
      const selfDealing = (hunterCrew && targetCrew && hunterCrew.id === targetCrew.id) ||
        (hunterCrew && placerCrew && hunterCrew.id === placerCrew.id) || socSameDevice(nk, hunter, target) ||
        (b.placer !== "city" && socSameDevice(nk, hunter, String(b.placer)));
      b.claimRef = ref;
      b.hunter = hunter;
      b.status = selfDealing ? "withheld" : "paid";
      (selfDealing ? held : paid).push(b);
    });
  } }]);
  paid = paid.filter(function (b) { return wldChar(nk, hunter, worldId) !== null; });
  paid.forEach(function (b) { wldPayTo(nk, hunter, worldId, Number(b.amount), "bounty:" + b.id, "bounty"); });
  if (held.length > 0) {
    const rid = nk.uuidv4();
    nk.storageWrite([{ collection: REPORTS, key: rid, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
      id: rid, reporter: "system", target: hunter, category: "bounty_self_dealing", priority: "normal", matchId: "",
      note: "Automatic: bounty payout withheld (" + held.length + ")", source: "bounty", createdAt: now, status: "open" } }]);
  }
  if (paid.length + held.length > 0) {
    heatLog(nk, worldId, "bounty_claimed", "public", [target], { bounties: paid.length, withheld: held.length, kind: kind,
      hunter: paid.length > 0 ? hunter : "" });      // DR-024: the hall of fame counts police and hunters (never shown as ids)
  }
  return JSON.stringify({ ok: true, paid: paid.reduce(function (s, b) { return s + Number(b.amount); }, 0), withheld: held.length });
}

function rpcHeatReset(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user_id");
  const w = wldRecord(nk, worldId);
  if (!w || user === "" || String(req.reason || "").trim() === "") {
    throw socError("Bad request.", 3);
  }
  socCharEdit(nk, user, worldId, function (v) { heatApply(nk, w, v, -1000, "reset by staff", socNow(), false); });
  socAudit(nk, admin, "heat_reset", { world: worldId, target: user, reason: String(req.reason).substring(0, 200) });
  heatLog(nk, worldId, "player_heat", "staff", [user], { reset: true });
  return JSON.stringify({ ok: true });
}
