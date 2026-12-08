// Iron Worlds and retired legends as mentors (DR-090, ₹0 code per D-203). Decision D-1015.
//
// Iron Worlds (an admin marks a World with `iron_world_set`):
//   iron_optin {world_id, confirm?}    step 1 (no confirm) → {step: "confirm", warning}; step 2 with confirm: true within
//                                      10 minutes → {ok, eligible_at}   double confirmation, then a 24-hour cool-down
//                                      before the first iron fight (AC1). One Iron character per account (= per House).
//   iron_leave {world_id}              → {ok}   only before the first iron fight (edge case: regret)
//   iron_fight_mark {world_id, match_id, user_ids}  SERVERS ONLY → {iron: [ids]}   marks a fight as iron before it starts;
//                                      only Iron characters past their cool-down are at stake
//   iron_fall {world_id, match_id, user_id}         SERVERS ONLY → {ok}   only in a marked fight, only for a player who
//                                      was at stake (AC2). The character becomes a statue and a dossier chapter
//                                      (the House keeps it); a legacy badge, no power. The player is pointed to
//                                      support first (`support: "unsafe_help"`).
//   iron_restore {world_id, user_id, reason}        (admins, audited): a fall caused by a bug is undone (edge case)
// Retirement (normal Worlds):
//   legacy_retire {world_id, confirm: true} → {ok, undo_until}   (house_retire does the same for House owners)
//   legacy_unretire {world_id}         → {ok}   within 7 days, once per character (AC3)
//   legacy_mentors {world_id}          → {mentors: [{mentor, name, life, lines, contract}]}   retired characters, 7 days
//                                      after retiring, as NPC mentors. Lines and contracts are our templates only (AC4)
//   legacy_statues {world_id}          → {statues: [{name, kind, at}]}
// Banned players' statues and mentors are not shown (AC5); deleted players vanish too. Names are read live.
// Storage: legacy/<user>/<world>_retired {current, undone: [charIds]}, legacy/<user>/<world>_fallen {items},
// world_state/<world>_legacy {statues, mentors}, world_state/<world>_ironfight_<match> (create-only).

const LEGACY = "legacy";
const LEGACY_UNDO_MS = 7 * SOC_DAY_MS;
const IRON_CONFIRM_MS = 10 * 60000;
const IRON_COOLDOWN_MS = 24 * 3600000;
const IRON_WARNING = "iron_warning_v1";            // the client shows our fixed warning text for this id
// AC4: mentor lines are ours. Ids for the client's translated text; English here for logs and tests.
const MENTOR_LINES: { [life: string]: string[] } = {
  default: ["mentor_default_1: Keep your crew close and your exits closer.", "mentor_default_2: The city remembers who pays their debts."],
  crew_shooter: ["mentor_shooter_1: Check your corners twice.", "mentor_shooter_2: Reload behind cover, never in the open."],
  police: ["mentor_police_1: A clean arrest beats a loud one.", "mentor_police_2: Write it down. Courts love notes."],
  reporter: ["mentor_reporter_1: Two sources, always.", "mentor_reporter_2: The best stories start at the night market."],
  racer: ["mentor_racer_1: Brake before the corner, not in it.", "mentor_racer_2: Learn the docks road at night."],
  fighter: ["mentor_fighter_1: Breathe out when you strike.", "mentor_fighter_2: Footwork wins more than fists."],
  hacker: ["mentor_hacker_1: Every lock has a log.", "mentor_hacker_2: Patience opens more doors than speed."],
  medic: ["mentor_medic_1: Stop the bleeding, then think.", "mentor_medic_2: Carry one more bandage than you need."],
  driver: ["mentor_driver_1: The quiet route is the fast route.", "mentor_driver_2: Keep the engine warm."],
  detective: ["mentor_detective_1: Timelines never lie.", "mentor_detective_2: Ask who gains, then ask again."],
  guide: ["mentor_guide_1: New faces need a friendly one.", "mentor_guide_2: Show them the lamps on the old port."],
};
const MENTOR_CONTRACTS: { [life: string]: string } = {
  default: "contract_errand", crew_shooter: "contract_escort", police: "contract_patrol", reporter: "contract_tip",
  racer: "contract_delivery", fighter: "contract_bout", hacker: "contract_terminal", medic: "contract_supplies",
  driver: "contract_pickup", detective: "contract_case", guide: "contract_newcomer",
};

function legacyWorldRead(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_legacy", userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  return { statues: socIsArray(v.statues) ? v.statues : [], mentors: socIsArray(v.mentors) ? v.mentors : [] };
}

