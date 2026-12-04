#!/usr/bin/env bash
# Cheat flags (SAF-016 AC2, D-1053): a game server, one honest bot phone and one phone with a speed hack (commands
# at twice real time). The server must flag the cheater for "movement" and must not flag the honest player.
# Usage: cheat_smoke.sh [seconds]
set -euo pipefail
SECONDS_TO_PLAY="${1:-35}"
PORT=7794
export GAME_SERVER_TOKEN="ci-cheat-$RANDOM"
SERVER_LOG="$(mktemp)"; A_LOG="$(mktemp)"; B_LOG="$(mktemp)"

godot --headless --path . -- --server --port "$PORT" --humans 2 --lobby-wait 8 --seed 11 > "$SERVER_LOG" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; tail -n 15 "$SERVER_LOG"' EXIT
for _ in $(seq 1 60); do grep -q "SERVER READY" "$SERVER_LOG" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$SERVER_LOG")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; exit 1; }
godot --headless --path . res://tests/integration/net_client_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Honest --seconds "$SECONDS_TO_PLAY" > "$A_LOG" 2>&1 &
A=$!
godot --headless --path . res://tests/integration/net_client_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Speedy --cheat speed --seconds "$SECONDS_TO_PLAY" > "$B_LOG" 2>&1 &
B=$!
wait $A || true
wait $B || true
grep -h "cheat flag" "$SERVER_LOG" || true
for log in "$A_LOG" "$B_LOG" "$SERVER_LOG"; do tools/ci/check_log.sh "$log" >/dev/null || { tools/ci/check_log.sh "$log"; echo "::error::errors in $log"; exit 1; }; done
grep -q "cheat flag: Speedy movement" "$SERVER_LOG" || { echo "::error::the speed hack was not flagged"; exit 1; }
if grep -q "cheat flag: Honest" "$SERVER_LOG"; then echo "::error::an honest player was flagged"; exit 1; fi
echo "Cheat flag smoke test passed."
