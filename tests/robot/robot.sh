#!/usr/bin/env bash
# The robot player (S-12): touches on the real screen, no picture, about a minute for each part. It prints every place where
# it is stuck, falls through the ground, gets no answer, or the camera is in a wall, with the exact place.
#   tests/robot/robot.sh [level] [part ...]
#   level  1 (the lane alone) or 6 and more (the big island). Without: 1
#   parts  houses stairs doors roofs guns bag legs sea land night. Without: all of them
#   SEED=2 another order, FPS=60 a better phone, SECONDS_EACH=300 more of it, JOBS=1 one after another, LEAST=0.15 no camera in a wall for less than that, OUT=dir keeps the lists
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 2
level="${1:-1}"
[ $# -gt 0 ] && shift
parts=("$@")
[ ${#parts[@]} -eq 0 ] && parts=(houses stairs doors roofs guns bag legs sea land night)
OUT="${OUT:-$(mktemp -d)}"
JOBS="${JOBS:-$(( $(nproc) > 3 ? 3 : 1 ))}"
fps="${FPS:-30}"
mkdir -p "$OUT"

one() {
	local p="$1" s="${SECONDS_EACH:-60}"
	[ "$p" = night ] && s=$(( s * 3 ))      # a night has to come to its end
	# its own home: no settings and no story of a real player
	XDG_DATA_HOME="$(mktemp -d)" timeout $(( s * 3 + 120 )) "${GODOT:-godot}" --headless --fixed-fps "$fps" --path . \
		res://tests/robot/robot.tscn -- --level "$level" --part "$p" --fps "$fps" --seed "${SEED:-1}" --least "${LEAST:-0}" --seconds "$s" --out "$OUT/$level-$p.json" >"$OUT/$level-$p.txt" 2>&1
	echo $? >"$OUT/$level-$p.code"
}

[ -d .godot/imported ] || "${GODOT:-godot}" --headless --path . --import >/dev/null 2>&1
for p in "${parts[@]}"; do
	while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do wait -n; done
	one "$p" &
done
wait

bad=0
for p in "${parts[@]}"; do
	echo "== level $level, $p"
	grep "^ROBOT" "$OUT/$level-$p.txt" | grep -v "^ROBOT sees"
	if grep -q "SCRIPT ERROR" "$OUT/$level-$p.txt" || ! grep -q "^ROBOT level" "$OUT/$level-$p.txt"; then
		echo "BROKEN: $p didn't come to its end"
		grep -A3 "SCRIPT ERROR" "$OUT/$level-$p.txt" | head -8
		tail -3 "$OUT/$level-$p.txt"
		bad=2
	elif [ "$(cat "$OUT/$level-$p.code")" != 0 ] && [ $bad = 0 ]; then
		bad=1
	fi
done
echo "All faults with their cameras: $OUT"
exit $bad
