#!/usr/bin/env bash
# Runs ON THE SERVER (as root). Starts a release folder and makes it "current" (OPS-007).
#   activate_release.sh /opt/afterhours/releases/<id>
# - Remembers the release that was running as "previous" (used by the Rollback workflow).
# - If the new release does not become healthy, the previous release is started again automatically.
# - Saves the players' data first (afterhours-backup), so an update that does harm can be taken back with its data.
# - Keeps the 5 newest releases on disk (plus current and previous).
# - OPS-007 AC3: before restarting, asks Nakama to stop handing out new matches and waits (up to AH_DRAIN_WAIT_S,
#   default 25 min) until no game server is in a match, so players are never cut off mid-match. Draining is always
#   switched off again afterwards; Nakama also ends it by itself after 40 minutes. A release without the drain RPC,
#   or a stack that isn't running, is simply not drained.
# Volumes (database etc.) belong to the compose project "afterhours", so they survive every release.
set -euo pipefail

REL="$(readlink -f "${1:?usage: activate_release.sh <release_dir>}")"
AH_DIR="${AH_DIR:-/opt/afterhours}"
ENV_FILE="$AH_DIR/.env"
log() { echo "[activate] $*"; }

[[ -f "$REL/infra/docker-compose.yml" ]] || { echo "Not a release folder: $REL" >&2; exit 1; }
[[ -f "$ENV_FILE" ]] || { echo "Missing $ENV_FILE — run infra/setup.sh first." >&2; exit 1; }

compose_up() {
  docker compose -p afterhours -f "$1/infra/docker-compose.yml" --env-file "$ENV_FILE" \
    up -d --build --remove-orphans --wait --wait-timeout 240
}

# ---------------------------------------------------------------- drain (OPS-007 AC3)
# Calls Nakama's server_drain through Caddy on this machine. The HTTP key goes to curl through stdin (-K -), so it
# never appears in a command line or in the log. Prints the reply's "busy" count, or nothing if the call failed.
env_value() { grep -E "^$1=" "$ENV_FILE" | head -n1 | cut -d= -f2- | tr -d '"'; }
drain() {
  local on="$1" site key url extra=""
  site="$(env_value AH_SITE_ADDRESS)"; key="$(env_value NAKAMA_HTTP_KEY)"
  [[ -n "$site" && -n "$key" ]] || return 0
  if [[ "$site" == :* ]]; then
    url="http://127.0.0.1${site}/v2/rpc/server_drain?http_key=${key}&unwrap"
  else
    url="https://${site}/v2/rpc/server_drain?http_key=${key}&unwrap"
    extra="resolve = \"${site}:443:127.0.0.1\""
  fi
  printf 'url = "%s"\n%s\n' "$url" "$extra" | curl -s -m 10 -X POST -H 'Content-Type: application/json' \
    -d "{\"on\": $on}" -K - 2>/dev/null | grep -o '"busy": *[0-9]*' | grep -o '[0-9]*$' || true
}
wait_for_matches() {
  local waited=0 limit="${AH_DRAIN_WAIT_S:-1500}" busy
  busy="$(drain true)"
  if [[ -z "$busy" ]]; then
    log "Not draining (no running stack, or its Nakama has no drain yet)."; return 0
  fi
  trap 'drain false >/dev/null' EXIT   # whatever happens next, matches resume
  while [[ "$busy" -gt 0 && "$waited" -lt "$limit" ]]; do
    log "Waiting for $busy game server(s) to finish their match… (${waited}s)"
    sleep 15; waited=$((waited + 15))
    busy="$(drain true)"; busy="${busy:-0}"
  done
  [[ "$busy" -gt 0 ]] && log "Still $busy busy after ${limit}s; restarting anyway." || log "No match running; restarting."
}

OLD=""
[[ -L "$AH_DIR/current" ]] && OLD="$(readlink -f "$AH_DIR/current")"

# Download images before stopping anything, with retries (registries sometimes rate-limit).
for attempt in 1 2 3 4; do
  docker compose -p afterhours -f "$REL/infra/docker-compose.yml" --env-file "$ENV_FILE" pull --ignore-buildable --quiet && break
  [[ $attempt == 4 ]] && { echo "[activate] Could not download images; the running release was not touched." >&2; exit 1; }
  log "Image download failed (attempt $attempt); retrying in $((attempt * 15)) s…"; sleep $((attempt * 15))
done

if [[ -n "$OLD" ]]; then
  wait_for_matches
  # The players' data as it was before this release, should it do harm (LB-7). Without it nothing is changed.
  if [[ -x /usr/local/bin/afterhours-backup && -n "$(docker compose -p afterhours ps -q postgres 2>/dev/null)" ]]; then
    AH_DIR="$AH_DIR" /usr/local/bin/afterhours-backup || { echo "[activate] No backup, so no update. The running release was not touched." >&2; exit 1; }
  fi
fi
log "Starting release $(basename "$REL")…"
if compose_up "$REL"; then
  if [[ -n "$OLD" && "$OLD" != "$REL" ]]; then ln -sfn "$OLD" "$AH_DIR/previous"; fi
  ln -sfn "$REL" "$AH_DIR/current"
  log "Release $(basename "$REL") is live and healthy."
else
  echo "[activate] Release $(basename "$REL") did not become healthy." >&2
  docker compose -p afterhours -f "$REL/infra/docker-compose.yml" --env-file "$ENV_FILE" logs --tail 60 >&2 || true
  if [[ -n "$OLD" && -d "$OLD" && "$OLD" != "$REL" ]]; then
    echo "[activate] Going back to $(basename "$OLD")…" >&2
    compose_up "$OLD" || echo "[activate] Going back ALSO failed — check the server." >&2
  fi
  exit 1
fi

# Tidy up: keep the 5 newest releases plus whatever current/previous point to.
keep_current="$(readlink -f "$AH_DIR/current" 2>/dev/null || true)"
keep_previous="$(readlink -f "$AH_DIR/previous" 2>/dev/null || true)"
mapfile -t old_releases < <(ls -1dt "$AH_DIR"/releases/*/ 2>/dev/null | tail -n +6)
for dir in "${old_releases[@]}"; do
  dir="$(readlink -f "$dir")"
  [[ "$dir" == "$keep_current" || "$dir" == "$keep_previous" ]] && continue
  rm -r -- "$dir"
  log "Removed old release $(basename "$dir")."
done
docker image prune -f >/dev/null 2>&1 || true
