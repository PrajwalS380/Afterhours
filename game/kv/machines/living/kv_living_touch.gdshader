shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Where a round of a Living gun lands (K-51): a puddle of light that runs apart in rings, thin lightning crawling out of it. No lamp.
uniform vec3 light_c : source_color = vec3(0.55, 0.92, 1.0);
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

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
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
