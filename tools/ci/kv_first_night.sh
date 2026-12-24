#!/usr/bin/env bash
# A scripted player walks the first Kaalvansh night (D-1782): the right name, three wrong ones, and hands off. All at once.
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
GODOT="${GODOT:-godot}"
D="$(mktemp -d)"
run() {
	XDG_DATA_HOME="$D/$1" timeout 300 "$GODOT" --headless --fixed-fps 30 --path . res://tests/integration/kv_first_night_sim.tscn -- "${@:2}" >"$D/$1.log" 2>&1
	echo $? >"$D/$1.exit"
}
run right --seed 3 & a=$!
run wrong --seed 5 --wrong & b=$!
run idle --idle & c=$!
wait $a $b $c
bad=0
for n in right wrong idle; do
	grep -E "^NIGHT (EMPTY|BAD|PASS|FAIL)" "$D/$n.log" | sed "s/^NIGHT/NIGHT $n:/"
	if [ "$(cat "$D/$n.exit")" != 0 ] || grep -q "SCRIPT ERROR" "$D/$n.log"; then
		bad=1
		grep -A3 "SCRIPT ERROR" "$D/$n.log" | head -8
		tail -15 "$D/$n.log"
	fi
done
exit $bad
