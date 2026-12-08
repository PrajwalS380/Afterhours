// Connections and request limits (Agent B task B-2: CON-004, CON-005, CON-006, CON-008, CON-009, SAF-007).
// Decisions: D-103 (request rules), D-104 (friend connections only for now), D-105 (limits).
//
// RPCs (signed-in players):
//   connection_request {target, kind?, match_id?} → {ok, request_id} or {ok, connected: true} (they had asked you too)
//   connection_respond {request_id, accept}       → {ok, connected}
//   connection_requests_incoming                  → {requests: [{request_id, kind, at, expires_at, from: {...}}]}
//   connection_list                               → {connections: [{user_id, username, avatar_id, kind, since, status?}]}
//   connection_remove {target}                    → {ok}   (quiet: nobody is told)
//
// Rules in plain words:
// - A request is private. Declining is silent: the sender keeps seeing "sent" until the request runs out
//   (72 h), exactly like a request that was ignored. After that, the sender has to wait 30 days before
//   asking the same person again, so a "no" can't be guessed and nobody can be pestered.
// - Blocking always wins: a blocked pair can't send, see or accept requests, and appears in nobody's list.
// - Nothing is ever rewarded for sending or accepting requests (CON-009): no XP, coins or achievements.
//
// Storage (collection "social", server-only, per player):
//   connections  {ids: [...], meta: {id: {kind, since}}}
//   requests_in  {items: [{id, from, kind, match, at}]}                 requests waiting for my answer
//   requests_out {items: [{id, to, kind, match, at, endsAt, coolUntil}]} what I sent, kept until my cooldown ends

const REQUEST_LIFETIME_MS = 72 * 60 * 60 * 1000;     // CON-005: a request runs out after 72 h
const REQUEST_COOLDOWN_MS = 30 * SOC_DAY_MS;          // CON-005: then 30 days before asking the same person again
const MAX_CONNECTIONS = 1000;
const CONNECTION_KINDS = ["friend"];                  // D-104: "date" arrives with discovery modes (PRO-003/004)

// D-105: base limits for a new player. Everything that scales with Trust Level later goes through socLimit().
const SOC_LIMITS: { [name: string]: number } = {
  requests_per_day: 20,      // connection requests sent in any 24 hours
  pending_out: 30,           // requests waiting for an answer at the same time
  pending_in: 100,           // requests one player can have waiting (protects people from floods)
  first_messages_per_day: 20, // SAF-007 (D-1132): connections you can write to in 24 h who have never answered you
  calls_per_hour: 20,        // SAF-007 (D-1132): calls you can start in an hour
};

// The single place where limits scale with Trust Level (TRU-002, B-12, D-121): Level 0 = half, 1 = normal, 2 = ×1.5 …
function socLimit(nk: nkruntime.Nakama, userId: string, name: string): number {
  if (TRUST_SCALED_LIMITS.indexOf(name) < 0) {
    return SOC_LIMITS[name];
  }
  return Math.max(1, Math.floor(SOC_LIMITS[name] * TRUST_LIMIT_SCALE[socTrustLevel(nk, userId)]));
}

const SOC_CANT_SEND = "You can't send a request to this player.";

function socItems(obj: { [key: string]: any }): any[] {
  return socIsArray(obj.items) ? obj.items : [];
}

function socOpenIncoming(nk: nkruntime.Nakama, me: string, now: number): any[] {
  return socItems(socRead(nk, me, "requests_in")).filter(function (r: any) {
    return now < Number(r.at) + REQUEST_LIFETIME_MS;
  });
}

