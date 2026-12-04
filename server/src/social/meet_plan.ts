// Planning to meet in real life (DATE-011, decision D-1066). A connected pair can each mark "we plan to meet", but
// only after ticking the safety checklist every time (the phone shows it again; the server refuses a mark without
// all four ticks). Nothing here ever asks for, stores or shares a location (AC3): the only data is who marked and when.
//
//   meet_plan_status {with}           → {me, both, verified: {me, them}, checks}
//   meet_plan_set    {with, checks}   → status     checks must hold every id in MEET_CHECKS
//   meet_plan_clear  {with}           → status     take my mark back, any time
//
// Their mark alone is never shown (only `both`), so nobody is pushed. Not verified → the phone shows a warning.

const MEET_PLANS = "meet_plans";
const MEET_CHECKS = ["verified", "video_call", "public_place", "trusted_contact"];

function socMeetOther(ctx: nkruntime.Context, nk: nkruntime.Nakama, payload: string): string[] {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const other = socUserIdFrom(parseJson(payload), "with");
  if (other === "" || other === me || isBlocked(nk, me, other) || !socAreConnected(nk, me, other)) {
    throw socError("Not found.", 5);
  }
  return [me, other];
}

function socMeetStatus(nk: nkruntime.Nakama, me: string, other: string): { [key: string]: any } {
  const f = nk.storageRead([{ collection: MEET_PLANS, key: socPairKey(me, other), userId: SYSTEM_USER }]);
  const marks = f.length > 0 ? (socPlain(f[0].value).marks || {}) : {};
  return {
    me: !!marks[me], both: !!marks[me] && !!marks[other],
    verified: { me: socRead(nk, me, "verification").selfie === true, them: socRead(nk, other, "verification").selfie === true },
    checks: MEET_CHECKS,
  };
}

function rpcMeetPlanStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const p = socMeetOther(ctx, nk, payload);
  return JSON.stringify(socMeetStatus(nk, p[0], p[1]));
}

function rpcMeetPlanSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const p = socMeetOther(ctx, nk, payload);
  const me = p[0];
  const other = p[1];
  const ticked = parseJson(payload).checks;
  const list: string[] = socIsArray(ticked) ? ticked.map(String) : [];
  if (!MEET_CHECKS.every(function (c) { return list.indexOf(c) >= 0; })) {
    throw socError("Go through the safety checklist first.", 3);
  }
  let both = false;
  socUpdate(nk, [{ collection: MEET_PLANS, userId: SYSTEM_USER, key: socPairKey(me, other), edit: function (v) {
    v.marks = v.marks || {};
    v.marks[me] = socNow();             // when, nothing else: no place, no time of the meeting, no location
    both = !!v.marks[other];
  } }]);
  if (both) {
    socMemoryAdd(nk, me, other, "planning_to_meet", {}, "planning_to_meet");
  }
  return JSON.stringify(socMeetStatus(nk, me, other));
}

function rpcMeetPlanClear(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const p = socMeetOther(ctx, nk, payload);
  socUpdate(nk, [{ collection: MEET_PLANS, userId: SYSTEM_USER, key: socPairKey(p[0], p[1]), edit: function (v) {
    v.marks = v.marks || {};
    delete v.marks[p[0]];
  } }]);
  return JSON.stringify(socMeetStatus(nk, p[0], p[1]));
}

// Goes with the Memory Book when the connection is removed, blocked or an account is deleted.
function socMeetForget(nk: nkruntime.Nakama, a: string, b: string): void {
  const key = { collection: MEET_PLANS, key: socPairKey(a, b), userId: SYSTEM_USER };
  if (nk.storageRead([key]).length > 0) {
    nk.storageDelete([key]);
  }
}
