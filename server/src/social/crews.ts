// Crews v1 (Agent B task B-16: CRW-001, CRW-002, crew chat as CRW-003 with the B-6 rules). Decision D-125.
//
//   crew_create {name, join?, emblem?}  → {ok, crew}         join: open | request | invite (default request)
//   crew_get {crew_id?}                 → {crew | null}      default: your own crew
//   crew_join {crew_id}                 → {ok, joined | requested}
//   crew_requests                       → {requests}         leader / officers
//   crew_request_respond {user, accept} → {ok}               leader / officers; declining is silent
//   crew_invite {target}                → {ok}               leader / officers; only your connections
//   crew_invite_respond {crew_id, accept} → {ok}             declining is silent
//   crew_leave                          → {ok}
//   crew_kick {user}                    → {ok}               leader: anyone; officer: members only
//   crew_role {user, role}              → {ok}               leader: officer | member
//   crew_make_leader {user}             → {ok}               leader hands over; old leader becomes an officer
//   crew_edit {join?, emblem?}          → {ok, crew}         leader / officers
//   crew_chat_send {text}               → {ok}               same safety rules as chat (B-6)
//   crew_chat_history {before?}         → {messages, more}   muted and blocked members' messages are hidden for you
//
// Storage: crews/<system>/<crewId> {id, name, emblem, join, leader, officers, members: [{id, at}], requests: [...]}
//          crew_names/<system>/<lower-case name> {crew}      unique names (conditional write)
//          chat/<system>/crew_<crewId> {msgs}               last 300 messages
//          social/<user>/crew {id}, social/<user>/crew_invites {items}

const CREWS = "crews";
const CREW_NAMES = "crew_names";
const CREW_MAX = 30;                          // CRW-001
const CREW_JOIN_MODES = ["open", "request", "invite"];
const CREW_EMBLEMS = ["emblem_1", "emblem_2", "emblem_3", "emblem_4", "emblem_5", "emblem_6", "emblem_7", "emblem_8"];
const CREW_INVITE_MS = 7 * SOC_DAY_MS;
const CREW_CHAT_KEEP = 300;

function socCrew(nk: nkruntime.Nakama, id: string): { [key: string]: any } | null {
  if (id === "") {
    return null;
  }
  const found = nk.storageRead([{ collection: CREWS, key: id, userId: SYSTEM_USER }]);
  return found.length > 0 ? socPlain(found[0].value) : null;
}

function socMyCrew(nk: nkruntime.Nakama, me: string): { [key: string]: any } | null {
  const c = socCrew(nk, String(socRead(nk, me, "crew").id || ""));
  return c && socCrewHas(c, me) ? c : null;
}

function socCrewHas(c: { [key: string]: any }, user: string): boolean {
  return (c.members || []).some(function (m: any) { return m.id === user; });
}

function socCrewRole(c: { [key: string]: any }, user: string): string {
  if (c.leader === user) { return "leader"; }
  if ((c.officers || []).indexOf(user) >= 0) { return "officer"; }
  return socCrewHas(c, user) ? "member" : "";
}

function socCrewEdit(nk: nkruntime.Nakama, id: string, edit: (v: { [key: string]: any }) => void): void {
  socUpdate(nk, [{ collection: CREWS, userId: SYSTEM_USER, key: id, edit: edit }]);
}

function socCrewNameProblem(name: string): string {
  if (name.length < 3 || name.length > 24 || !/^[A-Za-z0-9 ]+$/.test(name) || name.indexOf("  ") >= 0 || !/[A-Za-z]/.test(name)) {
    return "Use 3 to 24 letters, numbers and single spaces.";
  }
  if (crewAccNameRefused(name)) {
    return "That name isn't available.";   // DR-066 AC4
  }
  const letters = name.toLowerCase().replace(/[^a-z]/g, "");
  for (let i = 0; i < RESERVED_CONTAINS.length; i++) {
    if (letters.indexOf(RESERVED_CONTAINS[i]) >= 0) {
      return "That name isn't available.";
    }
  }
  return socNameIsClean(name) ? "" : "That name isn't allowed. Pick another one.";
}

