// Partners: status, two-key vault, shared Memory Book (DR-077) and safe endings (DR-078). Decision D-168.
// Safety first: either partner can end it instantly and alone; nothing here ever needs the other person's consent to
// leave, and an ex who is blocked loses every way to reach or find the other.
//
//   partner_request {target}              → {ok}       connections who finished a duo match together and reached
//                                                       Slow Reveal level 2+; 5 a day; never across a block
//   partner_requests                       → {requests: [{from, username, at}]}
//   partner_respond {from, accept}        → {ok, partner?}   declining is silent
//   partner_get                            → {partner: {user_id, username, since, public: {me, them}, shown_publicly},
//                                             vault: {coins, items: [{id, owner}], pending: [...]}, memories: [...],
//                                             location: {mine, theirs}} | {partner: null}
//   partner_public {on}                    → {ok, shown_publicly}  public only when BOTH chose it (AC2)
//   partner_vault_deposit {coins? | item_id?} → vault       coins from your wallet / an item you own
//   partner_vault_withdraw {coins? | item_id?} → vault | {pending}   your own items any time; shared coins up to 50
//                                             alone, more needs the other's approval within 10 minutes (AC3)
//   partner_vault_approve {request_id}     → vault
//   partner_memory_add {title, note?}      → memories   a memory waits for BOTH to keep it (AC4)
//   partner_memory_keep {memory_id, keep}  → memories   "no" = it stays only in the proposer's private book
//   partner_memories_restore               → {ok, restored}  after a reunion: archived shared memories come back
//                                             only when both ask
//   partner_location {on}                  → {ok, mine}  sharing is OFF by default, changes at once (DR-078 AC4)
//   partner_end {block?}                   → {ok, coins_back, items_back}   instant, no confirmation (DR-078 AC1);
//                                             the vault splits atomically and the split is logged (AC2): items to
//                                             their owners, shared coins 50/50; shared memories go to both private
//                                             archives; `block: true` blocks at once
//   partner_report {note?}                 → {ok}   "controlling behaviour": an URGENT moderation item (DR-078 AC5)
// Never shown to anyone else, and never readable by Insider tasks or any other system (DR-077 AC5): only these RPCs,
// only for the two partners, read the record.
// Storage: partners/<system>/<pairKey> {a, b, since, public: {}, vault: {coins, items, pending}, memories, location: {}}
//          partners_archive/<system>/<pairKey> {memories, at}; partner_splits/<system>/<id> (the split log)
//          social/<user>/partner {key, with}; social/<user>/partner_requests {items}; social/<user>/partner_book {items}

declare namespace nkruntime {
  interface Nakama {
    multiUpdate(accountUpdates: any[] | null, storageObjects: StorageWriteRequest[] | null,
      walletUpdates: { userId: string; changeset: { [key: string]: number }; metadata?: { [key: string]: any } }[] | null,
      updateLedger?: boolean): any;
  }
}

const PARTNERS = "partners";
const PARTNERS_ARCHIVE = "partners_archive";
const PARTNER_SPLITS = "partner_splits";
const PARTNER_SOLO_WITHDRAW = 50;
const PARTNER_APPROVE_MS = 10 * 60 * 1000;
const PARTNER_REQUEST_MS = 7 * 24 * 60 * 60 * 1000;
const PARTNER_MEMORIES = 100;

function socPartnerKeyOf(nk: nkruntime.Nakama, me: string): string {
  return String(socRead(nk, me, "partner").key || "");
}

// The live partnership of `me`, or null. A banned partner ends it with a neutral message (DR-077 edge case).
function socPartnerOf(nk: nkruntime.Nakama, me: string): { [key: string]: any } | null {
  const key = socPartnerKeyOf(nk, me);
  if (key === "") {
    return null;
  }
  const got = nk.storageRead([{ collection: PARTNERS, key: key, userId: SYSTEM_USER }]);
  const p = got.length > 0 ? socPlain(got[0].value) : null;
  if (!p || (p.a !== me && p.b !== me)) {
    return null;
  }
  return p;
}

function socPartnerOther(p: { [key: string]: any }, me: string): string {
  return p.a === me ? String(p.b) : String(p.a);
}

