#!/usr/bin/env bash
# Fails if a Godot log contains script or engine errors. Godot often exits 0 even when a script crashed,
# so we check the text as well as the exit code.
# Usage: check_log.sh <logfile>
set -euo pipefail
if grep -nE "SCRIPT ERROR|Parse Error|Failed to load script|Cannot open file|^ERROR:" "$1"; then
  echo "::error::Godot reported script errors (see lines above)."
  exit 1
fi
echo "No script errors in $1"
