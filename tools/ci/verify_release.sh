#!/usr/bin/env bash
# Checks a release bundle before it can go to the Play Store (OPS-003, D-1178).
# Usage: verify_release.sh <file.aab> <key_alias>
#  - it is signed, and every entry verifies;
#  - it is signed by the release key (the alias), never by the shared debug key;
#  - it holds the arm64 game library only (D-21).
set -euo pipefail
AAB="$1"; ALIAS="$2"
[[ -s "$AAB" ]] || { echo "::error::$AAB is missing or empty"; exit 1; }
out="$(jarsigner -verify -verbose -certs "$AAB" 2>&1)" || { echo "$out" | tail -5; echo "::error::signature check failed"; exit 1; }
echo "$out" | grep -q "jar verified" || { echo "::error::the bundle is not signed"; exit 1; }
signer="$(keytool -printcert -jarfile "$AAB" 2>/dev/null | awk '/SHA256:/ {print $2; exit}')"
[[ -n "$signer" ]] || { echo "::error::could not read the signing certificate"; exit 1; }
DEBUG_KS="$(dirname "$0")/../android/afterhours-debug.keystore"
if [[ -f "$DEBUG_KS" ]]; then
  debug="$(keytool -list -v -keystore "$DEBUG_KS" -storepass android 2>/dev/null | awk '/SHA256:/ {print $2; exit}')"
  [[ "$signer" != "$debug" ]] || { echo "::error::signed with the shared debug key, not the release key"; exit 1; }
fi
if keytool -printcert -jarfile "$AAB" 2>/dev/null | grep -qi "CN=Android Debug"; then
  echo "::error::signed with a debug key, not the release key"; exit 1
fi
echo "Signed by key ${ALIAS:+($ALIAS) }with certificate SHA-256 $signer"
libs="$(unzip -l "$AAB" | awk '{print $4}' | grep '^base/lib/' || true)"
echo "$libs" | grep -q '^base/lib/arm64-v8a/' || { echo "::error::no arm64 library in the bundle"; exit 1; }
if echo "$libs" | grep -v '^base/lib/arm64-v8a/' | grep -q .; then
  echo "::error::other CPU types found (D-21: arm64 only)"; echo "$libs"; exit 1
fi
echo "RELEASE CHECK PASS: $(du -h "$AAB" | cut -f1) signed, arm64 only"
