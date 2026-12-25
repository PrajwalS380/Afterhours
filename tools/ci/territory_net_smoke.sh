#!/usr/bin/env bash
# TERRITORY ZERO online (FUT-007 part 2, D-1206): one game server in territory mode (no Nakama) + two headless phones
# played by bots, each in its own room team (--duo keys), with ten bots filling the other seats, over real UDP with
# DTLS. Both phones must join Pier Zero on opposite teams, follow the match state (points changing hands) and get the
# results; the server must seat 2 people and 10 bots.
# Usage: territory_net_smoke.sh [seconds]
set -euo pipefail
SECONDS_TO_PLAY="${1:-90}"
PORT=7802
export GAME_SERVER_TOKEN="ci-territory-$RANDOM"
SERVER_LOG="$(mktemp)"; A_LOG="$(mktemp)"; B_LOG="$(mktemp)"

godot --headless --path . -- --server --port "$PORT" --humans 2 --lobby-wait 8 --seed 11 --mode territory --match-seconds 50 > "$SERVER_LOG" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; tail -n 25 "$SERVER_LOG"' EXIT
for _ in $(seq 1 240); do grep -q "SERVER READY" "$SERVER_LOG" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$SERVER_LOG")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; exit 1; }
godot --headless --path . res://tests/integration/territory_net_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Alpha --duo a1a1 --seconds "$SECONDS_TO_PLAY" > "$A_LOG" 2>&1 &
P1=$!
godot --headless --path . res://tests/integration/territory_net_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Bravo --duo b2b2 --seconds "$SECONDS_TO_PLAY" > "$B_LOG" 2>&1 &
P2=$!
wait $P1 || true
wait $P2 || true
grep -h "TERRITORY NET CLIENT" "$A_LOG" "$B_LOG"
grep -h "SERVER territory" "$SERVER_LOG" || true
for log in "$A_LOG" "$B_LOG" "$SERVER_LOG"; do tools/ci/check_log.sh "$log" >/dev/null || { tools/ci/check_log.sh "$log"; echo "::error::errors in $log"; exit 1; }; done
grep -q "TERRITORY NET CLIENT Alpha PASS" "$A_LOG" || { echo "::error::phone Alpha failed"; exit 1; }
grep -q "TERRITORY NET CLIENT Bravo PASS" "$B_LOG" || { echo "::error::phone Bravo failed"; exit 1; }
grep -q "joined: seat 0 of 12 bodies, team 0" "$A_LOG" "$B_LOG" || { echo "::error::nobody sat in team 0"; exit 1; }
grep -q "joined: seat 6 of 12 bodies, team 1" "$A_LOG" "$B_LOG" || { echo "::error::the second room team wasn't seated apart"; exit 1; }
grep -q "SERVER territory .* started: 2 people, 10 bots" "$SERVER_LOG" || { echo "::error::the server never started TERRITORY ZERO"; exit 1; }
grep -q "SERVER territory .* ended" "$SERVER_LOG" || { echo "::error::the match never ended"; exit 1; }
echo "TERRITORY NET SMOKE PASS"
