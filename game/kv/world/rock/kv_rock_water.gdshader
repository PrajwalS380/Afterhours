shader_type spatial;
// Water round the rock (K-40). what 0: sheets that run down its faces. what 1: foam on the sea round its foot; `foot` says how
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
varying highp vec3 on;
varying highp vec3 place;

void vertex() {
	on = VERTEX;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float k = 0.0;
	if (what == 0) {
		// a few broad falls where the ledge leads it, and thin threads between; torn on the way down
		float bends = (texture(grain_tex, vec2(UV.x * 0.02, UV.y * 0.07)).b - 0.5) * 3.2 + (texture(grain_tex, vec2(UV.x * 0.09, UV.y * 0.23)).b - 0.5) * 1.1;
		float where = texture(grain_tex, vec2((UV.x + bends) * 0.013, 0.8)).b;
		float broad = smoothstep(0.55 - 0.05 * much, 0.70, where);
		float thread = smoothstep(0.62, 0.72, texture(grain_tex, vec2((UV.x + bends) * 0.071, 0.4)).b) * 0.5;
		float sway = (texture(grain_tex, vec2(UV.x * 0.05, UV.y * 0.05 - now * 0.2)).b - 0.5) * 0.5;
		float t1 = texture(grain_tex, vec2(UV.x * 0.36 + sway, UV.y * 0.060 - now * 0.62)).b;
		float t2 = texture(grain_tex, vec2(UV.x * 0.95 + 0.3 - sway, UV.y * 0.13 - now * 1.05)).b;
		k = max(broad, thread * much) * smoothstep(0.44, 0.74, t1 * 0.6 + t2 * 0.45 + 0.05 * much);
		k *= smoothstep(0.0, 0.12, COLOR.a) * much;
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
