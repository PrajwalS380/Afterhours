shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Where a round of a Living gun lands (K-51): a puddle of light that runs apart in rings, thin lightning crawling out of it. No lamp.
uniform vec3 light_c : source_color = vec3(0.55, 0.92, 1.0);
uniform vec3 paint_c : source_color = vec3(0.7, 0.02, 0.05);
uniform vec3 drum_c : source_color = vec3(0.02, 0.4, 0.08);
uniform int who = 0;                                            // 0 Cloudburst, 1 Tin Tiger, 2 Kite Cutter
uniform vec3 one_c : source_color = vec3(1.0, 0.02, 0.25);
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
instance uniform vec2 told : instance_index(0) = vec2(0.0);      // how old 0 … 1, its own number

#include "res://game/kv/light/kv_fog.gdshaderinc"

varying highp vec3 place;

float some(float i) {
	return fract(sin(i * 12.9898 + told.y * 78.233) * 43758.5453);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Small tin stars that jump off, turn, catch the light and fall. Added light only, so nothing is covered.
vec3 stars(vec2 q, float age) {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 11; i++) {
		float f = float(i);
		float a = (f + 0.7 * some(f)) * 0.5712;
		float fast = 0.45 + 0.55 * some(f + 20.0);
		vec2 at = vec2(cos(a), sin(a)) * fast * (1.0 - exp(-age * 3.6)) + vec2(0.0, 0.42 * age * age);
		vec2 d = q - at;
		float turn = age * (6.0 + 9.0 * some(f + 40.0)) + f;
		d = vec2(d.x * cos(turn) - d.y * sin(turn), d.x * sin(turn) + d.y * cos(turn));
		d.x /= max(abs(cos(age * 17.0 * fast + f)), 0.18);      // it tumbles: now a star, now an edge
		float size = (0.070 + 0.050 * some(f + 60.0)) * (1.0 - 0.45 * age);
		float w = atan(d.y, d.x) * 5.0 + 3.14159;
		float tip = abs(fract(w / 6.28318) - 0.5) * 2.0;           // five straight points
		float edge = size / (1.0 + 1.35 * (1.0 - tip));
		float in_ = smoothstep(edge, edge * 0.72, length(d));
		vec3 ink_ = i % 3 == 0 ? light_c : i % 3 == 1 ? paint_c * 1.4 : drum_c * 1.6;
		c += ink_ * in_ * (0.45 + 1.4 * pow(abs(sin(age * 17.0 * fast + f)), 8.0));
	}
	return c * smoothstep(1.0, 0.7, age) + light_c * exp(-dot(q, q) * 45.0) * smoothstep(0.22, 0.0, age) * 1.8;
}

// Strips of coloured paper: each curls round itself, one side bright, the other in shade, and floats down slower than it flew.
vec3 strips(vec2 q, float age) {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 7; i++) {
		float f = float(i);
		float a = (f + 0.8 * some(f)) * 0.8976;
		vec2 at = vec2(cos(a), sin(a)) * (0.35 + 0.45 * some(f + 20.0)) * (1.0 - exp(-age * 4.2)) + vec2(0.0, 0.22 * age * age);
		vec2 d = q - at;
		float turn = a + age * (4.0 + 5.0 * some(f + 40.0)) * (some(f + 50.0) > 0.5 ? 1.0 : -1.0);
		d = vec2(d.x * cos(turn) + d.y * sin(turn), -d.x * sin(turn) + d.y * cos(turn));
		float half_ = 0.13 + 0.09 * some(f + 60.0);
		d.y += 0.030 * sin(d.x * 16.0 + age * 14.0 + f);
		float twist = cos(d.x * 20.0 + age * 22.0 + f * 2.0);
		float wide = 0.030 * max(abs(twist), 0.14);
		float in_ = smoothstep(wide, wide * 0.7, abs(d.y)) * smoothstep(half_, half_ * 0.94, abs(d.x));
		vec3 ink_ = i % 3 == 0 ? one_c : i % 3 == 1 ? drum_c : paint_c;
		c += ink_ * in_ * (twist > 0.0 ? 1.5 : 0.55);
	}
	return c * smoothstep(1.0, 0.65, age) + light_c * exp(-dot(q, q) * 60.0) * smoothstep(0.18, 0.0, age) * 1.6;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	if (who == 2) {
		ALBEDO = strips(q, told.x) * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	} else
	if (who == 1) {
		ALBEDO = stars(q, told.x) * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	} else {
		float r = length(q);
		float turn = atan(q.y, q.x) / 6.28318 + 0.5;
		float age = told.x;
		float edge = 0.18 + 0.75 * sqrt(age);
		edge *= 1.0 + 0.035 * sin(turn * 18.85 + told.y * 9.0) + 0.025 * sin(turn * 43.98 + told.y * 5.0);
		// a crest is sharp outside and soft inside, and torn: water, not a drawn line
		float n = textureLod(grain_tex, UV * 0.9 + told.y * 3.0, 1.0).b;
		float torn = smoothstep(0.36, 0.62, n + 0.25 * sin(turn * 12.566 + told.y * 7.0));
		float out_ = r - edge;
		float ring = exp(-max(out_, 0.0) * 60.0) * exp(-max(-out_, 0.0) * 9.0) * (0.12 + 0.75 * torn);
		float two = r - edge * 0.52;
		ring += exp(-max(two, 0.0) * 50.0) * exp(-max(-two, 0.0) * 10.0) * (0.10 + 0.45 * (1.0 - torn));
		ring *= 0.8 - 0.4 * age;
		float pool = pow(smoothstep(edge, 0.0, r), 1.5) * 0.35 * (0.5 + n);
		float arms = 0.0;
		float i = floor(turn * 7.0);
		float in_ = fract(turn * 7.0) - 0.5;
		float y = r * 6.0;
		float a0 = some(floor(y) + i * 17.0) - 0.5;
		float a1 = some(floor(y) + 1.0 + i * 17.0) - 0.5;
		float line = mix(a0 * step(0.5, floor(y)), a1, fract(y)) * 0.55;
		arms = smoothstep(0.034, 0.008, abs(in_ - line) * r) * step(r, 0.35 + 0.55 * some(i)) * smoothstep(0.55, 0.10, age);
		float core = exp(-r * r * 60.0) * smoothstep(0.4, 0.0, age) * 2.0;
		float fade = smoothstep(1.0, 0.25, age) * smoothstep(1.0, 0.85, r);
		ALBEDO = (light_c * (ring + pool) + mix(light_c, vec3(1.0), 0.6) * (arms * 1.6 + core)) * fade * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	}
}
