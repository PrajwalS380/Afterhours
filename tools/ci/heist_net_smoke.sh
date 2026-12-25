#!/usr/bin/env bash
# A heist online (DR-055, D-1091): one game server in heist mode (a practice layout, no Nakama) + two headless phones
# played by bots (a crew bot fills the third seat and works a loud plan), over real UDP with DTLS. Both phones must join the
# same building, see a door open, the alarm go and the pooled police come; the server must start the heist.
# Usage: heist_net_smoke.sh [seconds]
set -euo pipefail
SECONDS_TO_PLAY="${1:-90}"
PORT=7797
export GAME_SERVER_TOKEN="ci-heist-$RANDOM"
SERVER_LOG="$(mktemp)"; A_LOG="$(mktemp)"; B_LOG="$(mktemp)"

godot --headless --path . -- --server --port "$PORT" --humans 2 --lobby-wait 8 --seed 3 --mode heist --kind bank_vault --approach loud --match-seconds 30 > "$SERVER_LOG" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; tail -n 25 "$SERVER_LOG"' EXIT
for _ in $(seq 1 240); do grep -q "SERVER READY" "$SERVER_LOG" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$SERVER_LOG")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; exit 1; }

for n in Alpha Bravo; do
  LOG="$A_LOG"; [[ "$n" == Bravo ]] && LOG="$B_LOG"
  godot --headless --path . res://tests/integration/heist_net_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name "$n" --seconds "$SECONDS_TO_PLAY" > "$LOG" 2>&1 &
done
wait %2 || true
wait %3 || true
grep -h "HEIST NET CLIENT" "$A_LOG" "$B_LOG"
grep -h "SERVER heist" "$SERVER_LOG" || true
for log in "$A_LOG" "$B_LOG" "$SERVER_LOG"; do tools/ci/check_log.sh "$log" | grep -v "^No script errors" || true; tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $log"; exit 1; }; done
grep -q "HEIST NET CLIENT Alpha PASS" "$A_LOG" || { echo "::error::phone Alpha failed"; exit 1; }
grep -q "HEIST NET CLIENT Bravo PASS" "$B_LOG" || { echo "::error::phone Bravo failed"; exit 1; }
grep -q "SERVER heist .* started" "$SERVER_LOG" || { echo "::error::the server never started the heist"; exit 1; }
echo "Online heist smoke test passed."