function legacyWorldEdit(worldId: string, edit: (v: { [key: string]: any }) => void): SocEdit {
  return { collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_legacy", edit: function (v) {
    v.statues = socIsArray(v.statues) ? v.statues : []; v.mentors = socIsArray(v.mentors) ? v.mentors : [];
    edit(v);
    v.statues = v.statues.slice(-500); v.mentors = v.mentors.slice(-500);
  } };
}

function legacyTopLife(ch: { [key: string]: any }): string {
  const xp = (ch.lives || {}).xp || {};
  return Object.keys(xp).sort(function (a, b) { return Number(xp[b]) - Number(xp[a]) || (a < b ? -1 : 1); })[0] || "";
}

function legacyShown(nk: nkruntime.Nakama, me: string, owner: string): string | null {
  if (hasBan(nk, owner, "all") || isBlocked(nk, me, owner)) { return null; }   // AC5
  const name = socRead(nk, owner, "profile").username;
  return name ? String(name) : null;
}

function rpcIronWorldSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  socUpdate(nk, [{ collection: WORLDS, userId: SYSTEM_USER, key: worldId, edit: function (v) { v.iron = req.on === true; } }]);
  socAudit(nk, admin, "iron_world_set", { world: worldId, on: req.on === true });
  return JSON.stringify({ ok: true });
}

function rpcIronOptin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  const ch = w ? wldChar(nk, me, worldId) : null;
  if (!w || w.iron !== true || !ch) {
    throw socError("This isn't an Iron World.", 9);
  }
  if (ch.iron) {
    return JSON.stringify({ ok: true, already: true, eligible_at: ch.iron.eligibleAt });
  }
  if (houseCharacters(nk, me).some(function (c) { return c.iron && c.worldId !== worldId; })) {
    throw socError("You already have an Iron character.", 6);
  }
  const now = socNow();
  if (req.confirm !== true) {
    socUpdate(nk, [{ userId: me, key: "iron_pending", edit: function (v) { v.world = worldId; v.at = now; } }]);
    return JSON.stringify({ step: "confirm", warning: IRON_WARNING });
  }
  const p = socRead(nk, me, "iron_pending");
  if (p.world !== worldId || !(now - Number(p.at) <= IRON_CONFIRM_MS)) {
    throw socError("Read the warning and confirm again.", 9);
  }
  const eligibleAt = now + IRON_COOLDOWN_MS;
  socCharEdit(nk, me, worldId, function (v) { v.iron = { since: now, eligibleAt: eligibleAt, fought: false }; });
  socUpdate(nk, [{ userId: me, key: "iron_pending", edit: function (v) { v.world = ""; v.at = 0; } }]);
  logger.info("iron opt-in");                      // telemetry: participation, no ids
  return JSON.stringify({ ok: true, eligible_at: eligibleAt });
}

function rpcIronLeave(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const ch = wldChar(nk, me, worldId);
  if (!ch || !ch.iron) {
    throw socError("Bad request.", 3);
  }
  if (ch.iron.fought === true) {
    throw socError("You can't leave Iron after your first iron fight.", 9);
  }
  socCharEdit(nk, me, worldId, function (v) { delete v.iron; });
  return JSON.stringify({ ok: true });
}

function ironFightKey(worldId: string, matchId: string): string {
  return worldId + "_ironfight_" + matchId;
}

function rpcIronFightMark(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const matchId = String(req.match_id || "");
  const w = wldRecord(nk, worldId);
  const users: string[] = socIsArray(req.user_ids) ? req.user_ids.slice(0, 64).map(String) : [];
  if (!w || w.iron !== true || !/^[A-Za-z0-9_.-]{1,80}$/.test(matchId) || users.some(function (u) { return !SOC_UUID.test(u); })) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  const iron = users.filter(function (u) {
    const ch = wldChar(nk, u, worldId);
    return !!ch && !!ch.iron && Number(ch.iron.eligibleAt) <= now;   // AC1: the cool-down has passed
  });
  try {
    nk.storageWrite([{ collection: WORLD_STATE, key: ironFightKey(worldId, matchId), userId: SYSTEM_USER, version: "*",
      permissionRead: 0, permissionWrite: 0, value: { players: iron, at: now } }]);
  } catch (e) {
    throw socError("Bad request.", 3);             // a fight is marked once
  }
  iron.forEach(function (u) { socCharEdit(nk, u, worldId, function (v) { if (v.iron) { v.iron.fought = true; } }); });
  return JSON.stringify({ iron: iron });
}

