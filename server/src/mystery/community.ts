// Community Case Files: review and publishing (SYS-D8, Agent B part; ₹0 code per D-203). Decisions D-1018, D-1019.
// The editor UI is the Lead's (game/ui/creator/). The whole feature stays off until the owner approves the moderation
// cost (AC4): remote config `community.enabled`.
//
//   community_check {case}         → {ok, problems}   the editor's dry run: shape, safety and the solvability gate
//   community_submit {case}        → {ok, id, similar_to?} | {ok: false, problems}   3 a day, at most 5 waiting
//   community_mine {}              → {cases: [{id, title, state, reason?, notice?, plays, rating}]}
//   community_queue {}   (admins)  → {cases: [{id, template, similar_to, reports, state}]}   waiting or hidden cases
//   community_review {id, decision: approve | reject, reason}  (admins, audited) → {ok}   every published case passed
//                                    human review (AC2); approval gives the author a cosmetic badge count
//   community_list {}              → {cases: [{id, title, story, author, plays, rating, ratings}]}   published only
//   community_play {id, duo?}      → the offline case (as case_file_start; same daily reward cap)
//   community_rate {id, stars}     → {ok}   1–5, once per player who played it
//   community_report {id, reason}  → {ok}   on every community case (AC2); 3 reports hide it until reviewed again
//   community_recheck {}  (admins or servers) → {checked, broken}   after a game update: a case that no longer passes
//                                    the gate is unpublished and its author is told (edge case)
// A submitted case: {title, story, slots: [{id, label, clause_in, clause_notin, candidates: [{id, name}]}],
//   kinds: [{id, lead, spawn_tags}], herrings: [{kind, text}], min_clues, real_clues, max_herrings}. Text is one
//   language (the author's) and is used for all three. Spawn tags come from the official templates' list (no map edits).
// AC1: the template must validate and build a single-answer case (SYS-M2 checker) for 10 of 12 test seeds.
// AC3: every text field passes strict text safety; names can't be real people, brands or places (name blocklist plus
//   config `community_blocked_terms`); human review checks the rest.
// Storage: community/<system>/<id> (the case), community/<system>/_index {ids}.

const COMMUNITY = "community";
const COMMUNITY_GATE_SEEDS = 12;
const COMMUNITY_GATE_PASS = 10;
const COMMUNITY_REPORT_HIDE = 3;
const COMMUNITY_REPORT_REASONS = ["real_person", "real_place_or_brand", "sexual", "copied", "broken", "other"];
const COMMUNITY_SIMILAR = 0.7;
const COMMUNITY_BLOCKED_DEFAULT = ["mumbai", "delhi", "bengaluru", "kolkata", "chennai", "bollywood", "google", "amazon",
  "tata", "reliance", "infosys", "flipkart", "paytm", "zomato", "swiggy"];

