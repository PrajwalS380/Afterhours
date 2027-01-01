#!/usr/bin/env bash
# The whole server with one command (LB-7): from an empty Ubuntu 24.04 machine to people playing on it.
#   free_server.sh up              builds, prepares the machine, puts the new release there, starts it, and plays on it once.
#                                  The same command again is an update: it waits for running nights, and saves the data first.
#   free_server.sh back [release]  the release before this one (or that one) runs again. The players' data stays as it is
#   free_server.sh status          what runs, and which releases are there
#   free_server.sh backup [test]   saves the players' data now; "test" opens the newest copy and counts what is in it
#   free_server.sh check           plays on it once, from outside, as a new phone does
# Where: DEPLOY_HOST (an address, or "here" for this machine, as root), DEPLOY_USER (ubuntu), SSH_KEY_FILE, AH_DOMAIN (its name).
# AH_PLAIN=1: without a certificate, over plain HTTP; only to try it out. More: docs/ops/free-server.md
# It makes no account and costs nothing: the machine and its name must be there already (docs/ops/oracle-setup.md).
set -euo pipefail
cd "$(dirname "$0")/../.."
: "${DEPLOY_HOST:?where is the server? an address, or: here}" "${AH_DOMAIN:?the name of the server, for example kaalvansh.duckdns.org}"
export DEPLOY_USER="${DEPLOY_USER:-ubuntu}"
URL="https://$AH_DOMAIN"; [[ "${AH_PLAIN:-}" == 1 ]] && URL="http://$AH_DOMAIN"
say() { echo "== $* ($(date +%T))"; }

build() {
  local arch preset
  arch="$(tools/deploy/remote.sh arch)"
  preset="Linux Server x86_64"; [[ "$arch" == arm64 ]] && preset="Linux Server arm64"
  say "building for $arch"
  mkdir -p build/server
  godot --headless --path . --import > build/import.log 2>&1 || true
  rm -rf "build/server/afterhours_server.$arch" build/release
  godot --headless --path . --export-release "$preset" > build/export.log 2>&1 || true
  tools/ci/check_log.sh build/export.log
  (cd server && { [[ -d node_modules ]] || npm ci --no-audit --no-fund; } && npm run build) > build/brain.log 2>&1 || { tail -20 build/brain.log; exit 1; }
  tools/deploy/make_bundle.sh "$arch" build/release
}

check() {
  say "playing on it once"
  for i in $(seq 1 24); do       # the first certificate takes a while
    curl -fsS --max-time 10 -o /dev/null "$URL/healthcheck" && break
    [[ $i == 24 ]] && { echo "::error::$URL doesn't answer. Is the name right, and are TCP 80 and 443 open at the provider?"; exit 1; }
    sleep 10
  done
  local home; home="$(mktemp -d)"      # a phone that was never here
  XDG_DATA_HOME="$home" godot --headless --path . res://tests/integration/kv_way_in.tscn -- --backend "$URL" > "$home/log" 2>&1 || true
  grep "KV WAY IN" "$home/log" || tail -20 "$home/log"
  grep -q "KV WAY IN PASS" "$home/log" || { echo "::error::A phone can't play there. Are UDP 7777 to 7780 open at the provider?"; exit 1; }
}

case "${1:-}" in
  up)
    [[ "${NO_BUILD:-}" == 1 ]] || build
    say "preparing the machine"
    tools/deploy/remote.sh setup
    say "the new release"
    tools/deploy/remote.sh deploy build/release "${RELEASE:-$(git rev-parse --short=7 HEAD)-$(date -u +%y%m%d%H%M)}"
    check
    tools/deploy/remote.sh status
    say "it runs: $URL"
    ;;
  back) tools/deploy/remote.sh rollback "${2:-}"; check ;;
  status) tools/deploy/remote.sh status ;;
  backup) tools/deploy/remote.sh backup "${2:-}" ;;
  check) check ;;
  *) sed -n '2,12p' "$0"; exit 2 ;;
esac