// Why `from` can't send `to` a request right now, as a message; "" = they can.
// The same message for blocked / privacy says nothing about whether you were blocked.
function socRequestProblem(nk: nkruntime.Nakama, from: string, to: string, now: number): string {
  if (from === to) {
    return "That's you.";
  }
  if (!socCanSendRequest(nk, from, to)) {     // blocks + the receiver's privacy setting (D-101)
    return SOC_CANT_SEND;
  }
  if (socAreConnected(nk, from, to)) {
    return "You're already connected.";
  }
  // DR-074 AC5: public figures take at most 10 connection requests a day from people they don't know.
  if (socPublicFigure(nk, to) && socOpenIncoming(nk, to, now).filter(function (r: any) { return now - Number(r.at) < SOC_DAY_MS; }).length >= 10) {
    return SOC_CANT_SEND;
  }
  const out = socItems(socRead(nk, from, "requests_out"));
  for (let i = 0; i < out.length; i++) {
    if (out[i].to === to && now < Number(out[i].coolUntil)) {
      return now < Number(out[i].endsAt) ? "You've already sent a request." : "You can't send another request to this player yet.";
    }
  }
  return "";
}

function rpcConnectionRequest(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const req = parseJson(payload);
  const target = targetFrom(payload, me);
  const kind = String(req.kind || "friend");
  if (CONNECTION_KINDS.indexOf(kind) < 0) {
    throw kind === "date" ? socError("Date connections come later.", 7) : socError("Unknown connection type.", 3);
  }
  const match = String(req.match_id || "").substring(0, 64);
  const now = socNow();
  socRequireNoBan(nk, me, "connections");   // B-11
  if (String(socRead(nk, me, "profile").username || "") === "") {
    throw socError("Pick a username first.", 7);
  }

  // They already asked us: both want it, so connect now.
  const theirs = socOpenIncoming(nk, me, now).filter(function (r: any) { return r.from === target; });
  if (theirs.length > 0 && !isBlocked(nk, me, target) && !socAreConnected(nk, me, target)) {
    socConnect(nk, me, target, theirs[0], now);
    socNotify(nk, target, "connection_accepted", me, {});   // B-7
    return JSON.stringify({ ok: true, connected: true });
  }

  const problem = socRequestProblem(nk, me, target, now);
  if (problem !== "") {
    throw socError(problem, problem.indexOf("yet") >= 0 ? 8 : 7);
  }
  const pendingOut = socItems(socRead(nk, me, "requests_out")).filter(function (r: any) { return now < Number(r.endsAt); });
  if (pendingOut.length >= socLimit(nk, me, "pending_out")) {
    throw socError("You have a lot of requests waiting. Wait for some answers first.", 8);
  }
  if (socOpenIncoming(nk, target, now).length >= socLimit(nk, target, "pending_in")) {
    throw socError("This player can't get new requests right now.", 8);
  }
  socRateLimit(nk, me, "connection_request", socLimit(nk, me, "requests_per_day"), SOC_DAY_MS,
    "You've sent a lot of requests today. Try again tomorrow.");

  const id = nk.uuidv4();
  socUpdate(nk, [
    { userId: me, key: "requests_out", edit: function (v) {
      v.items = socItems(v).filter(function (r: any) { return now < Number(r.coolUntil) && r.to !== target; });
      v.items.push({ id: id, to: target, kind: kind, match: match, at: now,
        endsAt: now + REQUEST_LIFETIME_MS, coolUntil: now + REQUEST_LIFETIME_MS + REQUEST_COOLDOWN_MS });
    } },
    { userId: target, key: "requests_in", edit: function (v) {
      v.items = socItems(v).filter(function (r: any) { return now < Number(r.at) + REQUEST_LIFETIME_MS && r.from !== me; });
      v.items.push({ id: id, from: me, kind: kind, match: match, at: now });
    } },
  ]);
  socNotify(nk, target, "connection_request", me, {});   // B-7
  return JSON.stringify({ ok: true, request_id: id });
}

// Makes `me` and `other` connections and removes the request between them (both sides).
function socConnect(nk: nkruntime.Nakama, me: string, other: string, request: any, now: number): void {
  const kind = String(request.kind || "friend");
  const add = function (who: string) {
    return function (v: { [key: string]: any }) {
      const ids: string[] = socIsArray(v.ids) ? v.ids : [];
      if (ids.indexOf(who) < 0) {
        if (ids.length >= MAX_CONNECTIONS) {
          throw socError("Connection list is full.", 8);
        }
        ids.push(who);
      }
      v.ids = ids;
      v.meta = v.meta || {};
      v.meta[who] = { kind: kind, since: now };
    };
  };
  socUpdate(nk, [
    { userId: me, key: "connections", edit: add(other) },
    { userId: other, key: "connections", edit: add(me) },
    { userId: me, key: "requests_in", edit: function (v) {
      v.items = socItems(v).filter(function (r: any) { return r.from !== other; });
    } },
    { userId: other, key: "requests_out", edit: function (v) {
      v.items = socItems(v).filter(function (r: any) { return r.to !== me; });
    } },
  ]);
  socMemoryConnected(nk, me, other);   // B-21: the Memory Book starts here
}

