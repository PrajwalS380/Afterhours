#!/usr/bin/env bash
# A shared survival night over real UDP on this machine: one server, three phones, computers for the rest (S-13).
# Usage: kv_survive_net.sh [seconds] [night speed] [extra args for all, e.g. --net-latency 75 --net-loss 0.02]
set -euo pipefail
cd "$(dirname "$0")/../.." || exit 1
SECONDS_TO_PLAY="${1:-60}"; QUICK="${2:-1}"
shift || true; shift || true
PORT="${PORT:-7788}"
export GAME_SERVER_TOKEN="ci-survive-$RANDOM"
D="${KEEP:-$(mktemp -d)}"
godot --headless --path . -- --server --port "$PORT" --mode survive --level "${LEVEL:-1}" --seed "${SEED:-5}" --night-speed "$QUICK" "$@" > "$D/server" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null || true; echo "--- server ---"; grep SURVIVE "$D/server" | tail -n 5' EXIT
for _ in $(seq 1 360); do grep -q "SURVIVE night begins" "$D/server" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$D/server")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; tail -n 20 "$D/server"; exit 1; }
PIDS=()
for n in Asha Bina "Chand --drop"; do
  # Chand loses the line halfway and has to find the same body again.
  # shellcheck disable=SC2086
  XDG_DATA_HOME="$D/home_${n%% *}" godot --headless --path . res://tests/integration/kv_survive_client.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --seconds "$SECONDS_TO_PLAY" --night-speed "$QUICK" "$@" --name $n > "$D/${n%% *}" 2>&1 &
  PIDS+=($!)
done
FAILED=0
for p in "${PIDS[@]}"; do wait "$p" || FAILED=1; done
grep -hs "KV SURVIVOR" "$D"/* || true
grep -Hs "^CORRECTION" "$D"/* | sed "s|.*/||" || true      # somebody was pulled more than a metre: where, and doing what
for log in "$D"/*; do
  [[ -f "$log" ]] || continue
  tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $(basename "$log")"; tools/ci/check_log.sh "$log" | head -20; FAILED=1; }
done
exit $FAILED
