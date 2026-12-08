// Fight nights (DR-019 part 3, Lead, D-1116): the basement under the fish market on a game server, paid by the city.
//   fight_night_play {world_id} → {match: {host, port, token, cert, ticket, mode: "fight_club"}} | {queued: true, message}
//       Any World character who isn't in jail may go down the stairs. The World's open night (a booked server still
//       gathering, under 16 fighters, booked less than FC_GATHER_MS ago) takes you; otherwise a free server is booked
//       for a new night. Asking again while it runs gives the same night (a reconnect). The phone polls every ~2 s.
//   fight_night_who {token, tickets} SERVERS ONLY → {fighters: [{user, rating} | {}]}   each ticket's fighter and fight
//       rating (seeding), {} for a ticket that isn't for this night. A night's server takes nobody else.
//   fight_profile {world_id} → {rating, titles, nights, bouts, wins}
//   fightOnResult(nk, req): from match_result (mode "fight_club"), the game server's signed report. For each person
//       booked for that night: the purse share (a capped economy source, "fight_purse"), fighter-life XP (fight_fought,
//       fight_won), Heat (+2 a bout, +10 for a foul), titles and the fight rating. Once per night (ref).
// The purse is worked out HERE, never by the game server (D-1115 table): 8 → 2,000, 16 → 4,000, times the share of real
// fighters in the bracket (at least 25 %), so a night against bots pays little (anti-farming). 50 % to the champion,
// 25 % to the runner-up, 12.5 % to each losing semi-finalist; a fighter thrown out for a foul gets nothing. The rating
// moves only on bouts between two people (16 up a win, 12 down a loss; −25 for a foul), between 600 and 3,000.
// No betting of any kind (D-93): nothing here takes money from players.

const FC_GATHER_MS = 3 * 60 * 1000;          // a night takes newcomers for this long after it was booked
const FC_NIGHT_MS = 45 * 60 * 1000;          // a booked night older than this is over (a reconnect gets a new one)
const FC_MAX = 16;
const FC_PURSE: { [size: string]: number } = { "8": 2000, "16": 4000 };
const FC_SHARE: { [placing: string]: number } = { "1": 0.5, "2": 0.25, "3": 0.125 };
const FC_TITLES = ["Iron Jaw", "Basement Champion", "Quick Hands"];
const FC_HEAT_BOUT = 2;
const FC_HEAT_FOUL = 10;
const FC_RATING_START = 1000;

function fightMatchInfo(ctx: nkruntime.Context, nk: nkruntime.Nakama, me: string, gs: any): any {
  return { host: gs.host, port: gs.port, token: gs.token, cert: gs.cert || "", ticket: matchTicket(ctx, nk, me, String(gs.token)),
    mode: "fight_club" };
}

