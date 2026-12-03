// Insiders: handler offers, information items, traces, leak caps and marked plans (DR-065, ₹0 code per D-203).
// Decision D-1001. The client side is DR-064; crew votes are DR-066.
//
//   insider_offer {world_id, user_id, handler, task, pay}   SERVERS ONLY (the NPC handlers): at most 1 offer per player
//                                     per week, never to players who opted out or are alone in a crew (AC1); tasks are
//                                     only copy_plan, plant_tracker, open_door, leak_war_target: anything touching
//                                     dating, Slow Reveal, partners or private chats is refused (AC5)
//   insider_optout {on}               no offers at all
//   insider_offers {}                 → your open offers (only you see them)
//   insider_answer {world_id, offer_id, choice: accept | refuse | tell_crew}   tell_crew = a double agent: the crew's
//                                     officers see "a handler approached <name>" in the crew log
//   info_create {world_id, kind, target, details}   crew leader / officers: a plan, war target or vault code
//   plan_variant_get {world_id, item_id}           → YOUR copy: one detail differs per member, nothing marks it
//                                     (AC4); members with a trust score under 30 see fewer details
//   info_copy {world_id, item_id, careful?}        an Insider copies their copy for the handler: 3 leaks per week
//                                     (AC3); a trace with a 15–40 % chance (seeded; care and rank lower it)
//   leak_used {world_id, leak_id}     SERVERS ONLY: the handler used it (police waiting…): the crew log shows the
//                                     leaked detail, and officers can match it to a member (plan_variant_owner)
//   plan_variant_owner {world_id, item_id, detail}  crew leader / officers → the member whose copy had that detail
//   trust_score {world_id}            → your score in your crew (time in the crew + shared jobs − flags)
//   insider_audit {world_id, user_id?}  (admins) every offer, answer, copy, trace and leak (AC6)
// Traces are World events visible to the crew with an id the crew can use as evidence (DR-066, AC2).

const INSIDER_TASKS = ["copy_plan", "plant_tracker", "open_door", "leak_war_target"];
const INSIDER_WALLED = /date|dating|slow_reveal|reveal|partner|vault_two_key|memory_book|private_chat|chat|dm|message|phone_number|real/i;
const INSIDER_HANDLERS = ["police", "rival_crew", "syndicate"];
const INSIDER_KINDS = ["plan", "war_target", "vault_code"];
const INSIDER_LEAKS_PER_WEEK = 3;

function insKey(worldId: string, crew: string): string {
  return worldId + "_insider_" + crew;
}

function insRead(nk: nkruntime.Nakama, worldId: string, crew: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: insKey(worldId, crew), userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  v.items = v.items || {}; v.leaks = v.leaks || {}; v.log = v.log || [];
  return v;
}

function insEdit(nk: nkruntime.Nakama, worldId: string, crew: string, edit: (v: { [key: string]: any }) => void): void {
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: insKey(worldId, crew), edit: function (v) {
    v.items = v.items || {}; v.leaks = v.leaks || {}; v.log = v.log || [];
    edit(v);
    v.log = v.log.slice(-200);
  } }]);
}

// The audit trail moderators read (AC6): every Insider action, server-only.
function insAudit(nk: nkruntime.Nakama, worldId: string, entry: { [key: string]: any }): void {
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_insider_audit", edit: function (v) {
    v.items = (socIsArray(v.items) ? v.items : []).concat([Object.assign({ at: socNow() }, entry)]).slice(-2000);
  } }]);
}

// AC5: the wall. A task is allowed only if it is one of the four game tasks and touches nothing walled off.
function insiderTaskAllowed(task: string): boolean {
  return INSIDER_TASKS.indexOf(task) >= 0 && !INSIDER_WALLED.test(task);
}

