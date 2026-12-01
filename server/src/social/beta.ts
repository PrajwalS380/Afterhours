// Closed-beta invite codes (Agent B task B-26, Stage 2 exit "closed playtest with friends"). Decision D-136.
//
// While the remote-config switch `beta_gate` is true, a new account must redeem a valid code before accountReady()
// is true (account.ts calls socBetaOk). Turning `beta_gate` off (or leaving it unset) opens the game to everyone.
//
// Players:
//   beta_status                → {gate_on, redeemed}
//   beta_redeem {code}         → {ok}                     5 tries an hour, 20 a day (codes can't be guessed anyway)
//   beta_my_codes              → {codes: [{code, used, expires_at}], left}   3 personal single-use codes per tester
// Admins:
//   beta_code_create {uses: 1…1000, days: 1…90} → {code, uses, expires_at}
//   beta_codes_list                              → {codes: [{code, kind, uses_left, uses, expires_at, revoked}]}
//   beta_code_revoke {code}                      → {ok}
//   beta_grant {user_id}                         → {ok}  let an existing account in without a code
//
// Codes look like AH-7KQM-2XTP: 8 random characters from 31 easy-to-read letters and digits (no 0/O, 1/I/L),
// about 850 billion combinations, made from Nakama's random UUIDs. Who used a personal code is never shown.

const BETA = "beta_codes";
const BETA_ALPHABET = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";
const BETA_PERSONAL = 3;
const BETA_PERSONAL_DAYS = 30;
const BETA_INDEX_MAX = 2000;

function socBetaGateOn(nk: nkruntime.Nakama): boolean {
  return socTuning(nk).beta_gate === true;
}

// Called by accountReady (account.ts): true when the beta gate is off or this player is in.
function socBetaOk(nk: nkruntime.Nakama, userId: string): boolean {
  if (!socBetaGateOn(nk)) {
    return true;
  }
  return Number(socRead(nk, userId, "beta").redeemed_at || 0) > 0;
}

function socBetaNewCode(nk: nkruntime.Nakama): string {
  const hex = nk.uuidv4().replace(/-/g, "") + nk.uuidv4().replace(/-/g, "");
  let out = "";
  for (let i = 0; out.length < 8 && i + 1 < hex.length; i += 2) {
    const n = parseInt(hex.substring(i, i + 2), 16);
    if (n < 248) {                                  // 248 = 8 × 31: keeps every character equally likely
      out += BETA_ALPHABET.charAt(n % 31);
    }
  }
  return "AH-" + out.substring(0, 4) + "-" + out.substring(4, 8);
}

function socBetaNormalize(raw: any): string {
  const s = String(raw || "").toUpperCase().replace(/[^A-Z0-9]/g, "");
  const body = s.indexOf("AH") === 0 && s.length === 10 ? s.substring(2) : s;
  return body.length === 8 ? "AH-" + body.substring(0, 4) + "-" + body.substring(4) : "";
}

function socBetaCreate(nk: nkruntime.Nakama, by: string, kind: string, uses: number, expiresAt: number): { [key: string]: any } {
  for (let attempt = 0; attempt < 5; attempt++) {
    const code = socBetaNewCode(nk);
    const value = { code: code, kind: kind, owner: kind === "personal" ? by : "", created_by: by, created_at: socNow(),
      expires_at: expiresAt, uses_left: uses, uses: 0, revoked: false };
    try {
      nk.storageWrite([{ collection: BETA, key: code, userId: SYSTEM_USER, value: value, version: "*", permissionRead: 0, permissionWrite: 0 }]);
    } catch (e) {
      continue;                                   // the same code already exists (very unlikely): make another
    }
    socUpdate(nk, [{ collection: BETA, userId: SYSTEM_USER, key: "index", edit: function (v) {
      v.items = socItems(v).concat([{ code: code, kind: kind }]).slice(-BETA_INDEX_MAX);
    } }]);
    return value;
  }
  throw socError("Busy right now. Try again.", 8);
}

function rpcBetaStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);
  return JSON.stringify({ gate_on: socBetaGateOn(nk), redeemed: Number(socRead(nk, me, "beta").redeemed_at || 0) > 0 });
}

