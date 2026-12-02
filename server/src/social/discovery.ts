// Discovery modes and dating preferences (Agent B task B-20, PRO-003/004). Decision D-130.
//
//   discovery_get                                   → {mode, prefs}          your own; never shown to anyone else
//   discovery_set {mode, prefs?}                    → {ok, mode, prefs}
//       mode:  "just_play" (default) | "friends" (open to meet new friends) | "dating" (open to dating)
//       prefs: {gender, gender_text?, interested_in: [...], age_min, age_max, region}   (dating only, all private)
//   discovery_browse {mode: "friends" | "dating", cursor?} → {people: [{user_id, username, avatar_id, vibe,
//                                                     favorite_mode, level, bio, frame, badges}], cursor}   10 at a time
//
// Rules:
//   • Just Play is the default: you're never listed and nobody finds you this way.
//   • Only people who are open to meet can browse that list (it works both ways), and only people in the same
//     mode are listed. Blocks (either way), bans, the account gate and Trust Level gates filter everyone.
//   • Friends needs the `message_strangers` Trust Level (2 by default, tunable D-127).
//   • Dating needs the `dates` Trust Level AND selfie verification (SAF-008, Stage 3), so nobody can turn it on yet.
//     Its preferences must match both ways: gender and who you're interested in, age range (18+ only, worked out from
//     the date of birth in the account gate, never shown), and region.
//   • No photos, real names, ages, regions or genders are ever shown. Browsing: 20 pages an hour.
//   • Someone listed in Friends (or Dating) can receive connection requests from people who found them there, even if
//     their privacy setting is "people I played with". "Nobody" still means nobody.

const DISCOVERY = "discovery";
const DISCOVERY_MODES = ["just_play", "friends", "dating"];
const DISCOVERY_PAGE = 10;
const DISCOVERY_INDEX_MAX = 5000;
const DISCOVERY_SCAN_MAX = 200;                 // profiles looked at per page at most
const DISCOVERY_PAGES_PER_HOUR = 20;
const DISCOVERY_GENDERS = ["woman", "man", "non_binary", "self_describe", "prefer_not_to_say"];
const DISCOVERY_INTERESTS = ["women", "men", "non_binary", "everyone"];
const DISCOVERY_REGIONS = ["any", "north", "south", "east", "west", "central", "northeast"];

function socDiscovery(nk: nkruntime.Nakama, userId: string): { mode: string; prefs: { [key: string]: any } } {
  const v = socRead(nk, userId, "discovery");
  const mode = DISCOVERY_MODES.indexOf(String(v.mode)) >= 0 ? String(v.mode) : "just_play";
  return { mode: mode, prefs: v.prefs && typeof v.prefs === "object" ? v.prefs : {} };
}

// Why `userId` can't be in (or browse) `mode`, or "".
function socDiscoveryProblem(nk: nkruntime.Nakama, userId: string, mode: string): string {
  if (mode === "just_play") {
    return "";
  }
  if (!accountReady(nk, userId)) {
    return "Confirm your age and accept the terms first.";
  }
  const gates = socTrustGates(socTuning(nk));
  const level = socTrustLevel(nk, userId);
  if (mode === "friends") {
    if (hasBan(nk, userId, "connections")) {
      return "Meeting new people isn't available for you right now.";
    }
    if (level < gates.message_strangers) {
      return "Open to meet new friends opens at Trust Level " + gates.message_strangers + ".";
    }
    return "";
  }
  if (hasBan(nk, userId, "dating") || hasBan(nk, userId, "connections")) {
    return "Dating isn't available for you right now.";
  }
  if (socRead(nk, userId, "verification").selfie !== true) {
    return "Open to dating needs selfie verification, which is coming soon.";
  }
  if (level < gates.dates) {
    return "Open to dating opens at Trust Level " + gates.dates + ".";
  }
  return "";
}

