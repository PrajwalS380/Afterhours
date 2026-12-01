// Social features (Stage 2): profiles, connections, vouches, account deletion.
// Owned by Agent B (docs/team/agent-b-tasks.md). Register every social RPC here, not in main.ts,
// so the two agents never edit the same lines.
function registerSocialRpcs(initializer: nkruntime.Initializer): void {
  // B-1: profiles, usernames, privacy, online status (social/profile.ts)
  initializer.registerRpc("username_check", rpcUsernameCheck);
  initializer.registerRpc("username_set", rpcUsernameSet);
  initializer.registerRpc("profile_get", rpcProfileGet);
  initializer.registerRpc("profile_update", rpcProfileUpdate);
  initializer.registerRpc("privacy_get", rpcPrivacyGet);
  initializer.registerRpc("privacy_set", rpcPrivacySet);
  initializer.registerRpc("presence_update", rpcPresenceUpdate);
  // Test fakes of Nakama may not have this hook; the real server always does.
  if (typeof initializer.registerBeforeUpdateAccount === "function") {
    initializer.registerBeforeUpdateAccount(beforeUpdateAccountSocial);
  }
}