function communityRead(nk: nkruntime.Nakama, id: string): { [key: string]: any } | null {
  if (!/^cc_[a-z0-9]{8,40}$/.test(String(id))) {
    return null;
  }
  const got = nk.storageRead([{ collection: COMMUNITY, key: id, userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : null;
  return v && v.id === id ? v : null;
}

function communityEdit(id: string, edit: (v: { [key: string]: any }) => void): SocEdit {
  return { collection: COMMUNITY, userId: SYSTEM_USER, key: id, edit: function (v) {
    if (v.id !== id) { throw socError("No such case.", 5); }
    edit(v);
  } };
}

function communityIds(nk: nkruntime.Nakama): string[] {
  const got = nk.storageRead([{ collection: COMMUNITY, key: "_index", userId: SYSTEM_USER }]);
  return got.length > 0 ? (socPlain(got[0].value).ids || []).filter(function (x: any) { return typeof x === "string"; }) : [];
}

// Called by mysCaseLoad / community_play: puts a stored community template into the lookup cache.
function mysCommunityWarm(nk: nkruntime.Nakama, id: string): void {
  const c = communityRead(nk, id);
  if (c && c.template) {
    MYS_COMMUNITY_CACHE[id] = c.template;
  }
}

function communityEnabled(nk: nkruntime.Nakama): boolean {
  return socTuneObj(socTuning(nk).community).enabled === true;   // AC4: off until the moderation cost is approved
}

function communityText(s: any, max: number): MysText | null {
  const t = String(s === undefined || s === null ? "" : s).trim().substring(0, max);
  return t === "" ? null : { en: t, hi: t, hinglish: t };
}

function communitySpawnTags(): string[] {
  const out: string[] = [];
  mysTemplateList().forEach(function (t) {
    t.kinds.forEach(function (k) { k.spawnTags.forEach(function (tag) { if (out.indexOf(tag) < 0) { out.push(tag); } }); });
  });
  return out;
}

// The author's data → a template (or problems). No code, only fields.
function communityTemplate(id: string, raw: any): { t: MysTemplate | null; problems: string[]; texts: { field: string; text: string }[]; names: string[] } {
  const problems: string[] = [];
  const texts: { field: string; text: string }[] = [];
  const names: string[] = [];
  if (!raw || typeof raw !== "object") {
    return { t: null, problems: ["not a case"], texts: texts, names: names };
  }
  const txt = function (v: any, field: string, max: number): MysText {
    const t = communityText(v, max);
    if (!t) { problems.push(field + ": missing text"); return { en: "", hi: "", hinglish: "" }; }
    texts.push({ field: field, text: t.en });
    return t;
  };
  const tags = communitySpawnTags();
  const slots: MysSlot[] = (socIsArray(raw.slots) ? raw.slots : []).slice(0, 6).map(function (s: any, i: number) {
    const sid = String(s && s.id || "");
    return { id: sid, label: txt(s && s.label, "slot " + (i + 1) + " label", 30),
      clause: { in: txt(s && s.clause_in, sid + " clause_in", 120), notin: txt(s && s.clause_notin, sid + " clause_notin", 120) },
      candidates: (socIsArray(s && s.candidates) ? s.candidates : []).slice(0, 12).map(function (c: any) {
        const name = txt(c && c.name, sid + " candidate", 40);
        names.push(name.en);
        return { id: String(c && c.id || ""), name: name };
      }) };
  });
  const kinds: MysKind[] = (socIsArray(raw.kinds) ? raw.kinds : []).slice(0, 6).map(function (k: any) {
    const st: string[] = (socIsArray(k && k.spawn_tags) ? k.spawn_tags : []).slice(0, 6).map(String);
    if (st.some(function (x) { return tags.indexOf(x) < 0; })) { problems.push("kind " + String(k && k.id) + ": unknown spawn place"); }
    return { id: String(k && k.id || ""), lead: txt(k && k.lead, "kind " + String(k && k.id) + " lead", 60), spawnTags: st };
  });
  const herrings = (socIsArray(raw.herrings) ? raw.herrings : []).slice(0, 4).map(function (h: any, i: number) {
    return { kind: String(h && h.kind || ""), text: txt(h && h.text, "herring " + (i + 1), 160) };
  });
  const t: MysTemplate = { id: id, version: 1, title: txt(raw.title, "title", 60), story: txt(raw.story, "story", 600),
    minClues: Math.floor(Number(raw.min_clues) || 3), realClues: Math.floor(Number(raw.real_clues) || 4),
    maxHerrings: Math.floor(Number(raw.max_herrings) || 0), slots: slots, kinds: kinds, herrings: herrings };
  return { t: t, problems: problems.concat(mysValidateTemplate(t)), texts: texts, names: names };
}

function communitySafety(nk: nkruntime.Nakama, texts: { field: string; text: string }[], names: string[]): string[] {
  const out: string[] = [];
  const raw = socTuning(nk).community_blocked_terms;
  const blocked = (socIsArray(raw) ? raw.map(function (x: any) { return String(x).toLowerCase(); }) : []).concat(COMMUNITY_BLOCKED_DEFAULT);
  texts.forEach(function (x) {
    const safe = safetyCheck(x.text, { shieldContacts: true, filter: "strict" });
    const lower = x.text.toLowerCase();
    if (safe.text !== x.text || safe.review.length > 0 || safe.contactHidden) { out.push(x.field + ": text isn't allowed"); }
    else if (blocked.some(function (b: string) { return b !== "" && new RegExp("\\b" + b.replace(/[^a-z0-9 ]/g, "") + "\\b").test(lower); })) {
      out.push(x.field + ": no real people, places or brands");
    }
  });
  names.forEach(function (n) {
    if (n && (socNameBlocked(n.replace(/ /g, "")) || crewAccNameRefused(n))) { out.push("candidate \"" + n + "\": no real people, places or brands"); }
  });
  return out;
}

// AC1: the solvability gate (SYS-M2): enough seeds must build a case with exactly one answer.
function communityGate(t: MysTemplate): string[] {
  MYS_COMMUNITY_CACHE[t.id] = t;
  let ok = 0;
  for (let s = 1; s <= COMMUNITY_GATE_SEEDS; s++) {
    if (mysBuildCase(t.id, mysHash("gate|" + t.id + "|" + s)).ok) { ok++; }
  }
  return ok >= COMMUNITY_GATE_PASS ? [] : ["the case doesn't always have exactly one answer (" + ok + "/" + COMMUNITY_GATE_SEEDS + " test builds)"];
}

function communityCheck(nk: nkruntime.Nakama, id: string, raw: any): { t: MysTemplate | null; problems: string[] } {
  const r = communityTemplate(id, raw);
  let problems = r.problems.concat(communitySafety(nk, r.texts, r.names));
  if (problems.length === 0 && r.t) {
    problems = communityGate(r.t);
  }
  return { t: r.t, problems: problems.slice(0, 30) };
}

function communityFingerprint(t: MysTemplate): string[] {
  const out: string[] = [];
  t.slots.forEach(function (s) { s.candidates.forEach(function (c) { out.push(String(c.name.en).toLowerCase()); }); });
  return out;
}

// Edge case: a copied case. Similar candidate sets (official or other authors') are flagged for the moderators.
function communitySimilar(nk: nkruntime.Nakama, t: MysTemplate, author: string): string {
  const mine = communityFingerprint(t);
  const sim = function (other: string[]) {
    const inter = mine.filter(function (x) { return other.indexOf(x) >= 0; }).length;
    const union = mine.length + other.length - inter;
    return union > 0 ? inter / union : 0;
  };
  const official = mysTemplateList().filter(function (o) { return sim(communityFingerprint(o)) >= COMMUNITY_SIMILAR; })[0];
  if (official) { return official.id; }
  const ids = communityIds(nk);
  for (let i = 0; i < ids.length; i++) {
    const c = communityRead(nk, ids[i]);
    if (c && c.author !== author && c.template && sim(communityFingerprint(c.template)) >= COMMUNITY_SIMILAR) { return c.id; }
  }
  return "";
}

function rpcCommunityCheck(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "community_check", 30, 3600000, "Too many checks. Wait a little and try again.");
  const r = communityCheck(nk, "cc_checkonly0", parseJson(payload).case);
  return JSON.stringify({ ok: r.problems.length === 0, problems: r.problems });
}

function rpcCommunitySubmit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  if (!communityEnabled(nk)) {
    throw socError("Community cases aren't open yet.", 9);
  }
  socRequireNoBan(nk, me, "community");
  const id = "cc_" + nk.uuidv4().replace(/-/g, "");
  const r = communityCheck(nk, id, parseJson(payload).case);
  if (r.problems.length > 0 || !r.t) {
    logger.info("community submit refused problems=" + r.problems.length);   // telemetry: rejection reasons (counts)
    return JSON.stringify({ ok: false, problems: r.problems });
  }
  const waiting = communityIds(nk).map(function (x) { return communityRead(nk, x); })
    .filter(function (c) { return c && c.author === me && (c.state === "pending" || c.state === "hidden"); }).length;
  if (waiting >= 5) {
    throw socError("You have 5 cases waiting for review already.", 8);
  }
  socRateLimit(nk, me, "community_submit", 3, SOC_DAY_MS, "Too many tries today. Try again tomorrow.");
  const similar = communitySimilar(nk, r.t, me);
  const now = socNow();
  nk.storageWrite([{ collection: COMMUNITY, key: id, userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0,
    value: { id: id, author: me, template: r.t, state: "pending", submitted: now, similar_to: similar, reports: {}, plays: 0, ratings: {} } }]);
  socUpdate(nk, [{ collection: COMMUNITY, userId: SYSTEM_USER, key: "_index", edit: function (v) {
    v.ids = (socIsArray(v.ids) ? v.ids : []).concat([id]).slice(-500);
  } }]);
  logger.info("community submitted");              // telemetry: submissions
  return JSON.stringify(similar ? { ok: true, id: id, similar_to: similar } : { ok: true, id: id });
}

function communityRating(c: { [key: string]: any }): { avg: number; n: number } {
  const vals = Object.keys(c.ratings || {}).map(function (k) { return Number(c.ratings[k]); });
  return { avg: vals.length > 0 ? Math.round(vals.reduce(function (a, b) { return a + b; }, 0) * 10 / vals.length) / 10 : 0, n: vals.length };
}

function rpcCommunityMine(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const out = communityIds(nk).map(function (x) { return communityRead(nk, x); }).filter(function (c) { return c && c.author === me; })
    .map(function (c: any) {
      return { id: c.id, title: c.template.title.en, state: c.state, reason: c.reason || "", notice: c.notice || "", plays: c.plays || 0,
        rating: communityRating(c).avg };
    });
  return JSON.stringify({ cases: out });
}

function rpcCommunityQueue(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const out = communityIds(nk).map(function (x) { return communityRead(nk, x); })
    .filter(function (c) { return c && (c.state === "pending" || c.state === "hidden"); })
    .map(function (c: any) {
      return { id: c.id, state: c.state, template: c.template, similar_to: c.similar_to || "", submitted: c.submitted,
        reports: Object.keys(c.reports || {}).map(function (k) { return c.reports[k]; }) };   // reasons only, not who
    });
  return JSON.stringify({ cases: out });
}

function rpcCommunityReview(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const c = communityRead(nk, String(req.id || ""));
  const decision = String(req.decision || "");
  const reason = String(req.reason || "").trim().substring(0, 200);
  if (!c || ["approve", "reject"].indexOf(decision) < 0 || reason === "" || (c.state !== "pending" && c.state !== "hidden")) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  socUpdate(nk, [communityEdit(c.id, function (v) {
    v.state = decision === "approve" ? "published" : "rejected";
    v.reviewed = now; v.reviewer = admin; v.reason = reason; v.reports = {};
    if (decision === "approve") { v.published = v.published || now; }
  })]);
  if (decision === "approve" && !c.published) {      // rewards: cosmetic only (no money, D-93)
    socUpdate(nk, [{ userId: c.author, key: "community_author", edit: function (v) { v.published = Number(v.published || 0) + 1; } }]);
  }
  socAudit(nk, admin, "community_review", { id: c.id, decision: decision, reason: reason });
  logger.info("community review " + decision);     // telemetry: approvals and rejections
  return JSON.stringify({ ok: true });
}

function rpcCommunityList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const out: any[] = [];
  communityIds(nk).forEach(function (x) {
    const c = communityRead(nk, x);
    if (!c || c.state !== "published") { return; }
    const shown = !hasBan(nk, c.author, "all") && !isBlocked(nk, me, c.author) ? socRead(nk, c.author, "profile").username : "";
    const r = communityRating(c);
    out.push({ id: c.id, title: c.template.title.en, story: c.template.story.en, author: shown ? String(shown) : "", plays: c.plays || 0,
      rating: r.avg, ratings: r.n, report: true });
  });
  return JSON.stringify({ cases: out });
}

