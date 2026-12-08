// Deletion requests from the web page (ACC-009 AC3, decision D-1028). People who can't open the app email the
// address on https://<server>/delete-account with their username. A moderator checks the request came from the
// account's owner (a reply from the same address), then deletes the account here. It runs the SAME cleanup as the
// player's own account_delete (D-109: social data on both sides, reports kept 180 days), then deletes the account.
//
//   mod_account_delete {username, confirm: "DELETE", reason} (moderators) → {ok}
// Audited (who, a keyed hash of which account, why). A moderator can't delete their own account this way.

function rpcModAccountDelete(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const name = String(req.username || "").trim().toLowerCase().substring(0, 40);
  const reason = String(req.reason || "").trim().substring(0, 300);
  if (name === "" || String(req.confirm || "") !== "DELETE" || reason === "") {
    throw socError("Give the username, a reason, and confirm with DELETE.", 3);
  }
  const owner = socNameOwner(nk, name);
  const target = owner ? String(socPlain(owner.value).userId || "") : "";
  if (target === "") {
    throw socError("No player has that username.", 5);
  }
  if (target === admin) {
    throw socError("Delete your own account from your profile.", 3);
  }
  socDeleteSocialData(nk, target);
  nk.accountDeleteId(target, false);
  // The audit keeps a keyed hash, not the id: the deleted person's data must not outlive D-109's periods.
  const hashed = nk.base64UrlEncode(nk.hmacSha256Hash("deleted|" + target, mysSalt(nk)), false);
  socAudit(nk, admin, "account_delete_request", { target_hash: hashed, reason: reason });
  logger.info("mod_account_delete: one account deleted");   // telemetry: deletions (count only)
  return JSON.stringify({ ok: true });
}