function rpcInsiderOffer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user_id");
  const handler = String(req.handler || "");
  const task = String(req.task || "");
  const pay = Math.max(0, Math.min(20000, Math.floor(Number(req.pay) || 0)));
  if (!insiderTaskAllowed(task)) {
    insAudit(nk, worldId, { kind: "offer_refused_by_wall", user: user, task: task.substring(0, 40) });
    throw socError("That task isn't allowed.", 3);   // AC5
  }
  const crew = user ? socMyCrew(nk, user) : null;
  if (!wldRecord(nk, worldId) || INSIDER_HANDLERS.indexOf(handler) < 0) {
    throw socError("Bad request.", 3);
  }
  if (!crew || (crew.members || []).length < 2 || socRead(nk, user, "insider").optout === true) {
    return JSON.stringify({ ok: false, reason: "not_eligible" });   // edge case: a crew of one; opted out (AC1)
  }
  const now = socNow();
  const id = nk.uuidv4();
  let ok = false;
  socUpdate(nk, [{ userId: user, key: "insider", edit: function (v) {
    ok = now - Number(v.lastOffer || 0) >= 7 * SOC_DAY_MS;   // AC1: 1 per week
    if (!ok) { return; }
    v.lastOffer = now;
    v.offers = (socIsArray(v.offers) ? v.offers : []).filter(function (o: any) { return o.status === "open" && now - Number(o.at) < 7 * SOC_DAY_MS; })
      .concat([{ id: id, world: worldId, crew: crew.id, handler: handler, task: task, pay: pay, at: now, status: "open" }]);
  } }]);
  if (ok) {
    insAudit(nk, worldId, { kind: "offer", user: user, handler: handler, task: task, offer: id });
  }
  return JSON.stringify({ ok: ok, offer_id: ok ? id : "" });
}

function rpcInsiderOptout(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const on = parseJson(payload).on === true;
  socUpdate(nk, [{ userId: me, key: "insider", edit: function (v) { v.optout = on; if (on) { v.offers = []; } } }]);
  return JSON.stringify({ ok: true, optout: on });
}

function rpcInsiderOffers(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const v = socRead(nk, me, "insider");
  return JSON.stringify({ offers: (v.offers || []).filter(function (o: any) { return o.status === "open"; })
    .map(function (o: any) { return { offer_id: o.id, handler: o.handler, task: o.task, pay: o.pay }; }), active: v.handler || "" });
}

function rpcInsiderAnswer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const choice = String(req.choice || "");
  let offer: any = null;
  socUpdate(nk, [{ userId: me, key: "insider", edit: function (v) {
    offer = null;
    (v.offers || []).forEach(function (o: any) {
      if (o.id === String(req.offer_id || "") && o.status === "open") { o.status = choice; offer = JSON.parse(JSON.stringify(o)); }
    });
    if (offer && choice === "accept") { v.handler = offer.handler; v.crew = offer.crew; v.since = socNow(); }
    if (offer && choice === "tell_crew") { v.double = true; }
  } }]);
  if (!offer || ["accept", "refuse", "tell_crew"].indexOf(choice) < 0) {
    throw socError("Bad request.", 3);
  }
  if (choice === "tell_crew") {
    insEdit(nk, worldId, offer.crew, function (v) { v.log.push({ at: socNow(), kind: "approach_reported", user: me, handler: offer.handler }); });
  }
  insAudit(nk, worldId, { kind: "answer", user: me, choice: choice, offer: offer.id });
  return JSON.stringify({ ok: true });
}

// Trust score in a crew (step 5): a point a day in the crew (max 50), 5 per shared heist, minus flags.
function insTrust(nk: nkruntime.Nakama, worldId: string, crew: { [key: string]: any }, user: string): number {
  const m = (crew.members || []).filter(function (x: any) { return x.id === user; })[0];
  if (!m) { return 0; }
  const days = Math.min(50, Math.floor((socNow() - Number(m.at || socNow())) / SOC_DAY_MS));
  const w = wldRecord(nk, worldId);
  const top = Number(w ? w.seq : 0);
  const heists = wldReadEvents(nk, worldId, top - 999, top).filter(function (e) {
    return e.type === "heist_done" && (e.data || {}).crew === crew.id && ((e.data || {}).players || []).indexOf(user) >= 0;
  }).length;
  const flags = Number((insRead(nk, worldId, crew.id).trustFlags || {})[user] || 0);
  return Math.max(0, Math.min(100, days + heists * 5 - flags));
}

