#!/usr/bin/env bash
# All game unit tests in several parts at the same time (each its own process and its own user:// folder), then the
# log check on each part. Every test file is in exactly one part: the runner takes each n-th file of the sorted list.
# Usage: unit_tests.sh [parts]   (default 2: the build machine has few processors)
set -euo pipefail
PARTS="${1:-2}"
OUT="$(mktemp -d)"
pids=()
for i in $(seq 1 "$PARTS"); do
  XDG_DATA_HOME="$OUT/data$i" godot --headless --fixed-fps 30 --path . res://tests/test_runner.tscn -- --part "$i/$PARTS" > "$OUT/$i.log" 2>&1 &
  pids+=("$!")
done
bad=0
for i in $(seq 1 "$PARTS"); do
  wait "${pids[$((i - 1))]}" || { echo "::error::unit tests, part $i of $PARTS failed"; bad=1; }
  cat "$OUT/$i.log"
  tools/ci/check_log.sh "$OUT/$i.log" || bad=1
  grep -q "^TESTS: [1-9][0-9]* passed, 0 failed" "$OUT/$i.log" || bad=1
done
RAN="$(cat "$OUT"/*.log | sed -n 's/^TESTS: in \([0-9]*\) files.*/\1/p' | awk '{ n += $1 } END { print n + 0 }')"
THERE="$(find tests/unit -maxdepth 1 -name 'test_*.gd' | wc -l)"
echo "UNIT TESTS: $RAN of $THERE files ran, in $PARTS parts"
[[ "$RAN" == "$THERE" ]] || { echo "::error::some test files did not run"; bad=1; }
exit "$bad"
