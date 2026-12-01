#!/usr/bin/env bash
# Runs ON THE SERVER (as root). Starts a release folder and makes it "current" (OPS-007).
#   activate_release.sh /opt/afterhours/releases/<id>
# - Remembers the release that was running as "previous" (used by the Rollback workflow).
# - If the new release does not become healthy, the previous release is started again automatically.
# - Keeps the 5 newest releases on disk (plus current and previous).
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

OLD=""
[[ -L "$AH_DIR/current" ]] && OLD="$(readlink -f "$AH_DIR/current")"

# Download images before stopping anything, with retries (registries sometimes rate-limit).
for attempt in 1 2 3 4; do
  docker compose -p afterhours -f "$REL/infra/docker-compose.yml" --env-file "$ENV_FILE" pull --ignore-buildable --quiet && break
  [[ $attempt == 4 ]] && { echo "[activate] Could not download images; the running release was not touched." >&2; exit 1; }
  log "Image download failed (attempt $attempt); retrying in $((attempt * 15)) s…"; sleep $((attempt * 15))
done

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