function socCheckPrefs(raw: any): { [key: string]: any } {
  const p = raw && typeof raw === "object" && !socIsArray(raw) ? raw : {};
  const gender = String(p.gender || "prefer_not_to_say");
  if (DISCOVERY_GENDERS.indexOf(gender) < 0) {
    throw socError("Pick one of the options for gender.", 3);
  }
  let text = "";
  if (gender === "self_describe") {
    text = String(p.gender_text || "").replace(/^\s+|\s+$/g, "");
    if (text.length < 1 || text.length > 30) {
      throw socError("Describe it in 1 to 30 characters.", 3);
    }
    const check = safetyCheck(text, { shieldContacts: true, filter: "strict" });
    if (check.text !== text || check.masked.length > 0 || check.scam.length > 0 || check.review.length > 0) {
      throw socError("Please describe it another way.", 3);
    }
  }
  const interests = socIsArray(p.interested_in) ? p.interested_in.map(function (x: any) { return String(x); }) : [];
  if (interests.length === 0 || interests.length > 4 || interests.some(function (x: string) { return DISCOVERY_INTERESTS.indexOf(x) < 0; })) {
    throw socError("Pick who you're interested in.", 3);
  }
  const min = socTuneNum(p.age_min, 18, 18, 99);
  const max = socTuneNum(p.age_max, 99, 18, 99);
  if (min > max) {
    throw socError("The age range doesn't work.", 3);
  }
  const region = String(p.region || "any");
  if (DISCOVERY_REGIONS.indexOf(region) < 0) {
    throw socError("Pick a region.", 3);
  }
  const out: { [key: string]: any } = { gender: gender, interested_in: interests, age_min: min, age_max: max, region: region };
  if (text !== "") {
    out.gender_text = text;
  }
  return out;
}

function socDiscoveryIndex(nk: nkruntime.Nakama, mode: string, add: string, remove: string): void {
  socUpdate(nk, [{ collection: DISCOVERY, userId: SYSTEM_USER, key: mode, edit: function (v) {
    let ids: string[] = socIsArray(v.ids) ? v.ids : [];
    ids = ids.filter(function (id) { return id !== add && id !== remove; });
    if (add !== "") {
      ids.push(add);
    }
    v.ids = ids.slice(-DISCOVERY_INDEX_MAX);
  } }]);
}

function rpcDiscoveryGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  return JSON.stringify(socDiscovery(nk, me));
}

function rpcDiscoverySet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const mode = String(req.mode || "");
  if (DISCOVERY_MODES.indexOf(mode) < 0) {
    throw socError("Pick Just Play, Friends or Dating.", 3);
  }
  const problem = socDiscoveryProblem(nk, me, mode);   // going back to Just Play is always allowed
  if (problem !== "") {
    throw socError(problem, 7);
  }
  const before = socDiscovery(nk, me);
  const prefs = mode === "dating" ? socCheckPrefs(req.prefs) : before.prefs;
  socUpdate(nk, [{ userId: me, key: "discovery", edit: function (v) {
    v.mode = mode;
    v.prefs = prefs;
    v.at = socNow();
  } }]);
  for (let i = 1; i < DISCOVERY_MODES.length; i++) {
    const m = DISCOVERY_MODES[i];
    if (m === mode && before.mode !== mode) {
      socDiscoveryIndex(nk, m, me, "");
    } else if (m !== mode && before.mode === m) {
      socDiscoveryIndex(nk, m, "", me);
    }
  }
  return JSON.stringify({ ok: true, mode: mode, prefs: prefs });
}

// Age today from the account gate's date of birth (never shown), or -1 if unknown.
function socAgeOf(nk: nkruntime.Nakama, userId: string): number {
  const found = nk.storageRead([{ collection: "account", key: "gate", userId: userId }]);
  const dob = found.length > 0 ? String(socPlain(found[0].value).dob || "") : "";
  if (!/^\d{4}-\d{2}-\d{2}$/.test(dob)) {
    return -1;
  }
  return ageOn(dob, socNow());
}

function socWants(prefs: { [key: string]: any }, gender: string): boolean {
  const want: string[] = socIsArray(prefs.interested_in) ? prefs.interested_in : [];
  if (want.indexOf("everyone") >= 0) {
    return true;
  }
  return (gender === "woman" && want.indexOf("women") >= 0) || (gender === "man" && want.indexOf("men") >= 0) ||
    (gender === "non_binary" && want.indexOf("non_binary") >= 0);
}

