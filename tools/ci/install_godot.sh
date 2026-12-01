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

if [[ ! -f "$TPL_SRC/android_debug.apk" ]]; then
  echo "Downloading Godot ${TAG} export templates (keeping Android only)..."
  curl -fsSL --retry 4 -o "$GODOT_CACHE/templates.tpz" "$BASE_URL/Godot_v${TAG}_export_templates.tpz"
  mkdir -p "$TPL_SRC"
  unzip -q -o -j "$GODOT_CACHE/templates.tpz" 'templates/android_*' 'templates/version.txt' -d "$TPL_SRC"
  rm "$GODOT_CACHE/templates.tpz"
fi

# Godot looks for templates in ~/.local/share/godot/export_templates/<version>.<status>/
TPL_DEST="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.${GODOT_STATUS}"
mkdir -p "$TPL_DEST"
cp -f "$TPL_SRC"/* "$TPL_DEST/"

mkdir -p "$HOME/.local/bin"
ln -sf "$BIN" "$HOME/.local/bin/godot"
echo "Installed: $("$BIN" --headless --version)"
