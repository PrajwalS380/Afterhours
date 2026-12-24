#!/usr/bin/env bash
# Builds the no-paint Vulkan layer into a folder (needs gcc and libvulkan-dev). Usage: build.sh <folder>
# Then: VK_LAYER_PATH=<folder> VK_INSTANCE_LAYERS=VK_LAYER_AFTERHOURS_no_paint godot …
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$1"
gcc -O2 -shared -fPIC -Wall -Wno-unused-parameter -o "$1/libno_paint.so" "$here/no_paint.c"
cat > "$1/no_paint.json" <<JSON
{"file_format_version": "1.1.2", "layer": {"name": "VK_LAYER_AFTERHOURS_no_paint", "type": "GLOBAL",
 "library_path": "./libno_paint.so", "api_version": "1.3.0", "implementation_version": "1",
 "description": "Drops draw and compute orders: for counting draw calls without a graphics chip",
 "functions": {"vkGetInstanceProcAddr": "no_paint_instance", "vkGetDeviceProcAddr": "no_paint_device"}}}
JSON