function rpcBetaRedeem(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);                    // before accountReady: this is how a new account gets in
  if (Number(socRead(nk, me, "beta").redeemed_at || 0) > 0) {
    return JSON.stringify({ ok: true });
  }
  socRateLimit(nk, me, "beta_try_hour", 5, 60 * 60 * 1000, "Too many tries. Wait an hour and check the code with your friend.");
  socRateLimit(nk, me, "beta_try_day", 20, SOC_DAY_MS, "Too many tries today. Try again tomorrow.");
  const code = socBetaNormalize(parseJson(payload).code);
  const bad = "That code doesn't work. Check it with the friend who sent it.";
  if (code === "") {
    throw socError(bad, 3);
  }
  const now = socNow();
  let problem = "";
  let invitedBy = "";
  try {
    socEditIfExistsIn(nk, BETA, SYSTEM_USER, code, function (v) {
      problem = "";
      if (v.revoked === true || now >= Number(v.expires_at) || Number(v.uses_left) <= 0) {
        problem = bad;                            // the same answer whatever is wrong with it
        return;
      }
      if (v.owner === me) {
        problem = "That's one of your own codes. Send it to a friend.";
        return;
      }
      v.uses_left = Number(v.uses_left) - 1;
      v.uses = Number(v.uses || 0) + 1;
      invitedBy = v.kind === "personal" ? String(v.owner) : "";
    });
  } catch (e) {
    problem = bad;
  }
  const found = nk.storageRead([{ collection: BETA, key: code, userId: SYSTEM_USER }]);
  if (found.length === 0) {
    problem = bad;
  }
  if (problem !== "") {
    throw socError(problem, 3);
  }
  socUpdate(nk, [{ userId: me, key: "beta", edit: function (v) {
    v.redeemed_at = now;
    v.code = code;
    if (invitedBy !== "") {
      v.invited_by = invitedBy;                   // for trust checks (B-29); never shown to players
    }
  } }]);
  logger.info("beta code redeemed");             // no ids or codes in logs
  return JSON.stringify({ ok: true });
}

function rpcBetaMyCodes(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);
  if (!accountReady(nk, me)) {
    throw socError("Confirm your age and accept the terms first.", 7);
  }
  const now = socNow();
  let mine = socRead(nk, me, "beta_codes").codes || [];
  if (mine.length < BETA_PERSONAL) {
    const made: string[] = [];
    for (let i = mine.length; i < BETA_PERSONAL; i++) {
      made.push(socBetaCreate(nk, me, "personal", 1, now + BETA_PERSONAL_DAYS * SOC_DAY_MS).code);
    }
    socUpdate(nk, [{ userId: me, key: "beta_codes", edit: function (v) {
      v.codes = (socIsArray(v.codes) ? v.codes : []).concat(made).slice(0, BETA_PERSONAL);
    } }]);
    mine = socRead(nk, me, "beta_codes").codes || [];
  }
  const found = mine.length > 0 ? nk.storageRead(mine.map(function (c: string) { return { collection: BETA, key: c, userId: SYSTEM_USER }; })) : [];
  const codes = found.map(function (o) {
    const v = socPlain(o.value);
    return { code: v.code, used: Number(v.uses || 0) > 0, expires_at: Number(v.expires_at), expired: now >= Number(v.expires_at) };
  });
  return JSON.stringify({ codes: codes, left: codes.filter(function (c: any) { return !c.used && !c.expired; }).length });
}

function rpcBetaCodeCreate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const uses = socTuneNum(req.uses, 1, 1, 1000);
  const days = socTuneNum(req.days, 14, 1, 90);
  const v = socBetaCreate(nk, admin, "admin", uses, socNow() + days * SOC_DAY_MS);
  socAudit(nk, admin, "beta_code_create", { uses: uses, days: days });
  return JSON.stringify({ code: v.code, uses: uses, expires_at: v.expires_at });
}

function rpcBetaCodesList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const f = nk.storageRead([{ collection: BETA, key: "index", userId: SYSTEM_USER }]);
  const index = (f.length > 0 ? socItems(socPlain(f[0].value)) : []).slice(-200);
  const found = index.length > 0 ? nk.storageRead(index.map(function (it: any) { return { collection: BETA, key: String(it.code), userId: SYSTEM_USER }; })) : [];
  return JSON.stringify({ codes: found.map(function (o) {
    const v = socPlain(o.value);
    return { code: v.code, kind: v.kind, uses_left: v.uses_left, uses: v.uses, expires_at: v.expires_at, revoked: v.revoked === true };
  }).reverse() });
}

function rpcBetaCodeRevoke(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const code = socBetaNormalize(parseJson(payload).code);
  if (code === "" || nk.storageRead([{ collection: BETA, key: code, userId: SYSTEM_USER }]).length === 0) {
    throw socError("No such code.", 5);
  }
  socEditIfExistsIn(nk, BETA, SYSTEM_USER, code, function (v) { v.revoked = true; });
  socAudit(nk, admin, "beta_code_revoke", {});
  return JSON.stringify({ ok: true });
}

function rpcBetaGrant(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const user = socUserIdFrom(parseJson(payload), "user_id");
  if (user === "") {
    throw socError("Unknown player.", 3);
  }
  socUpdate(nk, [{ userId: user, key: "beta", edit: function (v) {
    if (!v.redeemed_at) {
      v.redeemed_at = socNow();
      v.code = "granted";
    }
  } }]);
  socAudit(nk, admin, "beta_grant", { user: user });
  return JSON.stringify({ ok: true });
}

// Account deletion (B-5): unused personal codes stop working.
function socBetaForget(nk: nkruntime.Nakama, userId: string): void {
  const mine: string[] = socRead(nk, userId, "beta_codes").codes || [];
  for (let i = 0; i < mine.length; i++) {
    socEditIfExistsIn(nk, BETA, SYSTEM_USER, String(mine[i]), function (v) { v.revoked = true; });
  }
}
