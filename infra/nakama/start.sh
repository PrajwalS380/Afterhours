#!/bin/sh
# Starts Nakama inside its container (OPS-005). Secrets arrive as environment variables from .env.
set -e
DB="nakama:${POSTGRES_PASSWORD}@postgres:5432/nakama"

# Google sign-in (B-27, D-137): only with our OAuth client IDs set, or Nakama would accept Google tokens made for
# any app. Refuse to start in that unsafe combination rather than run it.
GOOGLE_FLAGS=""
if [ "${AH_ALLOW_GOOGLE_AUTH:-false}" = "true" ]; then
  if [ -z "${GOOGLE_CLIENT_IDS:-}" ]; then
    echo "AH_ALLOW_GOOGLE_AUTH=true needs GOOGLE_CLIENT_IDS (see docs/ops/google-signin.md). Not starting." >&2
    exit 1
  fi
  for id in $(echo "$GOOGLE_CLIENT_IDS" | tr ',' ' '); do
    GOOGLE_FLAGS="$GOOGLE_FLAGS --google_auth.client_ids $id"
  done
fi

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
  --runtime.env "AH_ALLOW_GOOGLE_AUTH=${AH_ALLOW_GOOGLE_AUTH:-false}" \
  --runtime.env "MM_SOLO_WAIT_S=${MM_SOLO_WAIT_S:-20}" \
  --runtime.env "AH_VERIFY_MANUAL=${AH_VERIFY_MANUAL:-on}" \
  --runtime.env "AH_VERIFY_PROVIDER=${AH_VERIFY_PROVIDER:-}" \
  --runtime.env "AH_PHOTOS=${AH_PHOTOS:-on}" \
  --runtime.env "AH_VOICE=${AH_VOICE:-on}" \
  --runtime.env "AH_FCM_PROJECT=${AH_FCM_PROJECT:-}" \
  --runtime.env "AH_FCM_SERVICE_ACCOUNT=${AH_FCM_SERVICE_ACCOUNT:-}" \
  $GOOGLE_FLAGS
