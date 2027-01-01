#!/usr/bin/env bash
# A room from the first code to the second match, as in real life (LB-5): a real Nakama, a game server that checks in
# there, three friends. The host's line breaks before the start, one friend's line breaks in the match, the room outlives
# the match, a code from a year ago opens nothing.
# Needs a running Nakama: NAKAMA_URL (http://127.0.0.1:7350), NAKAMA_HTTP_KEY, GAME_SERVER_TOKEN as it has them, and SQL, a
# program that takes SQL for its database ("docker exec kvpg psql -U nakama -d nakama -Atc"). About three and a half minutes: the phones stop when the table is there.
# Usage: kv_room_real.sh [seconds to play] [night speed]. MODE=kv_deathmatch
set -euo pipefail
cd "$(dirname "$0")/../.." || exit 1
PLAY="${1:-170}"; QUICK="${2:-3}"
PORT=7791
export NAKAMA_URL="${NAKAMA_URL:-http://127.0.0.1:7350}" SERVER_ID="gs-room-$RANDOM" GAME_SERVER_PUBLIC_HOST=127.0.0.1
: "${NAKAMA_HTTP_KEY:?}" "${GAME_SERVER_TOKEN:?}" "${SQL:?}"
D="${KEEP:-$(mktemp -d)}"
# As Docker does it: a server that has ended comes again, fresh.
( trap 'kill $G 2>/dev/null; exit' TERM
  for i in 1 2 3; do
    godot --headless --path . -- --server --port "$PORT" --night-speed "$QUICK" > "$D/server$i" 2>&1 & G=$!
    wait $G || true
  done ) &
KEEPER=$!
trap 'kill $KEEPER 2>/dev/null || true; grep -h "ROOM" "$D"/server* || true' EXIT
BAD=0
node server/tools/room_people.js before "$NAKAMA_URL" "$D/room.json" "$SQL"
PIDS=(); I=0
for n in Asha Bina "Chand --drop"; do
  of() { node -p "require('$D/room.json').people[$I].way.$1"; }
  CERT="$(node -p "Buffer.from(require('$D/room.json').people[$I].way.cert).toString('base64')")"
  # shellcheck disable=SC2086
  XDG_DATA_HOME="$D/home_${n%% *}" godot --headless --path . res://tests/integration/kv_room_client.tscn -- --port "$(of port)" --token "$(of token)" --ticket "$(of ticket)" --cert-b64 "$CERT" --seconds "$PLAY" --night-speed "$QUICK" --name $n > "$D/${n%% *}" 2>&1 &
  PIDS+=($!); I=$((I + 1))
done
for _ in $(seq 1 120); do grep -q "ROOM match begins" "$D/server1" && break; sleep 0.5; done
node server/tools/room_people.js during "$NAKAMA_URL" "$D/room.json" "$SQL" || BAD=1
for p in "${PIDS[@]}"; do wait "$p" || BAD=1; done
grep -hs "KV ROOM" "$D"/Asha "$D"/Bina "$D"/Chand || true
for _ in $(seq 1 120); do [[ -f "$D/server2" ]] && break; sleep 0.5; done
node server/tools/room_people.js after "$NAKAMA_URL" "$D/room.json" || BAD=1
for log in "$D"/server1 "$D"/Asha "$D"/Bina "$D"/Chand; do
  tools/ci/check_log.sh "$log" > /dev/null || { echo "::error::errors in $(basename "$log")"; tools/ci/check_log.sh "$log" | head -20; BAD=1; }
done
exit "$BAD"
