#!/usr/bin/env bash
# Works out the stored light of a place (K-50): tools/kv/baked/bake.sh armoury [rays]. About a minute. Needs gcc.
set -euo pipefail
cd "$(dirname "$0")/../../.."
D=$(mktemp -d)
trap 'rm -rf "$D"' EXIT
gcc -O3 -march=native -ffast-math -o "$D/trace" tools/kv/baked/trace.c -lm -lpthread
timeout 1500 godot --headless --path . res://tests/tools/kv_baked.tscn -- --place "$1" --trace "$D/trace" --dir "$D" --rays "${2:-256}" | grep -a "TRACE\|LIGHT\|ERROR"