function rpcTrustScore(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const crew = socMyCrew(nk, me);
  if (!crew) {
    throw socError("You're not in a crew.", 7);
  }
  return JSON.stringify({ score: insTrust(nk, worldId, crew, me) });
}

function rpcInfoCreate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const crew = socMyCrew(nk, me);
  const kind = String(req.kind || "");
  const target = String(req.target || "").replace(/[^a-z0-9_]/g, "").substring(0, 40);
  const d = req.details && typeof req.details === "object" ? req.details : {};
  if (!crew || !bankIsOfficer(crew, me)) {
    throw socError("Only the crew leader and officers can do that.", 7);
  }
  if (!wldRecord(nk, worldId) || INSIDER_KINDS.indexOf(kind) < 0 || target === "") {
    throw socError("Bad request.", 3);
  }
  // Structured details only (no free text): entry, time (minutes after 20:00), exit, code.
  const details = { entry: String(d.entry || "front").replace(/[^a-z0-9_]/g, "").substring(0, 20),
    time: Math.max(0, Math.min(479, Math.floor(Number(d.time) || 120))), exit: String(d.exit || "back").replace(/[^a-z0-9_]/g, "").substring(0, 20),
    code: kind === "vault_code" ? String(Math.floor(Number(d.code) || 0) % 10000) : "" };
  const id = nk.uuidv4();
  // AC4: every member gets a different time (± minutes); the order comes from the item's seed, so nobody can guess it.
  const members = (crew.members || []).map(function (m: any) { return String(m.id); }).sort();
  const offsets = mysShuffle(mysRng(mysHash(id + "|variants")), [-9, -8, -7, -6, -5, -4, -3, -2, -1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30]);
  const variants: { [user: string]: number } = {};
  members.forEach(function (u: string, i: number) { variants[u] = members.length > 1 ? offsets[i] : 0; });
  insEdit(nk, worldId, crew.id, function (v) {
    v.items[id] = { id: id, kind: kind, target: target, details: details, variants: variants, by: me, at: socNow(), copies: {} };
  });
  return JSON.stringify({ ok: true, item_id: id });
}

function insVariant(item: { [key: string]: any }, user: string, trust: number): { [key: string]: any } {
  const off = Number(item.variants[user] || 0);
  const t = Math.max(0, Math.min(479, Number(item.details.time) + off));
  const out: { [key: string]: any } = { item_id: item.id, kind: item.kind, target: item.target, entry: item.details.entry,
    time: ("0" + Math.floor((20 * 60 + t) / 60) % 24).slice(-2) + ":" + ("0" + ((20 * 60 + t) % 60)).slice(-2) };
  if (trust >= 30) {                                   // step 5: low-trust members see less
    out.exit = item.details.exit;
    if (item.details.code) { out.code = item.details.code; }
  }
  return out;                                          // AC4: no marker field: it reads like any plan
}

function rpcPlanVariantGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const crew = socMyCrew(nk, me);
  const item = crew ? insRead(nk, worldId, crew.id).items[String(req.item_id || "")] : null;
  if (!crew || !item || item.variants[me] === undefined) {
    throw socError("That plan isn't yours to see.", 7);
  }
  return JSON.stringify(insVariant(item, me, insTrust(nk, worldId, crew, me)));
}

