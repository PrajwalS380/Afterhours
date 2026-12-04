// Date invites, ending a date, conversation cards (Agent B task B-14: DATE-001, DATE-003, DATE-004). Decision D-123.
//
//   date_invite {to, spot, at?}         → {ok, invite_id}   at = when (ms), up to 7 days ahead; default now
//   date_respond {invite_id, accept}    → {ok, date?}       declining is silent
//   date_list                           → {invites: [...], dates: [...]}
//   date_end {date_id, report?: {category, note?}, block?} → {ok}   either person, instantly, no reason, no penalty
//   date_prompts {date_id}              → {cards: [{id, type, text, deck}]}   cards open up with the reveal level
//
// Rules: only between connections; both at Trust Level 2+ (DATE-001); Chemistry at least 20 % (D-123);
// a dating ban (B-11) or the "dates" kill switch (B-10) stops it; one waiting invite per pair; 10 invites a day;
// invites run out after 24 hours. Blocks end everything.
//
// Storage: dates/<system>/<dateId> {id, a, b, spot, at, status: "scheduled"|"ended", endedBy?, endedAt?}
//          social/<user>/date_invites {items: [{id, from, spot, at, sent}]}
//          social/<user>/dates {ids: [...]}

const DATES = "dates";
const DATE_SPOTS = ["rooftop", "night_market", "bonfire", "ferris_wheel"];   // DATE-002, DATE-006 (D-1063)
const DATE_MIN_CHEMISTRY = 20;               // % (D-123)
const DATE_INVITE_MS = 24 * 60 * 60 * 1000;
const DATE_AHEAD_MS = 7 * SOC_DAY_MS;
const DATE_INVITES_PER_DAY = 10;
const DATE_KEEP_ENDED_MS = 7 * SOC_DAY_MS;

// DATE-004: starter cards (English + Hinglish). 18+ but respectful; nothing explicit. Deck 1 from reveal level 1,
// deck 2 from level 2, deck 3 from level 3. "two_truths" = each says two truths and a lie on the topic.
const DATE_CARDS: any[][] = [
  // [id, deck, type, text]
  [1, 1, "this_or_that", "Chai or coffee?"],
  [2, 1, "this_or_that", "Mountains or beaches?"],
  [3, 1, "this_or_that", "Night owl or early bird?"],
  [4, 1, "this_or_that", "Street food or fine dining?"],
  [5, 1, "this_or_that", "Rain walks or rooftop sunsets?"],
  [6, 1, "this_or_that", "Bollywood or Hollywood?"],
  [7, 1, "this_or_that", "Pehle game, phir khana — ya pehle khana?"],
  [8, 1, "this_or_that", "Sniper from the roof or rush the vault?"],
  [9, 1, "this_or_that", "Text or call?"],
  [10, 1, "this_or_that", "Plan everything or go with the flow?"],
  [11, 1, "this_or_that", "Biryani ya pizza?"],
  [12, 1, "this_or_that", "Road trip ya flight?"],
  [13, 1, "question", "What's the best thing that happened to you this week?"],
  [14, 1, "question", "Which game got you hooked on gaming?"],
  [15, 1, "question", "What song is stuck in your head right now?"],
  [16, 1, "question", "Tumhara comfort food kya hai?"],
  [17, 1, "question", "If you could live in any city for a year, which one would it be?"],
  [18, 1, "question", "What's a small thing that always makes your day better?"],
  [19, 1, "question", "What's the best clutch moment you've ever had in a game?"],
  [20, 1, "question", "Weekend ka perfect plan kya hai?"],
  [21, 1, "two_truths", "Two truths and a lie: your childhood."],
  [22, 1, "two_truths", "Two truths and a lie: places you've been."],
  [23, 1, "two_truths", "Two truths and a lie: gaming edition."],
  [24, 1, "two_truths", "Two truths and a lie: food edition."],
  [25, 2, "question", "What's something you're proud of that most people don't know?"],
  [26, 2, "question", "What does a really good friend do for you?"],
  [27, 2, "question", "Kaunsi cheez tumhe sabse zyada motivate karti hai?"],
  [28, 2, "question", "What's a skill you'd love to learn this year?"],
  [29, 2, "question", "Who in your life makes you laugh the most?"],
  [30, 2, "question", "What did you dream of becoming when you were a kid?"],
  [31, 2, "this_or_that", "Introvert, extrovert, or depends on the day?"],
  [32, 2, "question", "What does your ideal Sunday look like, from start to finish?"],
  [33, 2, "question", "Kis cheez pe tumhe sabse zyada hasi aati hai?"],
  [34, 2, "question", "What's the kindest thing a stranger has done for you?"],
  [35, 2, "question", "Which quality matters most to you in a teammate?"],
  [36, 2, "question", "What's a movie you could rewatch forever, and why?"],
  [37, 2, "question", "Family ke saath tumhari favourite memory kya hai?"],
  [38, 2, "question", "What would you do with a completely free month?"],
  [39, 2, "this_or_that", "Deep talks or fun banter?"],
  [40, 2, "this_or_that", "Surprise plans or planned dates?"],
  [41, 2, "this_or_that", "Big group hangouts or one-on-one?"],
  [42, 2, "two_truths", "Two truths and a lie: things you've never told a teammate."],
  [43, 2, "two_truths", "Two truths and a lie: your funniest fails."],
  [44, 2, "question", "What's something you changed your mind about recently?"],
  [45, 3, "question", "What made you feel at ease with me?"],
  [46, 3, "question", "What's one thing you'd want a partner to always understand about you?"],
  [47, 3, "question", "Pyaar ka matlab tumhare liye kya hai?"],
  [48, 3, "question", "What's your love language: kind words, time together, gifts, help, or hugs?"],
  [49, 3, "question", "What's a green flag you notice in people?"],
  [50, 3, "question", "What's a boundary that's important to you?"],
  [51, 3, "question", "Describe a perfect first meet-up in real life (somewhere public, of course)."],
  [52, 3, "question", "What's something you're working on about yourself?"],
  [53, 3, "question", "Kya cheez tumhe safe feel karwati hai?"],
  [54, 3, "question", "Which moment from our matches did you like most?"],
  [55, 3, "question", "What are you looking for here: friends, something more, or seeing where it goes?"],
  [56, 3, "this_or_that", "Slow and steady or fast and fun?"],
  [57, 3, "this_or_that", "Morning texts or late-night calls?"],
  [58, 3, "two_truths", "Two truths and a lie: what you want in life."],
  [59, 3, "question", "What's one thing you'd like us to try together in the game?"],
  [60, 3, "question", "Ek cheez jo tum mujhse poochna chahte the, par abhi tak nahi poocha?"],
];

