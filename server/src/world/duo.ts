// Duo missions for partners (DR-076 part 3, Lead, D-1134). Partner-only modes played by the two partners together;
// the game server reports the result, the city pays both and keeps the pair's record and duo titles (AC6).
//   duo_report (servers only) {world_id, mode: last_stand, users: [a, b], result: won|lost, waves, match_id}
//                                     → {paid: {user: amount}, titles: [...new]}; both must be live partners with
//                                     characters in the World; a match id counts once
//   duo_record {world_id}             partners → {modes: {last_stand: {plays, wins, best}}, titles: [...]}
// Pay: 400 a wave held, at most 1,600 each, from the "job" source (daily cap and economy dials apply). A loss still
// pays the waves held (action, not idling). Titles: 3 wins "Back to Back"; 10 wins "Last Ones Standing"; a perfect
// stand (all waves) "Not Today". Titles belong to the pair and show only to the two of them unless they go public.

const DUO_MODES: { [mode: string]: { waves: number } } = { last_stand: { waves: 4 } };
const DUO_PAY_WAVE = 400;
const DUO_TITLES: { id: string; name: string; test: (r: any) => boolean }[] = [
  { id: "back_to_back", name: "Back to Back", test: function (r) { return Number(r.wins || 0) >= 3; } },
  { id: "last_ones", name: "Last Ones Standing", test: function (r) { return Number(r.wins || 0) >= 10; } },
  { id: "not_today", name: "Not Today", test: function (r) { return Number(r.perfect || 0) >= 1; } },
];

function duoKey(worldId: string, pairKey: string): string {
  return worldId + "_duo_" + pairKey;
}

function rpcDuoReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const mode = String(req.mode || "");
  const users: string[] = socIsArray(req.users) ? req.users.map(function (u: any) { return String(u); }) : [];
  const result = String(req.result || "");
  const matchId = String(req.match_id || "");
  if (!wldRecord(nk, worldId) || !DUO_MODES[mode] || users.length !== 2 || users[0] === users[1] || (result !== "won" && result !== "lost")
    || !/^[A-Za-z0-9:_-]{1,80}$/.test(matchId)) {
    throw socError("Bad request.", 3);
  }
  const p = socPartnerOf(nk, users[0]);
  if (!p || socPartnerOther(p, users[0]) !== users[1] || !users.every(function (u) { return !!wldChar(nk, u, worldId); })) {
    throw socError("Duo missions are for partners.", 9);
  }
  const waves = Math.max(0, Math.min(DUO_MODES[mode].waves, Math.floor(Number(req.waves) || 0)));
  const key = duoKey(worldId, socPartnerKeyOf(nk, users[0]));
  let fresh = false;
  let earned: string[] = [];
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: key, edit: function (v) {
    fresh = false;
    earned = [];
    v.matches = socIsArray(v.matches) ? v.matches : [];
    if (v.matches.indexOf(matchId) >= 0) { return; }   // once per match
    fresh = true;
    v.matches = v.matches.concat([matchId]).slice(-50);
    v.modes = v.modes || {};
    const r = v.modes[mode] || { plays: 0, wins: 0, best: 0, perfect: 0 };
    r.plays += 1;
    if (result === "won") { r.wins += 1; }
    if (result === "won" && waves >= DUO_MODES[mode].waves) { r.perfect = Number(r.perfect || 0) + 1; }
    r.best = Math.max(Number(r.best || 0), waves);
    v.modes[mode] = r;
    v.titles = socIsArray(v.titles) ? v.titles : [];
    DUO_TITLES.forEach(function (t) {
      if (v.titles.indexOf(t.id) < 0 && t.test(r)) { v.titles.push(t.id); earned.push(t.name); }
    });
  } }]);
  if (!fresh) {
    throw socError("Already counted.", 6);
  }
  const paid: { [u: string]: number } = {};
  const pay = Math.min(DUO_MODES[mode].waves, waves) * DUO_PAY_WAVE;
  users.forEach(function (u) { paid[u] = pay > 0 ? wldEarn(nk, u, worldId, pay, "job", "duo:" + matchId) : 0; });
  if (earned.length > 0) {
    wldAppend(nk, worldId, [{ type: "duo_title", at: socNow(), by: "duo", visibility: "private", actors: users, data: { titles: earned } }]);
  }
  return JSON.stringify({ paid: paid, titles: earned });
}

function rpcDuoRecord(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = shCtx(ctx, nk, payload);
  const got = nk.storageRead([{ collection: WORLD_STATE, key: duoKey(s.worldId, s.key), userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  const titles: string[] = socIsArray(v.titles) ? v.titles : [];
  return JSON.stringify({
    modes: v.modes || {},
    titles: DUO_TITLES.filter(function (t) { return titles.indexOf(t.id) >= 0; }).map(function (t) { return t.name; }),
  });
}