// DR-077 step 1: a finished duo match together and Slow Reveal level 2+ (first names), as connections.
function socPartnerEligible(nk: nkruntime.Nakama, me: string, other: string): boolean {
  if (!socAreConnected(nk, me, other) || isBlocked(nk, me, other)) {
    return false;
  }
  const history: any[] = socRead(nk, me, "progress").history || [];
  const duo = history.some(function (h: any) { return socIsArray(h.teammates) && h.teammates.indexOf(other) >= 0; });
  return duo && socRevealLevel(nk, me, other).level >= 2;   // both agreed to Level 2 (first names)
}

function socPartnerView(nk: nkruntime.Nakama, p: { [key: string]: any }, me: string): { [key: string]: any } {
  const other = socPartnerOther(p, me);
  const profiles = socProfiles(nk, [other]);
  const now = socNow();
  const pub = p.public || {};
  const loc = p.location || {};
  return {
    partner: { user_id: other, username: profiles[other] ? String(profiles[other].username || "") : "", since: p.since,
      public: { me: pub[me] === true, them: pub[other] === true }, shown_publicly: pub[me] === true && pub[other] === true },
    vault: { coins: Number((p.vault || {}).coins || 0), items: ((p.vault || {}).items || []).map(function (it: any) { return { id: it.id, owner: it.owner === me ? "me" : "them" }; }),
      pending: ((p.vault || {}).pending || []).filter(function (r: any) { return now < Number(r.expires); })
        .map(function (r: any) { return { request_id: r.id, coins: r.coins, by: r.by === me ? "me" : "them", expires: r.expires }; }) },
    memories: (p.memories || []).map(function (m: any) {
      return { memory_id: m.id, title: m.title, note: m.note || "", at: m.at, kept: m.keep[me] === true && m.keep[other] === true,
        mine: m.keep[me] === true, waiting_for: m.keep[me] === true && m.keep[other] !== true ? "them" : (m.keep[me] !== true && m.keep[other] === true ? "me" : "") };
    }),
    location: { mine: loc[me] === true, theirs: loc[other] === true },
  };
}

function socPartnerEdit(nk: nkruntime.Nakama, me: string, edit: (p: { [key: string]: any }, other: string) => void): { [key: string]: any } {
  const key = socPartnerKeyOf(nk, me);
  if (key === "" || !socPartnerOf(nk, me)) {
    throw socError("You don't have a partner.", 9);
  }
  let saved: { [key: string]: any } = {};
  socUpdate(nk, [{ collection: PARTNERS, userId: SYSTEM_USER, key: key, edit: function (v) {
    if (v.a !== me && v.b !== me) {
      throw socError("You don't have a partner.", 9);
    }
    edit(v, socPartnerOther(v, me));
    saved = v;
  } }]);
  return saved;
}

function rpcPartnerRequest(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  socRequireNoBan(nk, me, "dating");
  const target = targetFrom(payload, me);
  // One answer for every "no", so nobody learns about blocks or settings.
  if (socPartnerOf(nk, me) || socPartnerOf(nk, target) || !socPartnerEligible(nk, me, target)) {
    throw socError("You can't ask this player to be your partner yet.", 7);
  }
  socRateLimit(nk, me, "partner_request", 5, SOC_DAY_MS, "You've sent a lot of partner requests today.");
  const now = socNow();
  socUpdate(nk, [{ userId: target, key: "partner_requests", edit: function (v) {
    v.items = socItems(v).filter(function (r: any) { return r.from !== me && now - Number(r.at) < PARTNER_REQUEST_MS; })
      .concat([{ from: me, at: now }]).slice(-20);
  } }]);
  socNotify(nk, target, "partner_request", me, {});
  return JSON.stringify({ ok: true });
}

function rpcPartnerRequests(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const now = socNow();
  const items = socItems(socRead(nk, me, "partner_requests")).filter(function (r: any) {
    return now - Number(r.at) < PARTNER_REQUEST_MS && !isBlocked(nk, me, r.from);
  });
  const profiles = socProfiles(nk, items.map(function (r: any) { return String(r.from); }));
  return JSON.stringify({ requests: items.map(function (r: any) {
    return { from: r.from, username: profiles[r.from] ? String(profiles[r.from].username || "") : "", at: r.at };
  }) });
}