// The "dates" kill switch (B-10): off only when the flag exists and is off for this player.
function socDatesAllowed(nk: nkruntime.Nakama, userId: string): boolean {
  const flags = socConfig(nk).flags || {};
  return flags.dates === undefined || socFlagOn(flags.dates, "dates", userId);
}

// Why a and b can't go on a date, or "" (D-123). The same message for everything about the other person.
function socDateProblem(nk: nkruntime.Nakama, me: string, other: string): string {
  if (hasBan(nk, me, "dating") || !socDatesAllowed(nk, me)) {
    return "Dates aren't available for you right now.";
  }
  const minTrust = socTrustGates(socTuning(nk)).dates;   // DATE-001: Level 2 by default; tunable (D-127)
  if (socTrustLevel(nk, me) < minTrust) {
    return "Dates open at Trust Level " + minTrust + ". Check Trust in your profile to see how.";
  }
  const chem = socChemistryWith(nk, me, other);
  if (isBlocked(nk, me, other) || !socAreConnected(nk, me, other) || hasBan(nk, other, "dating") ||
      !socDatesAllowed(nk, other) || socTrustLevel(nk, other) < minTrust || !chem || chem.percent < DATE_MIN_CHEMISTRY) {
    return "You can't invite this player to a date yet. Play a few more matches together.";
  }
  return "";
}

function rpcDateInvite(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (date_end stays open: leaving is always allowed)
  const req = parseJson(payload);
  const to = socUserIdFrom(req, "to");
  if (to === "" || to === me) {
    throw socError("Unknown player.", 3);
  }
  const spot = String(req.spot || "rooftop");
  if (DATE_SPOTS.indexOf(spot) < 0) {
    throw socError("That date spot isn't open yet.", 3);
  }
  const now = socNow();
  const at = req.at === undefined ? now : Number(req.at);
  if (!(at >= now - 60000 && at <= now + DATE_AHEAD_MS)) {
    throw socError("Pick a time within the next 7 days.", 3);
  }
  const problem = socDateProblem(nk, me, to);
  if (problem !== "") {
    throw socError(problem, 7);
  }
  if (socDndActive(nk, to)) {
    throw socError("They're not taking invites right now. Try again later.", 7);   // B-24: do-not-disturb
  }
  const waiting = socItems(socRead(nk, to, "date_invites")).filter(function (i: any) {
    return i.from === me && now - Number(i.sent) < DATE_INVITE_MS;
  });
  if (waiting.length > 0) {
    throw socError("You've already invited them. Wait for an answer.", 7);
  }
  socRateLimit(nk, me, "date_invite", DATE_INVITES_PER_DAY, SOC_DAY_MS, "You've sent a lot of invites today.");
  const id = nk.uuidv4();
  socUpdate(nk, [{ userId: to, key: "date_invites", edit: function (v) {
    v.items = socItems(v).filter(function (i: any) { return now - Number(i.sent) < DATE_INVITE_MS; })
      .concat([{ id: id, from: me, spot: spot, at: at, sent: now }]);
  } }]);
  socNotify(nk, to, "date_invite", me, { spot: spot, at: at });
  return JSON.stringify({ ok: true, invite_id: id });
}

