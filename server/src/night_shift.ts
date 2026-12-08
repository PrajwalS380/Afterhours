// Night Shift: speed-meeting through play (FUT-001, D-1078). Lead-owned.
//
// A session is a group of players who play several short rounds (4 minutes: the end of a LAST CALL night) with a
// NEW random duo partner each round. After a round, each player can privately pick "play again with them". Only
// mutual picks are ever shown: both get a notification suggesting they connect. A one-sided pick is never revealed.
//
//   ns_find                  → {queued: true, waited_s, message} | {session: view}      poll every ~2 s
//   ns_get                   → {session: view | null}                                     between rounds, poll every ~3 s
//   ns_pick {round, yes}     → {ok, mutual}           private; only for a human partner of a finished round
//   ns_leave                 → {ok}                   leave the queue or the session (your partner gets a bot)
//   view = {id, round, rounds, state: "playing" | "between" | "done", partner: {user_id, username} | {bot: true},
//           match: {host, port, token, cert, ticket, duo, mode: "night_shift"} | null,
//           picks: [{round, partner: {user_id, username}, picked: true | false | null}], mutual: [{user_id, username}]}
//
// Rules: 18+ gate, bans and leaver cool-downs as in find_match. Players who blocked each other are never paired
// (AC3) and never get a mutual suggestion. An odd player out gets a bot partner; bots never appear in picks (AC4).
// A session forms with NS_PLAYERS players (env, default 8), or NS_MIN (default 6) after 60 s of waiting. Rounds:
// NS_ROUNDS (default 5). Each round is one match on one game server (mode "night_shift").

const NS_QUEUE = "ns_queue";
const NS_WAIT_MS = 60000;
const NS_ROUND_TIMEOUT_MS = 8 * 60 * 1000;   // a round that never reported (crash) is skipped after 8 minutes
const NS_MAX = 12;

interface NsSession {
  id: string; members: string[]; rounds: number; round: number; pairs: string[][][]; tokens: string[];
  done: boolean[]; started: number[]; picks: { [key: string]: boolean }; mutual: string[]; left: string[];
  server: { [key: string]: any }[];
}

function nsEnvInt(ctx: nkruntime.Context, key: string, def: number, min: number, max: number): number {
  const v = parseInt(ctx.env[key] || "", 10);
  return isNaN(v) ? def : Math.max(min, Math.min(max, v));
}

// Pairs for one round: new partners where possible, never a blocked pair, a "" partner (bot) for an odd one out.
// Deterministic for a seed (tests); tries several orders and keeps the one with the fewest repeats.
function nsPair(members: string[], past: { [pair: string]: boolean }, blocked: (a: string, b: string) => boolean, seed: string): string[][] {
  const key = function (a: string, b: string): string { return a < b ? a + "|" + b : b + "|" + a; };
  let best: string[][] = [];
  let bestScore = 1e9;
  for (let attempt = 0; attempt < 30; attempt++) {
    const order = members.slice().sort(function (a, b) {
      return (mysHash(seed + "|" + attempt + "|" + a) >>> 0) - (mysHash(seed + "|" + attempt + "|" + b) >>> 0);
    });
    const taken: { [id: string]: boolean } = {};
    const pairs: string[][] = [];
    let score = 0;
    for (let i = 0; i < order.length; i++) {
      const a = order[i];
      if (taken[a]) { continue; }
      taken[a] = true;
      let mate = "";
      for (let pass = 0; pass < 2 && mate === ""; pass++) {
        for (let j = i + 1; j < order.length; j++) {
          const b = order[j];
          if (taken[b] || blocked(a, b) || (pass === 0 && past[key(a, b)])) { continue; }
          mate = b;
          break;
        }
      }
      if (mate !== "") {
        taken[mate] = true;
        if (past[key(a, mate)]) { score += 10; }
      } else {
        score += 100;   // a human left with a bot partner is worse than meeting someone again
      }
      pairs.push([a, mate]);
    }
    if (score < bestScore) {
      bestScore = score;
      best = pairs;
    }
    if (score <= (members.length % 2) * 100) {
      break;   // every pair new and at most one bot partner: can't do better
    }
  }
  return best;
}

function nsRead(nk: nkruntime.Nakama, key: string): { value: { [key: string]: any }; version: string } | null {
  const found = nk.storageRead([{ collection: MM, key: key, userId: SYSTEM_USER }]);
  return found.length > 0 ? { value: socPlain(found[0].value), version: found[0].version } : null;
}

