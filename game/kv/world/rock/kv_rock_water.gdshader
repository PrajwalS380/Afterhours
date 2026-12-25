shader_type spatial;
// Water round the rock (K-40). what 0: sheets that run down its faces. what 2: a wave that strikes it. what 1: foam on the sea round its foot; `foot` says how
// far out the rock reaches there, in 32 directions.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform int what = 0;
uniform float much = 0.0;
uniform highp float now = 0.0;
uniform float foot[33];
uniform float light = 0.17;               // the night's own light on white water
uniform float flash = 0.0;
uniform highp float since = 0.0;           // what 2: s since the wave struck
uniform vec3 size = vec3(3.0, 6.0, 2.0);   // half as wide, how high, how far in
varying float age;
varying highp vec3 on;
varying highp vec3 place;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft(highp vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	if (what == 2) {                       // UV.x across, UV.y: what was thrown first … last; -z is into the rock
		age = since - UV.y * 0.75 - COLOR.r * 0.12;
		float u = max(age, 0.0);
		float own = texture(grain_tex, vec2(UV.x * 0.21 + COLOR.r, UV.y * 0.3)).b;
		float fast = sqrt(19.62 * size.y) * (1.0 - 0.42 * UV.y) * (1.0 - 0.38 * UV.x * UV.x * UV.x * UV.x) * (0.86 + 0.28 * own);
		VERTEX = vec3(UV.x * size.x * (0.85 + 0.35 * u), fast * u - 4.905 * u * u, -size.z * (0.8 + 0.4 * own) * u / (1.5 * sqrt(size.y / 4.905)) + 0.5 * COLOR.r);
	}
	on = VERTEX;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float k = 0.0;
	if (what == 0) {
		// one stream each: white threads that part and meet, thicker in its middle, torn where it falls freely
		float across = COLOR.r * 2.0 - 1.0;
		float bends = (soft(vec2(floor(UV.x / 7.3 + 0.5) * 7.3, UV.y * 0.33)) - 0.5) * 1.3;
		float body = smoothstep(1.0, 0.25, abs(across + bends * 0.7));
		float t1 = soft(vec2(UV.x * 2.6 + bends * 1.6, UV.y * 0.42 - now * 4.2));
		float t2 = soft(vec2(UV.x * 7.5 - bends * 2.0, UV.y * 0.95 - now * 7.0));
		k = body * smoothstep(0.62 - 0.22 * much, 0.86 - 0.10 * much, t1 * 0.6 + t2 * 0.45 + 0.14 * body - 0.05 * COLOR.g);
		// near by it's threads and drops, not a cloth
		float fine = soft(vec2(UV.x * 26.0 + bends * 5.0, UV.y * 1.3 - now * 9.0)) * 0.6 + soft(vec2(UV.x * 55.0, UV.y * 4.0 - now * 21.0)) * 0.4;
		float close = 1.0 - smoothstep(6.0, 22.0, distance(place, CAMERA_POSITION_WORLD));
		k *= mix(1.0, smoothstep(0.22, 0.72, fine + 0.25 * (k - 0.5)), close);
		k = mix(k, 0.18 * body, COLOR.b * 0.85);                     // on flat ground only a film
		k *= COLOR.a * smoothstep(0.0, 0.25, much);
	} else if (what == 2) {
		// thrown up in one white mass, then it tears into rags and drops
		highp vec2 q = vec2(UV.x * size.x, on.y * 0.75 - since * 2.2) + COLOR.r * 17.0;
		float t1 = soft(q * 0.9 + 0.8 * soft(q * 2.1));
		float t2 = soft(q * 3.1) * 0.6 + soft(q * 8.0) * 0.4;
		float side = 1.0 - pow(abs(UV.x), 2.0);
		float torn = 0.20 + 0.17 * age + 0.22 * (1.0 - side) + 0.10 * smoothstep(0.35, 0.0, UV.y);
		k = smoothstep(torn, torn + 0.30, t1 * 0.60 + t2 * 0.40) * smoothstep(1.0, 0.85, abs(UV.x));
		k *= smoothstep(0.0, 0.10, age) * (1.0 - smoothstep(1.6, 3.0, age)) * 1.1;
	} else {
		float a = atan(on.z, on.x) / TAU;
		a = fract(a + 1.0) * 32.0;
		int i = int(a);
		float out_ = length(on.xz) - mix(foot[i], foot[i + 1], fract(a));
		float t1 = texture(grain_tex, on.xz * 0.11 + vec2(now * 0.05, -now * 0.03)).b;
		float t2 = texture(grain_tex, on.xz * 0.31 - vec2(now * 0.09, now * 0.02)).b;
		float ring = 0.5 + 0.5 * sin(out_ * 1.5 - now * 2.4 + t1 * 7.0);
		k = smoothstep(9.0, 0.0, out_) * smoothstep(-2.5, 0.0, out_);
		k = k * k * 0.55 + k * ring * 0.55;
		k = smoothstep(0.40, 0.85, k + (t1 + t2 - 1.0) * 0.9) * much;
	}
	ALBEDO = vec3(0.46, 0.80, 1.36) * (light + flash * 0.5);
	ALPHA = clamp(k, 0.0, 1.0) * (what == 0 ? 0.62 : 0.8);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
	FOG.a *= mix(1.0, 0.5, smoothstep(0.0, 9.0, distance(place, CAMERA_POSITION_WORLD)));
}
