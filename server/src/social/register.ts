// Social features (Stage 2): profiles, connections, vouches, account deletion. Owned by Agent B.
//
// IMPORTANT — how Nakama finds functions: when the module loads, Nakama reads the code of InitModule (main.ts)
// and looks for plain statements like  initializer.registerRpc("id", someFunction);  directly in its body.
// A registration made inside another function (or inside an `if`) is NOT found, and Nakama refuses to start
// ("function key could not be extracted"). So the registrations themselves must be lines in InitModule.
//
// This file is the list of those lines. main.ts must contain, directly inside InitModule, one line per entry:
//   initializer.registerRpc("<id>", <function>);            for socialRpcList()
//   initializer.<register hook>(<function>);                 for socialHookList()
// server/test/social_wiring.test.js prints any line that is still missing from main.ts.

function socialRpcList(): string[][] {
  return [
    // B-1: profiles, usernames, privacy, online status (social/profile.ts)
    ["username_check", "rpcUsernameCheck"],
    ["username_set", "rpcUsernameSet"],
    ["profile_get", "rpcProfileGet"],
    ["profile_update", "rpcProfileUpdate"],
    ["privacy_get", "rpcPrivacyGet"],
    ["privacy_set", "rpcPrivacySet"],
    ["presence_update", "rpcPresenceUpdate"],
  ];
}

function socialHookList(): string[][] {
  return [
    // B-1: players can't change username / display name / avatar URL / location through Nakama's own API
    ["registerBeforeUpdateAccount", "beforeUpdateAccountSocial"],
  ];
}

// Called from InitModule. Deliberately registers nothing (see above); kept so main.ts compiles unchanged.
function registerSocialRpcs(initializer: nkruntime.Initializer): void {
}
