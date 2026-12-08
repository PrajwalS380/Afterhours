// The 8 PM radio briefing (DR-049 AC5, Lead, D-1083): tonight's facts for the phone's radio card, so the phone can
// build its short, translated lines from templates. Only public facts and the asking player's own:
//   night_briefing {world_id} → {night, prime, narrator: "meera"|"kabir", weather, my_heat, bounties_open,
//                                bounty_on_you, midnight_at}
// The midnight event's type stays secret until 2 minutes before (DR-050); the briefing only says when.
// Weather is seeded per night from the World's seed (the same on every server); scenes may use it later.

const NIGHT_WEATHER: [string, number][] = [["clear", 10], ["humid haze", 25], ["drizzle", 20], ["steady rain", 25],
  ["heavy rain", 15], ["monsoon storm", 5]];

function nightWeather(w: { [key: string]: any }, n: number): string {
  const r = mysRng(mysHash(String(w.seed || 0) + "|weather|" + n))();
  let total = 0;
  NIGHT_WEATHER.forEach(function (x) { total += x[1]; });
  let acc = 0;
  for (let i = 0; i < NIGHT_WEATHER.length; i++) {
    acc += NIGHT_WEATHER[i][1] / total;
    if (r < acc) { return NIGHT_WEATHER[i][0]; }
  }
  return NIGHT_WEATHER[NIGHT_WEATHER.length - 1][0];
}

function rpcNightBriefing(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const now = socNow();
  const n = nightAt(w, now);
  const ch = wldChar(nk, me, worldId);
  const found = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_bounties", userId: SYSTEM_USER }]);
  const items: any[] = found.length > 0 ? (socPlain(found[0].value).items || []) : [];
  const open = items.filter(function (b: any) { return b.status === "open" && Number(b.expires) > now; });
  return JSON.stringify({
    night: n.night, prime: n.prime, narrator: n.night % 2 === 0 ? "meera" : "kabir", weather: nightWeather(w, n.night),
    my_heat: ch ? heatNow(nk, w, ch, now).stars : 0, bounties_open: open.length,
    bounty_on_you: open.some(function (b: any) { return b.target === me; }),
    midnight_at: n.start + Math.floor((n.end - n.start) / 2),
  });
}
