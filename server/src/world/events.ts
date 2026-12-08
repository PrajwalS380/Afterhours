// World event log, recaps and "While you were gone" (SYS-W14). Decision D-170. Reads the events SYS-W1 writes.
//
// Event: {eventId, worldId, night, time (at), type, actors[], data, visibility: public | crew | private | staff}.
// Append-only: a correction is a new event (a rollback marks events, never edits them).
//   world_events {world_id, night?, limit?}  → {events: [{event_id, night, at, type, text, actors?}]}
//       only what the caller may see (AC2): public; crew = the caller's crew is an actor; private = the caller is an
//       actor; staff = admins only (admins see everything, including data). Players never see raw data, players'
//       ids or rolled-back events.
//   world_recap {world_id}                   → {mode: "none" | "card" | "full", since, items: [{night, type, text}]}
//       away ≥ 2 real days → a card of at most 6 items (public + own crew, most important first); ≥ 14 days → the full
//       sequence (DR-034), newest night last. Reading it marks you as back. Texts in en / hi / Hinglish (AC3).
// Names: crews by name; a banned or deleted player is "a former player"; a crew that only blocked people are in is
// still named, but events about a player you blocked show no name (edge cases).
// Retention (maintenance_run step "world_events"): detailed events 90 days, then rolled into a daily summary
// (world_daily/<worldId>_<YYYY-MM-DD> {counts by type}) kept forever. Account deletion removes the player's id from
// events (socWorldForget).

