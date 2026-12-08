// Crew banks (DR-018, ₹0 code per D-203). Decision D-176. World money only: no real money in, no cash-out (AC1).
//
//   crew_bank_get {world_id}              → officers/leader: {clean, dirty, split, limits, pending, frozen, held, upgrades,
//                                           ledger}; members: {clean, dirty, split, limits, upgrades, ledger: own entries}
//   crew_bank_loot {world_id, crew_id, clean, dirty, ref, contrib?: {user_id: n}}   SERVERS ONLY: job loot arrives;
//                                           the split rule is applied now, on the server, and logged (AC2)
//   crew_split_set {world_id, rule, bank_pct?}   leader: rule = equal | role | contribution; bank_pct 0–100 stays in
//                                           the bank first (a "% to the bank" rule is bank_pct with an equal rest)
//   crew_bank_withdraw {world_id, amount, dirty?} → {ok, balance} or {pending: request_id} above the two-key threshold
//   crew_bank_approve {world_id, request_id} → {ok}   a second officer/leader within 24 h (two-key, AC3)
//   crew_bank_freeze {world_id, user, frozen}  officers/leader: stop a member's withdrawals (AC7)
//   crew_upgrade_buy {world_id, upgrade}  → {ok} (leader) or {pending} (officer; a second officer/leader approves)
//   crew_bank_held {world_id, crew_id, user, release} (admins): a banned member's held share is paid or forfeited
//   crew_leader_vote {candidate}          officers vote to replace a rogue leader (edge case)
// Money is whole numbers only (AC8): shares are floored and the remainder stays in the bank. Clean and dirty money are
// separate everywhere (AC4); dirty money is laundered later (DR-071). Every write is versioned, so two withdrawals at
// once can't overdraw the bank.

const BANK_LEDGER_KEEP = 300;
const BANK_ROLE_WEIGHTS: { [role: string]: number } = { leader: 3, officer: 2, member: 1 };
const BANK_UPGRADES: { [id: string]: number } = { hq_garage: 6000, hq_workshop: 8000, hq_armory: 10000, hq_safehouse: 15000 };

function bankRules(nk: nkruntime.Nakama): { limits: { [role: string]: number }; twoKey: number } {
  const t = socTuneObj(socTuning(nk).world_crew_bank);
  const l = socTuneObj(t.daily_limits);
  return {
    limits: { member: socTuneNum(l.member, 1000, 0, 1e7), officer: socTuneNum(l.officer, 5000, 0, 1e7), leader: socTuneNum(l.leader, 20000, 0, 1e7) },
    twoKey: socTuneNum(t.two_key_over, 5000, 0, 1e7),
  };
}

function bankKey(worldId: string, crewId: string): string {
  return worldId + "_bank_" + crewId;
}

function bankEdit(nk: nkruntime.Nakama, worldId: string, crewId: string, edit: (v: { [key: string]: any }) => void): void {
  let created = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: bankKey(worldId, crewId), edit: function (v) {
    created = v.crew === undefined;
    if (created) {
      v.crew = crewId; v.world = worldId; v.clean = 0; v.dirty = 0; v.split = { rule: "equal", bank_pct: 20 };
      v.ledger = []; v.pending = []; v.frozen = []; v.held = []; v.upgrades = []; v.withdrawn = {};
    }
    edit(v);
    v.ledger = (v.ledger || []).slice(-BANK_LEDGER_KEEP);
  } }]);
  if (created) {
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: "crewbanks_" + crewId, edit: function (v) {
      v.worlds = (socIsArray(v.worlds) ? v.worlds : []).filter(function (x: string) { return x !== worldId; }).concat([worldId]);
    } }]);
  }
}

