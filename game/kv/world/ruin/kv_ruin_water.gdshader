shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Water that shoots through a wall or falls through a ceiling (K-29). UV: metres, y the way it goes. UV2.x: -1 … 1 across it.
// UV2.y: 0 where it comes out, 1 where it ends.
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float much = 0.0;
uniform float fast = 3.2;                  // metres a second

#include "res://game/kv/light/kv_fog.gdshaderinc"

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.02 * sin(TIME * 23.0 + UV.y * 9.0) * UV2.y;
}

void fragment() {
	float down = UV.y - TIME * fast;
	float ropes = texture(grain_tex, vec2(UV.x * 2.3 + sin(UV.y * 3.0) * 0.03, down * 0.22)).b;
	float fine = texture(grain_tex, vec2(UV.x * 9.0, down * 0.75)).b;
	float side = 1.0 - smoothstep(0.35 + 0.5 * much, 1.0, abs(UV2.x) + (ropes - 0.5) * 0.9);
	float open_ = smoothstep(0.62 - 0.42 * much, 0.86 - 0.30 * much, ropes * 0.65 + fine * 0.4);
	float foam = smoothstep(0.52, 0.8, fine * 0.7 + ropes * 0.4) * (0.35 + 0.65 * UV2.y);
	ALBEDO = mix(vec3(0.055, 0.060, 0.052), vec3(0.26, 0.27, 0.25), foam);
	ROUGHNESS = mix(0.12, 0.6, foam);
	ALPHA = clamp(side * open_ * (0.55 + 0.45 * foam), 0.0, 0.92) * smoothstep(0.0, 0.03, UV2.y) * (1.0 - smoothstep(0.62, 1.0, UV2.y + (fine - 0.5) * 0.4)) * min(much * 3.0, 1.0);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}

void light() {                             // light goes through it from behind too
	float nl = 0.35 + 0.65 * abs(dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI;
	float nh = abs(dot(NORMAL, normalize(LIGHT + VIEW)));
	SPECULAR_LIGHT += pow(nh, 60.0) * 0.5 * ATTENUATION * LIGHT_COLOR;
}