function nsWrite(nk: nkruntime.Nakama, key: string, value: { [key: string]: any }, version: string): boolean {
  try {
    nk.storageWrite([{ collection: MM, key: key, userId: SYSTEM_USER, value: value, permissionRead: 0, permissionWrite: 0, version: version }]);
    return true;
  } catch (e) {
    return false;
  }
}

function nsSessionOf(nk: nkruntime.Nakama, me: string): string {
  return String(socRead(nk, me, "night_shift").session || "");
}

// Starts round `r`: pairs and one game server for everyone. False if no server is free yet (try again next poll).
function nsStartRound(ctx: nkruntime.Context, nk: nkruntime.Nakama, s: NsSession, r: number, now: number): boolean {
  const here = s.members.filter(function (m) { return s.left.indexOf(m) < 0; });
  if (!s.pairs[r]) {
    const past: { [pair: string]: boolean } = {};
    for (const round of s.pairs) {
      for (const p of round) {
        if (p[1] !== "") { past[p[0] < p[1] ? p[0] + "|" + p[1] : p[1] + "|" + p[0]] = true; }
      }
    }
    s.pairs[r] = nsPair(here, past, function (a, b) { return isBlocked(nk, a, b); }, s.id + "|" + r);
  }
  const servers = mmServers(nk, now);
  for (const gs of servers) {
    if (!gs.token && gs.state === "idle") {
      gs.token = nk.uuidv4().replace(/-/g, "");
      gs.seed = Math.floor(Math.random() * 1000000) + 1;
      gs.assigned = now;
      gs.humansExpected = Math.max(1, Math.min(MAX_HUMANS, here.length));
      gs.reserved = here.length;
      gs.mode = "night_shift";
      gs.lobby = "";
      gs.caseId = "";
      gs.room = false;
      gs.ranked = false;
      gs.bots = true;
      if (!writeServerIf(nk, gs, gs._v || "*")) {
        continue;
      }
      nk.storageWrite([{ collection: MM, key: "ns_m_" + gs.token, userId: SYSTEM_USER, value: { session: s.id, round: r },
        permissionRead: 0, permissionWrite: 0 }]);
      s.tokens[r] = String(gs.token);
      s.server[r] = { host: gs.host, port: gs.port, cert: gs.cert || "", duos: s.pairs[r].map(function (p) {
        return p[1] !== "" ? nk.uuidv4().replace(/-/g, "").substring(0, 12) : "";
      }) };
      s.started[r] = now;
      s.round = r;
      return true;
    }
  }
  return false;
}

// Moves the session on: a round that reported (or timed out) is done; then the next one starts.
function nsAdvance(ctx: nkruntime.Context, nk: nkruntime.Nakama, id: string, now: number): NsSession | null {
  for (let attempt = 0; attempt < 4; attempt++) {
    const got = nsRead(nk, "ns_s_" + id);
    if (!got) {
      return null;
    }
    const s = got.value as NsSession;
    let changed = false;
    const r = s.round;
    if (s.tokens[r] && !s.done[r] && now - Number(s.started[r] || now) > NS_ROUND_TIMEOUT_MS) {
      s.done[r] = true;
      changed = true;
    }
    if ((s.done[r] || !s.tokens[r]) && r + (s.done[r] ? 1 : 0) < s.rounds) {
      const next = s.done[r] ? r + 1 : r;
      if (nsStartRound(ctx, nk, s, next, now)) {
        changed = true;
      }
    }
    if (!changed || nsWrite(nk, "ns_s_" + id, s, got.version)) {
      return s;
    }
  }
  return null;
}

