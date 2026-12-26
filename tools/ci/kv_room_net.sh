#!/usr/bin/env bash
# A room's match over real UDP on this machine: one server, three friends, computers for the rest (S-31).
# MODE=kv_deathmatch|kv_ladder|kv_survive TEAMS=2 RULES='{"length":0.5}' LEVEL=1
# BRAIN=1: the match comes as in real life, from a room in the server code (server/test/room_brain.js), with real tickets,
# and the server ends itself afterwards.
# Usage: kv_room_net.sh [seconds] [night speed] [extra args for all, e.g. --net-latency 75 --net-loss 0.02]
set -euo pipefail
cd "$(dirname "$0")/../.." || exit 1
SECONDS_TO_PLAY="${1:-60}"; QUICK="${2:-1}"
shift || true; shift || true
PORT=7786
[[ -n "${RULES:-}" ]] || RULES='{"length":0.5}'
export GAME_SERVER_TOKEN="ci-survive-$RANDOM"
D="${KEEP:-$(mktemp -d)}"
WAY=(--mode "${MODE:-kv_deathmatch}" --humans 3 --teams "${TEAMS:-2}" --rules "$RULES" --level "${LEVEL:-1}" --seed 5)
BRAIN_PID=""
if [[ -n "${BRAIN:-}" ]]; then
  if [[ ! -f server/build/index.js || -n "$(find server/src -newer server/build/index.js -print -quit)" ]]; then
    (cd server && { [[ -d node_modules ]] || npm ci --no-audit --no-fund; } && npm run build) >&2      # a clean checkout has none
  fi
  export NAKAMA_HTTP_KEY="ci-key-$RANDOM" SERVER_ID="gs-room" GAME_SERVER_PUBLIC_HOST="127.0.0.1" NAKAMA_URL="http://127.0.0.1:7796"
  MODE="${MODE:-kv_deathmatch}" RULES="$RULES" LEVEL="${LEVEL:-1}" node server/test/room_brain.js 7796 "$D/room.json" > "$D/brain" 2>&1 &
  BRAIN_PID=$!
  WAY=()
fi
godot --headless --path . -- --server --port "$PORT" "${WAY[@]}" --night-speed "$QUICK" "$@" > "$D/server" 2>&1 &
SERVER=$!
trap 'kill $SERVER $BRAIN_PID 2>/dev/null || true; echo "--- server ---"; grep "SURVIVE\|ROOM" "$D/server" | tail -n 5' EXIT
for _ in $(seq 1 360); do grep -q "ROOM waits" "$D/server" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$D/server")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; tail -n 20 "$D/server"; exit 1; }
PIDS=()
I=0
TOKEN="$GAME_SERVER_TOKEN"
for n in Asha Bina "Chand --drop"; do
  WHO=()
  if [[ -n "$BRAIN_PID" ]]; then
    TOKEN="$(node -p "require('$D/room.json').token")"
    WHO=(--ticket "$(node -p "require('$D/room.json').tickets[$I]")")
    I=$((I + 1))
  fi
  # Chand loses the line halfway and has to find the same body again.
  # shellcheck disable=SC2086
  XDG_DATA_HOME="$D/home_${n%% *}" godot --headless --path . res://tests/integration/kv_room_client.tscn -- --port "$PORT" --token "$TOKEN" "${WHO[@]}" --cert-b64 "$CERT" --seconds "$SECONDS_TO_PLAY" --night-speed "$QUICK" "$@" --name $n > "$D/${n%% *}" 2>&1 &
  PIDS+=($!)
done
FAILED=0
for p in "${PIDS[@]}"; do wait "$p" || FAILED=1; done
grep -hs "KV ROOM" "$D"/* || true
if [[ -n "$BRAIN_PID" ]]; then
  for _ in $(seq 1 60); do kill -0 "$SERVER" 2>/dev/null || break; sleep 0.5; done
  kill -0 "$SERVER" 2>/dev/null && { echo "::error::the server didn't make room for the next match"; FAILED=1; }
  cat "$D/brain"
fi
for log in "$D"/*; do
  [[ -f "$log" ]] || continue
  tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $(basename "$log")"; tools/ci/check_log.sh "$log" | head -20; FAILED=1; }
done
exit $FAILED
