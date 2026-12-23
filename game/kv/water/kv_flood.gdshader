shader_type spatial;
// One flat, brown surface that rises (K-21, chapter 49). The points of the mesh carry the height of the ground in COLOR.r.
render_mode unshaded, shadows_disabled, cull_back;
#include "res://game/kv/water/kv_flood_look.gdshaderinc"
