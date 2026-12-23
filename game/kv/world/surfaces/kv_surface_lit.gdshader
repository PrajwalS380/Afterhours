shader_type spatial;
// A surface of chapter 48 that gets its light from what was stored (K-02). Real lamps near you add only what can't be stored:
// shine, and the relief of small slopes.
#define KV_STORED
#include "res://game/kv/world/surfaces/kv_surface.gdshaderinc"
