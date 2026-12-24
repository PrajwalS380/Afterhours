shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Window panes (K-33). COLOR: the places of two shots, 0 to 1. INSTANCE_CUSTOM: wide, high, own number, state (KvPanes).
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
#include "res://game/kv/light/kv_fog.gdshaderinc"
varying flat vec4 pane;
varying flat vec4 shots;
varying highp vec3 place;

float dice(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

float dice2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	pane = INSTANCE_CUSTOM;
	shots = COLOR;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// x: how much crack is here, y: inside the hole, z: crushed white round it
vec3 star(vec2 p, float n, float dot_m) {
	float d = length(p);
	float a = atan(p.y, p.x) / TAU + 0.5;
	float many = 13.0;
	float bend = 0.05 * sin(d * 9.0 + n * 30.0) + 0.03 * sin(d * 41.0 + floor(a * 13.0));
	float k = a * many + bend;
	float i = floor(k);
	float to = 0.05 + 0.95 * pow(dice(i + n * 91.0), 1.7);                         // how far this one runs
	float w = abs(fract(k) - (0.3 + 0.4 * dice(i + n * 17.0))) * d * TAU / many;
	float ray = smoothstep(0.0011 + dot_m, 0.0002, w) * step(d, to);
	float ring = 0.0;
	for (float r = 0.022; r < 0.09; r += 0.03) {
		float at = r * (0.75 + 0.5 * dice(i + r * 300.0 + n));
		ring = max(ring, smoothstep(0.0011 + dot_m, 0.0002, abs(d - at)) * step(0.62, dice(i * 3.0 + r * 77.0 + n)));
	}
	return vec3(max(ray, ring), smoothstep(0.0075, 0.0060, d), smoothstep(0.026, 0.006, d));
}

void fragment() {
	vec2 size = pane.xy;
	vec2 p = UV * size;
	p.y = size.y - p.y;
	float dot_m = max(length(fwidth(p)), 1e-5);
	float n = pane.z;
	vec3 g = texture(grain_tex, p * 0.9 + n).rgb;
	vec3 streak = texture(grain_tex, vec2(p.x * 2.4, p.y * 0.11) + n).rgb;
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	vec2 rim = min(p, size - p);
	float corner = smoothstep(0.16, 0.0, min(rim.x, rim.y)) * (0.4 + g.b);          // dust in the corners
	float alpha = 0.07 + 0.30 * edge + 0.16 * corner + 0.10 * smoothstep(0.55, 0.8, streak.b);
	vec3 c = mix(vec3(0.10, 0.14, 0.13), vec3(0.34, 0.33, 0.29), clamp(corner + streak.b * 0.5, 0.0, 1.0));
	float rough = 0.06 + 0.2 * corner;
	vec2 slope = (g.rg - 0.5) * 0.10;
	// drops that stand, and some that ran
	vec2 q = p / vec2(0.018, 0.026);
	vec2 cell = floor(q);
	vec2 r = fract(q) - 0.5 - (vec2(dice2(cell), dice2(cell + 11.0)) - 0.5) * 0.4;
	float big = 0.10 + 0.22 * dice2(cell + 5.0);
	float drop = smoothstep(big, big * 0.8, length(r)) * step(0.45, dice2(cell + 3.0)) * step(0.05, wet) * (1.0 - smoothstep(0.004, 0.010, dot_m));
	slope = mix(slope, r / big * 0.9, drop);
	alpha += drop * 0.12;
	float state = pane.w;
	if (state > 0.5) {
		vec3 s = star(p - vec2(shots.x, shots.y) * size, n, dot_m);
		if (state > 1.5 && state < 2.5) {
			s = max(s, star(p - vec2(shots.z, shots.w) * size, n + 0.37, dot_m));
		}
		c = mix(c, vec3(0.62, 0.70, 0.68), max(s.x, s.z * 0.8));
		alpha = mix(max(alpha, max(s.x * 0.85, s.z * 0.75)), 0.0, s.y);
		slope += vec2(s.x * 0.6);
	}
	if (state > 2.5) {                                                   // teeth along the frame, longer at the corners
		float round_ = p.x < rim.x + 0.0001 && rim.x < rim.y ? p.y : (rim.y <= rim.x ? p.x + 3.0 : p.y + 7.0);
		float k = round_ / 0.085;
		float i = floor(k);
		float tall = (0.03 + 0.30 * dice(i + n * 40.0) * dice(i + n * 40.0 + 9.0)) * (1.0 - abs(fract(k) - (0.2 + 0.6 * dice(i + 4.0))) * 1.25);
		float in_ = min(rim.x, rim.y) - tall;
		if (in_ > 0.0) {
			discard;
		}
		float cut = smoothstep(0.006 + dot_m, 0.001, -in_);
		c = mix(c, vec3(0.50, 0.68, 0.61), cut);
		alpha = max(alpha * 1.8, cut * 0.9);
	}
	ALBEDO = c;
	ALPHA = clamp(alpha, 0.0, 1.0);
	ROUGHNESS = rough;
	SPECULAR = 0.7;
	NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
