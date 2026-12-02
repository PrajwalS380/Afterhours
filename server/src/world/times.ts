// The Kalapur Times and the wake-up push (DR-012, ₹0 code per D-203). Decision D-178.
//
//   times_get {world_id, day?}        → {day, headlines: [text], rumours: [text], tonight: text, mine: [text]}
//                                       players with a character in the World; `mine` is built for the reader only (AC3)
//   times_settings {world_id, wake?, named?} → {wake, named}   wake-up push opt-in (default off); being named in
//                                       headlines (default on; off → "a crew member")
// Editions: world_times/<system>/<worldId>_<day>, built once per real day after the Prime Night ends (about 10 PM
// IST) by the nightly maintenance (step "times", B-28), from the PUBLIC World events of the 24 hours before (AC1).
// Create-only writes make the build resumable (AC7). Editions older than 30 days are deleted (AC8).
// Headlines are template keys + variables, rendered in en / hi / Hinglish when read (AC4); no player text except
// public street names, and only for players who allow it.
// Wake-up: the hourly World tick, in the first hour of the Prime Night, pushes "Kalapur is awake" + tonight's event to
// players who opted in, at most once a real day, never during do-not-disturb or quiet hours (AC5). No streak or guilt
// wording anywhere (AC6).

const WORLD_TIMES = "world_times";
const TIMES_KEEP_DAYS = 30;
const TIMES_MAX_HEADLINES = 8;
const TIMES_IST_MS = 330 * 60000;
const TIMES_TEXTS: { [key: string]: { [lang: string]: string } } = {
  bounty_on: { en: "A bounty was put on {player}.", hi: "{player} पर इनाम रखा गया।", hinglish: "{player} par bounty rakhi gayi." },
  bounty_hunted: { en: "Bounty hunters brought in {player}.", hi: "बाउंटी हंटर्स {player} को पकड़ लाए।", hinglish: "Bounty hunters {player} ko pakad laaye." },
  arrested: { en: "Police arrested {player}.", hi: "पुलिस ने {player} को गिरफ़्तार किया।", hinglish: "Police ne {player} ko arrest kiya." },
  quiet: { en: "A quiet night in Kalapur. The city is waiting.", hi: "कालापुर में एक शांत रात। शहर इंतज़ार कर रहा है।", hinglish: "Kalapur mein ek shaant raat. Shehar intezaar kar raha hai." },
  tonight: { en: "Tonight's Prime Night: {event} in {district}.", hi: "आज की प्राइम नाइट: {district} में {event}।", hinglish: "Aaj ki Prime Night: {district} mein {event}." },
  wake: { en: "Kalapur is awake. {line}", hi: "कालापुर जाग गया है। {line}", hinglish: "Kalapur jaag gaya hai. {line}" },
  mine_named: { en: "You made the Times tonight.", hi: "आज आप टाइम्स में हैं।", hinglish: "Aaj aap Times mein ho." },
  mine_bounty: { en: "There is a bounty of {amount} on you.", hi: "आप पर {amount} का इनाम है।", hinglish: "Aap par {amount} ki bounty hai." },
  crew_member: { en: "a crew member", hi: "एक क्रू सदस्य", hinglish: "ek crew member" },
  former: { en: "a former player", hi: "एक पुराना खिलाड़ी", hinglish: "ek purana player" },
};
// Syndicate rumours for quiet nights: fixed lines, picked by the day (never about real players).
const TIMES_RUMOURS: { [lang: string]: string }[] = [
  { en: "Word on the docks: someone is paying well for crane keys.", hi: "डॉक्स पर चर्चा: कोई क्रेन की चाबियों के अच्छे पैसे दे रहा है।", hinglish: "Docks par charcha: koi crane ki chaabiyon ke achhe paise de raha hai." },
  { en: "The tea stalls say the Syndicate moved its ledger again.", hi: "चाय की दुकानों पर सुना है कि सिंडिकेट ने अपना खाता फिर हटा दिया।", hinglish: "Chai ki dukaanon par suna hai ki Syndicate ne apna khaata phir hata diya." },
  { en: "A ferry captain swears he saw lights in the old godown.", hi: "एक फ़ेरी कप्तान कहता है कि उसने पुराने गोदाम में रोशनी देखी।", hinglish: "Ek ferry captain kehta hai ki usne purane godown mein roshni dekhi." },
  { en: "Market traders whisper about a new crew asking questions.", hi: "बाज़ार के व्यापारी एक नए क्रू के सवालों की बातें कर रहे हैं।", hinglish: "Market ke traders ek naye crew ke sawaalon ki baatein kar rahe hain." },
  { en: "Someone painted over the clock tower's old signal marks.", hi: "किसी ने क्लॉक टावर के पुराने सिग्नल निशानों पर रंग पोत दिया।", hinglish: "Kisi ne clock tower ke purane signal nishaanon par rang pot diya." },
];

