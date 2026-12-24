#!/usr/bin/env bash
# One whole survival night with 11 bots and no picture (D-1796): they find coats and shelters, fight, hear the bell and
# go in. Fails when a script breaks, when nobody fights, or when far too many or too few get in.
#   tools/ci/kv_survive.sh [seed]
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
LOG="$(mktemp)"
XDG_DATA_HOME="$(mktemp -d)" timeout 400 "${GODOT:-godot}" --headless --fixed-fps 30 --path . res://tests/integration/kv_survive_sim.tscn -- --seed "${1:-3}" --talk >"$LOG" 2>&1
code=$?
line="$(grep "^NIGHT level" "$LOG" || true)"
echo "${line:-no night came out}"
in="$(sed -nE 's/.*: ([0-9]+) in,.*/\1/p' <<<"$line")"
blows="$(sed -nE 's/.*blows ([0-9]+),.*/\1/p' <<<"$line")"
if [ $code != 0 ] || grep -q "SCRIPT ERROR" "$LOG" || [ "${in:-0}" -lt 3 ] || [ "${in:-0}" -gt 8 ] || [ "${blows:-0}" -lt 5 ]; then
	grep -A3 "SCRIPT ERROR" "$LOG" | head -12
	tail -14 "$LOG"
	exit 1
fi