const WORLD_DAILY = "world_daily";
const RECAP_CARD_DAYS = 2;
const RECAP_FULL_DAYS = 14;
const WORLD_EVENT_KEEP_DAYS = 90;
const RECAP_TEXTS: { [type: string]: { [lang: string]: string } } = {
  turf_gain: { en: "{crew} tightened their grip on {district}.", hi: "{crew} ने {district} पर अपनी पकड़ मज़बूत की।", hinglish: "{crew} ne {district} par apni pakad mazboot ki." },
  turf_loss: { en: "{crew} lost ground in {district}.", hi: "{crew} ने {district} में ज़मीन खोई।", hinglish: "{crew} ne {district} mein zameen khoi." },
  clue: { en: "{crew} secured a clue.", hi: "{crew} ने एक सुराग हासिल किया।", hinglish: "{crew} ne ek clue secure kiya." },
  clue_lost: { en: "A clue changed hands.", hi: "एक सुराग किसी और के हाथ गया।", hinglish: "Ek clue kisi aur ke haath gaya." },
  heat_up: { en: "{crew}'s Heat went up.", hi: "{crew} की हीट बढ़ी।", hinglish: "{crew} ki Heat badhi." },
  point_taken: { en: "{crew} took {point}.", hi: "{crew} ने {point} पर कब्ज़ा किया।", hinglish: "{crew} ne {point} par kabza kiya." },
  point_lost: { en: "{point} is nobody's now.", hi: "{point} अब किसी का नहीं है।", hinglish: "{point} ab kisi ka nahi hai." },
  final_wrong: { en: "{crew} made a final accusation, and it was wrong.", hi: "{crew} ने आख़िरी आरोप लगाया, और वह ग़लत निकला।", hinglish: "{crew} ne aakhri accusation lagaya, aur woh galat nikla." },
  final_right: { en: "{crew} solved the Great Mystery!", hi: "{crew} ने बड़ा रहस्य सुलझा लिया!", hinglish: "{crew} ne Great Mystery suljha li!" },
  final_second: { en: "{crew} solved it too, just after.", hi: "{crew} ने भी इसे सुलझाया, ठीक बाद में।", hinglish: "{crew} ne bhi ise suljhaya, theek baad mein." },
  drift_set: { en: "The Drift is coming. Watch the date.", hi: "ड्रिफ़्ट आ रहा है। तारीख़ देखते रहो।", hinglish: "Drift aa raha hai. Date dekhte raho." },
  war_declared: { en: "{crew} declared war on {other}.", hi: "{crew} ने {other} के ख़िलाफ़ जंग छेड़ी।", hinglish: "{crew} ne {other} ke khilaaf jung chhedi." },
  war_active: { en: "The war between {crew} and {other} has begun.", hi: "{crew} और {other} की जंग शुरू हो गई।", hinglish: "{crew} aur {other} ki jung shuru ho gayi." },
  war_ended: { en: "The war between {crew} and {other} is over.", hi: "{crew} और {other} की जंग ख़त्म हुई।", hinglish: "{crew} aur {other} ki jung khatam hui." },
  point_handed: { en: "{point} was handed over in a treaty.", hi: "संधि में {point} सौंप दिया गया।", hinglish: "Treaty mein {point} saunp diya gaya." },
  drift_step: { en: "The Drift: {step}.", hi: "ड्रिफ़्ट: {step}।", hinglish: "Drift: {step}." },
  siege_taken: { en: "{crew} took the Fort!", hi: "{crew} ने क़िला जीत लिया!", hinglish: "{crew} ne Qila jeet liya!" },
  siege_held: { en: "{crew} held the Fort against every attack.", hi: "{crew} ने हर हमले के ख़िलाफ़ क़िला बचाए रखा।", hinglish: "{crew} ne har hamle ke khilaaf Qila bachaaye rakha." },
  siege_unopposed: { en: "Nobody challenged {crew} for the Fort this week.", hi: "इस हफ़्ते किसी ने {crew} को क़िले के लिए चुनौती नहीं दी।", hinglish: "Is hafte kisi ne {crew} ko Qile ke liye challenge nahi kiya." },
  war_siege_booked: { en: "{crew} will besiege {other}'s HQ.", hi: "{crew} जल्द ही {other} के अड्डे की घेराबंदी करेगा।", hinglish: "{crew} jald hi {other} ke adde ki gherabandi karega." },
  war_siege_taken: { en: "{crew} stormed {other}'s HQ!", hi: "{crew} ने {other} के अड्डे पर धावा बोल दिया!", hinglish: "{crew} ne {other} ke adde par dhaava bol diya!" },
  war_siege_held: { en: "{other} held their HQ against {crew}.", hi: "{other} ने {crew} से अपना अड्डा बचा लिया।", hinglish: "{other} ne {crew} se apna adda bacha liya." },
  heat_down: { en: "{crew}'s Heat cooled down.", hi: "{crew} की हीट कम हुई।", hinglish: "{crew} ki Heat kam hui." },
};
const RECAP_WEIGHT: { [type: string]: number } = { turf: 3, turf_take: 3, turf_lost: 2, clue: 2, heat: 1, final_accusation: 6, drift_scheduled: 8, siege: 7, war_siege: 6 };

// Who may see an event (AC2).
function wldVisible(e: { [key: string]: any }, me: string, myCrew: string, admin: boolean): boolean {
  if (e.rolled_back === true && !admin) {
    return false;
  }
  if (admin) {
    return true;
  }
  const actors: string[] = e.actors || [];
  if (e.visibility === "public") { return true; }
  if (e.visibility === "crew") { return myCrew !== "" && actors.indexOf(myCrew) >= 0; }
  if (e.visibility === "private") { return actors.indexOf(me) >= 0; }
  return false;                                   // staff
}

function wldCrewName(nk: nkruntime.Nakama, id: string, cache: { [id: string]: string }): string {
  if (cache[id] === undefined) {
    const c = socCrew(nk, id);
    cache[id] = c ? String(c.name) : "a crew";
  }
  return cache[id];
}