function nsView(ctx: nkruntime.Context, nk: nkruntime.Nakama, s: NsSession, me: string): { [key: string]: any } {
  const r = s.round;
  const profiles = socProfiles(nk, s.members);
  const person = function (id: string): { [key: string]: any } {
    return { user_id: id, username: String((profiles[id] && profiles[id].username) || "") };
  };
  const pairIndex = s.pairs[r] ? s.pairs[r].findIndex(function (p) { return p[0] === me || p[1] === me; }) : -1;
  const pair = pairIndex >= 0 ? s.pairs[r][pairIndex] : null;
  const partner = pair ? (pair[0] === me ? pair[1] : pair[0]) : "";
  const finished = r >= s.rounds - 1 && s.done[r];
  const playing = !!s.tokens[r] && !s.done[r];
  let match: { [key: string]: any } | null = null;
  if (playing && pair && s.server[r]) {
    const sv = s.server[r];
    match = { host: sv.host, port: sv.port, token: s.tokens[r], cert: sv.cert, duo: sv.duos[pairIndex] || "",
      ticket: matchTicket(ctx, nk, me, s.tokens[r]), mode: "night_shift" };
  }
  const picks: any[] = [];
  for (let i = 0; i < s.pairs.length; i++) {
    if (!s.done[i]) { continue; }
    for (const p of s.pairs[i]) {
      const other = p[0] === me ? p[1] : p[1] === me ? p[0] : "";
      if (other !== "" && !isBlocked(nk, me, other)) {   // AC4: bots ("") never appear in picks
        const k = i + "|" + me;
        picks.push({ round: i + 1, partner: person(other), picked: k in s.picks ? s.picks[k] : null });
      }
    }
  }
  const mutual = s.mutual.filter(function (m) { return m.indexOf(me) >= 0; }).map(function (m) {
    const ids = m.split("|");
    return person(ids[0] === me ? ids[1] : ids[0]);
  }).filter(function (p) { return !isBlocked(nk, me, p.user_id); });
  return { id: s.id, round: r + 1, rounds: s.rounds, state: finished ? "done" : playing ? "playing" : "between",
    partner: partner !== "" ? person(partner) : { bot: true }, match: match, picks: picks, mutual: mutual };
}

function nsGate(nk: nkruntime.Nakama, me: string): void {
  if (!accountReady(nk, me)) {
    throw socError(socBetaOk(nk, me) ? "Confirm your age and accept the terms first." : "Enter your invite code first (closed beta).", 9);
  }
  socRequireNoBan(nk, me, "matchmaking");
  const block = socMatchmakingBlock(nk, me);
  if (block.blocked) {
    throw socError(block.message, 9);
  }
}

function rpcNsFind(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  nsGate(nk, me);
  const now = Date.now();
  const mine = nsSessionOf(nk, me);
  if (mine !== "") {
    const s = nsAdvance(ctx, nk, mine, now);
    if (s && s.left.indexOf(me) < 0 && !(s.round >= s.rounds - 1 && s.done[s.round])) {
      return JSON.stringify({ session: nsView(ctx, nk, s, me) });
    }
  }
  const want = nsEnvInt(ctx, "NS_PLAYERS", 8, 2, NS_MAX);
  const min = nsEnvInt(ctx, "NS_MIN", 6, 2, want);
  for (let attempt = 0; attempt < 5; attempt++) {
    const got = nsRead(nk, NS_QUEUE);
    const q = got ? got.value : {};
    let waiting: any[] = socIsArray(q.waiting) ? q.waiting : [];
    waiting = waiting.filter(function (w: any) { return now - Number(w.seen) < MM_GONE_MS && w.user !== me; });
    const prev = (socIsArray(q.waiting) ? q.waiting : []).filter(function (w: any) { return w.user === me; })[0];
    waiting.push({ user: me, joined: prev && now - Number(prev.seen) < MM_GONE_MS ? Number(prev.joined) : now, seen: now });
    let session: NsSession | null = null;
    const oldest = Math.min.apply(null, waiting.map(function (w: any) { return Number(w.joined); }));
    if (waiting.length >= want || (waiting.length >= min && now - oldest >= NS_WAIT_MS)) {
      const members = waiting.slice(0, NS_MAX).map(function (w: any) { return String(w.user); });
      const rounds = nsEnvInt(ctx, "NS_ROUNDS", 5, 4, 6);
      session = { id: nk.uuidv4().replace(/-/g, "").substring(0, 16), members: members, rounds: rounds, round: 0, pairs: [],
        tokens: [], done: [], started: [], picks: {}, mutual: [], left: [], server: [] };
      waiting = waiting.slice(NS_MAX);
    }
    q.waiting = waiting;
    if (!nsWrite(nk, NS_QUEUE, q, got ? got.version : "*")) {
      continue;
    }
    if (!session) {
      const w = waiting.filter(function (x: any) { return x.user === me; })[0];
      return JSON.stringify({ queued: true, waited_s: Math.floor((now - Number(w.joined)) / 1000), players: waiting.length, need: min,
        message: "Waiting for the night shift… " + waiting.length + " here" });
    }
    nsStartRound(ctx, nk, session, 0, now);   // no free server yet → the first ns_get starts it
    nk.storageWrite([{ collection: MM, key: "ns_s_" + session.id, userId: SYSTEM_USER, value: session, permissionRead: 0, permissionWrite: 0 }]);
    for (const m of session.members) {
      socWrite(nk, m, "night_shift", { session: session.id });
    }
    socMetric(nk, now, function (v) { v.ns_sessions = Number(v.ns_sessions || 0) + 1; });
    return JSON.stringify({ session: nsView(ctx, nk, session, me) });
  }
  throw socError("Night Shift is busy. Try again in a moment.", 14);
}

function rpcNsGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const id = nsSessionOf(nk, me);
  const s = id !== "" ? nsAdvance(ctx, nk, id, Date.now()) : null;
  return JSON.stringify({ session: s && s.members.indexOf(me) >= 0 ? nsView(ctx, nk, s, me) : null });
}

function rpcNsPick(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload || "{}");
  const round = Math.floor(Number(req.round)) - 1;
  const yes = req.yes === true;
  const id = nsSessionOf(nk, me);
  for (let attempt = 0; attempt < 4; attempt++) {
    const got = id !== "" ? nsRead(nk, "ns_s_" + id) : null;
    if (!got) {
      throw socError("You're not in a Night Shift.", 5);
    }
    const s = got.value as NsSession;
    const pair = s.pairs[round] ? s.pairs[round].filter(function (p) { return p[0] === me || p[1] === me; })[0] : null;
    const other = pair ? (pair[0] === me ? pair[1] : pair[0]) : "";
    if (!s.done[round] || other === "" || isBlocked(nk, me, other)) {
      throw socError("You can pick after a round with a player partner.", 9);
    }
    s.picks[round + "|" + me] = yes;
    const key = me < other ? me + "|" + other : other + "|" + me;
    let theirs = false;
    for (let i = 0; i < s.pairs.length; i++) {   // they picked me in any round we played together
      if (s.picks[i + "|" + other] === true && s.pairs[i].some(function (p) { return (p[0] === me && p[1] === other) || (p[1] === me && p[0] === other); })) {
        theirs = true;
      }
    }
    const newMutual = yes && theirs && s.mutual.indexOf(key) < 0;
    if (newMutual) {
      s.mutual.push(key);
    }
    if (!nsWrite(nk, "ns_s_" + id, s, got.version)) {
      continue;
    }
    if (newMutual) {   // AC2: only now does anyone learn about a pick, and only because it's mutual
      socNotify(nk, me, "night_shift_mutual", other, {});
      socNotify(nk, other, "night_shift_mutual", me, {});
      socMetric(nk, Date.now(), function (v) { v.ns_mutual = Number(v.ns_mutual || 0) + 1; });
    }
    return JSON.stringify({ ok: true, mutual: newMutual || s.mutual.indexOf(key) >= 0 && yes });
  }
  throw socError("Night Shift is busy. Try again in a moment.", 14);
}

function rpcNsLeave(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const got = nsRead(nk, NS_QUEUE);
  if (got && socIsArray(got.value.waiting)) {
    got.value.waiting = got.value.waiting.filter(function (w: any) { return w.user !== me; });
    nsWrite(nk, NS_QUEUE, got.value, got.version);
  }
  const id = nsSessionOf(nk, me);
  if (id !== "") {
    const s = nsRead(nk, "ns_s_" + id);
    if (s && (s.value.left as string[]).indexOf(me) < 0) {
      s.value.left.push(me);
      nsWrite(nk, "ns_s_" + id, s.value, s.version);
    }
    socWrite(nk, me, "night_shift", {});
  }
  return JSON.stringify({ ok: true });
}

// Called by match_result: the round played on this token is over.
function nsOnResult(nk: nkruntime.Nakama, token: string): void {
  if (!/^[A-Za-z0-9]{8,64}$/.test(token)) {
    return;
  }
  const m = nsRead(nk, "ns_m_" + token);
  if (!m) {
    return;
  }
  for (let attempt = 0; attempt < 4; attempt++) {
    const got = nsRead(nk, "ns_s_" + String(m.value.session));
    if (!got) {
      return;
    }
    got.value.done[Number(m.value.round)] = true;
    if (nsWrite(nk, "ns_s_" + String(m.value.session), got.value, got.version)) {
      return;
    }
  }
}
