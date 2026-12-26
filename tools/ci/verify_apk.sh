#!/usr/bin/env bash
# Checks the exported APK: exists, arm64-only (D-26), signed with the shared debug key (D-23).
# Usage: verify_apk.sh <apk> <android_sdk> <debug_keystore>
set -euo pipefail
APK="$1"; SDK="$2"; KEYSTORE="$3"

[[ -s "$APK" ]] || { echo "::error::APK was not produced: $APK"; exit 1; }
# GFX-006 AC3, D-1944: the first download stays under 190 MB; Google Play allows 200 for the base (bigger content goes to packs, OPS-012).
MAX_MB="${MAX_APK_MB:-190}"
BYTES="$(stat -c %s "$APK")"
MB="$(awk -v b="$BYTES" 'BEGIN { printf "%.1f", b / 1048576 }')"
echo "APK size: ${MB} MB (limit ${MAX_MB} MB)"
# Where the megabytes go (stored size), so an overshoot explains itself.
python3 - "$APK" <<'PY' || true
import collections, sys, zipfile
part, files = collections.Counter(), []
for i in zipfile.ZipFile(sys.argv[1]).infolist():
    n = i.filename
    k = "engine and libraries" if n.startswith("lib/") else "game content" if n.startswith("assets/") else "android code" if n.endswith(".dex") else "android other"
    part[k] += i.compress_size
    files.append((i.compress_size, i.file_size, n))
for k, v in part.most_common():
    print(f"  {v / 1048576:7.1f} MB  {k}")
for c, r, n in sorted(files, reverse=True)[:8]:
    print(f"  {c / 1048576:7.1f} MB  {n} (unpacked {r / 1048576:.1f})")
PY
[[ -n "${GITHUB_STEP_SUMMARY:-}" ]] && echo "**APK size:** ${MB} MB of ${MAX_MB} MB" >> "$GITHUB_STEP_SUMMARY"
(( BYTES <= MAX_MB * 1048576 )) || { echo "::error::APK is ${MB} MB, over the ${MAX_MB} MB limit (GFX-006)"; exit 1; }

LIBS="$(unzip -l "$APK" | awk '{print $4}' | grep '^lib/' | cut -d/ -f2 | sort -u)"
echo "Native ABIs in APK: ${LIBS:-none}"
[[ "$LIBS" == "arm64-v8a" ]] || { echo "::error::Expected arm64-v8a only (D-26), got: ${LIBS:-none}"; exit 1; }

APKSIGNER="$(ls -d "$SDK"/build-tools/*/apksigner | sort -V | tail -1)"
ACTUAL="$("$APKSIGNER" verify --print-certs "$APK" | grep -m1 'SHA-256 digest' | awk '{print $NF}')"
EXPECTED="$(keytool -list -v -keystore "$KEYSTORE" -storepass android -alias androiddebugkey 2>/dev/null \
  | grep -m1 'SHA256:' | awk '{print $2}' | tr -d ':' | tr 'A-F' 'a-f')"
echo "Signer SHA-256: $ACTUAL"
[[ -n "$ACTUAL" && "$ACTUAL" == "$EXPECTED" ]] || {
  echo "::error::APK not signed with the shared debug key (D-23). Expected $EXPECTED"; exit 1; }
# D-1277: the dev APK is a gradle build with the AfterhoursPhone plugin, including Google sign-in and its library.
if [[ "${EXPECT_PLUGIN:-1}" == "1" ]]; then
  DEX="$(unzip -p "$APK" 'classes*.dex' | strings -n 8)"
  for c in com/afterhours/phone/AfterhoursGoogleSignIn com/afterhours/phone/AfterhoursPhone \
           com/google/android/libraries/identity/googleid/GetSignInWithGoogleOption \
           com/afterhours/phone/AfterhoursPush com/google/firebase/messaging/FirebaseMessaging; do
    grep -q "$c" <<< "$DEX" || { echo "::error::APK is missing $c (plugin or gradle dependency not packed)"; exit 1; }
  done
  echo "Android plugin: present (reminders, avatar video, Google sign-in)"
fi
echo "APK OK"
