# Release signing (OPS-003, D-1178) — owner guide

The release build (Actions → **Release build (signed AAB)**) makes the file you upload to the Play Store. It is
switched off until the steps below are done. It costs nothing to set up; the Play Console itself is a one-time fee
paid only near Stage 2, with your approval (D-02).

## What the key is

Google uses **Play App Signing**: Google keeps the real app-signing key. We only keep an **upload key**, which proves
uploads come from us. If the upload key is ever lost, Google support can reset it, so losing it is not the end of the
app (but keep it safe anyway).

## Make the upload key on your Android phone (no PC)

1. Install **Termux** (from F-Droid).
2. In Termux:
   ```
   pkg install openjdk-17
   keytool -genkeypair -keystore upload.jks -alias upload -keyalg RSA -keysize 4096 -validity 10000
   ```
   It asks for a password (choose a long one) and a name (anything; it isn't shown to players).
3. Turn the file into text for GitHub: `base64 -w0 upload.jks > upload.txt`, then open `upload.txt` and copy all of it.
4. Keep `upload.jks` and the password in your password manager or a private cloud folder. **Never** put them in the
   repository or in chat.

## Add them to GitHub (repository → Settings → Secrets and variables → Actions)

| Name | Kind | Value |
|---|---|---|
| `ANDROID_RELEASE_KEYSTORE_B64` | secret | the text from `upload.txt` |
| `ANDROID_RELEASE_KEY_ALIAS` | secret | `upload` |
| `ANDROID_RELEASE_KEY_PASSWORD` | secret | the password |
| `AH_PROD_SERVER_KEY` | secret | a new random key for production (16–64 letters, digits, `-` or `_`), **not** the dev one |
| `AH_PROD_DOMAIN` | variable | the production server's name (after OPS-016) |

Then run **Release build (signed AAB)**. It checks that the bundle is signed by your key (not the shared debug key),
holds only the arm64 build (D-21) and points at production (OPS-015). The AAB is kept 7 days under the run.
