shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// What leaves a Living gun (K-51): a cloud that climbs out of it when you aim, and its shot. One drawing for both, gone when neither is there.
// UV: over the card. UV2: x 0 a puff, 1 a bolt; y its own number 0…1. VERTEX: its root; NORMAL: which way it goes; CUSTOM0.x its size, m.
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 storm_c : source_color = vec3(0.10, 0.38, 0.46);
uniform vec3 light_c : source_color = vec3(0.55, 0.92, 1.0);
instance uniform vec4 life : instance_index(1) = vec4(0.0);      // as in kv_living: seconds, heart, open, fire

#include "res://game/kv/light/kv_fog.gdshaderinc"

varying float strong;
varying flat float kind;
varying flat float seed;
varying highp vec3 place;

void vertex() {
	kind = UV2.x;
	seed = UV2.y;
	vec3 at = VERTEX;
	vec2 q = UV - 0.5;
	if (kind < 0.5) {
		float age = fract(life.x * 0.42 + seed);
		float size = CUSTOM0.x * (0.55 + 0.75 * age) * length(MODEL_MATRIX[0].xyz);
		at += NORMAL * (0.004 + 0.030 * age) + vec3(0.0, -0.030 * age, 0.0);
		strong = smoothstep(0.0, 0.25, age) * smoothstep(1.0, 0.45, age) * life.z;
		vec3 mid = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz;
		float turn = seed * 6.283 + life.x * 0.3;
		mat2 r = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
		VERTEX = mid + vec3(r * q * size * step(0.001, strong), 0.0);
		place = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	} else {                                                    // stretched along its way, turned to the eye
		vec3 a = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz;
		vec3 way = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
		vec3 side = normalize(cross(way, normalize(a)) + vec3(1e-4));
		strong = life.w;
		VERTEX = a + (way * UV.y + side * q.x * (kind > 1.5 ? 0.010 : 0.34)) * CUSTOM0.x * length(MODEL_MATRIX[0].xyz) * step(0.02, life.w);
		place = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 q = UV - 0.5;
	if (kind < 0.5) {
		float n = textureLod(grain_tex, UV * 0.13 + seed * 7.0 + life.x * 0.004, 3.0).b * 0.6 + textureLod(grain_tex, UV * 0.31 + seed * 3.0, 2.5).b * 0.4;
		float r = length(q) * 2.0;
		float body = smoothstep(1.0, 0.15, r + (n - 0.5) * 2.6);
		float a = body * strong * 0.60;
		vec3 c = mix(storm_c * 0.45, light_c * 0.75, clamp(0.5 + (n - 0.5) * 3.0 - q.y, 0.0, 1.0) * 0.6) * (0.45 + 0.35 * life.y);
		c += light_c * life.w * 0.8;
		ALBEDO = c * a;
		ALPHA = a;
	} else {
		float cut = floor(life.x * 60.0) * 0.37 + seed * 9.0;      // another zigzag each time
		float y = UV.y * (kind > 1.5 ? 26.0 : 7.0);
		float i = floor(y);
		float a0 = fract(sin((i + cut) * 12.9898) * 43758.5453) - 0.5;
		float a1 = fract(sin((i + 1.0 + cut) * 12.9898) * 43758.5453) - 0.5;
		float line = mix(a0 * step(0.5, i), a1, fract(y)) * 0.55;
		float d = abs(q.x - line);
		float thin = (0.030 + 0.018 * life.w) * (1.15 - UV.y);
		float core = smoothstep(thin, thin * 0.3, d);
		float halo = exp(-d * 16.0) * (kind > 1.5 ? 0.12 : 0.30);
		float a = (core + halo) * strong * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = mix(light_c, vec3(1.0), core) * a * 2.4;
		ALPHA = core * strong * 0.6;
	}
	FOG = vec4(0.0);
}
