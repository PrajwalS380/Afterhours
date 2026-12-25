#!/usr/bin/env bash
# Online LAST CALL end to end (Step 1.7): one game server + two headless phones played by bots + the real
# LAST CALL screen in online mode,
# over real UDP on this machine. Both phones must join, receive snapshots and stay in sync.
# Usage: net_match_smoke.sh [seconds] [extra args, e.g. --net-latency 75 --net-loss 0.02]
# Extra args are passed to the server AND every phone (each side delays its own outgoing packets).
set -euo pipefail
SECONDS_TO_PLAY="${1:-40}"
shift || true
NET_ARGS=("$@")
PORT=7792
export GAME_SERVER_TOKEN="ci-net-$RANDOM"
SERVER_LOG="$(mktemp)"; A_LOG="$(mktemp)"; B_LOG="$(mktemp)"; C_LOG="$(mktemp)"

godot --headless --path . -- --server --port "$PORT" --humans 3 --lobby-wait 8 --seed 11 "${NET_ARGS[@]}" > "$SERVER_LOG" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; tail -n 25 "$SERVER_LOG"' EXIT
for _ in $(seq 1 240); do grep -q "SERVER READY" "$SERVER_LOG" && break; sleep 0.5; done
# Traffic is encrypted (DTLS, T-32): phones accept only the certificate this server printed.
CERT="$(sed -n 's/^SERVER CERT //p' "$SERVER_LOG")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; exit 1; }

godot --headless --path . res://tests/integration/net_client_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Alpha --seconds "$SECONDS_TO_PLAY" "${NET_ARGS[@]}" > "$A_LOG" 2>&1 &
A=$!
godot --headless --path . res://tests/integration/net_client_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Bravo --seconds "$SECONDS_TO_PLAY" "${NET_ARGS[@]}" > "$B_LOG" 2>&1 &
B=$!
godot --headless --path . res://tests/integration/online_scene_smoke.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Charlie --seconds "$SECONDS_TO_PLAY" "${NET_ARGS[@]}" > "$C_LOG" 2>&1 &
C=$!
wait $A || true
wait $B || true
wait $C || true
grep -h "NET CLIENT\|ONLINE SCENE" "$A_LOG" "$B_LOG" "$C_LOG"
grep -h "SERVER match" "$SERVER_LOG" || true
for log in "$A_LOG" "$B_LOG" "$C_LOG" "$SERVER_LOG"; do tools/ci/check_log.sh "$log" | grep -v "^No script errors" || true; tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $log"; exit 1; }; done
grep -q "NET CLIENT Alpha PASS" "$A_LOG" || { echo "::error::client Alpha failed"; exit 1; }
grep -q "NET CLIENT Bravo PASS" "$B_LOG" || { echo "::error::client Bravo failed"; exit 1; }
grep -q "ONLINE SCENE PASS" "$C_LOG" || { echo "::error::online LAST CALL screen failed"; tail -n 30 "$C_LOG"; exit 1; }
if [[ -n "${AH_TUNING_FILE:-}" ]]; then   # LC-014: the server's live tuning reached the real online screen
  TUNING_ID=$(sed -n 's/.*SERVER match .* tuning \([0-9a-f]*\)$/\1/p' "$SERVER_LOG" | head -1)
  [[ -n "$TUNING_ID" && "$TUNING_ID" != "default" ]] || { echo "::error::server did not load $AH_TUNING_FILE"; exit 1; }
  grep -q "CLIENT tuning $TUNING_ID" "$C_LOG" || { echo "::error::the phone did not get tuning $TUNING_ID"; exit 1; }
  echo "Live tuning $TUNING_ID used by the server and the phone."
fi
echo "Online match smoke test passed."
