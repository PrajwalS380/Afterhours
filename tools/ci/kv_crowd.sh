#!/usr/bin/env bash
# 50 phones in one shared survival night, over real encrypted UDP on this machine (LB-4).
# Usage: kv_crowd.sh [seconds] [night speed] [level]      env: PHONES DROPS BAD OVER GROUPS KEEP PORT PARTS LINE SERVER_BIN
# Prints the server's tick time, its processor and memory, and for each phone bytes, silences and how it came back.
set -euo pipefail
cd "$(dirname "$0")/../.." || exit 1
SECS="${1:-60}"; QUICK="${2:-1}"; LEVEL="${3:-8}"
PHONES="${PHONES:-50}"; DROPS="${DROPS:-10}"; BAD="${BAD:-10}"; OVER="${OVER:-5}"; PORT="${PORT:-7788}"; PARTS="${PARTS:-2}"
export GAME_SERVER_TOKEN="load-$RANDOM$RANDOM"
D="${KEEP:-$(mktemp -d)}"; mkdir -p "$D"; rm -f "$D"/part*.json "$D"/usage
IDS=()
trap 'kill "${IDS[@]}" 2>/dev/null || true' EXIT
RUN=(godot --headless --path . -- --server)
[[ -n "${SERVER_BIN:-}" ]] && RUN=("$SERVER_BIN" --headless --)          # the exported server, as it runs on the internet
XDG_DATA_HOME="$D/home_s" "${RUN[@]}" --port "$PORT" --mode survive --level "$LEVEL" --seed 5 --night-speed "$QUICK" > "$D/server" 2>&1 &
SERVER=$!; IDS+=("$SERVER")
for _ in $(seq 1 360); do grep -q "SURVIVE night begins" "$D/server" && break; kill -0 $SERVER || break; sleep 0.25; done
CERT="$(sed -n 's/^SERVER CERT //p' "$D/server")"
[[ -n "$CERT" ]] || { echo "::error::the server doesn't start"; tail -n 20 "$D/server"; exit 1; }
node tools/ci/kv_bad_line.js $((PORT + 11)) "$PORT" ${LINE:-75 30 0.03} > "$D/line" 2>&1 & IDS+=($!)
python3 tools/ci/kv_usage.py $SERVER "$D/usage" & IDS+=($!)
EACH=$((PHONES / PARTS)); CROWD=()
for k in $(seq 0 $((PARTS - 1))); do
  XDG_DATA_HOME="$D/home_$k" godot --headless --path . res://tests/load/kv_crowd.tscn -- --port "$PORT" --bad-port $((PORT + 11)) --token "$GAME_SERVER_TOKEN" --cert-b64 "$CERT" \
    --phones "$EACH" --first $((k * EACH)) --level "$LEVEL" --seconds "$SECS" --over "$OVER" --drops $((DROPS / PARTS)) --bad $((BAD / PARTS)) --out "$D/part$k.json" > "$D/crowd$k" 2>&1 &
  CROWD+=($!); IDS+=($!)
done
FAILED=0
for p in "${CROWD[@]}"; do wait "$p" || FAILED=1; done
python3 tools/ci/kv_crowd_sum.py "$D" "$PHONES" || FAILED=1
# A phone that is gone has packets on the way; the server takes the last of them for a new handshake, and Godot calls that an error.
sed -i '/^ERROR: TLS handshake error: -30464/,/^mbedtls error: returned -0x7700/d' "$D/server"
for log in "$D"/server "$D"/crowd*; do
  tools/ci/check_log.sh "$log" >/dev/null || { echo "::error::errors in $(basename "$log")"; tools/ci/check_log.sh "$log" | head -20; FAILED=1; }
done
exit $FAILED
