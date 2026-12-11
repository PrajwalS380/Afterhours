# Push notifications — owner setup (free)

This guide is for the owner (Prajwal). It works from a phone browser. **Cost: ₹0.** Firebase Cloud Messaging is free;
don't add billing.

**What the server already does (B-37, D-147):** it can send pushes such as "New message from nova" through Firebase.
It stays **off** until all of these are true:
1. the server has a Firebase key (steps 1–3);
2. the remote-config flag `push` is on (step 4);
3. the player has opted in inside the app, and the app has registered the phone. The Android plugin and the in-app
   switch are Lead work for later.

Pushes never include message text. Do-not-disturb and quiet hours are respected (stored, no buzz), and a chat burst
buzzes at most once a minute.

## 1. Make a Firebase project
1. Open <https://console.firebase.google.com/> and sign in with the account that owns AFTERHOURS.
2. **Add project** and name it `afterhours`. You can reuse the Google Cloud project from `google-signin.md`.
   Google Analytics: **off** (we don't need it).
3. In the project: **Build → Cloud Messaging** is on by default. Nothing to pay.

## 2. Add the Android app (needed later by the Lead's plugin)
1. Project overview → **Add app → Android**.
2. Package name: the app's package name (ask the Lead).
3. Download `google-services.json` and give it to the Lead. **Don't put it in git**; it's set up through CI secrets.

## 3. The server key (a service account)
1. Project settings (gear icon) → **Service accounts** → **Generate new private key**. A `.json` file downloads.
2. **This file is a secret.** Never paste it into chat, an issue or git.
3. Ask the Lead to add two Nakama runtime variables on the dev server, in the server's `.env` file, which isn't in git:
   - `AH_FCM_PROJECT` = the project ID (Project settings → General);
   - `AH_FCM_SERVICE_ACCOUNT` = the whole contents of the `.json` file, on one line.

## 4. Switch it on
With an admin account, set the remote-config flag `push` to on (`config_set` with `flags: {"push": {"enabled": true}}`).
To switch pushes off at once for everyone, set `kill: true` on that flag. Nothing needs to be redeployed.

## 5. Checks
- `push_get` shows `available: true` once the key and the flag are set.
- A tester who opted in gets "New message from …" when a connection writes. With do-not-disturb on, nothing buzzes.
- If the key is wrong, nothing breaks: notifications still appear inside the app, and the server logs "push not sent"
  (no names or tokens).

## Questions for the owner
- Which kinds should push? My default: messages, connection requests and accepts, date invites and accepts, party and
  crew invites, incoming calls, and an anonymous vouch. Never report outcomes or moderation.

## The app side (D-1180)
- Profile → Do not disturb shows **"Notifications on this phone"** only when the app has the push plugin **and** the
  server says pushes are available (Firebase key set, flag `push` on). Opt-in: off until the player turns it on.
- Turning it on asks Android for permission (Android 13+), gets the phone's push token, registers it
  (`push_register`) and opts in (`push_settings`). Turning it off removes the token from the server.

## Android plugin (Lead, still to build)
A Godot Android plugin (v2, AAR) named **`AfterhoursPush`**, using Firebase Cloud Messaging:
- `requestPermission()` → signal `permission_result(granted: bool)` (POST_NOTIFICATIONS on Android 13+).
- `getToken()` → signal `token_ready(token: String, error: String)`.
It needs `google-services.json` from the owner's free Firebase project (as a CI secret, never in git) and the gradle
(release) build (D-1178). The same plugin can later show the date check-in reminder while the app is closed (D-1175).