function rpcConnectionRespond(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const req = parseJson(payload);
  const id = String(req.request_id || "");
  const now = socNow();
  const found = socOpenIncoming(nk, me, now).filter(function (r: any) { return r.id === id; });
  if (found.length === 0) {
    throw socError("This request has expired.", 5);
  }
  const request = found[0];
  if (req.accept === true) {
    socRequireNoBan(nk, me, "connections");   // B-11
  }
  if (req.accept === true && !isBlocked(nk, me, request.from) && !socAreConnected(nk, me, request.from)) {
    socConnect(nk, me, request.from, request, now);
    socNotify(nk, request.from, "connection_accepted", me, {});   // B-7 (a "no" is never notified)
    return JSON.stringify({ ok: true, connected: true });
  }
  // Decline (or blocked meanwhile): only my own list changes. The sender is never told; their request
  // simply runs out after 72 h, as if it had been ignored.
  socUpdate(nk, [{ userId: me, key: "requests_in", edit: function (v) {
    v.items = socItems(v).filter(function (r: any) { return r.id !== id; });
  } }]);
  return JSON.stringify({ ok: true, connected: false });
}

// Username and avatar of several players at once (one storage read).
function socProfiles(nk: nkruntime.Nakama, ids: string[]): { [id: string]: { [key: string]: any } } {
  const out: { [id: string]: { [key: string]: any } } = {};
  if (ids.length === 0) {
    return out;
  }
  const found = nk.storageRead(ids.map(function (id) { return { collection: SOC, key: "profile", userId: id }; }));
  for (let i = 0; i < found.length; i++) {
    out[found[i].userId] = socPlain(found[i].value);
  }
  return out;
}

function socPerson(id: string, p: { [key: string]: any } | undefined): { [key: string]: any } {
  return { user_id: id, username: String((p && p.username) || ""), avatar_id: String((p && p.avatarId) || "") };
}

function rpcConnectionRequestsIncoming(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const now = socNow();
  const open = socOpenIncoming(nk, me, now).filter(function (r: any) { return !isBlocked(nk, me, r.from); });
  const profiles = socProfiles(nk, open.map(function (r: any) { return String(r.from); }));
  const requests = open.map(function (r: any) {
    return { request_id: r.id, kind: r.kind, at: r.at, expires_at: Number(r.at) + REQUEST_LIFETIME_MS,
      from: socPerson(r.from, profiles[r.from]) };
  });
  return JSON.stringify({ requests: requests });
}