function timesLang(lang: string): string {
  return MYS_LANGS.indexOf(lang) >= 0 ? lang : "en";
}

function timesFill(key: string, lang: string, vars: { [k: string]: string }): string {
  let t = (TIMES_TEXTS[key] || {})[timesLang(lang)] || "";
  for (const k in vars) { t = t.replace("{" + k + "}", vars[k]); }
  return t;
}

function timesEventName(type: string): string {
  return String(type || "").replace(/_/g, " ");
}

// The most recent 10 PM IST edition time at or before `now`, as {day, end}. `day` is the IST date of that evening.
function timesEditionAt(now: number): { day: string; end: number } {
  const ist = now + TIMES_IST_MS;
  const dayStart = Math.floor(ist / SOC_DAY_MS) * SOC_DAY_MS;
  let end = dayStart + 22 * 3600000;               // 22:00 IST that day (in IST-shifted ms)
  if (ist < end) { end -= SOC_DAY_MS; }
  return { day: socDay(end), end: end - TIMES_IST_MS };
}

// Tonight's (or the coming) Prime Night: 20:00 IST.
function timesPrimeStart(now: number): number {
  const ist = now + TIMES_IST_MS;
  const dayStart = Math.floor(ist / SOC_DAY_MS) * SOC_DAY_MS;
  let start = dayStart + 20 * 3600000;
  if (ist >= start + 4 * 3600000) { start += SOC_DAY_MS; }   // after midnight-ish, look at the next evening
  return start - TIMES_IST_MS;
}

function timesTonight(w: { [key: string]: any }, now: number): { type: string; district: string } {
  const n = nightAt(w, timesPrimeStart(now) + 60000);
  const ev = nightMidnight(w, n.night);
  return { type: ev.type, district: ev.district };
}

// Builds one World's edition for the latest 10 PM IST if it isn't there yet. Returns true if it wrote one.
function wldTimesBuild(nk: nkruntime.Nakama, worldId: string, now: number): boolean {
  const w = wldRecord(nk, worldId);
  if (!w) {
    return false;
  }
  const ed = timesEditionAt(now);
  const key = worldId + "_" + ed.day;
  if (nk.storageRead([{ collection: WORLD_TIMES, key: key, userId: SYSTEM_USER }]).length > 0) {
    return false;                                  // already built (resumable, AC7)
  }
  const top = Number(w.seq || 0);
  const events = wldReadEvents(nk, worldId, top - 1999, top).filter(function (e) {
    return e.visibility === "public" && e.rolled_back !== true && Number(e.at) > ed.end - SOC_DAY_MS && Number(e.at) <= ed.end;   // AC1
  });
  const seen: { [k: string]: boolean } = {};
  const heads: any[] = [];
  events.forEach(function (e) {
    const d = e.data || {};
    let h: any = null;
    if (e.type === "turf" || e.type === "turf_take" || e.type === "turf_lost") {
      h = { type: e.type, crew: String(d.crew || ""), district: String(d.district || ""), point: String(d.name || d.point || ""),
        delta: Number(d.delta || 0), weight: e.type === "turf_take" ? 5 : e.type === "turf_lost" ? 3 : 2 };
    } else if (e.type === "final_accusation" || e.type === "drift_scheduled") {
      h = { type: e.type, crew: String(d.crew || ""), correct: d.correct === true, first: d.first === true, weight: e.type === "drift_scheduled" ? 9 : d.correct ? 10 : 3 };
    } else if (e.type === "bounty_placed" && (e.actors || []).length > 0) {
      h = { type: "bounty_on", player: String(e.actors[0]), weight: 2 };
    } else if (e.type === "bounty_claimed" && (e.actors || []).length > 0) {
      h = { type: d.kind === "arrest" ? "arrested" : "bounty_hunted", player: String(e.actors[0]), weight: 4 };
    }
    if (!h) { return; }
    const dedupe = h.type + "|" + (h.crew || "") + "|" + (h.district || h.point || "") + "|" + (h.player || "");
    if (seen[dedupe]) { return; }
    seen[dedupe] = true;
    h.at = e.at;
    heads.push(h);
  });
  heads.sort(function (a, b) { return b.weight - a.weight || b.at - a.at; });
  const tonight = timesTonight(w, ed.end + 60000);
  const edition = { world: worldId, day: ed.day, built: now, headlines: heads.slice(0, TIMES_MAX_HEADLINES),
    rumours: heads.length < 3 ? [socHash(worldId + ed.day, TIMES_RUMOURS.length)] : [],   // edge case: a quiet night
    tonight: tonight };
  try {
    nk.storageWrite([{ collection: WORLD_TIMES, key: key, userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0, value: edition }]);
  } catch (e) {
    return false;                                  // built by another run meanwhile
  }
  // Retention (AC8): the editions 30–40 days old go (the step runs every night, so this catches every one).
  const old: nkruntime.StorageDeleteRequest[] = [];
  for (let i = TIMES_KEEP_DAYS; i < TIMES_KEEP_DAYS + 10; i++) {
    old.push({ collection: WORLD_TIMES, key: worldId + "_" + socDay(ed.end + TIMES_IST_MS - i * SOC_DAY_MS), userId: SYSTEM_USER });
  }
  nk.storageDelete(old);
  return true;
}

