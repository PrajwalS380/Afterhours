#!/usr/bin/env bash
# Installs the pinned Godot editor (headless use) + ONLY the Android export templates.
# Everything lands in $GODOT_CACHE so GitHub Actions can cache it between runs (saves build minutes).
set -euo pipefail
source "$(dirname "$0")/godot-version.env"

GODOT_CACHE="${GODOT_CACHE:-$HOME/.godot-ci}"
TAG="${GODOT_VERSION}-${GODOT_STATUS}"
BASE_URL="https://github.com/godotengine/godot/releases/download/${TAG}"
BIN="$GODOT_CACHE/Godot_v${TAG}_linux.x86_64"
TPL_SRC="$GODOT_CACHE/templates"

mkdir -p "$GODOT_CACHE"
if [[ ! -x "$BIN" ]]; then
  echo "Downloading Godot ${TAG} editor..."
  curl -fsSL --retry 4 -o "$GODOT_CACHE/editor.zip" "$BASE_URL/Godot_v${TAG}_linux.x86_64.zip"
  unzip -q -o "$GODOT_CACHE/editor.zip" -d "$GODOT_CACHE"
  rm "$GODOT_CACHE/editor.zip"
  chmod +x "$BIN"
fi

# Only the templates we use: Android (client APK; android_source.zip is the gradle build template, D-1277) and
# Linux release x86_64/arm64 (dedicated server, OPS-004).
NEEDED=(android_debug.apk android_release.apk android_source.zip linux_release.x86_64 linux_release.arm64 version.txt)
missing=0
for f in "${NEEDED[@]}"; do [[ -f "$TPL_SRC/$f" ]] || missing=1; done
if [[ $missing == 1 ]]; then
  echo "Downloading Godot ${TAG} export templates (keeping Android + Linux server only)..."
  curl -fsSL --retry 4 -o "$GODOT_CACHE/templates.tpz" "$BASE_URL/Godot_v${TAG}_export_templates.tpz"
  mkdir -p "$TPL_SRC"
  unzip -q -o -j "$GODOT_CACHE/templates.tpz" 'templates/android_debug.apk' 'templates/android_release.apk' 'templates/android_source.zip' 'templates/linux_release.x86_64' \
    'templates/linux_release.arm64' 'templates/version.txt' -d "$TPL_SRC"
  rm "$GODOT_CACHE/templates.tpz"
fi

# Godot looks for templates in ~/.local/share/godot/export_templates/<version>.<status>/
TPL_DEST="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.${GODOT_STATUS}"
mkdir -p "$TPL_DEST"
cp -f "$TPL_SRC"/* "$TPL_DEST/"

mkdir -p "$HOME/.local/bin"
ln -sf "$BIN" "$HOME/.local/bin/godot"
echo "Installed: $("$BIN" --headless --version)"
