shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// Water that comes over a floor (K-29): it spreads from one place with a ragged edge, brown from the lane, and lies still.
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 start = vec2(0.0);            // metres in the pool
uniform float reach = 0.0;                 // metres

#include "res://game/kv/light/kv_fog.gdshaderinc"

varying vec3 place;
varying vec2 own;

void vertex() {
	own = VERTEX.xz;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = texture(grain_tex, own * 0.17).b * 0.65 + texture(grain_tex, own * 0.71 + 0.3).b * 0.35;
	float far = distance(own, start) * (0.72 + 0.7 * (n - 0.3));
	float in_ = reach - far;
	vec2 w = texture(grain_tex, own * 0.55 + vec2(TIME * 0.05, TIME * 0.03)).rg + texture(grain_tex, own * 1.3 - vec2(TIME * 0.07, 0.0)).rg - 1.0;
	float edge = smoothstep(0.0, 0.03, in_) * (1.0 - smoothstep(0.03, 0.14, in_));
	ALBEDO = mix(vec3(0.030, 0.026, 0.019), vec3(0.08, 0.075, 0.06), edge * 0.6);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(w.x * 0.10, 1.0, w.y * 0.10)), 0.0)).xyz);
	ALPHA = smoothstep(0.0, 0.05, in_) * 0.80;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