function socCrewView(nk: nkruntime.Nakama, c: { [key: string]: any }, viewer: string): { [key: string]: any } {
  const ids = (c.members || []).map(function (m: any) { return String(m.id); }).filter(function (id: string) {
    return id === viewer || !isBlocked(nk, viewer, id);
  });
  const profiles = socProfiles(nk, ids);
  const now = socNow();
  const trial = socCrewLiveTrials(c, now).filter(function (t: any) { return t.user === viewer; })[0];
  const role = socCrewRole(c, viewer) || (trial ? "trial" : "");
  const out: { [key: string]: any } = { crew_id: c.id, name: c.name, emblem: c.emblem, join: c.join, size: (c.members || []).length, max: CREW_MAX,
    my_role: role,
    members: ids.map(function (id: string) { const p = socPerson(id, profiles[id]); p.role = socCrewRole(c, id); return p; }) };
  if (role === "leader" || role === "officer") {
    // DR-014: live trials for the people who decide; the player's own choice stays hidden until both decided.
    out.trials = socCrewLiveTrials(c, now).filter(function (t: any) { return !isBlocked(nk, viewer, t.user); })
      .map(function (t: any) { return { user_id: t.user, expires: t.expires, job_done: t.job === true, crew_keep: t.crewKeep }; });
  }
  return out;
}

function rpcCrewCreate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  const req = parseJson(payload);
  socRequireNoBan(nk, me, "connections");
  if (socMyCrew(nk, me)) {
    throw socError("Leave your crew first.", 7);
  }
  const name = String(req.name || "").replace(/^\s+|\s+$/g, "");
  const problem = socCrewNameProblem(name);
  if (problem !== "") {
    throw socError(problem, 3);
  }
  const join = String(req.join || "request");
  const emblem = String(req.emblem || CREW_EMBLEMS[0]);
  if (CREW_JOIN_MODES.indexOf(join) < 0 || CREW_EMBLEMS.indexOf(emblem) < 0) {
    throw socError("Unknown join mode or emblem.", 3);
  }
  socRateLimit(nk, me, "crew_create", 3, SOC_DAY_MS, "You've made a lot of crews today.");
  const id = nk.uuidv4();
  const now = socNow();
  try {
    nk.storageWrite([{ collection: CREW_NAMES, key: name.toLowerCase(), userId: SYSTEM_USER, value: { crew: id }, version: "*",
      permissionRead: 0, permissionWrite: 0 }]);
  } catch (e) {
    throw socError("A crew already has that name.", 7);
  }
  const crew = { id: id, name: name, emblem: emblem, join: join, leader: me, officers: [], members: [{ id: me, at: now }], requests: [], at: now };
  nk.storageWrite([{ collection: CREWS, key: id, userId: SYSTEM_USER, value: crew, permissionRead: 0, permissionWrite: 0 }]);
  socWrite(nk, me, "crew", { id: id });
  return JSON.stringify({ ok: true, crew: socCrewView(nk, crew, me) });
}

function rpcCrewGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  const id = String(parseJson(payload).crew_id || "");
  const trialCrew = String(socRead(nk, me, "crew_trial").crew || "");
  const c = id === "" ? (socMyCrew(nk, me) || socCrew(nk, trialCrew)) : socCrew(nk, id);
  return JSON.stringify({ crew: c ? socCrewView(nk, c, me) : null });
}

// Puts `user` in the crew (if there's room) and points their profile at it.
function socCrewAdd(nk: nkruntime.Nakama, crewId: string, user: string): void {
  const now = socNow();
  socCrewEdit(nk, crewId, function (v) {
    // CRW-001 AC4 / DR-014 AC3: never in the same crew as someone who blocked you or whom you blocked.
    if ((v.members || []).some(function (m: any) { return m.id !== user && isBlocked(nk, String(m.id), user); })) {
      throw socError("This crew isn't available.", 7);
    }
    if ((v.members || []).length >= CREW_MAX) {
      throw socError("This crew is full.", 8);
    }
    if (!socCrewHas(v, user)) {
      v.members = (v.members || []).concat([{ id: user, at: now }]);
    }
    v.requests = (v.requests || []).filter(function (r: any) { return r.user !== user; });
  });
  socWrite(nk, user, "crew", { id: crewId });
}