function rpcIronFall(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const matchId = String(req.match_id || "");
  const user = String(req.user_id || "");
  const mark = /^[A-Za-z0-9_.-]{1,80}$/.test(matchId) && wldIdOk(worldId)
    ? nk.storageRead([{ collection: WORLD_STATE, key: ironFightKey(worldId, matchId), userId: SYSTEM_USER }]) : [];
  const ch = SOC_UUID.test(user) ? wldChar(nk, user, worldId) : null;
  // AC2: only a marked iron fight, and only a player who was at stake in it.
  if (mark.length === 0 || (socPlain(mark[0].value).players || []).indexOf(user) < 0 || !ch || !ch.iron) {
    throw socError("Only marked iron fights can end a character.", 9);
  }
  const now = socNow();
  const h = socRead(nk, user, "house");
  const edits: SocEdit[] = [
    { collection: LEGACY, userId: user, key: worldId + "_fallen", edit: function (v) {
      v.items = socIsArray(v.items) ? v.items : [];
      if (!v.items.some(function (x: any) { return x.char.charId === ch.charId && !x.restored; })) {
        v.items = v.items.concat([{ char: ch, at: now, match: matchId }]).slice(-10);
      }
    } },
    legacyWorldEdit(worldId, function (v) {
      if (!v.statues.some(function (s: any) { return s.charId === ch.charId; })) {
        v.statues.push({ user: user, charId: ch.charId, kind: "iron", at: now, life: legacyTopLife(ch) });
      }
    }),
    { userId: user, key: "badges_legacy", edit: function (v) { v.iron_legend = Number(v.iron_legend || 0) + (v.last === ch.charId ? 0 : 1); v.last = ch.charId; } },
  ];
  if (h.name) {                                    // the dossier chapter: the House keeps the story
    edits.push({ userId: user, key: "house", edit: function (v) {
      v.retired = v.retired || {};
      const r = v.retired[worldId] = v.retired[worldId] || { past: [] };
      if (!r.past.some(function (p: any) { return p.charId === ch.charId; })) {
        r.past = r.past.concat([{ charId: ch.charId, created: ch.created, retired: now, fell: true, xp: (ch.lives || {}).xp || {},
          reputation: Number(ch.reputation || 0), contacts: [], topLife: legacyTopLife(ch) }]).slice(-10);
      }
    } });
  }
  socUpdate(nk, edits);
  nk.storageDelete([{ collection: WORLD_CHARS, key: worldId, userId: user }]);
  logger.info("iron fall");                        // telemetry: falls, no ids
  return JSON.stringify({ ok: true, support: "unsafe_help" });
}

function rpcIronRestore(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = String(req.user_id || "");
  const reason = String(req.reason || "").trim().substring(0, 200);
  if (!SOC_UUID.test(user) || !wldIdOk(worldId) || reason === "") {
    throw socError("Bad request.", 3);
  }
  const got = nk.storageRead([{ collection: LEGACY, key: worldId + "_fallen", userId: user }]);
  const items: any[] = got.length > 0 ? socPlain(got[0].value).items || [] : [];
  const last = items.filter(function (x) { return !x.restored; }).pop();
  if (!last) {
    throw socError("Bad request.", 3);
  }
  try {
    nk.storageWrite([{ collection: WORLD_CHARS, key: worldId, userId: user, value: last.char, version: "*", permissionRead: 0, permissionWrite: 0 }]);
  } catch (e) {
    throw socError("You already have a character in this World.", 6);
  }
  socUpdate(nk, [
    { collection: LEGACY, userId: user, key: worldId + "_fallen", edit: function (v) {
      (v.items || []).forEach(function (x: any) { if (x.char.charId === last.char.charId) { x.restored = socNow(); } });
    } },
    legacyWorldEdit(worldId, function (v) { v.statues = v.statues.filter(function (s: any) { return s.charId !== last.char.charId; }); }),
    { userId: user, key: "house", edit: function (v) {
      if (v.retired && v.retired[worldId]) {
        v.retired[worldId].past = (v.retired[worldId].past || []).filter(function (p: any) { return p.charId !== last.char.charId; });
      }
    } },
  ]);
  socAudit(nk, admin, "iron_restore", { world: worldId, user: user, match: last.match, reason: reason });
  return JSON.stringify({ ok: true });
}

// Retirement core: keep the character for the undo, list the mentor, then the character leaves the World.
function legacyRetireCore(nk: nkruntime.Nakama, me: string, worldId: string, ch: { [key: string]: any }): number {
  const now = socNow();
  socUpdate(nk, [
    { collection: LEGACY, userId: me, key: worldId + "_retired", edit: function (v) {
      if (!v.current || v.current.char.charId !== ch.charId) { v.current = { char: ch, at: now }; }
      v.undone = socIsArray(v.undone) ? v.undone : [];
    } },
    legacyWorldEdit(worldId, function (v) {
      if (!v.mentors.some(function (m: any) { return m.charId === ch.charId; })) {
        v.mentors.push({ user: me, charId: ch.charId, life: legacyTopLife(ch), from: now + LEGACY_UNDO_MS });
      }
    }),
  ]);
  nk.storageDelete([{ collection: WORLD_CHARS, key: worldId, userId: me }]);
  return now + LEGACY_UNDO_MS;
}

