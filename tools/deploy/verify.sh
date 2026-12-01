#!/usr/bin/env bash
# After a deploy: checks the live dev server from the outside, exactly like a phone would (OPS-007).
#   verify.sh <domain>
# 1. HTTPS health check (waits up to ~4 min: the first deploy has to obtain the HTTPS certificate)
# 2. Headless app: sign in → health RPC → game server address → UDP connect → ping
set -euo pipefail
DOMAIN="${1:?domain}"
URL="https://$DOMAIN"

for i in $(seq 1 24); do
  if curl -fsS --max-time 10 -o /dev/null "$URL/healthcheck"; then
    echo "HTTPS health check OK ($URL)"; break
  fi
  [[ $i == 24 ]] && { echo "::error::$URL/healthcheck did not answer. Check DuckDNS, the Oracle security list (TCP 80/443) and the stack logs."; exit 1; }
  echo "Waiting for $URL … ($i/24)"; sleep 10
done

godot --headless --path . res://tests/integration/backend_smoke.tscn -- --backend "$URL" 2>&1 | tee verify.log
grep -q "BACKEND SMOKE PASS" verify.log || {
  echo "::error::The app could not sign in and reach the game server. If sign-in worked but the game server did not answer, check the Oracle security list allows UDP 7777."
  exit 1
}
