#!/usr/bin/env bash
# Restore or test a backup (OPS-013). Installed by setup.sh as /usr/local/bin/afterhours-restore.
#   afterhours-restore test  [file]   load the newest (or given) backup into a throwaway database, count the
#                                     accounts, then delete it. Players aren't affected. Do this once a month.
#   afterhours-restore apply  <file>  REPLACE the live database with this backup (stops Nakama while it runs).
#                                     Asks you to type the word RESTORE first.
set -euo pipefail
AH_DIR="${AH_DIR:-/opt/afterhours}"
KEY="${AH_BACKUP_KEY:-/etc/afterhours/backup.key}"
OUT="${AH_BACKUP_DIR:-$AH_DIR/backups}"
mode="${1:-}"
file="${2:-$(ls -1t "$OUT"/daily/nakama-*.dump.enc 2>/dev/null | head -n1)}"
[[ -n "$file" && -r "$file" ]] || { echo "No backup file found." >&2; exit 1; }
PG="${AH_PG_CONTAINER:-$(docker compose -p afterhours ps -q postgres 2>/dev/null | head -n1)}"
[[ -n "$PG" ]] || { echo "The postgres container isn't running." >&2; exit 1; }
decrypt() { openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -pass "file:$KEY" -in "$file"; }

case "$mode" in
  test)
    db="restore_test_$$"
    docker exec "$PG" createdb -U nakama "$db"
    trap 'docker exec "$PG" dropdb -U nakama --if-exists "$db" >/dev/null 2>&1 || true' EXIT
    decrypt | docker exec -i "$PG" pg_restore -U nakama -d "$db" --no-owner >/dev/null
    users=$(docker exec "$PG" psql -U nakama -d "$db" -tAc "SELECT count(*) FROM users" | tr -d ' ')
    objects=$(docker exec "$PG" psql -U nakama -d "$db" -tAc "SELECT count(*) FROM storage" | tr -d ' ')
    echo "RESTORE TEST OK: $(basename "$file") → $users accounts, $objects stored records."
    ;;
  apply)
    read -r -p "This REPLACES all live player data with $(basename "$file"). Type RESTORE to continue: " answer
    [[ "$answer" == "RESTORE" ]] || { echo "Cancelled."; exit 1; }
    docker compose -p afterhours stop nakama >/dev/null 2>&1 || true
    decrypt | docker exec -i "$PG" pg_restore -U nakama -d nakama --clean --if-exists --no-owner
    docker compose -p afterhours start nakama >/dev/null 2>&1 || true
    echo "Restored $(basename "$file"). Nakama restarted."
    ;;
  *)
    echo "Usage: afterhours-restore test [file] | apply <file>" >&2; exit 1
    ;;
esac