function timesSettings(nk: nkruntime.Nakama, user: string): { wake: string[]; named: boolean } {
  const v = socRead(nk, user, "times");
  return { wake: socIsArray(v.wake) ? v.wake : [], named: v.named !== false };
}

function timesPlayerName(nk: nkruntime.Nakama, id: string, lang: string): string {
  const p = socRead(nk, id, "profile");
  if (!p.username) {
    return timesFill("former", lang, {});
  }
  return timesSettings(nk, id).named ? String(p.username) : timesFill("crew_member", lang, {});
}

function rpcTimesGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w || !wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);   // readable by the World's players (AC2)
  }
  const now = socNow();
  const day = /^\d{4}-\d{2}-\d{2}$/.test(String(req.day || "")) ? String(req.day) : timesEditionAt(now).day;
  const got = nk.storageRead([{ collection: WORLD_TIMES, key: worldId + "_" + day, userId: SYSTEM_USER }]);
  const lang = socLang();
  const names: { [id: string]: string } = {};
  const tonightNow = timesTonight(w, now);
  const tonight = timesFill("tonight", lang, { event: timesEventName(tonightNow.type), district: tonightNow.district });
  if (got.length === 0) {
    return JSON.stringify({ day: day, headlines: [], rumours: [], tonight: tonight, mine: [] });   // not built yet
  }
  const ed = socPlain(got[0].value);
  const crew = socMyCrew(nk, me);
  const headlines = (ed.headlines || []).map(function (h: any) {
    if (h.player !== undefined) {
      return timesFill(h.type, lang, { player: isBlocked(nk, me, h.player) ? timesFill("crew_member", lang, {}) : timesPlayerName(nk, h.player, lang) });
    }
    return wldEventText(nk, { type: h.type, data: { crew: h.crew, district: h.district, name: h.point, delta: h.delta, correct: h.correct, first: h.first } }, lang, names).text;
  }).filter(function (t: string) { return t !== ""; });
  const rumours = (ed.rumours || []).map(function (i: number) { return (TIMES_RUMOURS[i] || TIMES_RUMOURS[0])[timesLang(lang)]; });
  // Personal highlights, for this reader only (AC3).
  const mine: string[] = [];
  if ((ed.headlines || []).some(function (h: any) { return h.player === me; })) {
    mine.push(timesFill("mine_named", lang, {}));
  }
  if (crew) {
    const end = timesEditionAt(now).end;
    const top = Number(w.seq || 0);
    wldReadEvents(nk, worldId, top - 499, top).filter(function (e) {
      return e.rolled_back !== true && Number(e.at) > end - SOC_DAY_MS && Number(e.at) <= end && (e.actors || []).indexOf(crew.id) >= 0 &&
        (e.visibility === "public" || e.visibility === "crew");
    }).slice(-3).forEach(function (e) {
      const t = wldEventText(nk, e, lang, names).text;
      if (t !== "") { mine.push(t); }
    });
  }
  const b = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_bounties", userId: SYSTEM_USER }]);
  const onMe = b.length > 0 ? (socPlain(b[0].value).items || []).filter(function (x: any) {
    return x.target === me && x.status === "open" && now < Number(x.expires);
  }).reduce(function (s: number, x: any) { return s + Number(x.amount); }, 0) : 0;
  if (onMe > 0) {
    mine.push(timesFill("mine_bounty", lang, { amount: String(onMe) }));
  }
  return JSON.stringify({ day: day, headlines: headlines, rumours: rumours,
    tonight: timesFill("tonight", lang, { event: timesEventName(ed.tonight.type), district: String(ed.tonight.district) }), mine: mine });
}

