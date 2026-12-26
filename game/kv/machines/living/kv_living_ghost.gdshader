shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Eelheart's Soul (K-52): the eel itself, made of nothing but light, swims over the lane. A straight tube along x that this bends. No lamp, no collision.
uniform vec3 light_c : source_color = vec3(0.66, 0.92, 1.0);
uniform vec3 storm_c : source_color = vec3(0.12, 0.49, 1.0);
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
instance uniform vec4 life : instance_index(0) = vec4(0.0);      // s, how much it is there, how far it has swum in m, which way (1, -1)

#include "res://game/kv/light/kv_fog.gdshaderinc"

varying highp vec3 place;
varying vec3 at;                                                // along it 0 … 1 (its head), round it, how high its fin

void vertex() {
	float k = UV.x;
	at = vec3(k, UV.y, UV2.x);
	vec3 r = VERTEX;
	float x = r.x + life.z;
	float w = x * 2.6 - life.x * 5.0;
	float much = 0.16 + 0.42 * (1.0 - k);
	vec3 mid = vec3(x * life.w, 0.26 * sin(w * 0.55 + 0.7), 0.0) + vec3(0.0, 0.0, much * sin(w));
	float lean = much * 2.6 * cos(w);
	vec3 aside = normalize(vec3(-lean * life.w, 0.0, 1.0));
	VERTEX = mid + aside * r.z + vec3(0.0, r.y, 0.0);
	NORMAL = normalize(aside * NORMAL.z + vec3(0.0, NORMAL.y, 0.0) + vec3(NORMAL.x * life.w, 0.0, 0.0));
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float seen = abs(dot(normalize(NORMAL), VIEW));
	float run = pow(0.5 + 0.5 * sin(at.x * 26.0 - life.x * 8.0), 5.0);
	vec3 c;
	if (at.z > 0.5) {                                           // its fin: rays
		float ray = smoothstep(0.55, 0.95, abs(fract(at.x * 60.0) - 0.5) * 2.0);
		c = storm_c * (0.10 + 0.45 * ray) * (1.0 - at.y) + light_c * run * 0.15 * (1.0 - at.y);
	} else {
		float n = texture(grain_tex, vec2(at.x * 5.0, at.y * 1.5)).b;
		c = mix(storm_c, light_c, run * 0.6) * pow(1.0 - seen, 1.8) * 0.9 + storm_c * 0.05 * n;
		float line = smoothstep(0.035, 0.010, abs(abs(at.y - 0.5) - 0.25));
		c += mix(storm_c, light_c, 0.4 + 0.6 * run) * line * (0.25 + 1.4 * run);
		vec2 dots = vec2(fract(at.x * 34.0) - 0.5, (abs(at.y - 0.5) - 0.36) * 9.0);
		c += light_c * smoothstep(0.18, 0.05, length(dots)) * (0.4 + 0.9 * run);
		vec2 eye = vec2((at.x - 0.957) * 26.0, (abs(at.y - 0.5) - 0.20) * 7.0);      // an eye on each side
		float e = length(eye);
		c += light_c * smoothstep(0.34, 0.26, e) * smoothstep(0.06, 0.14, abs(eye.x) + 0.3 * abs(eye.y)) * 2.0;
	}
	ALBEDO = c * life.y * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	ALPHA = 1.0;
}