function rpcCrewJoin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  socRequireNoBan(nk, me, "connections");
  const c = socCrew(nk, String(parseJson(payload).crew_id || ""));
  if (!c || c.join === "invite" || isBlocked(nk, me, c.leader)) {
    throw socError("You can't join this crew.", 7);
  }
  if (socMyCrew(nk, me)) {
    throw socError("Leave your crew first.", 7);
  }
  if ((c.members || []).length >= CREW_MAX) {
    throw socError("This crew is full.", 8);
  }
  if (c.join === "open") {
    socCrewAdd(nk, c.id, me);
    return JSON.stringify({ ok: true, joined: true });
  }
  const now = socNow();
  socCrewEdit(nk, c.id, function (v) {
    v.requests = (v.requests || []).filter(function (r: any) { return r.user !== me; }).concat([{ user: me, at: now }]).slice(-100);
  });
  return JSON.stringify({ ok: true, requested: true });
}

function socCrewManager(nk: nkruntime.Nakama, me: string): { [key: string]: any } {
  const c = socMyCrew(nk, me);
  const role = c ? socCrewRole(c, me) : "";
  if (!c || (role !== "leader" && role !== "officer")) {
    throw socError("Only the crew leader and officers can do that.", 7);
  }
  return c;
}

function rpcCrewRequests(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  const c = socCrewManager(nk, me);
  const reqs = (c.requests || []).filter(function (r: any) { return !isBlocked(nk, me, r.user); });
  const profiles = socProfiles(nk, reqs.map(function (r: any) { return String(r.user); }));
  return JSON.stringify({ requests: reqs.filter(function (r: any) { return profiles[r.user] !== undefined; })
    .map(function (r: any) { return { user: socPerson(r.user, profiles[r.user]), at: r.at }; }) });
}

function rpcCrewRequestRespond(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  const req = parseJson(payload);
  const c = socCrewManager(nk, me);
  const user = socUserIdFrom(req, "user");
  if (!(c.requests || []).some(function (r: any) { return r.user === user; })) {
    throw socError("No such request.", 5);
  }
  if (req.accept === true && !socMyCrew(nk, user)) {
    socCrewAdd(nk, c.id, user);
  } else {
    socCrewEdit(nk, c.id, function (v) { v.requests = (v.requests || []).filter(function (r: any) { return r.user !== user; }); });
  }
  return JSON.stringify({ ok: true });
}

function rpcCrewInvite(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  const target = targetFrom(payload, me);
  const c = socCrewManager(nk, me);
  if (isBlocked(nk, me, target) || !socAreConnected(nk, me, target)) {
    throw socError("You can invite your connections.", 7);
  }
  if (socCrewHas(c, target)) {
    throw socError("Already in your crew.", 7);
  }
  socRateLimit(nk, me, "crew_invite", 30, SOC_DAY_MS, "You've sent a lot of crew invites today.");
  const now = socNow();
  socUpdate(nk, [{ userId: target, key: "crew_invites", edit: function (v) {
    v.items = socItems(v).filter(function (i: any) { return now - Number(i.at) < CREW_INVITE_MS && i.crew !== c.id; })
      .concat([{ crew: c.id, from: me, at: now }]);
  } }]);
  socNotify(nk, target, "crew_invite", me, { crew_id: c.id, name: c.name });
  return JSON.stringify({ ok: true });
}

function rpcCrewInviteRespond(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  const req = parseJson(payload);
  const crewId = String(req.crew_id || "");
  const now = socNow();
  const inv = socItems(socRead(nk, me, "crew_invites")).filter(function (i: any) {
    return i.crew === crewId && now - Number(i.at) < CREW_INVITE_MS;
  })[0];
  socUpdate(nk, [{ userId: me, key: "crew_invites", edit: function (v) {
    v.items = socItems(v).filter(function (i: any) { return i.crew !== crewId; });
  } }]);
  if (!inv) {
    throw socError("This invite has expired.", 5);
  }
  if (req.accept === true) {
    if (socMyCrew(nk, me)) {
      throw socError("Leave your crew first.", 7);
    }
    if (!socCrew(nk, crewId)) {
      throw socError("This crew doesn't exist any more.", 5);
    }
    socCrewAdd(nk, crewId, me);
  }
  return JSON.stringify({ ok: true });
}

