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
EOF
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
tools/ci/retry.sh "${COMPOSE[@]}" pull --ignore-buildable --quiet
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

godot --headless --path . res://tests/integration/backend_smoke.tscn -- --backend http://127.0.0.1:80 2>&1 | tee backend-smoke.log
grep -q "BACKEND SMOKE PASS" backend-smoke.log
tools/ci/check_log.sh backend-smoke.log
# Social features end to end (Step 2.1): two players from the real app code against this real Nakama.
godot --headless --path . res://tests/integration/social_smoke.tscn -- --backend http://127.0.0.1:80 2>&1 | tee social-smoke.log
grep -q "SOCIAL SMOKE PASS" social-smoke.log
tools/ci/check_log.sh social-smoke.log
if "${COMPOSE[@]}" logs nakama | grep -q "insecure default parameter"; then
  echo "::error::Nakama is running with an insecure default setting"; exit 1
fi
echo "Stack smoke test passed."
