#!/usr/bin/env bash
# A night contract online (DR-051, D-1085): one game server in contract mode + one headless phone played by a bot,
# over real UDP with DTLS. The phone must join with the pooled bodies, see the stages move on and get a result,
# and the server must build its signed report with the contract's outcome.
# Usage: contract_net_smoke.sh [seconds] [kind]
set -euo pipefail
SECONDS_TO_PLAY="${1:-80}"
KIND="${2:-delivery}"
PORT=7794
export GAME_SERVER_TOKEN="ci-contract-$RANDOM"
SERVER_LOG="$(mktemp)"; C_LOG="$(mktemp)"

godot --headless --path . -- --server --port "$PORT" --humans 1 --lobby-wait 8 --seed 7 --mode contract --kind "$KIND" > "$SERVER_LOG" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; tail -n 25 "$SERVER_LOG"' EXIT
for _ in $(seq 1 240); do grep -q "SERVER READY" "$SERVER_LOG" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$SERVER_LOG")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; exit 1; }

godot --headless --path . res://tests/integration/contract_net_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --seconds "$SECONDS_TO_PLAY" > "$C_LOG" 2>&1 || true
grep -h "CONTRACT NET CLIENT" "$C_LOG"
grep -h "SERVER contract" "$SERVER_LOG" || true
for log in "$C_LOG" "$SERVER_LOG"; do tools/ci/check_log.sh "$log" | grep -v "^No script errors" || true; tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $log"; exit 1; }; done
grep -q "CONTRACT NET CLIENT PASS" "$C_LOG" || { echo "::error::the phone failed"; exit 1; }
grep -q "SERVER contract $KIND .* started" "$SERVER_LOG" || { echo "::error::the server never started the contract"; exit 1; }
grep -q "SERVER contract $KIND ended" "$SERVER_LOG" || { echo "::error::the server never ended the contract"; exit 1; }
echo "Online contract smoke test passed."