function rpcTimesSettings(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  if (req.wake !== undefined && (!wldRecord(nk, worldId) || !wldChar(nk, me, worldId))) {
    throw socError("You don't have a character in this World.", 5);
  }
  let out = { wake: false, named: true };
  socUpdate(nk, [{ userId: me, key: "times", edit: function (v) {
    const wake: string[] = socIsArray(v.wake) ? v.wake : [];
    if (req.wake !== undefined) {
      v.wake = wake.filter(function (x) { return x !== worldId; }).concat(req.wake === true ? [worldId] : []);
    }
    if (req.named !== undefined) {
      v.named = req.named !== false;
    }
    out = { wake: (v.wake || []).indexOf(worldId) >= 0, named: v.named !== false };
  } }]);
  if (req.wake !== undefined) {
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_wake", edit: function (v) {
      v.users = v.users || {};
      if (req.wake === true && Object.keys(v.users).length < 20000) { v.users[me] = v.users[me] || ""; } else { delete v.users[me]; }
    } }]);
  }
  return JSON.stringify(out);
}

// Called by the hourly World tick: in the first hour of the Prime Night, one wake-up push per opted-in player a day.
function wldTimesWake(nk: nkruntime.Nakama, logger: nkruntime.Logger, env: { [key: string]: string } | null, worldId: string, now: number): number {
  const start = timesPrimeStart(now);
  if (now < start || now >= start + 3600000) {
    return 0;
  }
  const w = wldRecord(nk, worldId);
  if (!w) {
    return 0;
  }
  const day = socDay(start + TIMES_IST_MS);
  let todo: string[] = [];
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_wake", edit: function (v) {
    v.users = v.users || {};
    todo = Object.keys(v.users).filter(function (u) { return v.users[u] !== day; }).slice(0, 500);
    todo.forEach(function (u) { v.users[u] = day; });   // at most once a day, sent or not (AC5)
  } }]);
  const tn = timesTonight(w, now);
  let sent = 0;
  todo.forEach(function (u) {
    if (timesSettings(nk, u).wake.indexOf(worldId) < 0 || socDndActive(nk, u)) {
      return;                                      // consent withdrawn, or quiet hours / do-not-disturb
    }
    const lang = String(socRead(nk, u, "settings").lang || "en");
    const line = timesFill("wake", lang, { line: timesFill("tonight", lang, { event: timesEventName(tn.type), district: tn.district }) });
    sent += socPushSendText(nk, logger, env, u, "world_wake", line, false);
  });
  return sent;
}

// Account deletion: the player's id leaves every edition.
function socTimesForget(nk: nkruntime.Nakama, userId: string): void {
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 50; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(SYSTEM_USER, WORLD_TIMES, 100, cursor);
    (listed.objects || []).forEach(function (o) {
      const v = socPlain(o.value);
      if (JSON.stringify(v).indexOf(userId) < 0) { return; }
      v.headlines = (v.headlines || []).filter(function (h: any) { return h.player !== userId; });
      try {
        nk.storageWrite([{ collection: WORLD_TIMES, key: o.key, userId: SYSTEM_USER, version: o.version, permissionRead: 0, permissionWrite: 0, value: v }]);
      } catch (e) {
        // changed meanwhile: the next deletion pass or retention gets it
      }
    });
    if (!listed.cursor || (listed.objects || []).length === 0) { break; }
    cursor = listed.cursor;
  }
}
