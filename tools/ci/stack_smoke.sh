#!/usr/bin/env bash
# End-to-end test of the whole dev stack (OPS-005) on this machine:
# starts Postgres + Nakama + game server + Caddy with throwaway secrets, then runs the headless app
# test (sign in → health check → game server address → UDP connect → ping).
# Needs: server binary at build/server/afterhours_server.amd64 and the Nakama module built (server/build).
set -euo pipefail
cd "$(dirname "$0")/../.."

cp build/server/afterhours_server.amd64 infra/game-server/
rnd() { head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n'; }
ENV_FILE="$(mktemp)"
cat > "$ENV_FILE" <<EOF
AH_SITE_ADDRESS=:80
GAME_SERVER_PUBLIC_HOST=127.0.0.1
POSTGRES_PASSWORD=$(rnd)
NAKAMA_SESSION_KEY=$(rnd)
NAKAMA_REFRESH_KEY=$(rnd)
NAKAMA_HTTP_KEY=$(rnd)
NAKAMA_CONSOLE_USER=ah-ops
NAKAMA_CONSOLE_PASSWORD=$(rnd)
NAKAMA_CONSOLE_SIGNING_KEY=$(rnd)
GAME_SERVER_TOKEN=$(rnd)
AH_ALLOW_DEVICE_AUTH=true
MATCH_SECONDS=45
MM_SOLO_WAIT_S=3
AH_HTTPS_PORT=8443
EOF
# The test only talks over port 80. HTTPS goes to 8443 here, because a CI machine once already had port 443 in use
# (2026-12-12, run 49003556890). If a port is taken anyway, say by what.
for port in 80 8443; do
  if ss -ltn "sport = :$port" 2>/dev/null | grep -q LISTEN; then
    echo "::warning::port $port is already in use on this machine:"; (sudo ss -ltnp "sport = :$port" 2>/dev/null || ss -ltn "sport = :$port") || true
  fi
done
COMPOSE=(docker compose -f infra/docker-compose.yml --env-file "$ENV_FILE" -p afterhours-ci)

cleanup() {
  echo "--- stack logs (last 40 lines per service) ---"
  "${COMPOSE[@]}" logs --tail 40 || true
  "${COMPOSE[@]}" down -v --remove-orphans >/dev/null 2>&1 || true
  rm -f "$ENV_FILE" infra/game-server/afterhours_server.amd64
}
trap cleanup EXIT

# STACK_NO_BUILD=1 reuses an existing afterhours-game-server:local image (local runs without registry access).
# Download and build first, with retries (registries rate-limit shared CI machines), then start.
mapfile -t IMAGES < <(grep -hoE 'image: *[^ ]+/[^ ]+' infra/docker-compose.yml | awk '{print $2}' | sort -u; sed -n 's/^ARG BASE=//p' infra/game-server/Dockerfile)
tools/ci/pull_images.sh "${IMAGES[@]}"
if [[ "${STACK_NO_BUILD:-0}" != "1" ]]; then
  tools/ci/retry.sh "${COMPOSE[@]}" build --quiet
fi
"${COMPOSE[@]}" up -d --no-build --wait --wait-timeout 180
echo "Stack is up and healthy."

# Caddy → Nakama must answer (healthcheck endpoint is public on Nakama's API port).
for i in 1 2 3 4 5 6; do
  curl -fsS -o /dev/null -w "Caddy → Nakama HTTP %{http_code}\n" http://127.0.0.1:80/healthcheck && break
  [[ $i == 6 ]] && { echo "::error::Caddy did not answer"; exit 1; }
  sleep 2
done
# ACC-009 AC3: the account deletion web page answers without signing in, with the template filled in.
curl -fsS http://127.0.0.1:80/delete-account | grep -q "Delete your AFTERHOURS account" || { echo "::error::no /delete-account page"; exit 1; }
if curl -fsS http://127.0.0.1:80/delete-account | grep -q "{{"; then echo "::error::/delete-account template not rendered"; exit 1; fi
echo "Deletion page OK"

godot --headless --path . res://tests/integration/backend_smoke.tscn -- --backend http://127.0.0.1:80 2>&1 | tee backend-smoke.log
grep -q "BACKEND SMOKE PASS" backend-smoke.log
tools/ci/check_log.sh backend-smoke.log
# Social features end to end (Step 2.1): two players from the real app code against this real Nakama.
godot --headless --path . res://tests/integration/social_smoke.tscn -- --backend http://127.0.0.1:80 2>&1 | tee social-smoke.log
grep -q "SOCIAL SMOKE PASS" social-smoke.log
tools/ci/check_log.sh social-smoke.log
# Every Stage 2 screen against the real server (store, trust, party, crews, reveal, dates, moderation, history):
# catches a renamed field or changed reply shape that the unit tests' fake servers can't.
godot --headless --path . res://tests/integration/contract_smoke.tscn -- --backend http://127.0.0.1:80 2>&1 | tee contract-smoke.log
grep -q "CONTRACT SMOKE PASS" contract-smoke.log
tools/ci/check_log.sh contract-smoke.log
# One case end to end (L-5, SYS-M6/M7): Case Files → clues secured → real evidence board → accusation → verdict.
godot --headless --path . res://tests/integration/case_smoke.tscn -- --backend http://127.0.0.1:80 2>&1 | tee case-smoke.log
grep -q "CASE SMOKE PASS" case-smoke.log
tools/ci/check_log.sh case-smoke.log
# A whole (short) online match through the real allocator and game server: both players must then see each
# other in "recently played" — tickets → match report → Nakama → app (T-35, Agent B's B-3).
TAG=$RANDOM
godot --headless --path . res://tests/integration/report_client.tscn -- --backend http://127.0.0.1:80 \
  --device "a$TAG" --name "alpha$TAG" --expect "bravo$TAG" > report-a.log 2>&1 &
RA=$!
godot --headless --path . res://tests/integration/report_client.tscn -- --backend http://127.0.0.1:80 \
  --device "b$TAG" --name "bravo$TAG" --expect "alpha$TAG" > report-b.log 2>&1 &
RB=$!
wait $RA || true
wait $RB || true
grep -h "REPORT CLIENT" report-a.log report-b.log
grep -q "REPORT CLIENT alpha$TAG PASS" report-a.log || { echo "::error::alpha's match report test failed"; tail -n 20 report-a.log; exit 1; }
grep -q "REPORT CLIENT bravo$TAG PASS" report-b.log || { echo "::error::bravo's match report test failed"; tail -n 20 report-b.log; exit 1; }
"${COMPOSE[@]}" logs game-server-1 game-server-2 | grep -h "match report sent" || true
# One accusation end to end (L-5, SYS-M6): two solo players queue into the same Clue Hunt match and case, the match
# is reported like a game server reports it, then the evidence boards and the accusation run through the app's API.
HTTP_KEY="$(grep '^NAKAMA_HTTP_KEY=' "$ENV_FILE" | cut -d= -f2)"
godot --headless --path . res://tests/integration/accusation_smoke.tscn -- --backend http://127.0.0.1:80 \
  --http-key "$HTTP_KEY" --tag "$TAG" 2>&1 | tee accusation-smoke.log
grep -q "ACCUSATION SMOKE PASS" accusation-smoke.log
tools/ci/check_log.sh accusation-smoke.log
if "${COMPOSE[@]}" logs nakama | grep -q "insecure default parameter"; then
  echo "::error::Nakama is running with an insecure default setting"; exit 1
fi
echo "Stack smoke test passed."