function rpcConnectionList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const conns = socRead(nk, me, "connections");
  const all: string[] = socIsArray(conns.ids) ? conns.ids : [];
  // B-39: one storage read for everyone's block list, privacy and presence (was about 7 reads per connection).
  const myBlocks = readList(nk, me, "blocks");
  const reads: nkruntime.StorageReadRequest[] = [];
  all.forEach(function (id: string) {
    reads.push({ collection: SAFETY, key: "blocks", userId: id });
    reads.push({ collection: SOC, key: "privacy", userId: id });
    reads.push({ collection: SOC, key: "presence", userId: id });
  });
  const found: { [k: string]: { [key: string]: any } } = {};
  (reads.length > 0 ? nk.storageRead(reads) : []).forEach(function (o) { found[o.collection + "/" + o.key + "/" + o.userId] = o.value; });
  const ids = all.filter(function (id: string) {
    const theirs = (found[SAFETY + "/blocks/" + id] || {}).ids;
    return myBlocks.indexOf(id) < 0 && !(socIsArray(theirs) && theirs.indexOf(me) >= 0);   // same as isBlocked
  });
  const profiles = socProfiles(nk, ids);
  const pairs = socRead(nk, me, "chemistry").pairs || {};   // read once, not once per connection
  const now = socNow();
  const list = ids.map(function (id: string) {
    const meta = (conns.meta && conns.meta[id]) || {};
    const person = socPerson(id, profiles[id]);
    person.kind = String(meta.kind || "friend");
    person.since = Number(meta.since || 0);
    // Same rule as socCanSee for a connection that isn't blocked: "everyone" and "connections" may see, "nobody" not.
    const saved = found[SOC + "/privacy/" + id] || {};
    const level = saved.online_status !== undefined ? String(saved.online_status) : PRIVACY_DEFAULTS.online_status;
    if (level === "everyone" || level === "connections") {
      person.status = socPresenceFrom(found[SOC + "/presence/" + id] || {}, now).status;
    }
    if (pairs[id]) {                              // CON-006: only the pair sees it (B-4)
      person.chemistry = socChemPercent(socChemDecayed(pairs[id], now));
    }
    return person;
  });
  return JSON.stringify({ connections: list });
}

// Quiet removal (CON-008): both sides lose the connection and their chat, nobody is notified. The removed player
// can't send the remover a new request for 30 days. (Reveal level reset comes with that feature.)
function rpcConnectionRemove(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const target = targetFrom(payload, me);
  const now = socNow();
  socUnlink(nk, me, target);
  socDeleteChat(nk, me, target);   // CON-008: removal resets the chat (B-6)
  socUpdate(nk, [{ userId: target, key: "requests_out", edit: function (v) {
    v.items = socItems(v).filter(function (r: any) { return r.to !== me; });
    v.items.push({ id: "", to: me, kind: "", match: "", at: now, endsAt: now, coolUntil: now + REQUEST_COOLDOWN_MS });
  } }]);
  return JSON.stringify({ ok: true });
}

// Removes any connection and any waiting request between a and b, both directions.
function socUnlink(nk: nkruntime.Nakama, a: string, b: string): void {
  const drop = function (other: string) {
    return function (v: { [key: string]: any }) {
      v.ids = (socIsArray(v.ids) ? v.ids : []).filter(function (id: string) { return id !== other; });
      if (v.meta) {
        delete v.meta[other];
      }
    };
  };
  const dropIn = function (other: string) {
    return function (v: { [key: string]: any }) { v.items = socItems(v).filter(function (r: any) { return r.from !== other; }); };
  };
  const dropOut = function (other: string) {
    return function (v: { [key: string]: any }) { v.items = socItems(v).filter(function (r: any) { return r.to !== other; }); };
  };
  socUpdate(nk, [
    { userId: a, key: "connections", edit: drop(b) },
    { userId: b, key: "connections", edit: drop(a) },
    { userId: a, key: "requests_in", edit: dropIn(b) },
    { userId: b, key: "requests_in", edit: dropIn(a) },
    { userId: a, key: "requests_out", edit: dropOut(b) },
    { userId: b, key: "requests_out", edit: dropOut(a) },
  ]);
  socScrubNotifications(nk, a, b);   // B-7: nothing left that points at each other
  socScrubNotifications(nk, b, a);
  socRevealForget(nk, a, b);          // CON-008: removal resets the reveal level and shared numbers (B-13)
  socMemoryForget(nk, a, b);          // B-21: the Memory Book goes too
  socDatesForget(nk, a, b);           // and ends any dates and invites between them (B-14)
}

// Call when `blocker` blocks `blocked` (from rpcBlockPlayer, see docs/team/status-agent-b.md): removes their
// connection and any waiting requests. Reads already hide blocked players, so this keeps storage clean.
function socOnBlock(nk: nkruntime.Nakama, blocker: string, blocked: string): void {
  socUnlink(nk, blocker, blocked);
  mysOnBlock(nk, blocker, blocked);   // SYS-M5 AC7: the blocked player leaves the blocker's case groups
  socCallEndBetween(nk, blocker, blocked);   // B-34: a live call ends at once
}