function rpcInfoCopy(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const crew = socMyCrew(nk, me);
  const ins = socRead(nk, me, "insider");
  const item = crew ? insRead(nk, worldId, crew.id).items[String(req.item_id || "")] : null;
  if (!crew || !item || item.variants[me] === undefined || !ins.handler || ins.crew !== crew.id) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  // AC3: 3 leaks per Insider per week.
  let capped = false;
  socUpdate(nk, [{ userId: me, key: "insider", edit: function (v) {
    v.leaks = (socIsArray(v.leaks) ? v.leaks : []).filter(function (t: number) { return now - t < 7 * SOC_DAY_MS; });
    capped = v.leaks.length >= INSIDER_LEAKS_PER_WEEK;
    if (!capped) { v.leaks.push(now); v.rank = Number(v.rank || 0) + 1; }
  } }]);
  if (capped) {
    throw socError("Your handler has enough from you this week.", 8);
  }
  // The trace: 40 % base, −15 when careful, −1 per Insider rank (max −10): never below 15 %. Seeded, not live random.
  const chance = Math.max(15, 40 - (req.careful === true ? 15 : 0) - Math.min(10, Number(ins.rank || 0)));
  const copyNo = Object.keys(item.copies || {}).length + 1;
  const traced = mysHash(item.id + "|" + me + "|" + copyNo) % 100 < chance;
  const leakId = nk.uuidv4();
  const variant = insVariant(item, me, 100);
  insEdit(nk, worldId, crew.id, function (v) {
    if (v.items[item.id]) { v.items[item.id].copies[leakId] = { by: me, at: now }; }
    v.leaks[leakId] = { item: item.id, by: me, handler: ins.handler, variant: variant.time, at: now, used: false };
  });
  let traceId = "";
  if (traced) {
    traceId = nk.uuidv4();
    insEdit(nk, worldId, crew.id, function (v) { v.log.push({ at: now, kind: "trace", trace: traceId, user: me, item: item.id }); });
    // AC2: in the World log for the crew, with an id the crew can use as evidence (DR-066).
    wldAppend(nk, worldId, [{ type: "insider_trace", at: now, by: "insider", visibility: "crew", actors: [crew.id], data: { crew: crew.id, trace: traceId, item: item.id, user: me } }]);
  }
  insAudit(nk, worldId, { kind: "copy", user: me, item: item.id, leak: leakId, traced: traced, chance: chance });
  return JSON.stringify({ ok: true, leak_id: leakId });   // the Insider never learns whether they left a trace
}

function rpcLeakUsed(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const crewId = String(req.crew || "");
  const leakId = String(req.leak_id || "");
  let leak: any = null;
  const ev = nk.uuidv4();
  insEdit(nk, worldId, crewId, function (v) {
    leak = v.leaks[leakId] && !v.leaks[leakId].used ? v.leaks[leakId] : null;
    if (leak) {
      v.leaks[leakId].used = true;
      v.log.push({ at: socNow(), kind: "leak_seen", ev: ev, item: leak.item, detail: leak.variant });   // what the crew can see
    }
  });
  if (leak) {
    wldAppend(nk, worldId, [{ type: "insider_leak", at: socNow(), by: "insider", visibility: "crew", actors: [crewId], data: { crew: crewId, ev: ev, item: leak.item, detail: leak.variant } }]);
    insAudit(nk, worldId, { kind: "leak_used", leak: leakId });
  }
  return JSON.stringify({ ok: true, used: !!leak });
}

function rpcPlanVariantOwner(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const crew = socMyCrew(nk, me);
  if (!crew || !bankIsOfficer(crew, me)) {
    throw socError("Only the crew leader and officers can do that.", 7);
  }
  const v = insRead(nk, worldId, crew.id);
  const item = v.items[String(req.item_id || "")];
  const detail = String(req.detail || "");
  // Only details that actually leaked can be matched (the marked-plan trick, not a way to spy on members).
  const seen = v.log.some(function (l: any) { return l.kind === "leak_seen" && l.item === (item || {}).id && l.detail === detail; });
  if (!item || !seen) {
    throw socError("Bad request.", 3);
  }
  const owner = Object.keys(item.variants).filter(function (u) { return insVariant(item, u, 0).time === detail; })[0] || "";
  return JSON.stringify({ member: owner ? String(socRead(nk, owner, "profile").username || "") : "", user_id: owner });
}

function rpcInsiderAudit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user_id");
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_insider_audit", userId: SYSTEM_USER }]);
  const items: any[] = got.length > 0 ? socPlain(got[0].value).items || [] : [];
  return JSON.stringify({ items: items.filter(function (i: any) { return user === "" || i.user === user; }) });
}
