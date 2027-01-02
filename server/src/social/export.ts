// Data export (Agent B task B-17: ACC-010). Decision D-126.
//
//   account_export → {exported_at, account: {...}, …}   once a day
//
// The rule (D-126): you get everything that is YOURS — what you wrote, chose, did and earned — and other people
// only as {user_id, username} where they are part of your own data (your connections, your teammates).
// Never included: other people's messages, first names or numbers they shared with you, who vouched for you
// (only how many), who blocked you, reports about you, moderators' notes, or anyone's hidden skill rating.
// The app turns this into a downloadable file (ACC-010: "export delivered as a file link"; the Lead).

const EXPORT_PER_DAY = 1;

function rpcAccountExport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "export", EXPORT_PER_DAY, SOC_DAY_MS, "You can download your data once a day.");
  const now = socNow();
  const read = function (key: string) { return socRead(nk, me, key); };

  // People appear only as id + username.
  const ids: string[] = [];
  const note = function (id: any) {
    const s = String(id || "");
    if (SOC_UUID.test(s) && s !== me && ids.indexOf(s) < 0) { ids.push(s); }
  };
  const conns = read("connections");
  (conns.ids || []).forEach(note);
  socItems(read("requests_out")).forEach(function (r: any) { note(r.to); });
  socItems(read("requests_in")).forEach(function (r: any) { note(r.from); });
  socItems(read("recent")).forEach(function (r: any) { note(r.user); });
  for (const id in read("chemistry").pairs || {}) { note(id); }
  for (const id in read("threads").items || {}) { note(id); }
  const progress = read("progress");
  (progress.history || []).forEach(function (h: any) { (h.teammates || []).forEach(note); });
  socItems(read("vouches_given")).forEach(function (v: any) { note(v.to); });
  const profiles = socProfiles(nk, ids);
  const person = function (id: string) { return socPerson(id, profiles[id]); };

  // Only the messages I wrote, in each of my chats.
  const threads = read("threads").items || {};
  const myMessages: any[] = [];
  const chatKeys = Object.keys(threads).map(function (id) { return { collection: CHAT, key: socPairKey(me, id), userId: SYSTEM_USER }; });
  const chats = chatKeys.length > 0 ? nk.storageRead(chatKeys) : [];
  for (let i = 0; i < chats.length; i++) {
    const msgs: any[] = socPlain(chats[i].value).msgs || [];
    const parts = chats[i].key.split("_");
    const other = parts[0] === me ? parts[1] : parts[0];
    msgs.filter(function (m: any) { return m.from === me; }).forEach(function (m: any) {
      myMessages.push({ to: person(other), text: m.text, at: m.at });
    });
  }

  let wallet: any = { balance: 0, ledger: [] };
  try {
    wallet = { balance: socBalance(nk, me), ledger: (nk.walletLedgerList(me, 100).items || []).map(function (it) {
      return { at: Number(it.createTime) * 1000, change: Number((it.changeset || {})[COIN] || 0), reason: String((it.metadata || {}).reason || "") };
    }) };
  } catch (e) {
    // no wallet yet
  }
  const vouchCounts = socVouchCounts(nk, me);
  const chem = read("chemistry").pairs || {};
  const profile = read("profile");
  const out = {
    exported_at: now,
    note: "Everything AFTERHOURS stores about you. Other people appear only by user id and username.",
    account: { user_id: me, username: String(profile.username || ""), avatar_id: String(profile.avatarId || ""),
      vibe: profile.vibe || [], favorite_mode: String(profile.favoriteMode || ""), joined: profile.joinedAt || 0,
      first_name: String(read("identity").first_name || "") },
    settings: { privacy: socPrivacy(nk, me), online_status: read("presence").status || "", crew: read("crew").id || "" },
    age_and_consent: accountGate(nk, me),   // your 18+ confirmation and what you agreed to (account.ts)
    trust_level: socTrustLevel(nk, me),
    progress: { xp: Number(progress.xp || 0), level: socLevelFromXp(Number(progress.xp || 0), socXpCurve(socTuning(nk))).level, matches: Number(progress.matches || 0),
      history: (progress.history || []).map(function (h: any) {
        return { match_id: h.match_id, mode: h.mode, at: h.at, placement: h.placement, extracted: h.extracted,
          eliminations: h.eliminations, downs: h.downs, revives: h.revives, cash: h.cash, xp: h.xp,
          teammates: (h.teammates || []).map(person) };
      }) },
    connections: (conns.ids || []).map(function (id: string) {
      const meta = (conns.meta || {})[id] || {};
      return { person: person(id), kind: meta.kind || "friend", since: meta.since || 0 };
    }),
    requests_sent: socItems(read("requests_out")).filter(function (r: any) { return r.id; })
      .map(function (r: any) { return { to: person(r.to), at: r.at }; }),
    requests_received: socItems(read("requests_in")).map(function (r: any) { return { from: person(r.from), at: r.at }; }),
    recently_played: socItems(read("recent")).map(function (r: any) { return { person: person(r.user), role: r.role, at: r.at }; }),
    chemistry: Object.keys(chem).map(function (id) {
      return { person: person(id), percent: socChemPercent(socChemDecayed(chem[id], now)), matches: chem[id].matches };
    }),
    vouches_received: vouchCounts,          // how many different people — never who
    vouches_given: socItems(read("vouches_given")).map(function (v: any) { return { to: person(v.to), match_id: v.match, at: v.at }; }),
    messages_written: myMessages,
    blocked_by_me: readList(nk, me, "blocks").map(person),
    muted_by_me: readList(nk, me, "mutes").map(person),
    reports_filed: socItems(readObj(nk, me, "report_log")).map(function (r: any) { return { at: r.at }; }),
    restrictions: socItems(read("bans")).map(function (b: any) { return { feature: b.feature, until: b.until, reason: b.reason, at: b.at }; }),
    warnings: socItems(read("warnings")),
    discovery: { mode: socDiscovery(nk, me).mode, prefs: socDiscovery(nk, me).prefs },
    memory_books: socExportMemories(nk, me),   // B-21
    challenges: { daily: read("challenges").daily || [], weekly: read("challenges").weekly || [] },   // B-22
    events: read("events"),   // B-25: your event challenge progress
    beta: { redeemed_at: Number(read("beta").redeemed_at || 0), my_codes: read("beta_codes").codes || [] },   // B-26
    grievances: (read("grievances").refs || []).map(function (ref: string) {   // B-23: complaints you sent
      const g = socGrievanceRead(nk, String(ref));
      return g && g.by === me ? { ref: g.ref, category: g.category, text: g.text, status: g.status, created_at: g.created_at, reply: g.reply || "" } : null;
    }).filter(function (g: any) { return g !== null; }),
    matchmaking_strikes: socItems({ items: read("leaver").strikes }).map(function (s: any) { return { at: s.at, kind: s.kind, match_id: s.match_id }; }),
    notifications: socItems(read("notifications")).map(function (x: any) { return { type: x.type, at: x.at, read: x.read }; }),
    wallet: wallet,
    cosmetics: read("cosmetics").owned || [],
    kaalvansh: kvPurseExport(nk, me),       // LB-8: coins, things, nights and level
    numbers_i_shared: Object.keys(read("shared_numbers")).map(function (id) { return { with: person(id), number: read("shared_numbers")[id] }; }),
    house: read("house").name ? { name: read("house").name, crest: read("house").crest, retired: read("house").retired || {} } : null,   // DR-089
    dossier_visibility: read("dossier").vis || {},
  };
  logger.info("account_export: one export made");
  return JSON.stringify(out);
}
