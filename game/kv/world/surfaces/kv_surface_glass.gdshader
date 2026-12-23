shader_type spatial;
render_mode blend_mix, depth_draw_never;
// Old windows and bottles (K-08): you see through where no dust lies. The height picture says how much dust that is.
#define KV_GLASS
#include "res://game/kv/world/surfaces/kv_surface.gdshaderinc"
