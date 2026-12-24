#!/usr/bin/env bash
# The draw-call budget on every quality tier (GFX-005 AC3), without a graphics chip. Usage: draw_calls.sh [log file]
# Three things make it quick and the same every time (K-28, D-3036):
#   - no_paint: a small Vulkan layer drops the painting. The engine hides, sorts, batches and counts as always.
#   - --fixed-fps: things that move stand in the same place in every run.
#   - one process for all tiers: what is hidden depends on the frames drawn before, so parts side by side count otherwise.
# Without gcc or the layer it still runs, only slowly. PAINT=1 leaves the layer out, to compare the numbers.
set -uo pipefail
log="${1:-drawcalls.log}"
export VK_ICD_FILENAMES="${VK_ICD_FILENAMES:-$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)}"
layer="$(mktemp -d)"
trap 'rm -rf "$layer"' EXIT
if [ -z "${PAINT:-}" ] && "$(dirname "$0")/no_paint/build.sh" "$layer"; then
	export VK_LAYER_PATH="$layer" VK_INSTANCE_LAYERS=VK_LAYER_AFTERHOURS_no_paint
else
	echo "draw calls: with painting, this takes several minutes"
fi
begin=$SECONDS
timeout 900 xvfb-run -a godot --path . --resolution 320x180 --fixed-fps 30 res://tests/tools/draw_call_check.tscn 2>&1 | tee "$log"
echo "draw calls: $((SECONDS - begin)) s"
grep "^DRAW CALLS .* worst" "$log"
grep -q "DRAW CALL CHECK PASS" "$log"
