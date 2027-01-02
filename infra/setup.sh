#!/usr/bin/env bash
# Prepares an Ubuntu 24.04 server for the AFTERHOURS dev stack (OPS-006).
#
# Safe to run again and again ("converge"): the deploy workflow (OPS-007) runs it before every deploy,
# so a brand-new empty VM becomes a working server with no manual steps (D-25: rebuildable from scripts).
#
# Run as root. Settings come from environment variables:
#   AH_DOMAIN       public name, e.g. afterhours-dev.duckdns.org (required)
#   DUCKDNS_TOKEN   DuckDNS token; if empty, the DuckDNS updater is not installed (optional)
#   AH_PLAIN        1 = no name and no certificate: plain HTTP on port 80, AH_DOMAIN may be an address. Only to try it out (LB-7)
#   AH_USER         user that owns the stack and runs deploys (default: ubuntu)
#   AH_DIR          install folder (default: /opt/afterhours)
#   AH_FCM_PROJECT, AH_FCM_SERVICE_ACCOUNT   Firebase push key (optional; one-line JSON), D-1278
#   GOOGLE_CLIENT_IDS                        Google sign-in client IDs, comma-separated (optional), D-1278
#
# Secrets (database password, Nakama keys, game-server token, console login) are generated HERE,
# on the server, the first time. They never leave the server and are never printed.
set -euo pipefail

AH_USER="${AH_USER:-ubuntu}"
AH_DIR="${AH_DIR:-/opt/afterhours}"
DUCKDNS_TOKEN="${DUCKDNS_TOKEN:-}"
log() { echo "[setup] $*"; }

[[ $EUID -eq 0 ]] || { echo "setup.sh must run as root (use sudo)." >&2; exit 1; }
: "${AH_DOMAIN:?Set AH_DOMAIN, e.g. afterhours-dev.duckdns.org}"
if ! [[ "$AH_DOMAIN" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$ ]]; then
  echo "AH_DOMAIN '$AH_DOMAIN' is not a valid host name." >&2; exit 1
fi
id "$AH_USER" >/dev/null 2>&1 || { echo "User '$AH_USER' does not exist." >&2; exit 1; }

# ---------------------------------------------------------------- 1. packages
need_pkgs=()
command -v docker >/dev/null 2>&1 || need_pkgs+=(docker.io)
docker compose version >/dev/null 2>&1 || need_pkgs+=(docker-compose-v2)
for p in curl openssl cron fail2ban unattended-upgrades; do
  dpkg -s "$p" >/dev/null 2>&1 || need_pkgs+=("$p")
