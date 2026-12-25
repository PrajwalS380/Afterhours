#!/usr/bin/env bash
# Night Market hub end to end (HUB-003): one game server in hub mode + two headless phones over real UDP (DTLS).
# Both must join, see each other move, emote and say a line; one walks straight at the other and personal space
# must hold (HUB-004). Usage: hub_smoke.sh [seconds]
set -euo pipefail
SECONDS_TO_PLAY="${1:-20}"
PORT=7793
export GAME_SERVER_TOKEN="ci-hub-$RANDOM"
SERVER_LOG="$(mktemp)"; A_LOG="$(mktemp)"; B_LOG="$(mktemp)"

godot --headless --path . -- --server --port "$PORT" --mode hub > "$SERVER_LOG" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; tail -n 15 "$SERVER_LOG"' EXIT
for _ in $(seq 1 240); do grep -q "SERVER READY" "$SERVER_LOG" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$SERVER_LOG")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; exit 1; }

godot --headless --path . res://tests/integration/hub_client_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Alpha --seconds "$SECONDS_TO_PLAY" > "$A_LOG" 2>&1 &
A=$!
godot --headless --path . res://tests/integration/hub_client_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Bravo --chase --seconds "$SECONDS_TO_PLAY" > "$B_LOG" 2>&1 &
B=$!
wait $A || true
wait $B || true
grep -h "HUB CLIENT" "$A_LOG" "$B_LOG"
grep -h "^HUB " "$SERVER_LOG" || true
for log in "$A_LOG" "$B_LOG" "$SERVER_LOG"; do tools/ci/check_log.sh "$log" | grep -v "^No script errors" || true; tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $log"; exit 1; }; done
grep -q "HUB CLIENT Alpha PASS" "$A_LOG" || { echo "::error::hub client Alpha failed"; tail -n 20 "$A_LOG"; exit 1; }
grep -q "HUB CLIENT Bravo PASS" "$B_LOG" || { echo "::error::hub client Bravo failed"; tail -n 20 "$B_LOG"; exit 1; }
echo "Hub smoke test passed."
