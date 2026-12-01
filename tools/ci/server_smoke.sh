#!/usr/bin/env bash
# Starts a dedicated server, then checks: right token -> connected + ping, wrong token -> rejected.
# Usage: server_smoke.sh <server command...>
#   e.g. server_smoke.sh build/server/afterhours_server.amd64 --headless
#   e.g. server_smoke.sh docker run --rm -p 7777:7777/udp -e GAME_SERVER_TOKEN=... afterhours-game-server:ci
# Expects GAME_SERVER_TOKEN in the environment; the server gets it via env (not the command line).
# Set SMOKE_CONTAINER=<name> when the server runs in Docker, so the container is always removed afterwards
# (killing the "docker run" client does not reliably stop the container, and its port would stay taken).
set -euo pipefail
PORT="${PORT:-7777}"
: "${GAME_SERVER_TOKEN:?set GAME_SERVER_TOKEN}"
export GAME_SERVER_TOKEN
LOG="$(mktemp)"

"$@" -- --port "$PORT" --match-id ci-smoke > "$LOG" 2>&1 &
SERVER_PID=$!
cleanup() {
  kill "$SERVER_PID" 2>/dev/null || true
  if [[ -n "${SMOKE_CONTAINER:-}" ]]; then docker rm -f "$SMOKE_CONTAINER" >/dev/null 2>&1 || true; fi
  echo "--- server log ---"; cat "$LOG"
}
trap cleanup EXIT

for _ in $(seq 1 60); do
  grep -q "SERVER READY" "$LOG" && break
  kill -0 $SERVER_PID 2>/dev/null || { echo "::error::server exited early"; exit 1; }
  sleep 0.5
done
grep -q "SERVER READY" "$LOG" || { echo "::error::server never became ready"; exit 1; }
CERT="$(sed -n 's/^SERVER CERT //p' "$LOG")"
[[ -n "$CERT" ]] || { echo "::error::server printed no certificate (DTLS, T-32)"; exit 1; }

run_client() {
  godot --headless --path . res://tests/integration/net_smoke.tscn -- \
    --host 127.0.0.1 --port "$PORT" --token "$1" --expect "$2" "${@:3}" 2>&1 | tee -a client.log | grep -E "NET SMOKE|ERROR"
}
run_client "$GAME_SERVER_TOKEN" ok --cert-b64 "$CERT"
run_client "wrong-token" reject --cert-b64 "$CERT"
run_client "$GAME_SERVER_TOKEN" reject --wrong-cert        # a fake server's certificate is refused
run_client "$GAME_SERVER_TOKEN" reject                     # unencrypted clients can't talk to it
grep -q "reason=token" "$LOG" || { echo "::error::server did not log the token rejection"; exit 1; }
grep -q "TLS handshake error" "$LOG" || { echo "::error::server did not refuse the unencrypted client"; exit 1; }
ALLOW_TLS_ERRORS=1 tools/ci/check_log.sh "$LOG"
echo "Server smoke test passed."