function rpcLegacyRetire(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const ch = wldChar(nk, me, worldId);
  if (!ch) {
    throw socError("You don't have a character in this World.", 5);
  }
  if (ch.iron) {
    throw socError("Iron characters can't retire. Leave Iron first if you haven't fought yet.", 9);
  }
  if (req.confirm !== true) {
    throw socError("Retiring is for good. Confirm to continue.", 3);
  }
  if (socRead(nk, me, "house").name) {
    return rpcHouseRetire(ctx, logger, nk, payload);   // the House also keeps the story
  }
  const until = legacyRetireCore(nk, me, worldId, ch);
  logger.info("legacy retire");                    // telemetry: retirements, no ids
  return JSON.stringify({ ok: true, undo_until: until });
}

function rpcLegacyUnretire(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const worldId = String(parseJson(payload).world_id || "");
  const got = wldIdOk(worldId) ? nk.storageRead([{ collection: LEGACY, key: worldId + "_retired", userId: me }]) : [];
  const r = got.length > 0 ? socPlain(got[0].value) : {};
  const cur = r.current;
  if (!cur || socNow() - Number(cur.at) > LEGACY_UNDO_MS) {
    throw socError("There's no retirement to undo.", 9);
  }
  if ((r.undone || []).indexOf(cur.char.charId) >= 0) {
    throw socError("You've already undone a retirement for this character.", 9);
  }
  try {
    nk.storageWrite([{ collection: WORLD_CHARS, key: worldId, userId: me, value: cur.char, version: "*", permissionRead: 0, permissionWrite: 0 }]);
  } catch (e) {
    throw socError("You already have a character in this World.", 6);   // e.g. an apprentice took the place
  }
  socUpdate(nk, [
    { collection: LEGACY, userId: me, key: worldId + "_retired", edit: function (v) {
      v.undone = (socIsArray(v.undone) ? v.undone : []).concat([cur.char.charId]).slice(-50);
      v.current = null;
    } },
    legacyWorldEdit(worldId, function (v) { v.mentors = v.mentors.filter(function (m: any) { return m.charId !== cur.char.charId; }); }),
    { userId: me, key: "house", edit: function (v) {
      if (v.retired && v.retired[worldId]) {
        v.retired[worldId].past = (v.retired[worldId].past || []).filter(function (p: any) { return p.charId !== cur.char.charId; });
      }
    } },
  ]);
  logger.info("legacy unretire");                  // telemetry: undo rate, no ids
  return JSON.stringify({ ok: true });
}

function rpcLegacyMentors(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const now = socNow();
  const out: any[] = [];
  legacyWorldRead(nk, worldId).mentors.forEach(function (m: any) {
    const name = Number(m.from) <= now ? legacyShown(nk, me, String(m.user)) : null;
    if (name === null) { return; }
    const life = MENTOR_LINES[m.life] ? String(m.life) : "default";
    out.push({ mentor: String(mysHash(worldId + "|" + m.charId)), name: name, life: m.life || "",
      lines: MENTOR_LINES[life].map(function (l) { return { id: l.split(":")[0], text: l.substring(l.indexOf(":") + 2) }; }),
      contract: MENTOR_CONTRACTS[life] || MENTOR_CONTRACTS.default });
  });
  return JSON.stringify({ mentors: out });
}

function rpcLegacyStatues(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const out: any[] = [];
  legacyWorldRead(nk, worldId).statues.forEach(function (s: any) {
    const name = legacyShown(nk, me, String(s.user));
    if (name !== null) { out.push({ name: name, kind: s.kind, at: s.at, life: s.life || "" }); }
  });
  return JSON.stringify({ statues: out });
}

// Account deletion: the player's legacy records go; World lists drop them at read time (no profile).
function socLegacyForget(nk: nkruntime.Nakama, userId: string): void {
  try {
    const listed = nk.storageList(userId, LEGACY, 100, undefined as any);
    const drop = ((listed && listed.objects) || []).map(function (o) { return { collection: LEGACY, key: o.key, userId: userId }; });
    if (drop.length > 0) {
      nk.storageDelete(drop);
    }
  } catch (e) {
    // best effort; Nakama also removes a deleted user's storage
  }
}