// Removes `user` from their crew. A leader leaving hands over to an officer, else the longest member; the last
// person out dissolves the crew and frees its name.
function socCrewRemove(nk: nkruntime.Nakama, c: { [key: string]: any }, user: string): void {
  const rest = (c.members || []).filter(function (m: any) { return m.id !== user; });
  socEditIfExists(nk, user, "crew", function (v) { if (v.id === c.id) { v.id = ""; } });
  if (rest.length === 0) {
    wldCrewBanksDisband(nk, c);                      // DR-018 AC6: the bank is split before the crew goes
    nk.storageDelete([{ collection: CREWS, key: c.id, userId: SYSTEM_USER },
      { collection: CREW_NAMES, key: String(c.name).toLowerCase(), userId: SYSTEM_USER },
      { collection: CHAT, key: "crew_" + c.id, userId: SYSTEM_USER }]);
    return;
  }
  socCrewEdit(nk, c.id, function (v) {
    v.members = (v.members || []).filter(function (m: any) { return m.id !== user; });
    v.officers = (v.officers || []).filter(function (id: string) { return id !== user; });
    if (v.leader === user) {
      v.leader = v.officers.length > 0 ? v.officers[0] : v.members[0].id;
      v.officers = v.officers.filter(function (id: string) { return id !== v.leader; });
    }
  });
}

function rpcCrewLeave(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const c = socMyCrew(nk, me);
  if (!c) {
    throw socError("You're not in a crew.", 7);
  }
  socCrewRemove(nk, c, me);
  return JSON.stringify({ ok: true });
}

function rpcCrewKick(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  const user = targetFrom(JSON.stringify({ target: parseJson(payload).user }), me);
  const c = socCrewManager(nk, me);
  const mine = socCrewRole(c, me);
  const theirs = socCrewRole(c, user);
  if (theirs === "" || theirs === "leader" || (mine === "officer" && theirs === "officer")) {
    throw socError("You can't remove this member.", 7);
  }
  socCrewRemove(nk, c, user);
  return JSON.stringify({ ok: true });
}

function rpcCrewRole(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  const req = parseJson(payload);
  const user = targetFrom(JSON.stringify({ target: req.user }), me);
  const role = String(req.role || "");
  const c = socMyCrew(nk, me);
  if (!c || c.leader !== me) {
    throw socError("Only the crew leader can do that.", 7);
  }
  if (!socCrewHas(c, user) || (role !== "officer" && role !== "member")) {
    throw socError("Pick a member and a role (officer or member).", 3);
  }
  socCrewEdit(nk, c.id, function (v) {
    const officers: string[] = (v.officers || []).filter(function (id: string) { return id !== user; });
    if (role === "officer") {
      officers.push(user);
    }
    v.officers = officers;
  });
  return JSON.stringify({ ok: true });
}

function rpcCrewMakeLeader(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  const user = targetFrom(JSON.stringify({ target: parseJson(payload).user }), me);
  const c = socMyCrew(nk, me);
  if (!c || c.leader !== me) {
    throw socError("Only the crew leader can do that.", 7);
  }
  if (!socCrewHas(c, user)) {
    throw socError("Pick a member of your crew.", 3);
  }
  socCrewEdit(nk, c.id, function (v) {
    v.leader = user;
    v.officers = (v.officers || []).filter(function (id: string) { return id !== user; }).concat([me]);
  });
  return JSON.stringify({ ok: true });
}

function rpcCrewEdit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  const req = parseJson(payload);
  const c = socCrewManager(nk, me);
  if (req.join !== undefined && CREW_JOIN_MODES.indexOf(String(req.join)) < 0) {
    throw socError("Unknown join mode.", 3);
  }
  if (req.emblem !== undefined && CREW_EMBLEMS.indexOf(String(req.emblem)) < 0) {
    throw socError("Unknown emblem.", 3);
  }
  socCrewEdit(nk, c.id, function (v) {
    if (req.join !== undefined) { v.join = String(req.join); }
    if (req.emblem !== undefined) { v.emblem = String(req.emblem); }
  });
  return JSON.stringify({ ok: true, crew: socCrewView(nk, socCrew(nk, c.id) as { [key: string]: any }, me) });
}