function bankRead(nk: nkruntime.Nakama, worldId: string, crewId: string): { [key: string]: any } | null {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: bankKey(worldId, crewId), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function bankEntry(v: { [key: string]: any }, kind: string, by: string, user: string, clean: number, dirty: number, note: string): void {
  v.ledger.push({ id: "e" + (Number(v.seq || 0) + 1), at: socNow(), kind: kind, by: by, user: user, clean: clean, dirty: dirty, note: note });
  v.seq = Number(v.seq || 0) + 1;
}

// Pays a member's character (or holds it while they're banned). Returns false if there is no character to pay.
function bankPayMember(nk: nkruntime.Nakama, worldId: string, user: string, clean: number, dirty: number, reason: string): boolean {
  if (!wldChar(nk, user, worldId)) {
    return false;
  }
  let balance = 0;
  socCharEdit(nk, user, worldId, function (v) {
    v.money = Number(v.money || 0) + clean;
    v.dirty = Number(v.dirty || 0) + dirty;
    balance = v.money;
  });
  if (clean !== 0) {
    wldLedgerAdd(nk, user, worldId, [{ at: socNow(), change: clean, balance: balance, source: "crew_bank", reason: reason }]);
  }
  return true;
}

// Integer split of `total` by weights; the remainder (from flooring) is returned to stay in the bank (AC8).
function bankSplit(total: number, weights: { [user: string]: number }): { shares: { [user: string]: number }; rest: number } {
  const ids = Object.keys(weights);
  const sum = ids.reduce(function (s, id) { return s + weights[id]; }, 0);
  const shares: { [user: string]: number } = {};
  let given = 0;
  ids.forEach(function (id) {
    shares[id] = sum > 0 ? Math.floor(total * weights[id] / sum) : 0;
    given += shares[id];
  });
  return { shares: shares, rest: total - given };
}

function bankWeights(c: { [key: string]: any }, rule: string, contrib: { [user: string]: any }): { [user: string]: number } {
  const w: { [user: string]: number } = {};
  let any = false;
  (c.members || []).forEach(function (m: any) {
    const id = String(m.id);
    if (rule === "role") {
      w[id] = BANK_ROLE_WEIGHTS[socCrewRole(c, id)] || 1;
    } else if (rule === "contribution") {
      w[id] = Math.max(0, Math.floor(Number(contrib[id]) || 0));
      any = any || w[id] > 0;
    } else {
      w[id] = 1;
    }
  });
  if (rule === "contribution" && !any) {
    Object.keys(w).forEach(function (id) { w[id] = 1; });   // no stats: equal
  }
  return w;
}

// Splits `clean` / `dirty` among the crew by the current rule (bank_pct stays in the bank unless `all`).
function bankDistribute(nk: nkruntime.Nakama, worldId: string, c: { [key: string]: any }, clean: number, dirty: number,
                        contrib: { [user: string]: any }, kind: string, all: boolean): { [user: string]: number[] } {
  const paid: { [user: string]: number[] } = {};
  let pay: { [user: string]: number[] } = {};
  bankEdit(nk, worldId, c.id, function (v) {
    pay = {};
    const pct = all ? 0 : Math.max(0, Math.min(100, Math.floor(Number(v.split.bank_pct) || 0)));
    const weights = bankWeights(c, all && v.split.rule === "contribution" ? "equal" : String(v.split.rule), contrib);
    const keepC = Math.floor(clean * pct / 100);
    const keepD = Math.floor(dirty * pct / 100);
    const sc = bankSplit(clean - keepC, weights);
    const sd = bankSplit(dirty - keepD, weights);
    // Loot adds to the bank; a disband splits the whole bank, so only the flooring remainder is left.
    v.clean = all ? sc.rest : Number(v.clean) + keepC + sc.rest;
    v.dirty = all ? sd.rest : Number(v.dirty) + keepD + sd.rest;
    bankEntry(v, kind, "server", "", clean, dirty, String(v.split.rule) + (all ? "" : ", " + pct + "% to the bank"));
    Object.keys(weights).forEach(function (id) {
      if (sc.shares[id] === 0 && sd.shares[id] === 0) { return; }
      if (hasBan(nk, id, "world")) {
        v.held.push({ user: id, clean: sc.shares[id], dirty: sd.shares[id], at: socNow() });   // edge case: banned
        bankEntry(v, "held", "server", id, sc.shares[id], sd.shares[id], "held during a ban");
      } else {
        pay[id] = [sc.shares[id], sd.shares[id]];
        bankEntry(v, "split", "server", id, -sc.shares[id], -sd.shares[id], kind);
      }
    });
  });
  const unpaid: number[] = [0, 0];
  Object.keys(pay).forEach(function (id) {
    if (bankPayMember(nk, worldId, id, pay[id][0], pay[id][1], "crew " + kind)) {
      paid[id] = pay[id];
    } else {
      unpaid[0] += pay[id][0]; unpaid[1] += pay[id][1];
    }
  });
  if (unpaid[0] + unpaid[1] > 0) {
    bankEdit(nk, worldId, c.id, function (v) { v.clean += unpaid[0]; v.dirty += unpaid[1]; bankEntry(v, "in", "server", "", unpaid[0], unpaid[1], "no character to pay"); });
  }
  return paid;
}

function bankMyCrew(nk: nkruntime.Nakama, me: string, worldId: string): { [key: string]: any } {
  const c = socMyCrew(nk, me);
  if (!c || !wldRecord(nk, worldId)) {
    throw socError("You're not in a crew.", 7);
  }
  return c;
}

function bankIsOfficer(c: { [key: string]: any }, user: string): boolean {
  const r = socCrewRole(c, user);
  return r === "leader" || r === "officer";
}

function rpcCrewBankGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const c = bankMyCrew(nk, me, worldId);
  const v = bankRead(nk, worldId, c.id) || { clean: 0, dirty: 0, split: { rule: "equal", bank_pct: 20 }, ledger: [], pending: [], frozen: [], held: [], upgrades: [] };
  const rules = bankRules(nk);
  const out: { [key: string]: any } = { clean: v.clean, dirty: v.dirty, split: v.split, upgrades: v.upgrades,
    limits: { per_day: rules.limits[socCrewRole(c, me)] || 0, two_key_over: rules.twoKey } };
  if (bankIsOfficer(c, me)) {
    out.ledger = v.ledger;
    out.pending = (v.pending || []).filter(function (p: any) { return p.status === "waiting" && socNow() < p.expires; });
    out.frozen = v.frozen;
    out.held = (v.held || []).length;
  } else {
    out.ledger = (v.ledger || []).filter(function (e: any) { return e.user === me || e.by === me; });   // own entries
  }
  return JSON.stringify(out);
}

