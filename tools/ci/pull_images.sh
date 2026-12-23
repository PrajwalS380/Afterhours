#!/usr/bin/env bash
# Downloads official images before they're needed. When a registry refuses ("toomanyrequests: Data limit exceeded", build 416,
# 2026-12-23), the same image comes from Google's mirror of Docker Hub and gets the name everybody expects.
#   pull_images.sh <image…>
set -uo pipefail
for image in "$@"; do
  other="mirror.gcr.io/${image#public.ecr.aws/docker/}"
  got=""
  for attempt in 1 2 3 4; do
    if docker pull --quiet "$image"; then got="$image"; break; fi
    if docker pull --quiet "$other" && docker tag "$other" "$image"; then got="$other"; break; fi
    if [[ $attempt -lt 4 ]]; then echo "pull_images.sh: $image, attempt $attempt failed; waiting $((attempt * 15)) s" >&2; sleep $((attempt * ${PAUSE:-15})); fi
  done
  if [[ -z "$got" ]]; then echo "::error::no registry gave us $image" >&2; exit 1; fi
  echo "have $image (from $got)"
done
