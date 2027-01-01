#!/usr/bin/env bash
# The rehearsal (LB-7): everything that can happen to the free server, on this machine, as root. About six minutes.
#   DRY_RUN=1 tools/deploy/dry_run.sh           throw-away machines only: it leaves a server, a firewall rule and cron lines behind
# 1 from nothing to playing   2 an update waits for who plays, and saves first   3 a release that is broken doesn't stay
# 4 going back                5 the data of before can be brought back            6 a server that dies comes again
# NO_BUILD=1 takes the bundle in build/release as it is.
set -euo pipefail
cd "$(dirname "$0")/../.."
[[ "${DRY_RUN:-}" == 1 && $EUID -eq 0 ]] || { sed -n '2,7p' "$0"; exit 2; }
export DEPLOY_HOST=here AH_DOMAIN=127.0.0.1 AH_PLAIN=1
GO=tools/deploy/free_server.sh
D="${KEEP:-$(mktemp -d)}"; T=$RANDOM
PG() { docker exec afterhours-postgres-1 psql -U nakama -d nakama -tAc "$1"; }
live() { basename "$(readlink -f /opt/afterhours/current)"; }
ok() { echo "DRY RUN PASS $1 ($(date +%T))"; }
bad() { echo "DRY RUN FAIL $1"; exit 1; }

RELEASE="one-$T" $GO up > "$D/1" 2>&1 || { tail -30 "$D/1"; bad "1 from nothing to playing"; }
ok "1 from nothing to playing: $(grep -o 'KV WAY IN PASS.*' "$D/1" | cut -c1-150)"

XDG_DATA_HOME="$D/phone" godot --headless --path . res://tests/integration/kv_way_in.tscn -- --backend http://127.0.0.1 --seconds 45 > "$D/player" 2>&1 &
P=$!
sleep 12
B=$(date +%s)
NO_BUILD=1 RELEASE="two-$T" $GO up > "$D/2" 2>&1 || { tail -30 "$D/2"; bad "2 an update while somebody plays"; }
wait "$P" || true
grep -q "Waiting for 1 game server" "$D/2" || bad "2 the update didn't wait for who plays"
grep -q "survive on" "$D/player" || { cat "$D/player"; bad "2 the one who played was thrown out"; }
grep -q "\[backup\].* saved" "$D/2" || bad "2 no backup before the update"
[[ "$(live)" == "two-$T" ]] || bad "2 the new release isn't live"
ok "2 an update waited for the night, saved the data first, and was live after $(($(date +%s) - B)) s"

cp -r build/release "$D/broken"
printf '#!/bin/sh\nexit 1\n' > "$D/broken/infra/game-server/afterhours_server.$(DEPLOY_USER=ubuntu tools/deploy/remote.sh arch)"
if DEPLOY_USER=ubuntu tools/deploy/remote.sh deploy "$D/broken" "broken-$T" > "$D/3" 2>&1; then bad "3 a broken release was called healthy"; fi
[[ "$(live)" == "two-$T" ]] || bad "3 the broken release stayed"
$GO check > "$D/3b" 2>&1 || { cat "$D/3b"; bad "3 nobody can play after a broken release"; }
ok "3 a broken release was taken back by itself, and one can play"

$GO back > "$D/4" 2>&1 || { tail -20 "$D/4"; bad "4 going back"; }
[[ "$(live)" == "one-$T" ]] || bad "4 another release runs: $(live)"
ok "4 went back to the release before"

NAMES="select md5(string_agg(id::text || username, ',' order by id)) from users"
WAS=$(PG "$NAMES")
{ $GO backup && $GO backup test; } > "$D/5" 2>&1 || { cat "$D/5"; bad "5 a backup"; }
PG "update users set username = 'spoilt_' || left(id::text, 8) where username <> ''" > /dev/null
[[ "$(PG "$NAMES")" != "$WAS" ]] || bad "5 nothing was spoilt, so nothing is proved"
COPY="$(find /opt/afterhours/backups/daily -name '*.enc' -printf '%T@ %p\n' | sort -n | tail -n1 | cut -d' ' -f2)"
echo RESTORE | AH_DIR=/opt/afterhours afterhours-restore apply "$COPY" >> "$D/5" 2>&1 || { tail -5 "$D/5"; bad "5 bringing the data back"; }
[[ "$(PG "$NAMES")" == "$WAS" ]] || bad "5 the data isn't as it was"
$GO check > "$D/5b" 2>&1 || { cat "$D/5b"; bad "5 nobody can play after that"; }
ok "5 $(grep -o "RESTORE TEST OK.*" "$D/5"), and spoilt data was brought back"

kill -9 "$(docker inspect -f '{{.State.Pid}}' afterhours-survive-1-1)" "$(docker inspect -f '{{.State.Pid}}' afterhours-nakama-1)"
sleep 5
$GO check > "$D/6" 2>&1 || { cat "$D/6"; bad "6 a server that died"; }
ok "6 the brain and the island were killed and came again by themselves"
echo "DRY RUN PASS all"
