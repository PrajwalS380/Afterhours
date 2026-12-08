#!/usr/bin/env bash
# Builds the folder that gets copied to the server for one release (OPS-007).
#   make_bundle.sh <arch: arm64|amd64> <out_dir>
# Needs: build/server/afterhours_server.<arch> (Godot export) and server/build/index.js (Nakama module).
# Layout matches the repo, so docker-compose.yml's relative paths work unchanged:
#   <out>/infra/...            compose file, configs, setup/activate scripts, game-server Dockerfile + binary
#   <out>/server/build/index.js
set -euo pipefail
ARCH="${1:?arch}"; OUT="${2:?out dir}"
BIN="build/server/afterhours_server.${ARCH}"
[[ -s "$BIN" ]] || { echo "::error::missing $BIN"; exit 1; }
[[ -s server/build/index.js ]] || { echo "::error::missing server/build/index.js (run npm run build in server/)"; exit 1; }

mkdir -p "$OUT/infra/game-server" "$OUT/server/build"
cp -r infra/nakama infra/caddy infra/tuning "$OUT/infra/"   # tuning: live LAST CALL values (LC-014, D-1057)
cp infra/docker-compose.yml infra/setup.sh infra/activate_release.sh infra/backup.sh infra/restore.sh "$OUT/infra/"
cp infra/game-server/Dockerfile infra/game-server/.dockerignore "$OUT/infra/game-server/"
cp "$BIN" "$OUT/infra/game-server/"
cp server/build/index.js "$OUT/server/build/"
echo "Bundle ready: $OUT ($(du -sh "$OUT" | cut -f1))"