function rpcPartnerRespond(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const from = socUserIdFrom(req, "from");
  const now = socNow();
  const asked = socItems(socRead(nk, me, "partner_requests")).some(function (r: any) { return r.from === from && now - Number(r.at) < PARTNER_REQUEST_MS; });
  socUpdate(nk, [{ userId: me, key: "partner_requests", edit: function (v) {
    v.items = socItems(v).filter(function (r: any) { return r.from !== from; });
  } }]);
  if (!asked) {
    throw socError("This request has expired.", 5);
  }
  if (req.accept !== true) {
    return JSON.stringify({ ok: true });         // silent
  }
  if (socPartnerOf(nk, me) || socPartnerOf(nk, from) || !socPartnerEligible(nk, me, from)) {
    throw socError("You can't ask this player to be your partner yet.", 7);
  }
  const key = socPairKey(me, from);
  const a = me < from ? me : from;
  const b = me < from ? from : me;
  // A pair that split before keeps an empty record (the split can't delete inside its atomic update): reuse it.
  const old = nk.storageRead([{ collection: PARTNERS, key: key, userId: SYSTEM_USER }]);
  if (old.length > 0 && (old[0].value as any).a) {
    throw socError("You can't ask this player to be your partner yet.", 7);
  }
  nk.storageWrite([{ collection: PARTNERS, key: key, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
    version: old.length > 0 ? old[0].version : "*",
    value: { a: a, b: b, since: now, public: {}, vault: { coins: 0, items: [], pending: [] }, memories: [], location: {} } }]);
  socWrite(nk, me, "partner", { key: key, with: from });
  socWrite(nk, from, "partner", { key: key, with: me });
  // A reunion: archived shared memories wait for both to ask (partner_memories_restore).
  logger.info("partnership formed");
  return JSON.stringify({ ok: true, partner: socPartnerView(nk, socPartnerOf(nk, me) as any, me).partner });
}

function rpcPartnerGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const p = socPartnerOf(nk, me);
  if (!p) {
    return JSON.stringify({ partner: null });
  }
  const other = socPartnerOther(p, me);
  if (hasBan(nk, other, "dating") || hasBan(nk, other, "all")) {
    socPartnerSplit(nk, logger, me, "ended");    // neutral: no reason is shown
    return JSON.stringify({ partner: null, ended: true });
  }
  return JSON.stringify(socPartnerView(nk, p, me));
}

function rpcPartnerPublic(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const on = parseJson(payload).on === true;
  const p = socPartnerEdit(nk, me, function (v) { v.public = v.public || {}; v.public[me] = on; });
  return JSON.stringify({ ok: true, shown_publicly: socPartnerView(nk, p, me).partner.shown_publicly });
}

// For profile_get: the partner shown publicly (only when both chose it), or "".
function socPartnerShown(nk: nkruntime.Nakama, userId: string): string {
  const p = socPartnerOf(nk, userId);
  if (!p) {
    return "";
  }
  const other = socPartnerOther(p, userId);
  return (p.public || {})[userId] === true && (p.public || {})[other] === true ? other : "";
}

function rpcPartnerVaultDeposit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  if (!socPartnerOf(nk, me)) {
    throw socError("You don't have a partner.", 9);
  }
  const coins = Math.floor(Number(req.coins || 0));
  const item = String(req.item_id || "");
  if (coins > 0) {
    if (coins > 100000 || !socCoins(nk, me, -coins, "partner_vault", "deposit")) {
      throw socError("Not enough coins.", 9);
    }
    socPartnerEdit(nk, me, function (v) { v.vault.coins = Number(v.vault.coins || 0) + coins; });
  } else if (item !== "") {
    let had = false;
    socUpdate(nk, [{ userId: me, key: "cosmetics", edit: function (v) {
      const owned: string[] = socIsArray(v.owned) ? v.owned : [];
      had = owned.indexOf(item) >= 0;
      v.owned = owned.filter(function (x) { return x !== item; });
    } }]);
    if (!had) {
      throw socError("You don't own that item.", 7);
    }
    socPartnerEdit(nk, me, function (v) { v.vault.items = (v.vault.items || []).concat([{ id: item, owner: me }]); });
  } else {
    throw socError("Bad request.", 3);
  }
  return JSON.stringify(socPartnerView(nk, socPartnerOf(nk, me) as any, me));
}

