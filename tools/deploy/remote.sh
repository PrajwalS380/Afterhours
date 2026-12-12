#!/usr/bin/env bash
# Runs on the GitHub runner. Talks to the dev server over SSH (OPS-007).
#   remote.sh arch                    → prints arm64 or amd64 (the server's CPU type)
#   remote.sh setup                   → copies infra/setup.sh and runs it (installs/updates the server)
#   remote.sh deploy <bundle> <id>    → uploads a release and activates it
#   remote.sh rollback [id]           → activates the previous release (or releases/<id>)
#   remote.sh status                  → shows releases and running containers
# Environment: DEPLOY_HOST, DEPLOY_USER, SSH_KEY_FILE, DEPLOY_PORT (default 22), AH_DOMAIN, and for setup only:
# DUCKDNS_TOKEN, AH_FCM_PROJECT, AH_FCM_SERVICE_ACCOUNT, GOOGLE_CLIENT_IDS (all optional).
set -euo pipefail
: "${DEPLOY_HOST:?}" "${DEPLOY_USER:?}" "${SSH_KEY_FILE:?}"
AH_DIR=/opt/afterhours
SSH_OPTS=(-i "$SSH_KEY_FILE" -o BatchMode=yes -o ConnectTimeout=20 -o ServerAliveInterval=15)
PORT="${DEPLOY_PORT:-22}"
ssh_run() { ssh "${SSH_OPTS[@]}" -p "$PORT" "$DEPLOY_USER@$DEPLOY_HOST" "$@"; }
valid_id() { [[ "$1" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "::error::invalid release id '$1'"; exit 1; }; }

case "${1:-}" in
  arch)
    case "$(ssh_run uname -m)" in
      aarch64|arm64) echo arm64 ;;
      x86_64) echo amd64 ;;
      *) echo "::error::unsupported server CPU"; exit 1 ;;
    esac
    ;;
  setup)
    : "${AH_DOMAIN:?}"
    [[ "$AH_DOMAIN" =~ ^[a-z0-9.-]+$ ]] || { echo "::error::AH_DOMAIN is not a valid host name"; exit 1; }
    scp "${SSH_OPTS[@]}" -P "$PORT" -q infra/setup.sh "$DEPLOY_USER@$DEPLOY_HOST:/tmp/afterhours-setup.sh"
    # Tokens and keys go through stdin, so they never appear in a command line on either machine (D-1278):
    # DuckDNS token, Firebase project, Firebase service-account key (squeezed to one line), Google client IDs.
    sa=""
    if [[ -n "${AH_FCM_SERVICE_ACCOUNT:-}" ]]; then
      sa=$(printf '%s' "$AH_FCM_SERVICE_ACCOUNT" | jq -c .) || { echo "::error::AH_FCM_SERVICE_ACCOUNT is not valid JSON"; exit 1; }
    fi
    printf '%s\n%s\n%s\n%s\n' "${DUCKDNS_TOKEN:-}" "${AH_FCM_PROJECT:-}" "$sa" "${GOOGLE_CLIENT_IDS:-}" \
      | ssh_run "sudo bash -c 'IFS= read -r t; IFS= read -r fp; IFS= read -r fs; IFS= read -r g; DUCKDNS_TOKEN=\"\$t\" AH_FCM_PROJECT=\"\$fp\" AH_FCM_SERVICE_ACCOUNT=\"\$fs\" GOOGLE_CLIENT_IDS=\"\$g\" AH_DOMAIN=$AH_DOMAIN AH_USER=$DEPLOY_USER bash /tmp/afterhours-setup.sh'"
    ;;
  deploy)
    bundle="${2:?bundle dir}"; id="${3:?release id}"; valid_id "$id"
    echo "Uploading release $id ($(du -sh "$bundle" | cut -f1))…"
    tar -C "$bundle" -czf - . | ssh_run "mkdir -p $AH_DIR/releases/$id && tar -xzf - -C $AH_DIR/releases/$id"
    ssh_run "sudo bash $AH_DIR/releases/$id/infra/activate_release.sh $AH_DIR/releases/$id"
    ;;
  rollback)
    target="$AH_DIR/previous"
    if [[ -n "${2:-}" ]]; then valid_id "$2"; target="$AH_DIR/releases/$2"; fi
    ssh_run "test -e $target" || { echo "::error::no release at $target (see the status output)"; exit 1; }
    ssh_run "sudo bash \$(readlink -f $target)/infra/activate_release.sh \$(readlink -f $target)"
    ;;
  status)
    ssh_run "echo 'current : '\$(basename \$(readlink -f $AH_DIR/current 2>/dev/null) 2>/dev/null); echo 'previous: '\$(basename \$(readlink -f $AH_DIR/previous 2>/dev/null) 2>/dev/null); echo 'on disk :'; ls -1t $AH_DIR/releases 2>/dev/null; sudo docker compose -p afterhours ps --format 'table {{.Service}}\t{{.Status}}' 2>/dev/null || true"
    ;;
  *)
    echo "usage: remote.sh arch|setup|deploy <bundle> <id>|rollback [id]|status" >&2; exit 2 ;;
esac
