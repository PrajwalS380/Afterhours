// Google sign-in, server side (Agent B task B-27). Decision D-137. Owner setup: docs/ops/google-signin.md.
//
//   Nakama's own "authenticate Google" API → beforeAuthenticateGoogleSocial:
//       refused unless the server variable AH_ALLOW_GOOGLE_AUTH is "true" (off by default, until the owner has made
//       the free Google Cloud OAuth client); the username a client sends is cleared, like device sign-in, so names are
//       only ever chosen through username_set (D-100).
//   account_link_google {token} → {ok}
//       links Google to the signed-in (device) account, so a tester keeps their progress when the app moves to Google
//       sign-in. 5 tries an hour. A Google account already linked to someone else is refused.
// Nothing about the Google account (email, name, photo) is stored by our code or shown to anyone.

function socGoogleAllowed(ctx: nkruntime.Context): boolean {
  return !!ctx && !!ctx.env && ctx.env["AH_ALLOW_GOOGLE_AUTH"] === "true";
}

function beforeAuthenticateGoogleSocial(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama,
                                        data: nkruntime.AuthenticateGoogleRequest): nkruntime.AuthenticateGoogleRequest {
  if (!socGoogleAllowed(ctx)) {
    logger.warn("Rejected Google sign-in: AH_ALLOW_GOOGLE_AUTH is not true on this server.");
    throw socError("Google sign-in isn't switched on yet.", 9);
  }
  data.username = undefined;                       // usernames only through username_set (D-100)
  return data;
}

function rpcAccountLinkGoogle(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);
  if (!socGoogleAllowed(ctx)) {
    throw socError("Google sign-in isn't switched on yet.", 9);
  }
  const token = String(parseJson(payload).token || "");
  if (token.length < 20 || token.length > 4096) {
    throw socError("That Google sign-in didn't work. Try again.", 3);
  }
  socRateLimit(nk, me, "link_google", 5, 60 * 60 * 1000, "Too many tries. Wait an hour and try again.");
  try {
    nk.linkGoogle(me, token);
  } catch (e) {
    const text = String((e as any).message || e).toLowerCase();
    logger.warn("account_link_google refused");    // no token, ids or Google details in logs
    if (text.indexOf("already") >= 0 || text.indexOf("in use") >= 0) {
      throw socError("That Google account is already used by another player.", 6);
    }
    throw socError("That Google sign-in didn't work. Try again.", 3);
  }
  socUpdate(nk, [{ userId: me, key: "google", edit: function (v) { v.linked_at = socNow(); } }]);
  return JSON.stringify({ ok: true });
}
