# Google sign-in — owner setup (free)

This guide is for the owner (Prajwal). It works from a phone browser. It costs **₹0**: a Google Cloud project with
an OAuth client is free. Don't turn on billing; it isn't needed.

**What the server already does (B-27, D-137):**
- Google sign-in is **off** until the server variable `AH_ALLOW_GOOGLE_AUTH` is `true`.
- When it's on, a player's username is still chosen only inside the app, by the usual rules.
- `account_link_google` adds Google to a tester's existing account, so they keep their name, progress, connections
  and coins.
- Our code stores nothing from the Google account (no email, name or photo).

**Server switch (automatic, D-1278):** the Deploy dev server workflow reads the GitHub variable
`AH_GOOGLE_WEB_CLIENT_ID` and `infra/setup.sh` writes `GOOGLE_CLIENT_IDS` and `AH_ALLOW_GOOGLE_AUTH=true` into the
server's `.env`. The server refuses to start with the switch on but no client ID, because otherwise it would accept
Google sign-ins made for other apps.

**What still needs doing:** the dev server (Oracle). The app side is built (D-1277).

## 1. Make a Google Cloud project
1. Open <https://console.cloud.google.com/> and sign in with the Google account that will own AFTERHOURS.
2. Top bar → project picker → **New project**. Name: `afterhours`. Create.
3. Make sure the new project is selected in the top bar.

## 2. The consent screen (what players see when they tap "Sign in with Google")
1. Menu → **APIs & Services** → **OAuth consent screen** (it may be called **Google Auth Platform → Branding**).
2. User type: **External**.
3. App name: `AFTERHOURS`. Support email: your email. Developer contact: your email.
4. Scopes: only the basic ones (`openid`, `email`, `profile`). Don't add any others.
5. Publishing status: leave it in **Testing** for the closed beta. Under **Test users**, add the Google accounts of
   your testers (up to 100). Everyone else can only sign in after you publish the app.

## 3. The OAuth clients
Menu → **APIs & Services** → **Credentials** → **Create credentials** → **OAuth client ID**. Make two clients:

1. **Web application.** Name `afterhours-server`. No URLs are needed. Copy the **Client ID**
   (it ends in `.apps.googleusercontent.com`). This is the ID the app asks Google for, and the one the Lead needs.
2. **Android.** Name `afterhours-android`.
   - Package name: the app's package name (ask the Lead; it's in the Android export settings).
   - SHA-1: the fingerprint of the key the APK is signed with. The Lead can print it from CI. A debug key and a
     release key have different fingerprints, so add one Android client for each key you use.

Never share a **client secret**. The app and server don't need one for this; if Google shows one, leave it there.

## 4. Switch it on for the dev server
Ask the Lead to make two changes to the Nakama settings in `infra/`, then redeploy:
1. **`google_auth.client_ids`**: set it to the client IDs from step 3 (the Web one and the Android ones).
   **This is important.** Without it, Nakama accepts sign-in tokens that Google issued to *any* app, not only ours
   (Nakama 3.42 warns: "aud and azp token claims check skipped").
2. **`AH_ALLOW_GOOGLE_AUTH=true`** in the runtime variables (next to `AH_ADMIN_IDS`).

To switch Google sign-in off again, set the variable to `false` or remove it.

## 5. Checks
- With the variable off, Google sign-in is refused with "Google sign-in isn't switched on yet."
- A tester signs in on their phone as before (device sign-in), then taps "Link Google" (the Lead's app work). After
  that, signing in with Google on a new phone opens the same account.
- A Google account that's already linked to another player is refused: "That Google account is already used by
  another player."

## Questions for the owner
- When should device sign-in be switched off, so only Google accounts can play? My recommendation: at the public
  launch, not during the closed beta.
- Do testers need a way to unlink Google? It's not built yet.

## The app side (D-1179)
- Put the **Web client ID** from step 3 into GitHub → Settings → Secrets and variables → Actions → **Variables** as
  `AH_GOOGLE_WEB_CLIENT_ID`. It is public by design, so it's a variable, not a secret. CI writes it into
  `game/core/google_config.gd`.
- The app shows "I already play: sign in with Google" on the first screen and "Link my Google account" under
  Trust & account **only** when both the client ID and the Android plugin are in the build. Until then nothing
  changes for players.

## Android plugin (built, D-1277)
The class **`AfterhoursGoogleSignIn`** sits in the AfterhoursPhone AAR (`tools/android/plugins/afterhours_phone`,
built by `tools/android/build_plugin.sh`):
- `signIn(webClientId: String)` opens Android **Credential Manager** with "Sign in with Google"
  (`GetSignInWithGoogleOption` with the Web client ID). It needs no extra permissions.
- signal `sign_in_done(idToken: String, errorCode: String)` fires exactly once. Success gives the ID token. Cancelled
  gives two empty strings. A failure gives an empty token and `unavailable`, `busy`, `no_account` or `failed`; the
  game turns those into translated text (`GoogleSignIn.error_text`).
- Gradle adds `androidx.credentials:credentials:1.3.0`, `credentials-play-services-auth:1.3.0` and
  `googleid:1.1.1` (`addons/afterhours_phone/export_plugin.gd`).
- The **dev APK is a gradle build** now (D-1277), so the plugin ships in both the dev APK and the release AAB.
  CI's `verify_apk.sh` fails if the plugin or the Google library is missing.

**When it works end to end:** the buttons show as soon as the dev APK has the client ID and the plugin, but signing
in only succeeds once the dev server is running with `GOOGLE_CLIENT_IDS` and `AH_ALLOW_GOOGLE_AUTH=true` (Oracle
setup). Until then, tapping the button gives Google's account sheet and then "Google sign-in isn't switched on yet."
from our server, or a network error.

## Our client IDs (set up by the owner, 2026-12-12)
Not secret (they ship in the app). Project: `afterhours`, consent screen in **Testing**.
- **Web** (`afterhours-server`): `545494067451-07onum2akpomj7g8g1mu5knq2pi141lc.apps.googleusercontent.com`
  — saved as the GitHub Actions variable `AH_GOOGLE_WEB_CLIENT_ID`.
- **Android** (`afterhours-android`, package `com.afterhoursgame.app.dev`, debug-key SHA-1
  `16:ED:8A:F6:48:BF:C5:45:06:27:48:37:17:FD:2D:07:56:3B:56:0A`):
  `545494067451-n2c4o0fl3jgbfi964onh56u7isncgdbo.apps.googleusercontent.com`
- When the dev server exists, its `.env` gets `GOOGLE_CLIENT_IDS=<web>,<android>` and `AH_ALLOW_GOOGLE_AUTH=true`.
- The release build (`com.afterhoursgame.app`, release key) will need its own Android client later.
