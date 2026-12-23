shader_type spatial;
render_mode blend_mix, depth_draw_never;
// Glass of small things (K-10): clear in its middle, green and bright where you look along it. Old glass has streaks and dust.
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float wet : hint_range(0.0, 1.0), instance_index(1) = 0.0;

#include "res://game/kv/light/kv_fog.gdshaderinc"

varying vec3 place;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 g = texture(grain_tex, UV * 6.0).rgb;
	float dust = smoothstep(0.55, 0.8, g.b) * 0.05 * (1.0 - wet);
	vec2 q = UV / 0.0065;
	vec2 at = floor(q);
	vec2 r = fract(q) - 0.5 - (vec2(dice(at), dice(at + 11.0)) - 0.5) * 0.45;
	float size = 0.1 + 0.24 * dice(at + 5.0);
	float drop = (1.0 - smoothstep(size * 0.85, size, length(r))) * step(0.35, dice(at + 3.0)) * wet;
	ALBEDO = mix(pow(COLOR.rgb, vec3(2.2)) * mix(0.35, 0.12, edge), vec3(0.3, 0.28, 0.24), dust * 4.0);
	ALPHA = clamp(0.05 + edge * 0.5 + dust + drop * 0.12, 0.0, 1.0);
	ROUGHNESS = mix(0.05 + dust, 0.02, drop);
	SPECULAR = 0.7;
	NORMAL_MAP = vec3(mix((g.rg - 0.5) * 0.08, r / size * 0.9, drop) * 0.5 + 0.5, 1.0);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
