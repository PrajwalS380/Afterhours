shader_type spatial;
// Lightning in the clouds behind the coast that comes (K-40): it draws the coast's outline. Only adds light.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float behind = 0.0;
uniform float now = 0.0;

void fragment() {
	float cloud = texture(noise, vec2(UV.x * 1.3 + now * 0.0008, UV.y * 1.0)).r * 0.65 + texture(noise, vec2(UV.x * 3.9, UV.y * 3.4 + now * 0.001)).r * 0.35;
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float near = smoothstep(1.0, 0.0, length(vec2(p.x * 1.02, p.y * 1.05)));
	ALBEDO = vec3(0.62, 0.72, 1.0) * near * smoothstep(0.20, 0.75, cloud) * behind * 1.1;
}
