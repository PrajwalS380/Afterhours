// Sentences, fines, bail and redemption (DR-062, ₹0 code per D-203). Decision D-188.
//
//   sentence_get {world_id}        → {in_jail, until, remaining_s, minutes, fine_to_skip, work_off_left_min}
//   fine_pay {world_id}            → {ok, paid}   pay 1.5× the court fine instead of the time (a World-money sink)
//   bail_post {world_id, case_id}  → {ok, paid}   before trial: 2× the fine, held; back if acquitted or present at trial
//   redemption_status {world_id}   → {clean_nights, community_jobs, needs: {nights, jobs}, reformed, academy}
//   jail_work_report {world_id, user_id, minutes, ref}   SERVERS ONLY: prison work takes time off, at most 30 % (DR-061)
//   escape_report {world_id, user_id, success, ref}      SERVERS ONLY: a successful escape frees you (and is a crime);
//                                                        a failed one adds 10 minutes, never past 60 (DR-063)
//   community_job_report {world_id, user_id, ref}        SERVERS ONLY: a community job toward redemption
// Sentence (AC1, data): minutes = 5 × severity × repeat factor, capped at 60; fine = 500 × severity × repeat.
// Severity = the worst crime in the player's last 7 days of Heat (robbery 2, assault on police 3, heist 4, escape 2,
// outlaw race 1); repeat factor = 1 + 0.5 per earlier conviction. Time is a release time, so it runs while offline
// and survives restarts (AC2); release is applied on the next read. Fines and bail are World money with ledger rows
// (AC3). Redemption: 5 clean city nights and 3 community jobs after release → Heat counts half for life and the police
// academy opens; any new crime resets it (AC5).

const JUSTICE_SEVERITY: { [crime: string]: number } = { outlaw_race: 1, robbery: 2, escape: 2, assault_police: 3, heist: 4 };
const JUSTICE_CAP_MIN = 60;
const JUSTICE_REDEEM = { nights: 5, jobs: 3 };

function justiceRules(nk: nkruntime.Nakama): { perSeverity: number; finePer: number; repeat: number; cap: number } {
  const t = socTuneObj(socTuning(nk).world_justice);
  return { perSeverity: socTuneNum(t.minutes_per_severity, 5, 1, 30), finePer: socTuneNum(t.fine_per_severity, 500, 0, 100000),
    repeat: socTuneNum(t.repeat_percent, 50, 0, 200) / 100, cap: Math.min(JUSTICE_CAP_MIN, socTuneNum(t.cap_minutes, 60, 1, 60)) };
}

// The sentence for this player now (pure from the character): {minutes, fine}.
function justiceSentenceFor(nk: nkruntime.Nakama, ch: { [key: string]: any }, now: number): { minutes: number; fine: number; severity: number } {
  const r = justiceRules(nk);
  let severity = 2;
  ((ch.heat_p || {}).recent || []).forEach(function (x: any) {
    if (now - Number(x.at) < 7 * SOC_DAY_MS && JUSTICE_SEVERITY[x.reason] !== undefined) { severity = Math.max(severity, JUSTICE_SEVERITY[x.reason]); }
  });
  const repeat = 1 + r.repeat * Number(ch.convictions || 0);
  return { minutes: Math.min(r.cap, Math.round(r.perSeverity * severity * repeat)), fine: Math.round(r.finePer * severity * repeat), severity: severity };
}

// Applies a release whose time has come (AC2: "release applied on next load"). Inside a character edit.
function justiceTick(w: any, v: { [key: string]: any }, now: number): void {
  if (v.jail && now >= Number(v.jail.until)) {
    v.redemption = { fromNight: nightAt(w, now).night, jobs: 0, refs: [] };   // a fresh start toward redemption
    v.jail = null;
  }
}

