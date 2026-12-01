#!/usr/bin/env bash
# Fails if a Godot log contains script or engine errors. Godot often exits 0 even when a script crashed,
# so we check the text as well as the exit code.
# Usage: check_log.sh <logfile>
set -euo pipefail
# Known-harmless engine messages (each with its reason):
#  - "not expect to not find the most reachable polygons": Godot's navigation prints this when a bot asks
#    for a path to a spot on a disconnected island of the nav mesh (e.g. a container roof); the bot then
#    walks straight instead. Timing-dependent, so it appears on some machines only.
ALLOW="It's not expect to not find the most reachable polygons"
if grep -nE "SCRIPT ERROR|Parse Error|Failed to load script|Cannot open file|^ERROR:" "$1" | grep -vF "$ALLOW"; then
  echo "::error::Godot reported script errors (see lines above)."
  exit 1
fi
echo "No script errors in $1"