// One line of text for a player (never ids). Returns {key, text}; key "" = nothing to say.
function wldEventText(nk: nkruntime.Nakama, e: { [key: string]: any }, lang: string, names: { [id: string]: string }): { key: string; text: string } {
  const d = e.data || {};
  let key = "";
  if (e.type === "turf") { key = Number(d.delta) >= 0 ? "turf_gain" : "turf_loss"; }
  else if (e.type === "clue") { key = d.crew ? "clue" : "clue_lost"; }
  else if (e.type === "turf_take") { key = "point_taken"; }
  else if (e.type === "turf_transfer") { key = "point_handed"; }
  else if (e.type === "drift_step") { key = "drift_step"; }
  else if (e.type === "war_state") { key = d.to === "declared" ? "war_declared" : d.to === "active" ? "war_active" : d.to === "ended" ? "war_ended" : ""; }
  else if (e.type === "final_accusation") { key = d.correct ? (d.first ? "final_right" : "final_second") : "final_wrong"; }
  else if (e.type === "drift_scheduled" || (e.type === "drift_changed" && d.status === "scheduled")) { key = "drift_set"; }
  else if (e.type === "turf_lost") { key = "point_lost"; }
  else if (e.type === "war_siege") { key = d.outcome === "booked" ? "war_siege_booked" : d.outcome === "taken" ? "war_siege_taken" : "war_siege_held"; }
  else if (e.type === "siege") { key = d.outcome === "taken" ? "siege_taken" : d.outcome === "unopposed" ? "siege_unopposed" : d.crew ? "siege_held" : ""; }
  else if (e.type === "heat") { key = Number(d.delta) >= 0 ? "heat_up" : "heat_down"; }
  if (key === "") {
    return { key: "", text: "" };
  }
  const l = MYS_LANGS.indexOf(lang) >= 0 ? lang : "en";
  const text = RECAP_TEXTS[key][l].replace("{crew}", d.crew ? wldCrewName(nk, String(d.crew), names) : "")
    .replace("{district}", String(d.district || "")).replace("{point}", String(d.name || d.point || ""))
    .replace("{other}", d.other ? wldCrewName(nk, String(d.other), names) : "").replace("{step}", String(d.id || "").replace(/_/g, " "));
  return { key: key, text: text };
}

function wldReadEvents(nk: nkruntime.Nakama, worldId: string, from: number, to: number): any[] {
  const keys: nkruntime.StorageReadRequest[] = [];
  for (let q = Math.max(1, from); q <= to; q++) {
    keys.push({ collection: WORLD_EVENTS, key: wldSeqKey(worldId, q), userId: SYSTEM_USER });
  }
  const out: any[] = [];
  for (let i = 0; i < keys.length; i += 100) {
    nk.storageRead(keys.slice(i, i + 100)).forEach(function (o) { out.push(socPlain(o.value)); });
  }
  return out.sort(function (a, b) { return a.seq - b.seq; });
}

function rpcWorldEvents(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const admin = socIsAdmin(nk, me, ctx);
  if (!admin) {
    socRequireReady(nk, me);
  }
  const limit = Math.max(1, Math.min(Math.floor(Number(req.limit) || 50), 200));
  const crew = socMyCrew(nk, me);
  const myCrew = crew ? String(crew.id) : "";
  const top = Number(w.seq || 0);
  const lang = socLang();
  const names: { [id: string]: string } = {};
  const night = req.night !== undefined ? Math.floor(Number(req.night)) : -1;
  const events = wldReadEvents(nk, worldId, top - 499, top).filter(function (e) {
    return (night < 0 || e.night === night) && wldVisible(e, me, myCrew, admin);
  }).slice(-limit);
  return JSON.stringify({ events: events.map(function (e) {
    const t = wldEventText(nk, e, lang, names);
    const out: { [key: string]: any } = { event_id: e.eventId || wldSeqKey(worldId, e.seq), night: e.night, at: e.at, type: e.type, text: t.text };
    if (admin) {
      out.visibility = e.visibility;
      out.actors = e.actors;
      out.data = e.data;
      out.rolled_back = e.rolled_back === true;
    }
    return out;
  }) });
}

