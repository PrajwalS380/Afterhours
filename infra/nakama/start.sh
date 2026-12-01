#!/bin/sh
# Starts Nakama inside its container (OPS-005). Secrets arrive as environment variables from .env.
set -e
DB="nakama:${POSTGRES_PASSWORD}@postgres:5432/nakama"

/nakama/nakama migrate up --database.address "$DB"

exec /nakama/nakama --config /nakama/data/config.yml \
  --database.address "$DB" \
  --socket.server_key "$NAKAMA_SERVER_KEY" \
  --session.encryption_key "$NAKAMA_SESSION_KEY" \
  --session.refresh_encryption_key "$NAKAMA_REFRESH_KEY" \
  --runtime.http_key "$NAKAMA_HTTP_KEY" \
  --console.username "$NAKAMA_CONSOLE_USER" \
  --console.password "$NAKAMA_CONSOLE_PASSWORD" \
  --console.signing_key "$NAKAMA_CONSOLE_SIGNING_KEY" \
  --runtime.env "AH_ALLOW_DEVICE_AUTH=$AH_ALLOW_DEVICE_AUTH" \
  --runtime.env "GAME_SERVER_PUBLIC_HOST=$GAME_SERVER_PUBLIC_HOST" \
  --runtime.env "GAME_SERVER_PORT=7777" \
  --runtime.env "GAME_SERVER_TOKEN=$GAME_SERVER_TOKEN" \
  --runtime.env "MATCH_HUMANS=${MATCH_HUMANS:-2}" \
  --runtime.env "AH_ADMIN_IDS=${AH_ADMIN_IDS:-}" \
  --runtime.env "MM_SOLO_WAIT_S=${MM_SOLO_WAIT_S:-20}"