function rpcCommunityPlay(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  if (!communityEnabled(nk)) {
    throw socError("Community cases aren't open yet.", 9);
  }
  const req = parseJson(payload);
  const c = communityRead(nk, String(req.id || ""));
  if (!c || c.state !== "published") {
    throw socError("No such case.", 5);
  }
  socRateLimit(nk, me, "case_file_start", 20, 60 * 60 * 1000, "You've started a lot of cases. Try again later.");
  MYS_COMMUNITY_CACHE[c.id] = c.template;
  const out = mysCaseFileBegin(nk, logger, me, c.id, req.duo === true, [0, 1e9]);
  socUpdate(nk, [
    communityEdit(c.id, function (v) { v.plays = Number(v.plays || 0) + 1; }),
    { userId: me, key: "community_played", edit: function (v) {
      v.ids = (socIsArray(v.ids) ? v.ids : []).filter(function (x: string) { return x !== c.id; }).concat([c.id]).slice(-200);
    } },
  ]);
  logger.info("community play");                   // telemetry: plays
  return JSON.stringify(out);
}

function rpcCommunityRate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const stars = Math.floor(Number(req.stars));
  const c = communityRead(nk, String(req.id || ""));
  if (!c || c.state !== "published" || !(stars >= 1 && stars <= 5) || (socRead(nk, me, "community_played").ids || []).indexOf(c.id) < 0) {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [communityEdit(c.id, function (v) { v.ratings = v.ratings || {}; v.ratings[me] = stars; })]);
  return JSON.stringify({ ok: true });
}

function rpcCommunityReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const c = communityRead(nk, String(req.id || ""));
  const reason = String(req.reason || "");
  if (!c || c.state !== "published" || COMMUNITY_REPORT_REASONS.indexOf(reason) < 0) {
    throw socError("Bad request.", 3);
  }
  socRateLimit(nk, me, "community_report", 10, SOC_DAY_MS, "Too many tries today. Try again tomorrow.");
  socUpdate(nk, [communityEdit(c.id, function (v) {
    v.reports = v.reports || {};
    v.reports[me] = reason;
    if (Object.keys(v.reports).length >= COMMUNITY_REPORT_HIDE && v.state === "published") { v.state = "hidden"; }   // back to review
  })]);
  logger.info("community report reason=" + reason);   // telemetry, no ids
  return JSON.stringify({ ok: true });
}

function rpcCommunityRecheck(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) { socRequireAdmin(ctx, nk); }
  let checked = 0;
  let broken = 0;
  communityIds(nk).forEach(function (x) {
    const c = communityRead(nk, x);
    if (!c || c.state !== "published") { return; }
    checked++;
    const problems = mysValidateTemplate(c.template).concat(communityGate(c.template));
    if (problems.length === 0) { return; }
    broken++;
    socUpdate(nk, [communityEdit(c.id, function (v) {
      v.state = "broken";
      v.notice = "After a game update this case no longer passes the checks. Edit it and submit it again.";
    })]);
  });
  logger.info("community recheck checked=" + checked + " broken=" + broken);
  return JSON.stringify({ checked: checked, broken: broken });
}