function rpcCrewBankLoot(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = socCrew(nk, String(req.crew_id || ""));
  const clean = Number(req.clean || 0);
  const dirty = Number(req.dirty || 0);
  const ref = String(req.ref || "");
  const ok = function (n: number) { return n >= 0 && n <= 1e7 && Math.floor(n) === n; };   // whole numbers only (AC8)
  if (!wldRecord(nk, worldId) || !c || !ok(clean) || !ok(dirty) || clean + dirty === 0 || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref)) {
    throw socError("Bad request.", 3);
  }
  let fresh = false;
  bankEdit(nk, worldId, c.id, function (v) {
    const refs: string[] = socIsArray(v.refs) ? v.refs : [];
    fresh = refs.indexOf(ref) < 0;
    v.refs = fresh ? refs.concat([ref]).slice(-200) : refs;
  });
  if (!fresh) {
    return JSON.stringify({ ok: true, paid: {} });
  }
  const paid = bankDistribute(nk, worldId, c, clean, dirty, socTuneObj(req.contrib), "loot", false);
  return JSON.stringify({ ok: true, paid: paid });
}

function rpcCrewSplitSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = bankMyCrew(nk, me, worldId);
  const rule = String(req.rule || "");
  const pct = req.bank_pct === undefined ? 20 : Number(req.bank_pct);
  if (c.leader !== me) {
    throw socError("Only the crew leader can do that.", 7);
  }
  if (["equal", "role", "contribution"].indexOf(rule) < 0 || !(pct >= 0 && pct <= 100) || Math.floor(pct) !== pct) {
    throw socError("Bad request.", 3);
  }
  bankEdit(nk, worldId, c.id, function (v) {
    v.split = { rule: rule, bank_pct: pct };
    bankEntry(v, "rule", me, "", 0, 0, rule + ", " + pct + "% to the bank");
  });
  return JSON.stringify({ ok: true, split: { rule: rule, bank_pct: pct } });
}

