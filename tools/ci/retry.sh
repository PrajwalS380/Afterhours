#!/usr/bin/env bash
# Runs a command up to 5 times with growing pauses (15 s, 30 s, 45 s, 60 s).
# Used for image downloads: shared CI machines sometimes get "toomanyrequests" from registries.
#   retry.sh <command...>
set -uo pipefail
for attempt in 1 2 3 4 5; do
  "$@" && exit 0
  [[ $attempt == 5 ]] && break
  echo "retry.sh: attempt $attempt failed; waiting $((attempt * 15)) s…" >&2
  sleep $((attempt * 15))
done
echo "retry.sh: giving up after 5 attempts: $*" >&2
exit 1