function rpcWorldRecap(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const t0 = Date.now();
  const now = socNow();
  const seen = socRead(nk, me, "world_seen");
  const since = Number(seen[worldId] || 0);
  socUpdate(nk, [{ userId: me, key: "world_seen", edit: function (v) { v[worldId] = now; } }]);
  const away = since > 0 ? now - since : 0;
  if (since === 0 || away < RECAP_CARD_DAYS * SOC_DAY_MS) {
    return JSON.stringify({ mode: "none", since: since, items: [] });
  }
  const crew = socMyCrew(nk, me);
  const myCrew = crew ? String(crew.id) : "";
  const top = Number(w.seq || 0);
  const lang = socLang();
  const names: { [id: string]: string } = {};
  const events = wldReadEvents(nk, worldId, top - 1999, top).filter(function (e) {
    return Number(e.at) > since && (e.visibility === "public" || e.visibility === "crew") && wldVisible(e, me, myCrew, false);
  });
  const items = events.map(function (e) {
    const t = wldEventText(nk, e, lang, names);
    const mine = myCrew !== "" && (e.actors || []).indexOf(myCrew) >= 0 ? 2 : 0;
    return { night: e.night, at: e.at, type: e.type, key: t.key, text: t.text,
      weight: (RECAP_WEIGHT[e.type] || 0) * (1 + Math.min(Math.abs(Number((e.data || {}).delta || 1)), 50) / 10) + mine };
  }).filter(function (x) { return x.text !== ""; });
  let out: any[];
  let mode: string;
  if (away >= RECAP_FULL_DAYS * SOC_DAY_MS) {
    mode = "full";                                // "While you were gone" (DR-034): in order, newest last
    out = items.slice(-200).map(function (x) { return { night: x.night, type: x.type, text: x.text }; });
  } else {
    mode = "card";                                // at most 6, the most important first
    out = items.sort(function (a, b) { return b.weight - a.weight || b.at - a.at; }).slice(0, 6)
      .map(function (x) { return { night: x.night, type: x.type, text: x.text }; });
  }
  logger.info("world recap mode=" + mode + " items=" + out.length + " ms=" + (Date.now() - t0));   // telemetry, no ids
  return JSON.stringify({ mode: mode, since: since, items: out });
}

// Retention (maintenance_run step "world_events"): events older than 90 days go into a daily summary, then away.
function socRetainWorldEvent(nk: nkruntime.Nakama, o: nkruntime.StorageObject, now: number): boolean {
  const e = socPlain(o.value);
  if (now - Number(e.at || now) < WORLD_EVENT_KEEP_DAYS * SOC_DAY_MS) {
    return false;
  }
  if (!e.seq) {
    return o.key.indexOf("_m_") > 0;              // an old "this match was counted" marker: just delete it
  }
  const day = socDay(Number(e.at));
  socUpdate(nk, [{ collection: WORLD_DAILY, userId: SYSTEM_USER, key: String(e.worldId || "") + "_" + day, edit: function (v) {
    v.counts = v.counts || {};
    v.counts[e.type] = Number(v.counts[e.type] || 0) + 1;
    v.day = day;
  } }]);
  return true;                                    // the caller deletes the detailed event
}

// Account deletion: the player's id leaves every World event (DPDP).
function socWorldForget(nk: nkruntime.Nakama, userId: string): void {
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 50; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(SYSTEM_USER, WORLD_EVENTS, 100, cursor);
    const objects = listed.objects || [];
    for (let i = 0; i < objects.length; i++) {
      const v = socPlain(objects[i].value);
      const players: string[] = (v.data && socIsArray(v.data.players)) ? v.data.players : [];
      const actors: string[] = socIsArray(v.actors) ? v.actors : [];
      if (players.indexOf(userId) < 0 && actors.indexOf(userId) < 0) {
        continue;
      }
      try {
        socUpdate(nk, [{ collection: WORLD_EVENTS, userId: SYSTEM_USER, key: objects[i].key, edit: function (x) {
          if (x.data && socIsArray(x.data.players)) {
            x.data.players = x.data.players.map(function (p: string) { return p === userId ? "former" : p; });
          }
          x.actors = (x.actors || []).map(function (p: string) { return p === userId ? "former" : p; });
        } }]);
      } catch (e) {
        // best effort; the next deletion pass retries
      }
    }
    cursor = listed.cursor && objects.length > 0 ? String(listed.cursor) : undefined;
    if (!cursor) {
      break;
    }
  }
}