// Takes money out of the bank and pays `user` (versioned: never below zero). Throws if the bank can't cover it.
function bankPayOut(nk: nkruntime.Nakama, worldId: string, c: { [key: string]: any }, user: string, amount: number, dirty: boolean,
                    by: string, note: string, count: boolean): number {
  let left = 0;
  let problem = "";
  bankEdit(nk, worldId, c.id, function (v) {
    problem = "";
    const field = dirty ? "dirty" : "clean";
    if (Number(v[field]) < amount) { problem = "funds"; return; }
    v[field] = Number(v[field]) - amount;
    if (count) {
      const day = socDay(socNow());
      const w = v.withdrawn[user] && v.withdrawn[user].day === day ? v.withdrawn[user] : { day: day, amount: 0 };
      w.amount += amount;
      v.withdrawn[user] = w;
    }
    bankEntry(v, "out", by, user, dirty ? 0 : -amount, dirty ? -amount : 0, note);
    left = v[field];
  });
  if (problem !== "") {
    throw socError("The crew bank doesn't have that much.", 8);
  }
  if (!bankPayMember(nk, worldId, user, dirty ? 0 : amount, dirty ? amount : 0, "crew withdrawal")) {
    bankEdit(nk, worldId, c.id, function (v) { v[dirty ? "dirty" : "clean"] += amount; bankEntry(v, "in", "server", user, dirty ? 0 : amount, dirty ? amount : 0, "returned"); });
    throw socError("You don't have a character in this World.", 5);
  }
  return left;
}

function rpcCrewBankWithdraw(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireNoBan(nk, me, "world");
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = bankMyCrew(nk, me, worldId);
  const amount = Number(req.amount);
  const dirty = req.dirty === true;
  if (!(amount > 0) || Math.floor(amount) !== amount || amount > 1e7) {
    throw socError("Bad request.", 3);
  }
  const rules = bankRules(nk);
  const v = bankRead(nk, worldId, c.id) || { frozen: [], withdrawn: {} };
  if ((v.frozen || []).indexOf(me) >= 0) {
    throw socError("Your withdrawals from the crew bank are frozen by your officers.", 7);
  }
  const day = socDay(socNow());
  const used = v.withdrawn && v.withdrawn[me] && v.withdrawn[me].day === day ? Number(v.withdrawn[me].amount) : 0;
  if (used + amount > (rules.limits[socCrewRole(c, me)] || 0)) {
    throw socError("That's over your daily limit for the crew bank.", 8);   // AC3
  }
  if (amount > rules.twoKey) {
    const id = nk.uuidv4();
    bankEdit(nk, worldId, c.id, function (b) {
      b.pending = (b.pending || []).filter(function (p: any) { return p.status === "waiting" && socNow() < p.expires; })
        .concat([{ id: id, kind: "withdraw", by: me, amount: amount, dirty: dirty, at: socNow(), expires: socNow() + SOC_DAY_MS, status: "waiting" }]);
      bankEntry(b, "request", me, me, 0, 0, "withdraw " + amount + (dirty ? " dirty" : "") + ": waiting for a second key");
    });
    return JSON.stringify({ ok: true, pending: id });
  }
  const left = bankPayOut(nk, worldId, c, me, amount, dirty, me, "withdrawal", true);
  return JSON.stringify({ ok: true, balance: left });
}

function rpcCrewBankApprove(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = bankMyCrew(nk, me, worldId);
  const id = String(req.request_id || "");
  if (!bankIsOfficer(c, me)) {
    throw socError("Only the crew leader and officers can do that.", 7);
  }
  let p: any = null;
  let problem = "";
  bankEdit(nk, worldId, c.id, function (v) {
    problem = "";
    p = (v.pending || []).filter(function (x: any) { return x.id === id; })[0] || null;
    if (!p || p.status !== "waiting" || socNow() >= p.expires) { problem = "gone"; return; }
    if (p.by === me) { problem = "self"; return; }            // the second key must be someone else
    p.status = "approved";
    p.approvedBy = me;
  });
  if (problem === "self") {
    throw socError("A second officer has to approve this.", 7);
  }
  if (problem !== "" || !p) {
    throw socError("This request has expired.", 5);
  }
  const undo = function () { bankEdit(nk, worldId, c.id, function (v) { (v.pending || []).forEach(function (x: any) { if (x.id === id) { x.status = "waiting"; } }); }); };
  try {
    if (p.kind === "upgrade") {
      bankBuyUpgrade(nk, worldId, c, String(p.upgrade), p.by + "+" + me);
    } else {
      const fresh = socCrew(nk, c.id);
      const v = bankRead(nk, worldId, c.id) || {};
      if (!fresh || !socCrewHas(fresh, p.by) || (v.frozen || []).indexOf(p.by) >= 0) {
        throw socError("This request has expired.", 5);
      }
      bankPayOut(nk, worldId, c, String(p.by), Number(p.amount), p.dirty === true, p.by + "+" + me, "two-key withdrawal", true);
    }
  } catch (e) {
    undo();
    throw e;
  }
  return JSON.stringify({ ok: true });
}