// DR-060 verdict → sentence or acquittal, and the bail decision (AC4).
function justiceOnVerdict(nk: nkruntime.Nakama, worldId: string, t: { [key: string]: any }): void {
  const w = wldRecord(nk, worldId);
  if (!w || !wldChar(nk, t.suspect, worldId)) {
    return;
  }
  const now = socNow();
  const present = (t.present || []).indexOf(t.suspect) >= 0;
  let refund = 0;
  let forfeit = 0;
  socCharEdit(nk, t.suspect, worldId, function (v) {
    refund = 0; forfeit = 0;
    justiceTick(w, v, now);
    if (v.bail && v.bail.case === t.caseId) {
      if (!t.verdict.guilty || present) { refund = Number(v.bail.amount); } else { forfeit = Number(v.bail.amount); }
      v.bail = null;
    }
    if (t.verdict.guilty) {
      const s = justiceSentenceFor(nk, v, now);
      v.jail = { case: t.caseId, from: now, until: now + s.minutes * 60000, minutes: s.minutes, fine: s.fine, workOff: 0, escapes: 0 };
      v.convictions = Number(v.convictions || 0) + 1;
      v.safe_until = Math.max(Number(v.safe_until || 0), v.jail.until);   // DR-017: no bounties while in jail
      v.redemption = null;
    } else if (t.appeal === true && v.jail && v.jail.case === t.caseId) {
      v.jail = null;                                   // acquitted on appeal: freed
      v.convictions = Math.max(0, Number(v.convictions || 0) - 1);
    }
  });
  if (refund > 0) {
    wldPayTo(nk, t.suspect, worldId, refund, "bail_refund:" + t.caseId, "bail refund");
  }
  if (forfeit > 0) {
    wldLedgerAdd(nk, t.suspect, worldId, [{ at: now, change: 0, balance: Number((wldChar(nk, t.suspect, worldId) || {}).money || 0),
      source: "bail_forfeit:" + t.caseId, reason: "bail forfeited (" + forfeit + ")" }]);
  }
}

function justiceMine(nk: nkruntime.Nakama, me: string, worldId: string): { [key: string]: any } {
  const w = wldRecord(nk, worldId);
  if (!w || !wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  let out: any = null;
  socCharEdit(nk, me, worldId, function (v) { justiceTick(w, v, socNow()); out = JSON.parse(JSON.stringify(v)); });
  return out;
}

function rpcSentenceGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const v = justiceMine(nk, me, String(parseJson(payload).world_id || ""));
  const j = v.jail;
  const now = socNow();
  if (!j) {
    return JSON.stringify({ in_jail: false });
  }
  return JSON.stringify({ in_jail: true, until: j.until, remaining_s: Math.max(0, Math.ceil((j.until - now) / 1000)), minutes: j.minutes,
    fine_to_skip: Math.round(j.fine * 1.5), work_off_left_min: Math.max(0, Math.floor(j.minutes * 0.3) - Number(j.workOff || 0)) });
}

function rpcFinePay(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const v = justiceMine(nk, me, worldId);
  if (!v.jail) {
    throw socError("You're not serving a sentence.", 7);
  }
  const amount = Math.round(Number(v.jail.fine) * 1.5);
  wldSpend(nk, me, worldId, amount, "fine", "sentence:" + v.jail.case);   // can't afford → "Not enough money.": serve the time
  const w = wldRecord(nk, worldId);
  socCharEdit(nk, me, worldId, function (c) {
    if (c.jail) { c.jail.until = socNow(); c.safe_until = socNow(); }
    justiceTick(w, c, socNow());
  });
  return JSON.stringify({ ok: true, paid: amount });
}

function rpcBailPost(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = caseRead(nk, worldId, String(req.case_id || ""));
  const v = justiceMine(nk, me, worldId);
  if (!c || c.suspect !== me || ["submitted", "trial"].indexOf(c.status) < 0 || (v.bail && v.bail.case === c.id)) {
    throw socError("Bail isn't available for this case.", 7);
  }
  const amount = justiceSentenceFor(nk, v, socNow()).fine * 2;
  wldSpend(nk, me, worldId, amount, "bail", "bail:" + c.id);        // AC3: ledger row; held until the trial
  socCharEdit(nk, me, worldId, function (x) { x.bail = { case: c.id, amount: amount, at: socNow() }; });
  return JSON.stringify({ ok: true, paid: amount });
}

function justiceServer(ctx: nkruntime.Context, nk: nkruntime.Nakama, payload: string): { worldId: string; user: string; ref: string; req: any; w: any } {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user_id");
  const ref = String(req.ref || "");
  const w = wldRecord(nk, worldId);
  if (!w || user === "" || !wldChar(nk, user, worldId) || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref)) {
    throw socError("Bad request.", 3);
  }
  return { worldId: worldId, user: user, ref: ref, req: req, w: w };
}

