#!/usr/bin/env bash
# Checks the exported APK: exists, arm64-only (D-26), signed with the shared debug key (D-23).
# Usage: verify_apk.sh <apk> <android_sdk> <debug_keystore>
set -euo pipefail
APK="$1"; SDK="$2"; KEYSTORE="$3"

[[ -s "$APK" ]] || { echo "::error::APK was not produced: $APK"; exit 1; }
echo "APK size: $(du -h "$APK" | cut -f1)"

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
echo "APK OK"