function rpcCrewBankFreeze(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = bankMyCrew(nk, me, worldId);
  const user = socUserIdFrom(req, "user");
  const frozen = req.frozen !== false;
  const myRole = socCrewRole(c, me);
  const theirRole = socCrewRole(c, user);
  // Officers can freeze members; the leader can freeze officers too. Nobody freezes the leader or themselves.
  if (!bankIsOfficer(c, me) || theirRole === "" || theirRole === "leader" || user === me || (theirRole === "officer" && myRole !== "leader")) {
    throw socError("Only the crew leader and officers can do that.", 7);
  }
  bankEdit(nk, worldId, c.id, function (v) {
    v.frozen = (v.frozen || []).filter(function (x: string) { return x !== user; }).concat(frozen ? [user] : []);
    bankEntry(v, frozen ? "freeze" : "unfreeze", me, user, 0, 0, "");
  });
  return JSON.stringify({ ok: true });
}

// Pays for an upgrade and records it in ONE write, so the money and the upgrade change together (AC5).
function bankBuyUpgrade(nk: nkruntime.Nakama, worldId: string, c: { [key: string]: any }, upgrade: string, by: string): void {
  const price = BANK_UPGRADES[upgrade];
  let problem = "";
  bankEdit(nk, worldId, c.id, function (v) {
    problem = "";
    if ((v.upgrades || []).indexOf(upgrade) >= 0) { problem = "owned"; return; }
    if (Number(v.clean) < price) { problem = "funds"; return; }   // upgrades are paid with clean money
    v.clean = Number(v.clean) - price;
    v.upgrades = (v.upgrades || []).concat([upgrade]);
    bankEntry(v, "upgrade", by, "", -price, 0, upgrade);
  });
  if (problem === "owned") {
    throw socError("Your crew already has this.", 7);
  }
  if (problem !== "") {
    throw socError("The crew bank doesn't have that much.", 8);
  }
}

function rpcCrewUpgradeBuy(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = bankMyCrew(nk, me, worldId);
  const upgrade = String(req.upgrade || "");
  if (BANK_UPGRADES[upgrade] === undefined) {
    throw socError("Bad request.", 3);
  }
  if (c.leader === me) {
    bankBuyUpgrade(nk, worldId, c, upgrade, me);
    return JSON.stringify({ ok: true });
  }
  if (!bankIsOfficer(c, me)) {
    throw socError("Only the crew leader and officers can do that.", 7);
  }
  const id = nk.uuidv4();
  bankEdit(nk, worldId, c.id, function (v) {
    v.pending = (v.pending || []).filter(function (p: any) { return p.status === "waiting" && socNow() < p.expires; })
      .concat([{ id: id, kind: "upgrade", by: me, upgrade: upgrade, at: socNow(), expires: socNow() + SOC_DAY_MS, status: "waiting" }]);
    bankEntry(v, "request", me, "", 0, 0, "upgrade " + upgrade + ": waiting for a second officer");
  });
  return JSON.stringify({ ok: true, pending: id });
}

function rpcCrewBankHeld(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const crewId = String(req.crew_id || "");
  const user = socUserIdFrom(req, "user");
  const release = req.release === true;
  let held: any[] = [];
  bankEdit(nk, worldId, crewId, function (v) {
    held = (v.held || []).filter(function (h: any) { return h.user === user; });
    v.held = (v.held || []).filter(function (h: any) { return h.user !== user; });
    held.forEach(function (h) {
      if (!release) {                              // forfeited: back to the crew
        v.clean += Number(h.clean); v.dirty += Number(h.dirty);
        bankEntry(v, "forfeit", "staff", user, Number(h.clean), Number(h.dirty), "");
      } else {
        bankEntry(v, "release", "staff", user, 0, 0, "");
      }
    });
  });
  if (release) {
    const sum = held.reduce(function (s, h) { return [s[0] + Number(h.clean), s[1] + Number(h.dirty)]; }, [0, 0]);
    if (sum[0] + sum[1] > 0 && !bankPayMember(nk, worldId, user, sum[0], sum[1], "crew share released")) {
      bankEdit(nk, worldId, crewId, function (v) { v.clean += sum[0]; v.dirty += sum[1]; bankEntry(v, "in", "server", user, sum[0], sum[1], "no character to pay"); });
    }
  }
  socAudit(nk, admin, "crew_bank_held", { world: worldId, crew: crewId, target: user, release: release, count: held.length });
  return JSON.stringify({ ok: true, count: held.length });
}