function rpcPartnerVaultWithdraw(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const coins = Math.floor(Number(req.coins || 0));
  const item = String(req.item_id || "");
  const now = socNow();
  let pay = 0;
  let give = "";
  let pending = "";
  socPartnerEdit(nk, me, function (v) {
    pay = 0;
    give = "";
    pending = "";
    if (item !== "") {
      const it = (v.vault.items || []).filter(function (x: any) { return x.id === item && x.owner === me; })[0];
      if (!it) {
        throw socError("Only the owner can take an item out.", 7);   // each item belongs to its owner (AC3)
      }
      v.vault.items = v.vault.items.filter(function (x: any) { return x !== it; });
      give = item;
      return;
    }
    if (!(coins > 0) || coins > Number(v.vault.coins || 0)) {
      throw socError("Not enough coins.", 9);
    }
    if (coins <= PARTNER_SOLO_WITHDRAW) {
      v.vault.coins = Number(v.vault.coins) - coins;
      pay = coins;
      return;
    }
    const id = nk.uuidv4();                      // AC3: a big withdrawal needs the other partner within 10 minutes
    v.vault.pending = (v.vault.pending || []).filter(function (r: any) { return now < Number(r.expires); })
      .concat([{ id: id, by: me, coins: coins, expires: now + PARTNER_APPROVE_MS }]);
    pending = id;
  });
  if (pay > 0) {
    socCoins(nk, me, pay, "partner_vault", "withdraw");
  }
  if (give !== "") {
    socUpdate(nk, [{ userId: me, key: "cosmetics", edit: function (v) {
      const owned: string[] = socIsArray(v.owned) ? v.owned : [];
      if (owned.indexOf(give) < 0) { owned.push(give); }
      v.owned = owned;
    } }]);
  }
  const out = socPartnerView(nk, socPartnerOf(nk, me) as any, me);
  if (pending !== "") {
    out.pending_request = pending;
  }
  return JSON.stringify(out);
}

function rpcPartnerVaultApprove(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const id = String(parseJson(payload).request_id || "");
  const now = socNow();
  let to = "";
  let amount = 0;
  socPartnerEdit(nk, me, function (v, other) {
    const r = (v.vault.pending || []).filter(function (x: any) { return x.id === id && now < Number(x.expires); })[0];
    if (!r || r.by !== other) {
      throw socError("That request has expired.", 5);   // you can't approve your own
    }
    if (Number(r.coins) > Number(v.vault.coins || 0)) {
      throw socError("Not enough coins.", 9);
    }
    v.vault.coins = Number(v.vault.coins) - Number(r.coins);
    v.vault.pending = v.vault.pending.filter(function (x: any) { return x.id !== id; });
    to = other;
    amount = Number(r.coins);
  });
  socCoins(nk, to, amount, "partner_vault", "withdraw_approved");
  return JSON.stringify(socPartnerView(nk, socPartnerOf(nk, me) as any, me));
}

function rpcPartnerMemoryAdd(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const clean = function (raw: any, max: number): string {
    const t = String(raw || "").replace(/\s+/g, " ").trim();
    if (t.length > max) {
      throw socError("That's too long.", 3);
    }
    const r = safetyCheck(t, { shieldContacts: true, filter: "standard" });
    if (r.review.length > 0) {
      throw socError("That note can't be posted.", 3);
    }
    return r.text;
  };
  const title = clean(req.title, 60);
  if (title === "") {
    throw socError("Write something first.", 3);
  }
  const note = clean(req.note, 200);
  socRateLimit(nk, me, "partner_memory", 20, SOC_DAY_MS, "Too many changes today. Try again tomorrow.");
  const p = socPartnerEdit(nk, me, function (v) {
    const keep: { [id: string]: boolean } = {};
    keep[me] = true;
    v.memories = (v.memories || []).concat([{ id: nk.uuidv4(), title: title, note: note, at: socNow(), by: me, keep: keep }]).slice(-PARTNER_MEMORIES);
  });
  return JSON.stringify({ memories: socPartnerView(nk, p, me).memories });
}