// Dating preferences match both ways (PRO-004).
function socDatingFits(nk: nkruntime.Nakama, a: string, pa: { [key: string]: any }, b: string, pb: { [key: string]: any }): boolean {
  if (!socWants(pa, String(pb.gender)) || !socWants(pb, String(pa.gender))) {
    return false;
  }
  const ageA = socAgeOf(nk, a);
  const ageB = socAgeOf(nk, b);
  if (ageA < 18 || ageB < 18) {
    return false;                                 // adults only; unknown age never matches
  }
  if (ageB < Number(pa.age_min) || ageB > Number(pa.age_max) || ageA < Number(pb.age_min) || ageA > Number(pb.age_max)) {
    return false;
  }
  return pa.region === "any" || pb.region === "any" || pa.region === pb.region;
}

// Can `viewer` (in `mode`) see `other` in that list?
function socDiscoverable(nk: nkruntime.Nakama, viewer: string, vd: { mode: string; prefs: { [key: string]: any } }, other: string, mode: string): boolean {
  if (other === viewer || isBlocked(nk, viewer, other)) {
    return false;
  }
  const od = socDiscovery(nk, other);
  if (od.mode !== mode || socDiscoveryProblem(nk, other, mode) !== "") {
    return false;
  }
  if (socPrivacy(nk, other).connection_requests === "nobody") {
    return false;
  }
  return mode !== "dating" || socDatingFits(nk, viewer, vd.prefs, other, od.prefs);
}

// For socCanSendRequest (profile.ts): `from` found `to` in a discovery list they both use.
function socDiscoveryAllowsRequest(nk: nkruntime.Nakama, from: string, to: string): boolean {
  const fd = socDiscovery(nk, from);
  if (fd.mode === "just_play" || socDiscoveryProblem(nk, from, fd.mode) !== "") {
    return false;
  }
  return socDiscoverable(nk, from, fd, to, fd.mode);
}

function rpcDiscoveryBrowse(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const mode = String(req.mode || "");
  if (mode !== "friends" && mode !== "dating") {
    throw socError("Pick Friends or Dating.", 3);
  }
  const mine = socDiscovery(nk, me);
  if (mine.mode !== mode) {
    throw socError(mode === "friends" ? "Turn on Open to meet new friends to see who else is." : "Turn on Open to dating first.", 7);
  }
  const problem = socDiscoveryProblem(nk, me, mode);
  if (problem !== "") {
    throw socError(problem, 7);
  }
  socRateLimit(nk, me, "discover", DISCOVERY_PAGES_PER_HOUR, 60 * 60 * 1000, "You've looked at a lot of people this hour. Take a break and play a match.");
  const found = nk.storageRead([{ collection: DISCOVERY, key: mode, userId: SYSTEM_USER }]);
  const ids: string[] = found.length > 0 && socIsArray(socPlain(found[0].value).ids) ? socPlain(found[0].value).ids : [];
  // A stable order per viewer and day, so pages don't repeat; newest-active people aren't favoured.
  const salt = me + ":" + socDay(socNow());
  const order = ids.slice().sort(function (x, y) { return socHash(salt + x, 1000003) - socHash(salt + y, 1000003); });
  let start = socTuneNum(req.cursor, 0, 0, order.length);
  const people: string[] = [];
  let scanned = 0;
  while (start < order.length && people.length < DISCOVERY_PAGE && scanned < DISCOVERY_SCAN_MAX) {
    const id = order[start++];
    scanned++;
    if (!socAreConnected(nk, me, id) && socDiscoverable(nk, me, mine, id, mode)) {
      people.push(id);
    }
  }
  const profiles: { [id: string]: any } = {};
  const read = people.length > 0 ? nk.storageRead(people.map(function (id) { return { collection: SOC, key: "profile", userId: id }; })) : [];
  for (let i = 0; i < read.length; i++) {
    profiles[read[i].userId] = socPlain(read[i].value);
  }
  return JSON.stringify({
    people: people.map(function (id) {
      const p = socPublicProfile(id, profiles[id] || {});
      return socWithLevel(nk, id, { user_id: id, username: p.username, avatar_id: p.avatar_id, vibe: p.vibe, favorite_mode: p.favorite_mode, level: p.level,
        bio: p.bio, frame: p.frame, badges: p.badges });   // PRO-002 AC3, PRO-008
    }),
    cursor: start < order.length ? start : null,
  });
}

// Account deletion (B-5): leave every list.
function socDiscoveryForget(nk: nkruntime.Nakama, userId: string): void {
  for (let i = 1; i < DISCOVERY_MODES.length; i++) {
    socDiscoveryIndex(nk, DISCOVERY_MODES[i], "", userId);
  }
}