function justiceRefSeen(v: { [key: string]: any }, ref: string): boolean {
  const refs: string[] = socIsArray(v.justice_refs) ? v.justice_refs : [];
  if (refs.indexOf(ref) >= 0) { return true; }
  v.justice_refs = refs.concat([ref]).slice(-200);
  return false;
}

function rpcJailWorkReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = justiceServer(ctx, nk, payload);
  const minutes = Math.max(0, Math.min(60, Math.floor(Number(s.req.minutes) || 0)));
  let off = 0;
  socCharEdit(nk, s.user, s.worldId, function (v) {
    off = 0;
    justiceTick(s.w, v, socNow());
    if (!v.jail || justiceRefSeen(v, s.ref)) { return; }
    off = Math.min(minutes, Math.floor(v.jail.minutes * 0.3) - Number(v.jail.workOff || 0));   // at most 30 % off
    off = Math.max(0, off);
    v.jail.workOff = Number(v.jail.workOff || 0) + off;
    v.jail.until -= off * 60000;
    v.safe_until = v.jail.until;
    justiceTick(s.w, v, socNow());
  });
  return JSON.stringify({ ok: true, minutes_off: off });
}

function rpcEscapeReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = justiceServer(ctx, nk, payload);
  const success = s.req.success === true;
  let changed = "";
  socCharEdit(nk, s.user, s.worldId, function (v) {
    changed = "";
    justiceTick(s.w, v, socNow());
    if (!v.jail || justiceRefSeen(v, s.ref)) { return; }
    if (success) {
      v.jail = null; v.safe_until = socNow(); changed = "escaped";
    } else {
      // AC6: a failed escape adds 10 minutes, never past the 60-minute cap of the whole sentence.
      const capUntil = Number(v.jail.from) + JUSTICE_CAP_MIN * 60000;
      v.jail.until = Math.min(capUntil, Number(v.jail.until) + 10 * 60000);
      v.jail.minutes = Math.round((v.jail.until - v.jail.from) / 60000);
      v.safe_until = v.jail.until;
      changed = "caught";
    }
  });
  if (changed === "escaped") {
    rpcHeatEvent({ env: {}, node: "" } as any, logger, nk, JSON.stringify({ world_id: s.worldId, user_id: s.user, crime: "escape", ref: "escape:" + s.ref }));
  }
  return JSON.stringify({ ok: true, result: changed });
}

function rpcCommunityJobReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = justiceServer(ctx, nk, payload);
  let jobs = 0;
  socCharEdit(nk, s.user, s.worldId, function (v) {
    justiceTick(s.w, v, socNow());
    if (!v.redemption || v.jail || justiceRefSeen(v, s.ref)) { jobs = v.redemption ? v.redemption.jobs : 0; return; }
    v.redemption.jobs = Number(v.redemption.jobs || 0) + 1;
    jobs = v.redemption.jobs;
    justiceRedeemCheck(s.w, v, socNow());
  });
  return JSON.stringify({ ok: true, jobs: jobs });
}

function justiceCleanNights(w: any, v: { [key: string]: any }, now: number): number {
  if (!v.redemption) { return 0; }
  return Math.max(0, nightAt(w, now).night - Number(v.redemption.fromNight));
}

function justiceRedeemCheck(w: any, v: { [key: string]: any }, now: number): void {
  if (v.redemption && !v.reformed && justiceCleanNights(w, v, now) >= JUSTICE_REDEEM.nights && Number(v.redemption.jobs) >= JUSTICE_REDEEM.jobs) {
    v.reformed = true;                                // Heat counts half from now on (heat.ts)
    v.academy = true;                                 // the police academy option
  }
}

function rpcRedemptionStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  justiceMine(nk, me, worldId);
  let out: any = {};
  socCharEdit(nk, me, worldId, function (v) {
    justiceRedeemCheck(w, v, socNow());
    out = { clean_nights: justiceCleanNights(w, v, socNow()), community_jobs: v.redemption ? Number(v.redemption.jobs || 0) : 0,
      needs: JUSTICE_REDEEM, reformed: v.reformed === true, academy: v.academy === true, started: !!v.redemption };
  });
  return JSON.stringify(out);
}
