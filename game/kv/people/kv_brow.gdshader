shader_type spatial;
// Brows, and beards in a close-up: each hair fades at its edge, nothing is cut into squares (D-1775).
render_mode cull_disabled, depth_draw_never;
#define SOFT
#include "kv_hair.gdshaderinc"
