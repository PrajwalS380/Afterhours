#!/usr/bin/env bash
# Online driving (SYS-W12 AC1): a game server + two headless phones that walk to a vehicle, get in and drive.
# LAST CALL screen in online mode,
# over real UDP on this machine. Both phones must join, receive snapshots and stay in sync.
# Usage: net_drive_smoke.sh [seconds] [extra args, e.g. --net-latency 75 --net-loss 0.02; --drive-boat: the speedboat (SYS-D3)]
# Extra args are passed to the server AND every phone (each side delays its own outgoing packets).
set -euo pipefail
SECONDS_TO_PLAY="${1:-40}"
shift || true
NET_ARGS=("$@")
PORT="${PORT:-7792}"   # another port lets two copies run side by side
export GAME_SERVER_TOKEN="ci-net-$RANDOM"
SERVER_LOG="$(mktemp)"; A_LOG="$(mktemp)"; B_LOG="$(mktemp)"

godot --headless --path . -- --server --port "$PORT" --humans 2 --lobby-wait 8 --seed 11 --drive-test "${NET_ARGS[@]}" > "$SERVER_LOG" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; tail -n 25 "$SERVER_LOG"' EXIT
for _ in $(seq 1 240); do grep -q "SERVER READY" "$SERVER_LOG" && break; sleep 0.5; done
# Traffic is encrypted (DTLS, T-32): phones accept only the certificate this server printed.
CERT="$(sed -n 's/^SERVER CERT //p' "$SERVER_LOG")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; exit 1; }

godot --headless --path . res://tests/integration/net_client_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Alpha --drive --seconds "$SECONDS_TO_PLAY" "${NET_ARGS[@]}" > "$A_LOG" 2>&1 &
A=$!
godot --headless --path . res://tests/integration/net_client_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Bravo --drive --seconds "$SECONDS_TO_PLAY" "${NET_ARGS[@]}" > "$B_LOG" 2>&1 &
B=$!
wait $A || true
wait $B || true
grep -h "NET CLIENT" "$A_LOG" "$B_LOG"
grep -h "SERVER match" "$SERVER_LOG" || true
for log in "$A_LOG" "$B_LOG" "$SERVER_LOG"; do tools/ci/check_log.sh "$log" | grep -v "^No script errors" || true; tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $log"; exit 1; }; done
grep -q "NET CLIENT Alpha PASS" "$A_LOG" || { echo "::error::client Alpha failed"; exit 1; }
grep -q "NET CLIENT Bravo PASS" "$B_LOG" || { echo "::error::client Bravo failed"; exit 1; }
echo "Online driving smoke test passed."