// AC6: the last member leaving disbands the crew; each World's bank is split by the current rule (dirty stays dirty).
// Called from socCrewRemove before the crew record is deleted.
function wldCrewBanksDisband(nk: nkruntime.Nakama, c: { [key: string]: any }): void {
  const idx = nk.storageRead([{ collection: WORLD_STATE, key: "crewbanks_" + c.id, userId: SYSTEM_USER }]);
  const worlds: string[] = idx.length > 0 && socIsArray(socPlain(idx[0].value).worlds) ? socPlain(idx[0].value).worlds : [];
  worlds.forEach(function (worldId) {
    const v = bankRead(nk, worldId, c.id);
    if (v && Number(v.clean) + Number(v.dirty) > 0) {
      bankDistribute(nk, worldId, c, Number(v.clean), Number(v.dirty), {}, "disband", true);
    }
  });
}

function rpcCrewLeaderVote(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const c = socMyCrew(nk, me);
  const candidate = socUserIdFrom(parseJson(payload), "candidate");
  if (!c || socCrewRole(c, me) !== "officer" || socCrewRole(c, candidate) !== "officer") {
    throw socError("Only the crew leader and officers can do that.", 7);
  }
  const now = socNow();
  let replaced = false;
  socCrewEdit(nk, c.id, function (v) {
    replaced = false;
    const votes = (socIsArray(v.leaderVotes) ? v.leaderVotes : []).filter(function (x: any) {
      return x.by !== me && now - Number(x.at) < SOC_DAY_MS && (v.officers || []).indexOf(x.by) >= 0;
    }).concat([{ by: me, for: candidate, at: now }]);
    const officers = (v.officers || []).length;
    const forIt = votes.filter(function (x: any) { return x.for === candidate; }).length;
    // A majority of officers, and at least two, within 24 hours.
    if (forIt >= 2 && forIt * 2 > officers) {
      const old = v.leader;
      v.leader = candidate;
      v.officers = (v.officers || []).filter(function (x: string) { return x !== candidate; }).concat([old]);
      v.leaderVotes = [];
      replaced = true;
    } else {
      v.leaderVotes = votes;
    }
  });
  return JSON.stringify({ ok: true, replaced: replaced });
}

// Account deletion: no player id stays in their crew's banks. Held shares go back to the crew.
function wldCrewBankForget(nk: nkruntime.Nakama, me: string): void {
  const c = socMyCrew(nk, me);
  if (!c) {
    return;
  }
  const idx = nk.storageRead([{ collection: WORLD_STATE, key: "crewbanks_" + c.id, userId: SYSTEM_USER }]);
  const worlds: string[] = idx.length > 0 && socIsArray(socPlain(idx[0].value).worlds) ? socPlain(idx[0].value).worlds : [];
  worlds.forEach(function (worldId) {
    bankEdit(nk, worldId, c.id, function (v) {
      (v.held || []).forEach(function (h: any) {
        if (h.user === me) { v.clean += Number(h.clean); v.dirty += Number(h.dirty); }
      });
      v.held = (v.held || []).filter(function (h: any) { return h.user !== me; });
      v.frozen = (v.frozen || []).filter(function (x: string) { return x !== me; });
      v.pending = (v.pending || []).filter(function (p: any) { return p.by !== me; });
      delete v.withdrawn[me];
      (v.ledger || []).forEach(function (e: any) {
        if (e.user === me) { e.user = ""; }
        e.by = String(e.by).split("+").map(function (x: string) { return x === me ? "" : x; }).join("+");
      });
    });
  });
}
