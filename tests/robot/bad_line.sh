#!/usr/bin/env bash
# A bad line at the worst moment of a shared night (AD-6): the real server, three phones, and bad_line.py before the first.
#   tests/robot/bad_line.sh [moments] [ways] [holes]       without: everything but the last shelter, which needs a night of its own each time
#   LAST=1 tests/robot/bad_line.sh                         the last shelter, ten nights
#   CLOTHES=120 tests/robot/bad_line.sh                    a good line and computer players: does everybody look as they are?
#   KEEP=dir keeps the logs, SEED=5, PORT=7960
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 2
PORT="${PORT:-7960}"
KEEP="${KEEP:-$(mktemp -d)}"
mkdir -p "$KEEP"
export GAME_SERVER_TOKEN="bad-line-$RANDOM"

one() {
	local D="$KEEP/$1"; shift
	mkdir -p "$D" || exit 2
	godot --headless --path . res://tests/robot/bad_line_server.tscn -- --server --port "$PORT" --mode kv_survive --humans 3 --teams 2 --team-size 2 --rules "${RULES:-{\"bots\":\"off\"}}" --level 1 --seed "${SEED:-5}" > "$D/server" 2>&1 &
	local server=$!
	for _ in $(seq 1 360); do grep -q "ROOM waits" "$D/server" && break; sleep 0.5; done
	local cert; cert="$(sed -n 's/^SERVER CERT //p' "$D/server")"
	python3 tests/robot/bad_line.py $((PORT + 1)) "$PORT" $((PORT + 2)) "$server" > "$D/line" 2>&1 &
	local line=$!
	local all=() first="" i=0 port
	for n in First Foe Friend; do
		port=$PORT; [ "$n" = First ] && port=$((PORT + 1))
		XDG_DATA_HOME="$D/home_$n" godot --headless --path . res://tests/robot/bad_line.tscn -- --port "$port" --orders $((PORT + 2)) --token "$GAME_SERVER_TOKEN" --cert-b64 "$cert" --name "$n" "$@" > "$D/$n" 2>&1 &
		all+=($!)
		[ "$n" = First ] && first=$!
		i=$((i + 1))
		for _ in $(seq 1 240); do [ "$(grep -c "SURVIVE line\|LINE\|onnected" "$D/$n")" -gt 0 ] && break; sleep 0.25; done
		sleep 2
	done
	wait "$first"
	kill "${all[@]}" "$line" "$server" 2>/dev/null
	wait "${all[@]}" "$line" "$server" 2>/dev/null
	grep -h "^BAD\|^FAR\|^FIRE\|^LIFT" "$D/First" "$D/Foe" "$D/Friend"
	grep -hn "SCRIPT ERROR" -A3 "$D/First" "$D/Foe" "$D/Friend" "$D/server" | head -12
}

if [ -n "${CLOTHES:-}" ]; then
	RULES='{"bots":"fill"}' one clothes --clothes "$CLOTHES"
elif [ -n "${LAST:-}" ]; then
	[ -n "${2:-}" ] || one none --moments last --ways "" --holes ""
	for way in ${2:-late lost halt}; do for hole in ${3:-0.3 0.8 2}; do one "$way-$hole" --only-bad 1 --moments last --ways "$way" --holes "$hole"; done; done
else
	one all --moments "${1:-door,window,ladder,crate,crate_end,load,fire,helped,helper,helper_end,helper_off}" --ways "${2:-late,lost,halt}" --holes "${3:-0.3,0.8,2}"
fi
