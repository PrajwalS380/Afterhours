#!/usr/bin/env bash
# Tells headless Godot where the Android SDK, Java and the shared debug key are.
# Usage: write_editor_settings.sh <android_sdk_path> <java_home> <debug_keystore_path>
set -euo pipefail
source "$(dirname "$0")/godot-version.env"
SDK="$1"; JAVA="$2"; KEYSTORE="$3"
MINOR="${GODOT_VERSION%.*}"   # 4.5.1 -> 4.5
DIR="$HOME/.config/godot"
mkdir -p "$DIR"
# People and other scenes are kept plain at import: the APK's own packing makes them a tenth smaller than the engine's (K-57).
for f in "editor_settings-${MINOR}.tres" "editor_settings-4.tres"; do
  cat > "$DIR/$f" <<TRES
[gd_resource type="EditorSettings" format=3]

[resource]
filesystem/on_save/compress_binary_resources = false
export/android/android_sdk_path = "$SDK"
export/android/java_sdk_path = "$JAVA"
export/android/debug_keystore = "$KEYSTORE"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
TRES
done
echo "Editor settings written to $DIR"
