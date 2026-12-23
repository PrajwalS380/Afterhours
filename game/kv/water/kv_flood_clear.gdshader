shader_type spatial;
// The same water for middle and strong phones: at its edge you see the stones through it.
render_mode unshaded, shadows_disabled, cull_back;
#define KV_CLEAR
#include "res://game/kv/water/kv_flood_look.gdshaderinc"
