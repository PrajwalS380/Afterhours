shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// What leaves a Living gun (K-51): a cloud that climbs out of it when you aim, and its shot. One drawing for both, gone when neither is there.
// UV: over the card. UV2: x 0 a puff, 1 a bolt; y its own number 0…1. VERTEX: its root; NORMAL: which way it goes; CUSTOM0.x its size, m.
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 storm_c : source_color = vec3(0.10, 0.38, 0.46);
uniform vec3 light_c : source_color = vec3(0.55, 0.92, 1.0);
uniform vec3 paint_c : source_color = vec3(0.7, 0.02, 0.05);
uniform vec3 enamel_c : source_color = vec3(1.0, 0.3, 0.02);
uniform int who = 0;                                            // 0 Cloudburst, 1 Tin Tiger, 2 Kite Cutter
instance uniform vec4 life : instance_index(1) = vec4(0.0);      // as in kv_living: seconds, heart, open, fire

instance uniform float eye : instance_index(2) = 0.0;           // 1: you look along it yourself

#include "res://game/kv/light/kv_fog.gdshaderinc"

varying float strong;
varying flat float kind;
varying flat float seed;
varying highp vec3 place;

varying float hole;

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
	} else if (kind > 2.5) {                                    // a pop: flat, looks at the eye
		vec3 mid = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz;
		strong = life.w;
		hole = smoothstep(1.4, 1.1, -mid.z);                    // from your own eye it is smaller and open in the middle, so what you aim at stays seen
		float size = CUSTOM0.x * (1.25 - 0.55 * life.w) * step(0.02, life.w) * (1.0 - 0.35 * hole) * (1.0 - 0.5 * eye);
		float turn = floor(life.x * 9.0) * 1.7;
		VERTEX = mid + vec3(mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * q * size, 0.0);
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
	} else if (kind > 2.5 && who == 2) {                        // a windmill of folded paper: eight blades, each lit on one half
		float r = length(q) * 2.0;
		float a = atan(q.y, q.x) / 6.28318 + 0.5 - r * 0.10;
		float blade = fract(a * 8.0);
		int n = int(floor(a * 8.0)) % 4;
		float out_ = 0.96 * (0.52 + 0.48 * (1.0 - blade));
		vec3 c = n == 0 ? enamel_c : n == 1 ? storm_c : n == 2 ? paint_c : light_c;
		c *= blade < 0.42 ? 1.15 : 0.55;                        // the fold
		c = mix(c, vec3(3.0), smoothstep(0.34, 0.10, r));
		float on_ = smoothstep(out_, out_ - 0.03, r) * smoothstep(0.0, 0.35, strong);
		on_ *= mix(1.0, smoothstep(0.40, 0.52, r), hole);
		ALBEDO = c * on_ * (0.8 + 1.0 * strong);
		ALPHA = on_ * 0.9;
	} else if (kind > 2.5) {                                    // as printed on the box: a jagged star in four inks, the middle burnt out
		float r = length(q) * 2.0;
		float a = atan(q.y, q.x) / 6.28318;
		float tip = abs(fract(a * 11.0) - 0.5) * 2.0;
		float jag = mix(0.56, 0.98, tip) * (0.86 + 0.14 * sin(floor(a * 11.0 + 0.5) * 2.4));
		float d = r / jag;
		vec3 c = mix(paint_c, enamel_c, step(d, 0.86));
		c = mix(c, light_c * 1.6, step(d, 0.66));
		c = mix(c, vec3(3.0), smoothstep(0.50, 0.30, d));
		float on_ = smoothstep(1.0, 0.96, d) * smoothstep(0.0, 0.35, strong);
		float burnt = smoothstep(0.55, 0.0, strong) * step(d, 0.75);  // it burns away from the middle
		on_ *= (1.0 - burnt) * mix(1.0, smoothstep(0.40, 0.52, r), hole);
		ALBEDO = c * on_ * (0.7 + 1.3 * strong);
		ALPHA = on_ * 0.9;
	} else if (who == 2) {                                      // the string that ran out behind the shot: thin, tight, glass glints on it
		float glint = smoothstep(0.90, 1.0, sin(UV.y * 140.0 + life.w * 9.0) * sin(UV.y * 47.0));
		float a = smoothstep(0.5, 0.15, abs(q.x)) * strong * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = (enamel_c * 0.9 + light_c * glint * 2.5) * a;
		ALPHA = 0.0;
	} else if (who == 1) {                                      // where the shot flew: short dashes, straight
		float dash = step(0.45, fract(UV.y * 22.0 - life.w * 3.0));
		float a = smoothstep(0.5, 0.05, abs(q.x)) * dash * strong * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = mix(enamel_c, light_c, a) * a * 1.6;
		ALPHA = 0.0;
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