done
if ((${#need_pkgs[@]})); then
  log "Installing: ${need_pkgs[*]}"
  apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${need_pkgs[@]}" >/dev/null
else
  log "Packages already installed."
fi
# Service management only where systemd runs (always on a real VM; not inside test containers).
has_systemd() { [[ -d /run/systemd/system ]]; }
if has_systemd; then
  systemctl enable --now docker >/dev/null
  systemctl enable --now fail2ban >/dev/null   # blocks repeated SSH login attempts
else
  log "No systemd here (test container?); skipping service setup."
fi
usermod -aG docker "$AH_USER"

# Keep container logs from filling the disk. Only written if Docker has no config yet.
if [[ ! -f /etc/docker/daemon.json ]]; then
  log "Configuring Docker log rotation."
  mkdir -p /etc/docker
  printf '{\n  "log-driver": "json-file",\n  "log-opts": { "max-size": "10m", "max-file": "3" }\n}\n' > /etc/docker/daemon.json
  if has_systemd; then systemctl restart docker; fi
fi

# Safety updates of the system install themselves; one that needs a restart waits for the quietest minute: 04:40 in India.
if [[ -d /etc/apt/apt.conf.d ]]; then
  cat > /etc/apt/apt.conf.d/52afterhours <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
Unattended-Upgrade::Automatic-Reboot "true";
Unattended-Upgrade::Automatic-Reboot-Time "23:10";
EOF
  [[ "$(date +%Z)" == "UTC" ]] || log "This server's clock isn't on UTC: a restart at 23:10 and the backup at 03:17 are in its own time."
fi

# ---------------------------------------------------------------- 2. firewall (on the VM itself)
# Oracle's Ubuntu images block everything except SSH with iptables. Open only what the stack needs.
# (Oracle's cloud firewall — the "security list" — must ALSO allow these; see docs/ops/oracle-setup.md.)
open_port() {
  local proto="$1" port="$2"
  if ! iptables -C INPUT -p "$proto" --dport "$port" -j ACCEPT 2>/dev/null; then
    iptables -I INPUT 1 -p "$proto" --dport "$port" -j ACCEPT
    log "Opened $proto/$port."
  fi
}
if command -v iptables >/dev/null 2>&1; then
  open_port tcp 80     # HTTP (Caddy; needed for the free HTTPS certificate)
  open_port tcp 443    # HTTPS (Caddy → Nakama)
  open_port udp 7777   # game server 1
  open_port udp 7778   # game server 2
  open_port udp 7779   # Kaalvansh: the island where people walk together (LB-7)
  open_port udp 7780   # Kaalvansh: the shared survival nights
  if command -v netfilter-persistent >/dev/null 2>&1; then
    netfilter-persistent save >/dev/null 2>&1 || true
  fi
fi

# ---------------------------------------------------------------- 3. folders
mkdir -p "$AH_DIR/releases"
chown "$AH_USER:$AH_USER" "$AH_DIR" "$AH_DIR/releases"

# ---------------------------------------------------------------- 4. secrets (.env)
ENV_FILE="$AH_DIR/.env"
SITE="$AH_DOMAIN"
if [[ "${AH_PLAIN:-}" == "1" ]]; then SITE=":80"; log "Plain HTTP, only to try it out."; fi
rnd() { openssl rand -hex 24; }
if [[ ! -f "$ENV_FILE" ]]; then
  log "Generating server secrets in $ENV_FILE (first run)."
  umask 077
  cat > "$ENV_FILE" <<EOF
# Generated by infra/setup.sh on $(date -u +%Y-%m-%d). Secrets live only on this server. Do not share.
AH_SITE_ADDRESS=$SITE
GAME_SERVER_PUBLIC_HOST=$AH_DOMAIN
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
else
  # Keep existing secrets; only follow a domain change.
  sed -i "s/^AH_SITE_ADDRESS=.*/AH_SITE_ADDRESS=$SITE/; s/^GAME_SERVER_PUBLIC_HOST=.*/GAME_SERVER_PUBLIC_HOST=$AH_DOMAIN/" "$ENV_FILE"
  log "Server secrets already exist; kept them."
fi
# Kaalvansh's two islands run too (UDP 7779 and 7780). Written once: who takes one out of this line keeps it out.
grep -q '^COMPOSE_PROFILES=' "$ENV_FILE" || echo 'COMPOSE_PROFILES=night,survive' >> "$ENV_FILE"
chown "$AH_USER:$AH_USER" "$ENV_FILE"
chmod 600 "$ENV_FILE"

# ---------------------------------------------------------------- 4b. keys the owner keeps in GitHub (D-1278)
# The Firebase push key (docs/ops/push.md) and the Google sign-in client IDs (docs/ops/google-signin.md) come from
# the deploy workflow, through stdin like the DuckDNS token. GitHub is where the owner keeps them, so a new value
# replaces the old one; an empty value leaves the .env as it is. Values are never printed.
env_put() {   # KEY VALUE → KEY='VALUE' in .env (single quotes: docker compose reads the value literally)
  local k="$1" v="$2" tmp
  tmp=$(mktemp "$AH_DIR/.env.XXXXXX")
  grep -v "^$k=" "$ENV_FILE" > "$tmp" || true
  printf "%s='%s'\n" "$k" "$v" >> "$tmp"
  chmod 600 "$tmp"
  chown "$AH_USER:$AH_USER" "$tmp"
  mv "$tmp" "$ENV_FILE"
}
AH_FCM_PROJECT="${AH_FCM_PROJECT:-}"
AH_FCM_SERVICE_ACCOUNT="${AH_FCM_SERVICE_ACCOUNT:-}"
GOOGLE_CLIENT_IDS="${GOOGLE_CLIENT_IDS:-}"
if [[ -n "$AH_FCM_PROJECT" || -n "$AH_FCM_SERVICE_ACCOUNT" ]]; then
  [[ "$AH_FCM_PROJECT" =~ ^[a-z0-9-]{4,40}$ ]] || { echo "AH_FCM_PROJECT is missing or not a Firebase project ID." >&2; exit 1; }
  case "$AH_FCM_SERVICE_ACCOUNT" in
    \{*private_key*\}) ;;
    *) echo "AH_FCM_SERVICE_ACCOUNT is missing or is not a service-account key (.json)." >&2; exit 1 ;;
  esac
  [[ "$AH_FCM_SERVICE_ACCOUNT" != *"'"* && "$AH_FCM_SERVICE_ACCOUNT" != *$'\n'* ]] || {
    echo "AH_FCM_SERVICE_ACCOUNT must be one line without single quotes." >&2; exit 1; }
  env_put AH_FCM_PROJECT "$AH_FCM_PROJECT"
  env_put AH_FCM_SERVICE_ACCOUNT "$AH_FCM_SERVICE_ACCOUNT"
  log "Firebase push key saved (project $AH_FCM_PROJECT)."
fi
if [[ -n "$GOOGLE_CLIENT_IDS" ]]; then
  [[ "$GOOGLE_CLIENT_IDS" =~ ^[A-Za-z0-9._-]+(,[A-Za-z0-9._-]+)*$ ]] || { echo "GOOGLE_CLIENT_IDS is not a list of client IDs." >&2; exit 1; }
  env_put GOOGLE_CLIENT_IDS "$GOOGLE_CLIENT_IDS"
  env_put AH_ALLOW_GOOGLE_AUTH "true"
  log "Google sign-in switched on with the owner's client ID(s)."
fi

# ---------------------------------------------------------------- 5. DuckDNS (D-24)
# Keeps <name>.duckdns.org pointing at this server's public IP, even if Oracle changes the IP.
if [[ -n "$DUCKDNS_TOKEN" ]]; then
  if [[ "$AH_DOMAIN" != *.duckdns.org ]]; then
    echo "DUCKDNS_TOKEN is set but AH_DOMAIN is not a duckdns.org name." >&2; exit 1
  fi
  sub="${AH_DOMAIN%.duckdns.org}"
  mkdir -p /etc/afterhours
  umask 077
  printf 'DUCKDNS_SUBDOMAIN=%s\nDUCKDNS_TOKEN=%s\n' "$sub" "$DUCKDNS_TOKEN" > /etc/afterhours/duckdns.env
  cat > /usr/local/bin/afterhours-duckdns <<'EOF'
#!/usr/bin/env bash
# Tells DuckDNS this server's current public IP (DuckDNS detects it from the request).
set -euo pipefail
# shellcheck disable=SC1091
source /etc/afterhours/duckdns.env
curl -fsS --max-time 20 "https://www.duckdns.org/update?domains=${DUCKDNS_SUBDOMAIN}&token=${DUCKDNS_TOKEN}&ip="
EOF
  chmod 700 /usr/local/bin/afterhours-duckdns
  printf '*/5 * * * * root /usr/local/bin/afterhours-duckdns >/dev/null 2>&1\n' > /etc/cron.d/afterhours-duckdns
  chmod 644 /etc/cron.d/afterhours-duckdns
  if [[ "$(/usr/local/bin/afterhours-duckdns || true)" == "OK" ]]; then
    log "DuckDNS updated: $AH_DOMAIN → this server."
  else
    echo "DuckDNS update failed. Check the token and that '$sub' exists in your DuckDNS account." >&2; exit 1
  fi
else
  log "No DUCKDNS_TOKEN given; skipping the DuckDNS updater."
fi

# ---------------------------------------------------------------- 6. nightly backups (OPS-013)
# Encrypted pg_dump every night at 03:17 server time; 14 daily + 8 weekly kept on this disk. The key is made here
# once and never printed or replaced (the owner copies it somewhere safe: docs/ops/backups.md).
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p /etc/afterhours "$AH_DIR/backups"
chmod 700 /etc/afterhours "$AH_DIR/backups"
if [[ ! -s /etc/afterhours/backup.key ]]; then
  (umask 077; openssl rand -base64 48 > /etc/afterhours/backup.key)
  log "Created the backup key (kept on this server only)."
fi
chmod 600 /etc/afterhours/backup.key
install -m 755 "$HERE/backup.sh" /usr/local/bin/afterhours-backup
install -m 755 "$HERE/restore.sh" /usr/local/bin/afterhours-restore
printf '17 3 * * * root AH_DIR=%s /usr/local/bin/afterhours-backup >> /var/log/afterhours-backup.log 2>&1\n' "$AH_DIR" \
  > /etc/cron.d/afterhours-backup
chmod 644 /etc/cron.d/afterhours-backup
log "Nightly backups: 03:17 → $AH_DIR/backups (test one with: sudo afterhours-restore test)."

log "Done. Stack folder: $AH_DIR (owner $AH_USER). Next: the deploy workflow copies a release and starts it."
