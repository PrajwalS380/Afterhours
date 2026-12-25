#!/usr/bin/env bash
# The Last Run online (DR-051, D-1086): one game server in last_run mode (practice caches, no Nakama) + one headless
# phone played by a bot, over real UDP with DTLS. The phone must join, see the van glide and a cache open, and get
# the result; the server must start and end the run (a short run: --match-seconds).
# Usage: last_run_net_smoke.sh [seconds] [run seconds]
set -euo pipefail
SECONDS_TO_PLAY="${1:-80}"
RUN_S="${2:-60}"
PORT=7796
export GAME_SERVER_TOKEN="ci-lastrun-$RANDOM"
SERVER_LOG="$(mktemp)"; C_LOG="$(mktemp)"

godot --headless --path . -- --server --port "$PORT" --humans 1 --lobby-wait 8 --seed 7 --mode last_run --match-seconds "$RUN_S" > "$SERVER_LOG" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; tail -n 25 "$SERVER_LOG"' EXIT
for _ in $(seq 1 240); do grep -q "SERVER READY" "$SERVER_LOG" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$SERVER_LOG")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; exit 1; }

godot --headless --path . res://tests/integration/last_run_net_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --seconds "$SECONDS_TO_PLAY" > "$C_LOG" 2>&1 || true
grep -h "LAST RUN NET CLIENT" "$C_LOG"
grep -h "SERVER last_run" "$SERVER_LOG" || true
for log in "$C_LOG" "$SERVER_LOG"; do tools/ci/check_log.sh "$log" | grep -v "^No script errors" || true; tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $log"; exit 1; }; done
grep -q "LAST RUN NET CLIENT PASS" "$C_LOG" || { echo "::error::the phone failed"; exit 1; }
grep -q "SERVER last_run .* started" "$SERVER_LOG" || { echo "::error::the server never started the Last Run"; exit 1; }
grep -q "SERVER last_run ended" "$SERVER_LOG" || { echo "::error::the server never ended the Last Run"; exit 1; }
echo "Online Last Run smoke test passed."
