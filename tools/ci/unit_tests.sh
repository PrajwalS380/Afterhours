#!/usr/bin/env bash
# All game unit tests in several parts at the same time (each its own process and its own user:// folder), then the
# log check on each part. Every test file is in exactly one part: the runner takes each n-th file of the sorted list.
# Usage: unit_tests.sh [parts]   (default 2: the build machine has few processors)
# A part that writes nothing for QUIET_S is frozen: it's stopped, its last lines say where, and it runs once more (engine
# freezes come from outside a test: the runner's own watchdog can't see them). Frozen twice is an error.
set -euo pipefail
QUIET_S="${QUIET_S:-240}"
PARTS="${1:-2}"
OUT="$(mktemp -d)"
part() {
  local i="$1" log="$OUT/$1.log" try pid
  for try in 1 2; do
    XDG_DATA_HOME="$OUT/data$i.$try" godot --headless --fixed-fps 30 --path . res://tests/test_runner.tscn -- --part "$i/$PARTS" > "$log" 2>&1 &
    pid="$!"
    while kill -0 "$pid" 2>/dev/null; do
      sleep 2
      if (( $(date +%s) - $(stat -c %Y "$log") > QUIET_S )) && kill -0 "$pid" 2>/dev/null; then
        echo "::warning::unit tests, part $i of $PARTS froze after: $(grep '^ok' "$log" | tail -n 1)"
        kill -ABRT "$pid" 2>/dev/null || true
        sleep 3
        kill -KILL "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
        tail -n 25 "$log"
        continue 2
      fi
    done
    wait "$pid"
    return
  done
  echo "::error::unit tests, part $i of $PARTS froze twice"
  return 1
}
pids=()
for i in $(seq 1 "$PARTS"); do
  part "$i" &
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
