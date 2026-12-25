#!/usr/bin/env bash
# A police call online (DR-058, D-1099): one game server in police mode (no Nakama) + two headless phones played by
# bots, over real UDP with DTLS. Both officers must join, hear the call, see the suspect restrained in the snapshots,
# and the server must book the suspect with no violations.
# Usage: police_net_smoke.sh [seconds]
set -euo pipefail
SECONDS_TO_PLAY="${1:-90}"
PORT="${POLICE_PORT:-7798}"
export GAME_SERVER_TOKEN="ci-police-$RANDOM"
SERVER_LOG="$(mktemp)"; A_LOG="$(mktemp)"; B_LOG="$(mktemp)"

godot --headless --path . -- --server --port "$PORT" --humans 2 --lobby-wait 8 --seed 11 --mode police > "$SERVER_LOG" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; tail -n 25 "$SERVER_LOG"' EXIT
for _ in $(seq 1 240); do grep -q "SERVER READY" "$SERVER_LOG" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$SERVER_LOG")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; exit 1; }

for n in Alpha Bravo; do
  LOG="$A_LOG"; [[ "$n" == Bravo ]] && LOG="$B_LOG"
  godot --headless --path . res://tests/integration/police_net_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name "$n" --seconds "$SECONDS_TO_PLAY" > "$LOG" 2>&1 &
done
wait %2 || true
wait %3 || true
grep -h "POLICE NET CLIENT" "$A_LOG" "$B_LOG"
grep -q " FAIL$" "$A_LOG" "$B_LOG" && grep -h "POLICE NET TRACE" "$A_LOG" "$B_LOG" || true      # where everybody was, every 5 s
grep -h "SERVER police" "$SERVER_LOG" || true
for log in "$A_LOG" "$B_LOG" "$SERVER_LOG"; do tools/ci/check_log.sh "$log" | grep -v "^No script errors" || true; tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $log"; exit 1; }; done
grep -q "POLICE NET CLIENT Alpha PASS" "$A_LOG" || { echo "::error::phone Alpha failed"; exit 1; }
grep -q "POLICE NET CLIENT Bravo PASS" "$B_LOG" || { echo "::error::phone Bravo failed"; exit 1; }
grep -q "SERVER police call .* started" "$SERVER_LOG" || { echo "::error::the server never started the call"; exit 1; }
echo "Online police call smoke test passed."