// ---------------------------------------------------------------- crew chat (CRW-003, same rules as B-6)

// My crew, or the crew I'm on a live trial with (DR-014, Lead answer Round 11: trial members may use crew chat).
function socChatCrew(nk: nkruntime.Nakama, me: string): { [key: string]: any } | null {
  const mine = socMyCrew(nk, me);
  if (mine) {
    return mine;
  }
  const t = socRead(nk, me, "crew_trial");
  const c = t.crew ? socCrew(nk, String(t.crew)) : null;
  return c && socCrewLiveTrials(c, socNow()).some(function (x: any) { return x.user === me; }) ? c : null;
}

function rpcCrewChatSend(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  const c = socChatCrew(nk, me);
  if (!c) {
    throw socError("You're not in a crew.", 7);
  }
  const text = String(parseJson(payload).text || "").replace(/^\s+|\s+$/g, "");
  if (text === "" || text.length > CHAT_MAX_LEN) {
    throw socError("Messages can be 1 to " + CHAT_MAX_LEN + " characters.", 3);
  }
  socRequireNoBan(nk, me, "chat");
  socRateLimit(nk, me, "chat_minute", CHAT_PER_MINUTE, 60 * 1000, "Slow down a little.");
  const now = socNow();
  const check = safetyCheck(text, { shieldContacts: true, filter: "standard" });
  socUpdate(nk, [{ collection: CHAT, userId: SYSTEM_USER, key: "crew_" + c.id, edit: function (v) {
    v.msgs = (socIsArray(v.msgs) ? v.msgs : []).concat([{ id: nk.uuidv4(), from: me, text: text, at: now, scam: check.scam }])
      .slice(-CREW_CHAT_KEEP);
  } }]);
  socAutoReport(nk, logger, me, c.id, check.review, text, now);
  return JSON.stringify({ ok: true });
}

function rpcCrewChatHistory(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate (crew_leave stays open)
  const c = socChatCrew(nk, me);
  if (!c) {
    throw socError("You're not in a crew.", 7);
  }
  const found = nk.storageRead([{ collection: CHAT, key: "crew_" + c.id, userId: SYSTEM_USER }]);
  const muted = readList(nk, me, "mutes");
  const all = (found.length > 0 ? socPlain(found[0].value).msgs || [] : []).filter(function (m: any) {
    return m.from === me || (muted.indexOf(m.from) < 0 && !isBlocked(nk, me, m.from));
  });
  const before = Number(parseJson(payload).before || 0);
  const older = before > 0 ? all.filter(function (m: any) { return Number(m.at) < before; }) : all;
  const page = older.slice(-CHAT_PAGE);
  const filter = socPrivacy(nk, me).chat_filter;
  const profiles = socProfiles(nk, page.map(function (m: any) { return String(m.from); }));
  return JSON.stringify({ more: older.length > page.length, messages: page.map(function (m: any) {
    const shown = socShowMessage(m, me, filter);   // contact details always hidden in groups
    shown.from = socPerson(m.from, profiles[m.from]);
    return shown;
  }) });
}

// Account deletion: leave the crew and take your messages out of its chat.
function socCrewForget(nk: nkruntime.Nakama, me: string): void {
  const trial = String(socRead(nk, me, "crew_trial").crew || "");
  if (trial !== "" && socCrew(nk, trial)) {
    socCrewEdit(nk, trial, function (v) { v.trials = (v.trials || []).filter(function (t: any) { return t.user !== me; }); });
  }
  socUpdate(nk, [{ collection: "crew_offers_open", userId: SYSTEM_USER, key: "ids", edit: function (v) {
    v.ids = (socIsArray(v.ids) ? v.ids : []).filter(function (id: string) { return id !== me; });
  } }]);
  const c = socMyCrew(nk, me);
  if (!c) {
    return;
  }
  socEditIfExistsIn(nk, CHAT, SYSTEM_USER, "crew_" + c.id, function (v) {
    v.msgs = (socIsArray(v.msgs) ? v.msgs : []).filter(function (m: any) { return m.from !== me; });
  });
  socCrewRemove(nk, c, me);
}
