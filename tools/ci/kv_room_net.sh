#!/usr/bin/env bash
# A room's match over real UDP on this machine: one server, three friends, computers for the rest (S-31).
# MODE=kv_deathmatch|kv_ladder|kv_survive TEAMS=2 RULES='{"length":0.5}' LEVEL=1
# Usage: kv_room_net.sh [seconds] [night speed] [extra args for all, e.g. --net-latency 75 --net-loss 0.02]
set -euo pipefail
cd "$(dirname "$0")/../.." || exit 1
SECONDS_TO_PLAY="${1:-60}"; QUICK="${2:-1}"
shift || true; shift || true
PORT=7786
[[ -n "${RULES:-}" ]] || RULES='{"length":0.5}'
export GAME_SERVER_TOKEN="ci-survive-$RANDOM"
D="${KEEP:-$(mktemp -d)}"
godot --headless --path . -- --server --port "$PORT" --mode "${MODE:-kv_deathmatch}" --humans 3 --teams "${TEAMS:-2}" --rules "$RULES" --level "${LEVEL:-1}" --seed 5 --night-speed "$QUICK" "$@" > "$D/server" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; grep "SURVIVE\|ROOM" "$D/server" | tail -n 5' EXIT
for _ in $(seq 1 360); do grep -q "ROOM waits" "$D/server" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$D/server")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; tail -n 20 "$D/server"; exit 1; }
PIDS=()
for n in Asha Bina "Chand --drop"; do
  # Chand loses the line halfway and has to find the same body again.
  # shellcheck disable=SC2086
  XDG_DATA_HOME="$D/home_${n%% *}" godot --headless --path . res://tests/integration/kv_room_client.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --seconds "$SECONDS_TO_PLAY" --night-speed "$QUICK" "$@" --name $n > "$D/${n%% *}" 2>&1 &
  PIDS+=($!)
done
FAILED=0
for p in "${PIDS[@]}"; do wait "$p" || FAILED=1; done
grep -hs "KV ROOM" "$D"/* || true
for log in "$D"/*; do
  [[ -f "$log" ]] || continue
  tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $(basename "$log")"; tools/ci/check_log.sh "$log" | head -20; FAILED=1; }
done
exit $FAILED
