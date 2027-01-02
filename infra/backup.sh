#!/usr/bin/env bash
# Nightly encrypted database backup (OPS-013). Installed by setup.sh as /usr/local/bin/afterhours-backup and run
# by cron at 03:17 server time. Free: backups live on the server's own disk; an optional off-server copy is
# uploaded only if the owner configures one (see docs/ops/backups.md).
#
#   afterhours-backup            make tonight's backup and prune old ones
# Keeps 14 daily and 8 weekly (Sunday) backups. Each file is a pg_dump (custom format, already compressed)
# encrypted with AES-256 using the key in /etc/afterhours/backup.key, which never leaves the server unless the
# owner copies it somewhere safe (they must, or off-server copies can't be opened after losing the server).
set -euo pipefail
AH_DIR="${AH_DIR:-/opt/afterhours}"
KEY="${AH_BACKUP_KEY:-/etc/afterhours/backup.key}"
OUT="${AH_BACKUP_DIR:-$AH_DIR/backups}"
DAILY_KEEP="${AH_BACKUP_DAILY:-14}"
WEEKLY_KEEP="${AH_BACKUP_WEEKLY:-8}"
log() { echo "[backup] $(date -u +%FT%TZ) $*"; }

[[ -r "$KEY" ]] || { echo "No backup key at $KEY (run setup.sh)." >&2; exit 1; }
# The running Postgres container (tests can name one with AH_PG_CONTAINER).
PG="${AH_PG_CONTAINER:-$(docker compose -p afterhours ps -q postgres 2>/dev/null | head -n1)}"
[[ -n "$PG" ]] || { echo "The postgres container isn't running." >&2; exit 1; }

mkdir -p "$OUT/daily" "$OUT/weekly"
chmod 700 "$OUT"
stamp="$(date -u +%Y%m%d-%H%M)"
file="$OUT/daily/nakama-$stamp.dump.enc"
tmp="$file.part"
trap 'rm -f "$tmp"' EXIT
docker exec "$PG" pg_dump -U nakama -d nakama -Fc \
  | openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -salt -pass "file:$KEY" -out "$tmp"
# A dump smaller than this is certainly broken (an empty Nakama database is far bigger).
[[ $(stat -c %s "$tmp") -gt 1024 ]] || { echo "Backup looks empty; keeping the old ones." >&2; exit 1; }
mv "$tmp" "$file"
chmod 600 "$file"
log "saved $(basename "$file") ($(du -h "$file" | cut -f1))"
if [[ "$(date -u +%u)" == "7" ]]; then
  cp "$file" "$OUT/weekly/"
  log "kept as this week's backup"
fi
# No file there yet (before the first Sunday) is no fault: it used to end the script here, before the copy off the server (LB-7).
prune() { { ls -1t "$1"/nakama-*.dump.enc 2>/dev/null || true; } | tail -n +"$(($2 + 1))" | xargs -r rm -f; }
prune "$OUT/daily" "$DAILY_KEEP"
prune "$OUT/weekly" "$WEEKLY_KEEP"
# Optional off-server copy: the owner adds /etc/afterhours/backup-upload.sh (free Cloudflare R2 or Oracle Object
# Storage via rclone; see docs/ops/backups.md). It gets the file path as $1. A failed upload never deletes anything.
if [[ -x /etc/afterhours/backup-upload.sh ]]; then
  /etc/afterhours/backup-upload.sh "$file" && log "uploaded off-server" || log "WARNING: off-server upload failed"
fi