function rpcDateRespond(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (date_end stays open: leaving is always allowed)
  const req = parseJson(payload);
  const id = String(req.invite_id || "");
  const now = socNow();
  const inv = socItems(socRead(nk, me, "date_invites")).filter(function (i: any) {
    return i.id === id && now - Number(i.sent) < DATE_INVITE_MS;
  })[0];
  socUpdate(nk, [{ userId: me, key: "date_invites", edit: function (v) {
    v.items = socItems(v).filter(function (i: any) { return i.id !== id; });
  } }]);
  if (!inv) {
    throw socError("This invite has expired.", 5);
  }
  if (req.accept !== true) {
    return JSON.stringify({ ok: true });   // silent: the inviter isn't told
  }
  const problem = socDateProblem(nk, me, inv.from);
  if (problem !== "") {
    throw socError(problem, 7);
  }
  const date = { id: nk.uuidv4(), a: inv.from, b: me, spot: inv.spot, at: inv.at, status: "scheduled", made: now };
  nk.storageWrite([{ collection: DATES, key: date.id, userId: SYSTEM_USER, value: date, permissionRead: 0, permissionWrite: 0 }]);
  const addId = function (v: { [key: string]: any }) { v.ids = (socIsArray(v.ids) ? v.ids : []).concat([date.id]).slice(-50); };
  socUpdate(nk, [{ userId: me, key: "dates", edit: addId }, { userId: inv.from, key: "dates", edit: addId }]);
  socNotify(nk, inv.from, "date_accepted", me, { date_id: date.id, at: date.at });
  socMemoryDate(nk, inv.from, me, String(inv.spot), Number(inv.at));   // B-21
  return JSON.stringify({ ok: true, date: socDateView(nk, date, me) });
}

function socDateView(nk: nkruntime.Nakama, d: { [key: string]: any }, me: string): { [key: string]: any } {
  const other = d.a === me ? d.b : d.a;
  const profiles = socProfiles(nk, [other]);
  return { date_id: d.id, with: socPerson(other, profiles[other]), spot: d.spot, at: d.at, status: d.status,
    ended_by_me: d.status === "ended" ? d.endedBy === me : undefined };
}

function socMyDates(nk: nkruntime.Nakama, me: string): any[] {
  const ids: string[] = socRead(nk, me, "dates").ids || [];
  if (ids.length === 0) {
    return [];
  }
  return nk.storageRead(ids.map(function (id) { return { collection: DATES, key: id, userId: SYSTEM_USER }; }))
    .map(function (o) { return socPlain(o.value); });
}

function rpcDateList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (date_end stays open: leaving is always allowed)
  const now = socNow();
  const invites = socItems(socRead(nk, me, "date_invites")).filter(function (i: any) {
    return now - Number(i.sent) < DATE_INVITE_MS && !isBlocked(nk, me, i.from);
  });
  const profiles = socProfiles(nk, invites.map(function (i: any) { return String(i.from); }));
  const dates = socMyDates(nk, me).filter(function (d: any) {
    const other = d.a === me ? d.b : d.a;
    return !isBlocked(nk, me, other) && (d.status !== "ended" || now - Number(d.endedAt) < DATE_KEEP_ENDED_MS);
  }).map(function (d: any) { return socDateView(nk, d, me); });
  return JSON.stringify({
    invites: invites.filter(function (i: any) { return profiles[i.from] !== undefined; }).map(function (i: any) {
      return { invite_id: i.id, from: socPerson(i.from, profiles[i.from]), spot: i.spot, at: i.at, expires_at: Number(i.sent) + DATE_INVITE_MS };
    }),
    dates: dates,
  });
}

