#!/usr/bin/env bash
# Three phones in one survival night whose server stands still for half a second, eight times (D-2016): nobody may be pulled back far.
#   PORT=7912 tools/ci/kv_stall_net.sh [seconds of each stop]
set -euo pipefail
cd "$(dirname "$0")/../.."
export PORT="${PORT:-7912}"
STOP="${1:-0.55}"
tools/ci/kv_survive_net.sh 60 1 --net-latency 75 --net-jitter 10 --net-loss 0.02 &
night=$!
sleep 45
for _ in 1 2 3 4 5 6 7 8; do
	sleep 4
	p=$(pgrep -f -- "--server --port $PORT " | head -1) || break
	kill -STOP "$p"; sleep "$STOP"; kill -CONT "$p"
done
wait $night