function rpcPartnerMemoryKeep(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const id = String(req.memory_id || "");
  const keep = req.keep === true;
  let dropped: any = null;
  const p = socPartnerEdit(nk, me, function (v) {
    dropped = null;
    const m = (v.memories || []).filter(function (x: any) { return x.id === id; })[0];
    if (!m) {
      throw socError("Not found.", 5);
    }
    if (keep) {
      m.keep[me] = true;
    } else {
      // AC4: not kept by both → it leaves the shared book and stays only in the proposer's private book.
      v.memories = v.memories.filter(function (x: any) { return x.id !== id; });
      dropped = m;
    }
  });
  if (dropped) {
    const d = dropped as any;
    socUpdate(nk, [{ userId: String(d.by), key: "partner_book", edit: function (v) {
      v.items = socItems(v).concat([{ title: d.title, note: d.note, at: d.at }]).slice(-PARTNER_MEMORIES);
    } }]);
  }
  return JSON.stringify({ memories: socPartnerView(nk, p, me).memories });
}

function rpcPartnerMemoriesRestore(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const p = socPartnerOf(nk, me);
  if (!p) {
    throw socError("You don't have a partner.", 9);
  }
  const key = socPairKey(p.a, p.b);
  const arch = nk.storageRead([{ collection: PARTNERS_ARCHIVE, key: key, userId: SYSTEM_USER }]);
  const memories: any[] = arch.length > 0 ? socPlain(arch[0].value).memories || [] : [];
  let restored = 0;
  socPartnerEdit(nk, me, function (v, other) {
    restored = 0;
    v.restore = v.restore || {};
    v.restore[me] = true;
    if (v.restore[other] === true && memories.length > 0) {   // AC4: a reunion restores only when both ask
      const ids = (v.memories || []).map(function (m: any) { return m.id; });
      const back = memories.filter(function (m: any) { return ids.indexOf(m.id) < 0; });
      v.memories = (v.memories || []).concat(back).slice(-PARTNER_MEMORIES);
      restored = back.length;
      v.restore = {};
    }
  });
  return JSON.stringify({ ok: true, restored: restored });
}

function rpcPartnerLocation(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const on = parseJson(payload).on === true;
  socPartnerEdit(nk, me, function (v) { v.location = v.location || {}; v.location[me] = on; });
  return JSON.stringify({ ok: true, mine: on });
}

// For World systems (Stage B): may `viewer` see `target`'s location? Only a partner who shares it, never across a block.
function socPartnerSeesLocation(nk: nkruntime.Nakama, viewer: string, target: string): boolean {
  const p = socPartnerOf(nk, target);
  return !!p && socPartnerOther(p, target) === viewer && (p.location || {})[target] === true && !isBlocked(nk, viewer, target);
}

