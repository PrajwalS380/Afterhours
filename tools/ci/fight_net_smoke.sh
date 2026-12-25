#!/usr/bin/env bash
# A fight night online (DR-019 part 3, D-1116): one game server in fight-club mode (no city: everyone is let in at
# rating 1000) and two headless phones whose fighters are played by bots, over real UDP with DTLS. CI timings: one
# 6-second round per bout. Both phones must join the same venue, see the bouts called, other fighters' moves and the
# bracket's result with their own line; the server must draw a bracket of 8 with 2 people and 6 bots.
# Usage: fight_net_smoke.sh [seconds]
set -euo pipefail
SECONDS_TO_PLAY="${1:-150}"
PORT=7801
export GAME_SERVER_TOKEN="ci-fight-$RANDOM"
SERVER_LOG="$(mktemp)"; A_LOG="$(mktemp)"; B_LOG="$(mktemp)"

godot --headless --path . -- --server --port "$PORT" --humans 2 --lobby-wait 10 --seed 11 --mode fight_club --match-seconds 60 > "$SERVER_LOG" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; tail -n 25 "$SERVER_LOG"' EXIT
for _ in $(seq 1 240); do grep -q "SERVER READY" "$SERVER_LOG" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$SERVER_LOG")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; exit 1; }
godot --headless --path . res://tests/integration/fight_club_net_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Alpha --seconds "$SECONDS_TO_PLAY" > "$A_LOG" 2>&1 &
P1=$!
godot --headless --path . res://tests/integration/fight_club_net_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Bravo --seconds "$SECONDS_TO_PLAY" > "$B_LOG" 2>&1 &
P2=$!
wait $P1 || true
wait $P2 || true
grep -h "FIGHT NET CLIENT" "$A_LOG" "$B_LOG"
grep -h "SERVER fight" "$SERVER_LOG" || true
for log in "$A_LOG" "$B_LOG" "$SERVER_LOG"; do tools/ci/check_log.sh "$log" >/dev/null || { tools/ci/check_log.sh "$log"; echo "::error::errors in $log"; exit 1; }; done
grep -q "FIGHT NET CLIENT Alpha PASS" "$A_LOG" || { echo "::error::phone Alpha failed"; exit 1; }
grep -q "FIGHT NET CLIENT Bravo PASS" "$B_LOG" || { echo "::error::phone Bravo failed"; exit 1; }
grep -q "SERVER fight night .* started: bracket of 8, 2 people, 6 bots" "$SERVER_LOG" || { echo "::error::the server never drew the bracket"; exit 1; }
grep -q "SERVER fight night .* ended" "$SERVER_LOG" || { echo "::error::the night never ended"; exit 1; }
echo "FIGHT NET SMOKE PASS"
