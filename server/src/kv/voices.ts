// Voices of a shared night (LB-6, S-27): silent for good, and reporting a voice with what was heard of it.
//
//   kv_voice_lists {token, ticket, others: [ticket]} → {mine: [i], theirs: [i]}   game servers only. mine: whom this player
//        doesn't hear; theirs: who doesn't hear this player. A block counts both ways, and nobody is told that it is one.
//   kv_voice_hush {token, by, of, on} → {ok}         game servers only. The same list as mute_player.
//   kv_voice_report {token, by, of, part, parts, data} → {ok}   game servers only. The report goes into the moderators'
//        queue as every other one (same limits), the sound lies beside it in parts.
//   kv_voice_evidence {report_id} → {seconds, parts: [base64]}   moderators only; each listening is written down.
//
// Everybody is named by their signed ticket, so a game server can't speak for somebody who wasn't there, and a phone never
// learns anybody's account. `data`: [u32 ms][u16 size][voice packet] … (game/audio/voice_codec.gd); server/tools/voice_listen.js
// makes a sound file of it. Kept 30 days once the report is decided, 180 at the most (D-109).
// Storage (server only): voice_evidence/<system>/<report id>_<part> = {report, part, data, at}

const KV_VOICES = "voice_evidence";
const KV_VOICE_PART = 125000;                 // letters of one part
const KV_VOICE_PARTS = 8;                     // 60 s are 4 at the most
const KV_VOICE_KEEP_MS = 180 * 86400000;
const KV_VOICE_DECIDED_MS = 30 * 86400000;

function kvVoiceWho(ctx: nkruntime.Context, nk: nkruntime.Nakama, p: { [key: string]: any }): { by: string; of: string } {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const token = String(p.token || "").substring(0, 200);
  const one = function (t: any): string { return token === "" ? "" : matchTicketUser(ctx, nk, String(t || "").substring(0, 200), token); };
  const out = { by: one(p.by), of: one(p.of) };
  if (out.by === "" || out.of === "" || out.by === out.of) {
    throw socError("Not a player in this match.", 3);
  }
  return out;
}

function rpcKvVoiceLists(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const p = parseJson(payload || "{}");
  const token = String(p.token || "").substring(0, 200);
  const one = function (t: any): string { return token === "" ? "" : matchTicketUser(ctx, nk, String(t || "").substring(0, 200), token); };
  const me = one(p.ticket);
  const others = (socIsArray(p.others) ? p.others : []).slice(0, 80).map(one);
  if (me === "") {
    return JSON.stringify({ mine: [], theirs: [] });
  }
  const keys: nkruntime.StorageReadRequest[] = [];
  const asked: { [user: string]: boolean } = {};
  for (const u of [me].concat(others)) {
    if (u !== "" && !asked[u]) {
      asked[u] = true;
      for (const k of ["mutes", "blocks"]) { keys.push({ collection: SAFETY, key: k, userId: u }); }
    }
  }
  const lists: { [id: string]: string[] } = {};
  for (const o of nk.storageRead(keys)) {
    const ids = socPlain(o.value).ids;
    lists[o.userId + o.key] = socIsArray(ids) ? ids : [];
  }
  const on = function (by: string, key: string, of: string): boolean { return (lists[by + key] || []).indexOf(of) >= 0; };
  const mine: number[] = [];
  const theirs: number[] = [];
  others.forEach(function (o: string, i: number) {
    if (o === "" || o === me) { return; }
    const apart = on(me, "blocks", o) || on(o, "blocks", me);
    if (apart || on(me, "mutes", o)) { mine.push(i); }
    if (apart || on(o, "mutes", me)) { theirs.push(i); }
  });
  return JSON.stringify({ mine: mine, theirs: theirs });
}

function rpcKvVoiceHush(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const p = parseJson(payload || "{}");
  const who = kvVoiceWho(ctx, nk, p);
  editList(nk, who.by, "mutes", who.of, p.on === true);
  return JSON.stringify({ ok: true });
}

function rpcKvVoiceReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const p = parseJson(payload || "{}");
  const who = kvVoiceWho(ctx, nk, p);
  const parts = Math.floor(Number(p.parts));
  const part = Math.floor(Number(p.part));
  const data = String(p.data || "");
  if (!(parts >= 1 && parts <= KV_VOICE_PARTS && part >= 0 && part < parts) || data.length > KV_VOICE_PART || !/^[A-Za-z0-9+\/]+=*$/.test(data)) {
    throw socError("Bad request.", 3);
  }
  const now = Date.now();
  if (part === 0) {
    editList(nk, who.by, "mutes", who.of, true);
  }
  // Said twice because an answer was lost, or reported again within the hour: the same report, and its first sound stays.
  const r = socFileReport(nk, logger, who.by, who.of, "harassment", "voice-" + String(p.token).substring(0, 8), "voice",
    { kind: "voice", text: "A voice. voice_listen.js makes a sound file of it.", parts: parts, at: now, from: "game_server" });
  try {
    nk.storageWrite([{ collection: KV_VOICES, key: r.id + "_" + part, userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0,
      value: { report: r.id, part: part, data: data, at: now } }]);
  } catch (e) {
    // it lies there already
  }
  return JSON.stringify({ ok: true });
}

function rpcKvVoiceEvidence(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socRequireAdmin(ctx, nk);
  const id = String(parseJson(payload || "{}").report_id || "");
  if (!/^[0-9a-f-]{36}$/.test(id)) {
    throw socError("Unknown report.", 3);
  }
  const keys: nkruntime.StorageReadRequest[] = [];
  for (let i = 0; i < KV_VOICE_PARTS; i++) { keys.push({ collection: KV_VOICES, key: id + "_" + i, userId: SYSTEM_USER }); }
  const parts = nk.storageRead(keys).map(function (o) { return socPlain(o.value); }).sort(function (a, b) { return a.part - b.part; });
  if (parts.length === 0) {
    throw socError("No voice is kept for this report.", 5);
  }
  socAudit(nk, me, "voice_listen", { report: id });
  return JSON.stringify({ parts: parts.map(function (v) { return v.data; }) });
}

// Takes away what isn't needed any more. → how many parts.
function kvVoiceSweep(nk: nkruntime.Nakama, now: number): number {
  let gone = 0;
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 20; page++) {
    const res: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(SYSTEM_USER, KV_VOICES, 20, cursor);
    const all = (res.objects || []).map(function (o) { const v = socPlain(o.value); return { key: o.key, report: String(v.report), at: Number(v.at || 0) }; });
    const found = all.length > 0 ? nk.storageRead(all.map(function (o) { return { collection: REPORTS, key: o.report, userId: SYSTEM_USER }; })) : [];
    const old = all.filter(function (o) {
      const r = found.filter(function (f) { return f.key === o.report; })[0];
      const v = r ? socPlain(r.value) : null;
      return !v || now - o.at > KV_VOICE_KEEP_MS || v.status !== "open" && now - Number(v.resolvedAt || o.at) > KV_VOICE_DECIDED_MS;
    });
    if (old.length > 0) {
      nk.storageDelete(old.map(function (o) { return { collection: KV_VOICES, key: o.key, userId: SYSTEM_USER }; }));
      gone += old.length;
    }
    cursor = res.cursor || undefined;
    if (!cursor) { break; }
  }
  return gone;
}