function fightBooking(nk: nkruntime.Nakama, token: string): any {
  if (!/^[A-Za-z0-9]{8,64}$/.test(token)) {
    return null;
  }
  const got = nk.storageRead([{ collection: MM, key: "fc_m_" + token, userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function fightAdd(nk: nkruntime.Nakama, token: string, me: string): boolean {
  let ok = false;
  socUpdate(nk, [{ collection: MM, userId: SYSTEM_USER, key: "fc_m_" + token, edit: function (v) {
    const users: string[] = socIsArray(v.users) ? v.users : [];
    ok = users.indexOf(me) >= 0 || users.length < FC_MAX;
    if (ok && users.indexOf(me) < 0) {
      v.users = users.concat([me]);
    }
  } }]);
  return ok;
}

function rpcFightNightPlay(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const ch = wldChar(nk, me, worldId);
  if (!ch) {
    throw socError("You don't have a character in this World.", 5);
  }
  const now = socNow();
  if (ch.jail && now < Number(ch.jail.until)) {
    throw socError("You're in jail.", 9);
  }
  const servers = mmServers(nk, now);
  const mineKey = "fc_p_" + worldId + "_" + me;   // the night this person last went down to (reconnects)
  const last = nk.storageRead([{ collection: MM, key: mineKey, userId: SYSTEM_USER }]);
  const prev = last.length > 0 ? socPlain(last[0].value) : null;
  if (prev && now - Number(prev.at) < FC_NIGHT_MS) {
    for (const gs of servers) {
      if (gs.token === prev.token && gs.state !== "ended") {
        return JSON.stringify({ match: fightMatchInfo(ctx, nk, me, gs) });
      }
    }
  }
  const remember = function (token: string, at: number): void {
    nk.storageWrite([{ collection: MM, key: mineKey, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
      value: { token: token, at: at } }]);
  };
  const key = "fc_w_" + worldId;
  const got = nk.storageRead([{ collection: MM, key: key, userId: SYSTEM_USER }]);
  const open = got.length > 0 ? socPlain(got[0].value) : null;
  if (open) {
    const b = fightBooking(nk, String(open.token));
    for (const gs of servers) {
      if (gs.token !== open.token || !b) {
        continue;
      }
      const mine = socIsArray(b.users) && b.users.indexOf(me) >= 0;
      if (mine && now - Number(open.at) < FC_NIGHT_MS) {
        remember(String(open.token), Number(open.at));
        return JSON.stringify({ match: fightMatchInfo(ctx, nk, me, gs) });   // already in tonight's bracket (a reconnect)
      }
      if (gs.state !== "in_match" && gs.state !== "ended" && now - Number(open.at) < FC_GATHER_MS && fightAdd(nk, String(open.token), me)) {
        remember(String(open.token), Number(open.at));
        return JSON.stringify({ match: fightMatchInfo(ctx, nk, me, gs) });
      }
    }
    if (now - Number(open.at) < 20000 && !servers.some(function (gs) { return gs.token === open.token; })) {
      return JSON.stringify({ queued: true, message: "The venue is opening. One moment…" });
    }
  }
  for (const gs of servers) {
    if (gs.token || gs.state !== "idle") {
      continue;
    }
    const token = nk.uuidv4().replace(/-/g, "");
    try {   // one open night per World: whoever writes it first wins
      nk.storageWrite([{ collection: MM, key: key, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
        value: { token: token, at: now }, version: got.length > 0 ? got[0].version : "*" }]);
    } catch (e) {
      return JSON.stringify({ queued: true, message: "Finding the venue…" });
    }
    gs.token = token;
    gs.seed = Math.floor(Math.random() * 1000000) + 1;
    gs.assigned = now;
    gs.humansExpected = FC_MAX;
    gs.reserved = 1;
    gs.mode = "fight_club";
    gs.lobby = "";
    gs.caseId = "";
    gs.room = false;
    gs.ranked = false;
    gs.bots = true;
    if (!writeServerIf(nk, gs, gs._v || "*")) {
      nk.storageDelete([{ collection: MM, key: key, userId: SYSTEM_USER }]);
      return JSON.stringify({ queued: true, message: "Finding the venue…" });
    }
    nk.storageWrite([{ collection: MM, key: "fc_m_" + token, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
      value: { world: worldId, at: now, users: [me] } }]);
    remember(token, now);
    return JSON.stringify({ match: fightMatchInfo(ctx, nk, me, gs) });
  }
  return JSON.stringify({ queued: true, message: "Every venue is busy right now. Trying again…" });
}

function fightOf(ch: any): { [key: string]: any } {
  const f = ch && ch.fight && typeof ch.fight === "object" ? ch.fight : {};
  return { rating: Number(f.rating || FC_RATING_START), titles: socIsArray(f.titles) ? f.titles.slice(0, 12) : [],
    nights: Number(f.nights || 0), bouts: Number(f.bouts || 0), wins: Number(f.wins || 0) };
}

function rpcFightNightWho(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const p = parseJson(payload);
  const token = String(p.token || "");
  const b = fightBooking(nk, token);
  if (!b) {
    throw socError("No such fight night.", 5);
  }
  const booked: string[] = socIsArray(b.users) ? b.users : [];
  const raw: any[] = socIsArray(p.tickets) ? p.tickets.slice(0, 40) : [];
  return JSON.stringify({ fighters: raw.map(function (t) {
    const user = matchTicketUser(ctx, nk, String(t || "").substring(0, 200), token);
    if (user === "" || booked.indexOf(user) < 0) {
      return {};
    }
    return { user: user, rating: fightOf(wldChar(nk, user, String(b.world))).rating };
  }) });
}

function rpcFightProfile(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  return JSON.stringify(fightOf(wldChar(nk, me, worldId)));
}

// One person's line from the report, checked; null when it can't be true.
function fightLine(raw: any): { [key: string]: any } | null {
  const f = raw && typeof raw === "object" ? raw : null;
  if (!f) {
    return null;
  }
  const n = function (x: any, max: number): number { const v = Math.floor(Number(x)); return v >= 0 && v <= max ? v : -1; };
  const line = { placing: n(f.placing, 9), fought: n(f.fought, 4), won: n(f.won, 4), kos: n(f.kos, 4), fouls: n(f.fouls, 1),
    wonH: n(f.won_h, 4), lostH: n(f.lost_h, 4), left: f.left === true,
    titles: (socIsArray(f.titles) ? f.titles : []).map(function (t: any) { return String(t); }).filter(function (t: string) { return FC_TITLES.indexOf(t) >= 0; }) };
  if ([1, 2, 3, 5, 9].indexOf(line.placing) < 0 || line.fought < 0 || line.won < 0 || line.won > line.fought || line.kos < 0 ||
      line.kos > line.won || line.fouls < 0 || line.wonH < 0 || line.lostH < 0 || line.wonH + line.lostH > line.fought ||
      line.wonH > line.won || (line.placing === 1 && line.fouls > 0)) {
    return null;
  }
  return line;
}

function fightOnResult(nk: nkruntime.Nakama, req: { [key: string]: any }): void {
  if (String(req.mode || "") !== "fight_club") {
    return;
  }
  const token = String(req.token || "");
  const b = fightBooking(nk, token);
  if (!b) {
    return;
  }
  nk.storageDelete([{ collection: MM, key: "fc_m_" + token, userId: SYSTEM_USER }]);
  const worldId = String(b.world);
  const w = wldRecord(nk, worldId);
  if (!w) {
    return;
  }
  const booked: string[] = socIsArray(b.users) ? b.users : [];
  const info = req.fight_club && typeof req.fight_club === "object" ? req.fight_club : {};
  const size = Number(info.size) === 16 ? 16 : 8;
  const lines: { user: string; line: any }[] = [];
  (socIsArray(req.players) ? req.players : []).forEach(function (p: any) {
    const line = p && booked.indexOf(String(p.user_id)) >= 0 ? fightLine(p.fight) : null;
    if (line && !lines.some(function (l) { return l.user === String(p.user_id); })) {
      lines.push({ user: String(p.user_id), line: line });
    }
  });
  if (lines.filter(function (l) { return l.line.placing === 1; }).length > 1 || lines.length > size) {
    return;   // two champions, or more people than places: not a real bracket
  }
  const purse = Math.floor(FC_PURSE[String(size)] * Math.max(0.25, Math.min(1, lines.length / size)));
  const ref = "fc-" + token.substring(0, 40);
  const now = socNow();
  const cat = lifeCatalogue(nk);
  lines.forEach(function (l) {
    const f = l.line;
    if (!wldChar(nk, l.user, worldId)) {
      return;
    }
    let fresh = false;
    socCharEdit(nk, l.user, worldId, function (v) {
      const cur = fightOf(v);
      const refs: string[] = v.fight && socIsArray(v.fight.refs) ? v.fight.refs : [];
      fresh = refs.indexOf(ref) < 0;
      if (!fresh) {
        return;
      }
      const titles = cur.titles.slice();
      f.titles.forEach(function (t: string) { if (titles.indexOf(t) < 0) { titles.push(t); } });
      const delta = 16 * f.wonH - 12 * f.lostH - (f.fouls > 0 ? 25 : 0);
      v.fight = { rating: Math.max(600, Math.min(3000, cur.rating + delta)), titles: titles.slice(-12), nights: cur.nights + 1,
        bouts: cur.bouts + f.fought, wins: cur.wins + f.won, refs: refs.concat([ref]).slice(-50) };
      if (f.fought > 0) {
        lifeXpInEdit(v, cat, "fighter", "fight_fought", f.fought, ref + ":f", now);
      }
      if (f.won > 0) {
        lifeXpInEdit(v, cat, "fighter", "fight_won", f.won, ref + ":w", now);
      }
      const heat = FC_HEAT_BOUT * f.fought + FC_HEAT_FOUL * f.fouls;
      if (heat > 0) {
        heatApply(nk, w, v, heat, f.fouls > 0 ? "fight_foul" : "fight_club", now, true);   // AC7: fight clubs are illegal
      }
    });
    const share = f.fouls > 0 ? 0 : Number(FC_SHARE[String(f.placing)] || 0);
    if (fresh && share > 0) {
      wldEarn(nk, l.user, worldId, Math.floor(purse * share), "fight_purse", ref);
    }
  });
}
