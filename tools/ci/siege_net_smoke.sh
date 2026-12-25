#!/usr/bin/env bash
# The Siege of the Fort online (DR-021, D-1110): one game server in siege mode (practice line-up, no Nakama) + two
# headless phones played by bots in one attacking crew, with bot mates, a bot crew and bot defenders, over real UDP with
# DTLS. Both phones must join the same Fort, get the siege's state and their own, and see the result; the server must
# start the siege with interest management on.
# Then a city line-up (a file in place of siege_server): a defender here at the start, an attacker who arrives late
# and takes the seat kept for them, and a third member who never comes (their body stays out of play).
# Usage: siege_net_smoke.sh [seconds]
set -euo pipefail
SECONDS_TO_PLAY="${1:-90}"
PORT=7799
export GAME_SERVER_TOKEN="ci-siege-$RANDOM"
SERVER_LOG="$(mktemp)"; A_LOG="$(mktemp)"; B_LOG="$(mktemp)"

godot --headless --path . -- --server --port "$PORT" --humans 2 --lobby-wait 8 --seed 11 --mode siege --match-seconds 45 > "$SERVER_LOG" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; tail -n 25 "$SERVER_LOG"' EXIT
for _ in $(seq 1 240); do grep -q "SERVER READY" "$SERVER_LOG" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$SERVER_LOG")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; exit 1; }

for n in Alpha Bravo; do
  LOG="$A_LOG"; [[ "$n" == Bravo ]] && LOG="$B_LOG"
  godot --headless --path . res://tests/integration/siege_net_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name "$n" --seconds "$SECONDS_TO_PLAY" > "$LOG" 2>&1 &
done
wait %2 || true
wait %3 || true
grep -h "SIEGE NET CLIENT" "$A_LOG" "$B_LOG"
grep -h "SERVER siege" "$SERVER_LOG" || true
for log in "$A_LOG" "$B_LOG" "$SERVER_LOG"; do tools/ci/check_log.sh "$log" | grep -v "^No script errors" || true; tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $log"; exit 1; }; done
grep -q "SIEGE NET CLIENT Alpha PASS" "$A_LOG" || { echo "::error::phone Alpha failed"; exit 1; }
grep -q "SIEGE NET CLIENT Bravo PASS" "$B_LOG" || { echo "::error::phone Bravo failed"; exit 1; }
grep -q "SERVER siege .* started" "$SERVER_LOG" || { echo "::error::the server never started the siege"; exit 1; }

LINEUP="$(mktemp)"; L_LOG="$(mktemp)"; DA_LOG="$(mktemp)"; AB_LOG="$(mktemp)"
cat > "$LINEUP" <<'JSON'
{"world_id": "ci", "week": 1, "state": "live", "bots": false,
 "defend": [{"crew": "keepers", "name": "Fort Keepers", "members": ["u-def"], "order": {"barricade": 4, "gate_plate": 1}}],
 "attack": [{"crew": "ravens", "name": "Ravens", "members": ["u-att", "u-never"], "order": {"ladder": 2, "breach_charge": 2}}]}
JSON
kill $SERVER 2>/dev/null || true
PORT=7800
godot --headless --path . -- --server --port "$PORT" --humans 3 --lobby-wait 6 --seed 7 --mode siege --match-seconds 90 --lineup "$LINEUP" > "$L_LOG" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- line-up server ---"; tail -n 25 "$L_LOG"' EXIT
for _ in $(seq 1 240); do grep -q "SERVER READY" "$L_LOG" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$L_LOG")"
godot --headless --path . res://tests/integration/siege_net_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Keeper --ticket u-def.x --seconds 70 > "$DA_LOG" 2>&1 &
P1=$!
godot --headless --path . res://tests/integration/siege_net_sim.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --name Raven --ticket u-att.x --late 14 --seconds 70 > "$AB_LOG" 2>&1 &
P2=$!
wait $P1 || true
wait $P2 || true
grep -h "SIEGE NET CLIENT" "$DA_LOG" "$AB_LOG"
grep -h "SERVER siege" "$L_LOG" || true
for log in "$DA_LOG" "$AB_LOG" "$L_LOG"; do tools/ci/check_log.sh "$log" >/dev/null || { tools/ci/check_log.sh "$log"; echo "::error::errors in $log"; exit 1; }; done
grep -q "SIEGE NET CLIENT Keeper PASS" "$DA_LOG" || { echo "::error::the defender's phone failed"; exit 1; }
grep -q "SIEGE NET CLIENT Raven PASS" "$AB_LOG" || { echo "::error::the late attacker's phone failed"; exit 1; }
grep -q "SERVER siege .* started: 3 bodies, 1 people here, 2 seats kept, 1 defenders, crews \[2\], city" "$L_LOG" || { echo "::error::the line-up seats were wrong"; exit 1; }
grep -q "SERVER siege: Raven took seat 1" "$L_LOG" || { echo "::error::the latecomer didn't get their seat"; exit 1; }
echo "Online siege smoke test passed."
