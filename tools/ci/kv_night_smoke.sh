#!/usr/bin/env bash
# A shared night over real UDP on this machine: one server with bots, two walking phones and one whole KvNight.
# Usage: kv_night_smoke.sh [seconds] [bots] [extra args, e.g. --net-latency 75 --net-jitter 10 --net-loss 0.02]
set -euo pipefail
SECONDS_TO_PLAY="${1:-30}"; BOTS="${2:-17}"
shift || true; shift || true
PORT="${PORT:-7795}"
export GAME_SERVER_TOKEN="ci-night-$RANDOM"
D="$(mktemp -d)"
export SERVER_ID=kv-ci NAKAMA_URL="http://127.0.0.1:7796" NAKAMA_HTTP_KEY="ci-brain-$RANDOM"      # a stand-in brain gives "Whole" a real case
python3 tools/ci/kv_brain_stub.py 7796 "$NAKAMA_HTTP_KEY" "$GAME_SERVER_TOKEN" > "$D/brain" 2>&1 &
BRAIN=$!
godot --headless --path . -- --server --port "$PORT" --mode night --in-street --bots "$BOTS" "$@" > "$D/server" 2>&1 &
SERVER=$!
trap 'kill $SERVER $BRAIN 2>/dev/null || true; echo "--- server ---"; grep ISLAND "$D/server" | tail -n 6' EXIT
for _ in $(seq 1 360); do grep -q "SERVER READY" "$D/server" && break; kill -0 "$SERVER" 2>/dev/null || break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$D/server")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate"; tail -n 20 "$D/server"; exit 1; }
PIDS=()
for n in Asha Bina "Whole --whole --ticket whole.sig --drop"; do
  # Whole also loses the line halfway and has to find its place again.
  # shellcheck disable=SC2086
  godot --headless --path . res://tests/integration/kv_night_client.tscn -- --port "$PORT" --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" --seconds "$SECONDS_TO_PLAY" "$@" --name $n > "$D/${n%% *}" 2>&1 &
  PIDS+=($!)
done
FAILED=0
for p in "${PIDS[@]}"; do wait "$p" || FAILED=1; done
grep -h "KV PHONE\|^CORRECTION" "$D"/* || true
for log in "$D"/*; do tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $(basename "$log")"; tools/ci/check_log.sh "$log" | head -20; FAILED=1; }; done
grep -q "BRAIN kv_case_places ok" "$D/brain" || { echo "::error::no case came from the brain"; cat "$D/brain"; FAILED=1; }
exit $FAILED
