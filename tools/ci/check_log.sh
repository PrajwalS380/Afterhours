#!/usr/bin/env bash
# Fails if a Godot log contains script or engine errors. Godot often exits 0 even when a script crashed,
# so we check the text as well as the exit code.
# Usage: check_log.sh <logfile>
set -euo pipefail
# Known-harmless engine messages (each with its reason):
#  - "not expect to not find the most reachable polygons": Godot's navigation prints this when a bot asks
#    for a path to a spot on a disconnected island of the nav mesh (e.g. a container roof); the bot then
#    walks straight instead. Timing-dependent, so it appears on some machines only.
#  - 'Parameter "p_mutex->mutex" is null': Godot 4.5.1 prints this three times whenever an encrypted (DTLS) server is
#    closed, even with no phone connected (D-1596): it frees its three locks twice and catches the second time. It
#    shows only when a match ends by itself before the test stops the server, so it depended on timing.
#  - ALLOW_TLS_ERRORS=1 (only the server test that deliberately connects with a fake certificate or without
#    encryption): the engine logs each refused DTLS handshake. Everywhere else they still fail the build.
ALLOW="It's not expect to not find the most reachable polygons
ERROR: Parameter \"p_mutex->mutex\" is null."
TLS_ALLOW="^$"
if [[ "${ALLOW_TLS_ERRORS:-0}" == "1" ]]; then TLS_ALLOW="TLS handshake error|mbedtls error"; fi
if grep -nE "SCRIPT ERROR|Parse Error|Failed to load script|Cannot open file|^ERROR:" "$1" | grep -vF "$ALLOW" | grep -vE "$TLS_ALLOW"; then
  echo "::error::Godot reported script errors (see lines above)."
  exit 1
fi
echo "No script errors in $1"
