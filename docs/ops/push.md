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

## 2. Add the Android app (for the app's push plugin)
1. Project overview → **Add app → Android**.
2. Package name: `com.afterhoursgame.app.dev` (the dev APK). Nickname `afterhours-dev`. SHA-1 (debug key):
   `16:ED:8A:F6:48:BF:C5:45:06:27:48:37:17:FD:2D:07:56:3B:56:0A`.
3. Download `google-services.json`. Skip the "Add Firebase SDK" steps.
4. GitHub → Settings → Secrets and variables → Actions → **Secrets** → New repository secret
   `AH_GOOGLE_SERVICES_JSON`; the value is the whole text of the file. **Don't put it in git or chat.**

## 3. The server key (a service account)
1. Project settings (gear icon) → **General**: note the **Project ID**.
2. **Service accounts** → **Generate new private key**. A `.json` file downloads. **It is a secret.** Never paste it
   into chat, an issue or git.
3. GitHub → Settings → Secrets and variables → Actions:
   - **Secrets** → New repository secret `AH_FCM_SERVICE_ACCOUNT`; the value is the whole text of the `.json` file
     (copy it from a text editor app).
   - **Variables** → New repository variable `AH_FCM_PROJECT` = the Project ID.
   - **If Firebase says "Key creation is not allowed on this service account"**: the Google Cloud organisation blocks
     keys by default. Give yourself **Organization Policy Administrator** on the organisation (IAM), then in
     **Organization policies** for the project set **both** `iam.disableServiceAccountKeyCreation` and
     `iam.managed.disableServiceAccountKeyCreation` to *Override → Enforcement off*, make the key, and set both back
     to **Inherit parent's policy**. The key keeps working; new keys stay blocked.
4. Nothing else to do: the **Deploy dev server** workflow hands both to the server through SSH stdin, `infra/setup.sh`
   saves them in the server's `.env` (never printed), and Nakama gets them as runtime variables (D-1278). To change
   the key, replace the secret and run the deploy again.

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

## Android plugin (D-1279, built)
`AfterhoursPush` lives in the same AAR as the other phone features (`tools/android/plugins/afterhours_phone`).
- `setup(appId, apiKey, projectId, senderId)` starts Firebase from values in code, so no `google-services.json` file
  and no Google gradle plugin are needed. CI writes those four values into `game/core/firebase_config.gd` at build time
  (`tools/ci/firebase_config.py`, from the `AH_GOOGLE_SERVICES_JSON` secret). In git they stay empty, so a build
  without the secret simply hides the notifications switch.
- `requestPermission()` → signal `permission_result(granted)` (POST_NOTIFICATIONS on Android 13+).
- `getToken()` → signal `token_ready(token, error)`.
- These Firebase values are not secret (they ship inside every app that uses Firebase); the server key
  (`AH_FCM_SERVICE_ACCOUNT`) is, and it never goes into the app.
- Not yet: showing a notice while the app is closed for the date check-in reminder (D-1175) — FCM shows server
  "notification" messages by itself when the app is in the background, which covers invites and match-ready.

## Our Firebase project (set up by the owner, 2026-12-12)
- Project ID `afterhours-517513` (same Google Cloud project as Google sign-in). Android app `afterhours-dev`,
  package `com.afterhoursgame.app.dev`, debug-key SHA-1 added.
- GitHub: secrets `AH_FCM_SERVICE_ACCOUNT` and `AH_GOOGLE_SERVICES_JSON`, variable `AH_FCM_PROJECT`. Key creation
  blocked again afterwards.
- Left: the dev server (Oracle), the `push` flag, and the `AfterhoursPush` app plugin (Lead).