// DATE-003: either person ends a date instantly, no reason needed, no penalty. Optional report and block shortcuts.
function rpcDateEnd(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const id = String(req.date_id || "");
  const found = nk.storageRead([{ collection: DATES, key: id, userId: SYSTEM_USER }]);
  const d = found.length > 0 ? socPlain(found[0].value) : null;
  if (!d || (d.a !== me && d.b !== me)) {
    throw socError("Date not found.", 5);
  }
  const other = d.a === me ? d.b : d.a;
  if (d.status !== "ended") {
    socUpdate(nk, [{ collection: DATES, userId: SYSTEM_USER, key: id, edit: function (v) {
      v.status = "ended";
      v.endedBy = me;
      v.endedAt = socNow();
    } }]);
    socNotify(nk, other, "date_ended", "", { date_id: id });   // "date ended" — never who or why
  }
  if (req.report && typeof req.report === "object") {
    const category = String(req.report.category || "");
    if (REPORT_CATEGORIES.indexOf(category) < 0) {
      throw socError("Pick a report reason.", 3);
    }
    const rid = nk.uuidv4();
    nk.storageWrite([{ collection: REPORTS, key: rid, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
      id: rid, reporter: me, target: other, category: category, priority: category === "underage" ? "urgent" : "normal",
      matchId: "", note: String(req.report.note || "").substring(0, 500), source: "date", dateId: id,
      createdAt: socNow(), status: "open",
    } }]);
    if (category === "underage") {
      socUnderageSignal(nk, other, me, rid);
    }
  }
  if (req.block === true) {
    editList(nk, me, "blocks", other, true);   // same lists as block_player (safety.ts)
    editList(nk, me, "mutes", other, true);
    socOnBlock(nk, me, other);
  }
  return JSON.stringify({ ok: true });
}

// DATE-004: the cards for this date, in the same shuffled order for both people, opening up with the reveal level.
function rpcDatePrompts(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (date_end stays open: leaving is always allowed)
  const id = String(parseJson(payload).date_id || "");
  const found = nk.storageRead([{ collection: DATES, key: id, userId: SYSTEM_USER }]);
  const d = found.length > 0 ? socPlain(found[0].value) : null;
  if (!d || (d.a !== me && d.b !== me) || d.status === "ended") {
    throw socError("Date not found.", 5);
  }
  return JSON.stringify({ cards: socDateCards(nk, d, me) });
}

// The date's cards in one shared order (date_prompts and the date room, B-35): decks open with the reveal level,
// switched-off cards (D-127) left out.
function socDateCards(nk: nkruntime.Nakama, d: { [key: string]: any }, me: string): { [key: string]: any }[] {
  const other = d.a === me ? d.b : d.a;
  const level = Math.max(1, socRevealLevel(nk, me, other).level);
  const off = socDateCardsOff(socTuning(nk));   // D-127: a bad card can be switched off without a deploy
  const cards = DATE_CARDS.filter(function (c) { return Number(c[1]) <= level && off.indexOf(String(c[0])) < 0; })
    .map(function (c) { return { id: c[0], deck: c[1], type: c[2], text: c[3] }; });
  const id = String(d.id);
  cards.sort(function (x, y) { return socHash(id + ":" + x.id, 1000003) - socHash(id + ":" + y.id, 1000003); });
  return cards;
}

// Ends and forgets every date and invite between a and b (account deleted, or connection removed / blocked).
function socDatesForget(nk: nkruntime.Nakama, a: string, b: string): void {
  const mine: string[] = socRead(nk, a, "dates").ids || [];
  const shared = mine.length > 0 ? nk.storageRead(mine.map(function (id) { return { collection: DATES, key: id, userId: SYSTEM_USER }; }))
    .map(function (o) { return socPlain(o.value); }).filter(function (d: any) { return d.a === b || d.b === b; }) : [];
  const ids = shared.map(function (d: any) { return String(d.id); });
  if (ids.length > 0) {
    nk.storageDelete(ids.map(function (id) { return { collection: DATES, key: id, userId: SYSTEM_USER }; }));
  }
  const dropDates = function (v: { [key: string]: any }) { v.ids = (socIsArray(v.ids) ? v.ids : []).filter(function (x: string) { return ids.indexOf(x) < 0; }); };
  socEditIfExists(nk, a, "dates", dropDates);
  socEditIfExists(nk, b, "dates", dropDates);
  socEditIfExists(nk, a, "date_invites", function (v) { v.items = socItems(v).filter(function (i: any) { return i.from !== b; }); });
  socEditIfExists(nk, b, "date_invites", function (v) { v.items = socItems(v).filter(function (i: any) { return i.from !== a; }); });
}
