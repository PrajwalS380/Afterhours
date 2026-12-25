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
uniform float light = 0.075;               // the night's own light on white water
uniform float flash = 0.0;
uniform highp float since = 0.0;           // what 2: s since the wave struck
uniform vec2 size = vec2(3.0, 6.0);        // half as wide, how high
varying float age;
varying highp vec3 on;
varying highp vec3 place;

void vertex() {
	if (what == 2) {                       // UV.x across, UV.y: what was thrown first … last; -z is into the rock
		age = since - UV.y * 0.75 - COLOR.r * 0.12;
		float u = max(age, 0.0);
		float own = texture(grain_tex, vec2(UV.x * 0.21 + COLOR.r, UV.y * 0.3)).b;
		float fast = sqrt(19.62 * size.y) * (1.0 - 0.42 * UV.y) * (1.0 - 0.45 * UV.x * UV.x) * (0.72 + 0.55 * own);
		VERTEX = vec3(UV.x * size.x * (0.85 + 0.35 * u), fast * u - 4.905 * u * u, -(1.1 + 1.6 * own) * u * (1.0 - 0.5 * UV.y) + 0.5 * COLOR.r);
	}
	on = VERTEX;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float k = 0.0;
	if (what == 0) {
		// one stream each: white threads that part and meet, thicker in its middle, torn where it falls freely
		float across = COLOR.r * 2.0 - 1.0;
		float bends = (texture(grain_tex, vec2(UV.x * 0.03, UV.y * 0.055)).b - 0.5) * 1.5;
		float body = smoothstep(1.0, 0.25, abs(across + bends * 0.7));
		float t1 = texture(grain_tex, vec2(UV.x * 0.42 + bends * 0.25, UV.y * 0.055 - now * 0.55)).b;
		float t2 = texture(grain_tex, vec2(UV.x * 1.15 - bends * 0.3, UV.y * 0.12 - now * 0.95)).b;
		k = body * smoothstep(0.62 - 0.22 * much, 0.86 - 0.10 * much, t1 * 0.6 + t2 * 0.45 + 0.14 * body - 0.05 * COLOR.g);
		k *= COLOR.a * smoothstep(0.0, 0.25, much);
	} else if (what == 2) {
		// thrown up in one white mass, then it tears into rags and drops
		float t1 = texture(grain_tex, vec2(UV.x * size.x * 0.11 + COLOR.r * 0.7, UV.y * 0.45 + since * 0.10)).b;
		float t2 = texture(grain_tex, vec2(UV.x * size.x * 0.37 - COLOR.r, UV.y * 1.5 + since * 0.22)).b;
		float side = 1.0 - pow(abs(UV.x), 3.0);
		float torn = 0.30 + 0.22 * age;
		k = smoothstep(torn, torn + 0.22, t1 * 0.62 + t2 * 0.45 + 0.10 * side - 0.10) * side;
		k *= smoothstep(0.0, 0.10, age) * smoothstep(3.0, 1.6, age) * 0.85;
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
	ALBEDO = vec3(0.86, 0.95, 1.0) * (light + flash * 0.5);
	ALPHA = clamp(k, 0.0, 1.0) * (what == 0 ? 0.62 : 0.8);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
	FOG.a *= mix(1.0, 0.5, smoothstep(6.0, 24.0, distance(place, CAMERA_POSITION_WORLD)));
}
