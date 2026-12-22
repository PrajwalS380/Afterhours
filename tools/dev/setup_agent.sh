#!/usr/bin/env bash
# Gets a fresh cloud machine ready to build, test and take pictures of the game. Safe to run again.
# Installs what is missing: the pinned Godot editor (no export templates: CI builds the APK), a virtual screen with
# software Vulkan, two Python packages and the CC0 assets the phone build ships; then imports the project.
# Needs these hosts: github.com, *.ubuntu.com, pypi.org, api.polyhaven.com, dl.polyhaven.org.
set -euo pipefail
cd "$(dirname "$0")/../.."
source tools/ci/godot-version.env
TAG="${GODOT_VERSION}-${GODOT_STATUS}"
CACHE="${GODOT_CACHE:-$HOME/.godot-ci}"
BIN="$CACHE/Godot_v${TAG}_linux.x86_64"
if ! command -v godot > /dev/null || [[ "$(godot --version 2> /dev/null)" != "${GODOT_VERSION}.${GODOT_STATUS}"* ]]; then
  mkdir -p "$CACHE" "$HOME/.local/bin"
  if [[ ! -x "$BIN" ]]; then
    curl -fsSL --retry 4 -o "$CACHE/editor.zip" "https://github.com/godotengine/godot/releases/download/${TAG}/Godot_v${TAG}_linux.x86_64.zip"
    unzip -q -o "$CACHE/editor.zip" -d "$CACHE"
    rm "$CACHE/editor.zip"
    chmod +x "$BIN"
  fi
  ln -sf "$BIN" "$HOME/.local/bin/godot"
  export PATH="$HOME/.local/bin:$PATH"
  echo "If 'godot' is not found later, run: export PATH=\"\$HOME/.local/bin:\$PATH\""
fi
if ! command -v xvfb-run > /dev/null || ! ls /usr/share/vulkan/icd.d/lvp_icd*.json > /dev/null 2>&1; then
  if [[ $EUID == 0 ]]; then run=(); else run=(sudo); fi
  "${run[@]}" apt-get update -qq
  "${run[@]}" apt-get install -y -qq xvfb mesa-vulkan-drivers > /dev/null
fi
python3 -c "import PIL, yaml" 2> /dev/null || python3 -m pip install -q pillow pyyaml || python3 -m pip install -q --break-system-packages pillow pyyaml
python3 tools/assets/polyhaven_fetch.py --build | tail -1
godot --headless --path . --import > /dev/null 2>&1 || true
godot --headless --path . --script res://tests/tools/compile_all.gd 2>&1 | grep "^COMPILE"
echo "Ready. Pictures need: export VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)"
