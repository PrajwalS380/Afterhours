#!/usr/bin/env bash
# What a shared night brings is said by the server (LB-3): a real Nakama, a game server that checks in there, three phones.
# One loses its line halfway. Afterwards each purse must have this night once, with what the game server counted.
# Needs a running Nakama: NAKAMA_URL (http://127.0.0.1:7350), NAKAMA_HTTP_KEY, GAME_SERVER_TOKEN as it has them.
# Usage: kv_night_paid.sh [night speed]
set -euo pipefail
cd "$(dirname "$0")/../.." || exit 1
QUICK="${1:-6}"                                     # the door shuts after 0.16 of a night: at 9 that was 8 s, too short for three phones that start together
PORT=7789
export NAKAMA_URL="${NAKAMA_URL:-http://127.0.0.1:7350}" SERVER_ID="gs-paid-$RANDOM" GAME_SERVER_PUBLIC_HOST=127.0.0.1
: "${NAKAMA_HTTP_KEY:?}" "${GAME_SERVER_TOKEN:?}"
D="${KEEP:-$(mktemp -d)}"
godot --headless --path . -- --server --port "$PORT" --mode survive --level 1 --seed 5 --night-speed "$QUICK" > "$D/server" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; grep "SURVIVE said\|SURVIVE closed" "$D/server" || true' EXIT
for _ in $(seq 1 240); do grep -q "ISLAND is open\|SURVIVE night begins" "$D/server" && break; sleep 0.25; done
node server/tools/night_people.js go "$NAKAMA_URL" "$D/people.json" 3
SECONDS_TO_PLAY=$((480 / QUICK + 8))
PIDS=()
BAD=0
I=0
for n in Asha Bina "Chand --drop"; do
  of() { node -p "require('$D/people.json')[$I].way.$1"; }
  CERT="$(node -p "Buffer.from(require('$D/people.json')[$I].way.cert).toString('base64')")"
  # shellcheck disable=SC2086
  XDG_DATA_HOME="$D/home_${n%% *}" godot --headless --path . res://tests/integration/kv_survive_client.tscn -- --port "$(of port)" --token "$(of token)" --ticket "$(of ticket)" --cert-b64 "$CERT" --seconds "$SECONDS_TO_PLAY" --night-speed "$QUICK" --name $n > "$D/${n%% *}" 2>&1 &
  PIDS+=($!)
  I=$((I + 1))
done
for p in "${PIDS[@]}"; do wait "$p" || true; done          # how well they walk at this speed is for kv_survive_net.sh to judge
grep -hs "KV SURVIVOR" "$D"/* | cut -c1-200 || true
for n in Asha Bina Chand; do
  grep -q "^BEGAN" "$D/$n" || { echo "::error::$n came too late and was never in this night: this computer is too busy, or the door shut too early"; BAD=1; }
done
for log in "$D"/server "$D"/Asha "$D"/Bina "$D"/Chand; do
  tools/ci/check_log.sh "$log" > /dev/null || { echo "::error::errors in $(basename "$log")"; tools/ci/check_log.sh "$log" | head -20; BAD=1; }
done
node server/tools/night_people.js look "$NAKAMA_URL" "$D/people.json" || BAD=1
exit "$BAD"