// The clean split (DR-078 AC1/AC2): items back to their owners, shared coins 50/50, shared memories to both private
// archives, everything in ONE atomic update (storage + wallets), and a split log for disputes.
function socPartnerSplit(nk: nkruntime.Nakama, logger: nkruntime.Logger, me: string, reason: string): { coins: number; items: number } {
  const key = socPartnerKeyOf(nk, me);
  const got = nk.storageRead([{ collection: PARTNERS, key: key, userId: SYSTEM_USER }]);
  if (key === "" || got.length === 0) {
    socWrite(nk, me, "partner", {});
    return { coins: 0, items: 0 };
  }
  const p = socPlain(got[0].value);
  const a = String(p.a);
  const b = String(p.b);
  const coins = Number((p.vault || {}).coins || 0);
  const half = Math.floor(coins / 2);
  const share: { [id: string]: number } = {};
  share[a] = half + (coins - 2 * half);           // an odd coin goes to the first in id order
  share[b] = half;
  const items: any[] = (p.vault || {}).items || [];
  const shared = (p.memories || []).filter(function (m: any) { return m.keep[a] === true && m.keep[b] === true; });
  const cos = nk.storageRead([{ collection: SOC, key: "cosmetics", userId: a }, { collection: SOC, key: "cosmetics", userId: b }]);
  const owned: { [id: string]: string[] } = {};
  owned[a] = [];
  owned[b] = [];
  cos.forEach(function (o) { owned[o.userId] = socPlain(o.value).owned || []; });
  items.forEach(function (it: any) { if (owned[it.owner] && owned[it.owner].indexOf(it.id) < 0) { owned[it.owner].push(it.id); } });
  const books: { [id: string]: any[] } = {};
  [a, b].forEach(function (u) { books[u] = socItems(socRead(nk, u, "partner_book")).concat(shared.map(function (m: any) {
    return { title: m.title, note: m.note, at: m.at, shared: true };
  })).slice(-PARTNER_MEMORIES); });
  const now = socNow();
  const logId = nk.uuidv4();
  const writes: nkruntime.StorageWriteRequest[] = [
    { collection: PARTNERS, key: key, userId: SYSTEM_USER, value: {}, version: got[0].version, permissionRead: 0, permissionWrite: 0 },
    { collection: PARTNERS_ARCHIVE, key: key, userId: SYSTEM_USER, value: { memories: shared, at: now }, permissionRead: 0, permissionWrite: 0 },
    { collection: PARTNER_SPLITS, key: logId, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
      value: { pair: [a, b], at: now, by: me, reason: reason, coins: share, items: items.map(function (it: any) { return { id: it.id, owner: it.owner }; }) } },
  ];
  [a, b].forEach(function (u) {
    writes.push({ collection: SOC, key: "cosmetics", userId: u, value: { owned: owned[u] }, permissionRead: 0, permissionWrite: 0 });
    writes.push({ collection: SOC, key: "partner", userId: u, value: {}, permissionRead: 0, permissionWrite: 0 });
    writes.push({ collection: SOC, key: "partner_book", userId: u, value: { items: books[u] }, permissionRead: 0, permissionWrite: 0 });
  });
  const wallets = [a, b].filter(function (u) { return share[u] > 0; }).map(function (u) {
    const ch: { [k: string]: number } = {};
    ch[COIN] = share[u];
    return { userId: u, changeset: ch, metadata: { reason: "partner_split", source: logId } };
  });
  nk.multiUpdate(null, writes, wallets.length > 0 ? wallets : null, true);   // all or nothing (AC2)
  logger.info("partnership ended reason=" + reason);   // telemetry, no ids
  return { coins: share[me] || 0, items: items.filter(function (it: any) { return it.owner === me; }).length };
}

function rpcPartnerEnd(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);                      // no account gate and no ban check: leaving always works
  const req = parseJson(payload);
  const p = socPartnerOf(nk, me);
  if (!p) {
    throw socError("You don't have a partner.", 9);
  }
  const other = socPartnerOther(p, me);
  const back = socPartnerSplit(nk, logger, me, "ended");
  if (req.block === true) {
    editList(nk, me, "blocks", other, true);       // DR-078 step 2: one tap
    editList(nk, me, "mutes", other, true);
    socOnBlock(nk, me, other);
  }
  return JSON.stringify({ ok: true, coins_back: back.coins, items_back: back.items });
}

// DR-078 AC5: "controlling behaviour" goes to the moderators' priority queue (urgent).
function rpcPartnerReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const p = socPartnerOf(nk, me);
  const target = p ? socPartnerOther(p, me) : socUserIdFrom(req, "user_id");
  if (target === "" || target === me) {
    throw socError("Bad request.", 3);
  }
  socRateLimit(nk, me, "partner_report", 5, SOC_DAY_MS, "You've sent a lot of reports today. Our team is on it — try again tomorrow.");
  const id = nk.uuidv4();
  nk.storageWrite([{ collection: REPORTS, key: id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
    id: id, reporter: me, target: target, category: "controlling_behaviour", priority: "urgent", matchId: "",
    note: ("Partner: controlling behaviour. " + String(req.note || "")).substring(0, 500), source: "partner", createdAt: socNow(), status: "open",
  } }]);
  logger.warn("URGENT report (controlling behaviour)");
  return JSON.stringify({ ok: true });
}

// Account deletion: end any partnership first (a clean split for the other person).
function socPartnerForget(nk: nkruntime.Nakama, logger: nkruntime.Logger | null, me: string): void {
  try {
    if (socPartnerOf(nk, me)) {
      socPartnerSplit(nk, logger || ({ info: function () {}, warn: function () {}, error: function () {} } as any), me, "account_deleted");
    }
  } catch (e) {
    // the deletion goes on
  }
}
