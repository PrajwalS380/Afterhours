shader_type spatial;
// Cracks in lake ice (K-44): white lines that run away from one's feet, with a pale haze where they go down into it. Thin strips on the ice.
// UV.x: m from the middle on its own way, UV.y: −1 … 1 across; UV2.x: 1 where the hole will be, UV2.y: how wide.
render_mode cull_disabled, depth_draw_never;
#include "res://game/kv/light/kv_fog.gdshaderinc"
#include "res://game/kv/world/mountain/moves/kv_ice_window.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float run = 0.0;             // m the cracks have come
uniform float open = 0.0;            // 1: there is a hole in the middle
varying highp vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = nearer(PROJECTION_MATRIX, (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 0.12);
}

void fragment() {
	float n = texture(grain_tex, place.xz * 0.9).b;
	float n2 = texture(grain_tex, place.xz * 0.23).b;
	float across = abs(UV.y + (n - 0.5) * 0.16);
	float line = 1.0 - smoothstep(0.02, max(0.06 + 0.13 * UV2.y, min(fwidth(UV.y) * 0.9, 0.9)), across);
	float haze = smoothstep(1.0, 0.1, across) * (0.10 + 0.42 * smoothstep(0.40, 0.70, n2)) * UV2.y;
	float here = smoothstep(run + 0.02, run - 0.15, UV.x);
	ALBEDO = mix(vec3(0.42, 0.62, 0.70), vec3(0.84, 0.89, 0.92), line);
	ROUGHNESS = 0.6;
	SPECULAR = 0.4;
	ALPHA = clamp(line * 0.95 + haze, 0.0, 1.0) * here * (1.0 - smoothstep(18.0, 40.0, distance(place, CAMERA_POSITION_WORLD)) * 0.7) * (1.0 - open * step(0.5, UV2.x));
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
