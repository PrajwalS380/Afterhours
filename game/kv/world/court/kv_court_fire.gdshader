shader_type spatial;
// A small open fire (K-20): flames, embers, sparks and the kettle's steam, all in one draw that only adds light.
// UV2.x: what it is (0 a flame, 1 an ember, 2 a spark, 3 steam). UV2.y: its own number 0 … 1.
// Flames, sparks and steam are cards: VERTEX = their foot, UV = corner (-1 … 1, 0 … 1), COLOR.rg = half width and height in metres.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/kv/light/kv_fog.gdshaderinc"
uniform highp float t = 0.0;                             // the lamps' clock. It stands at 3:17, and so does the fire
uniform float burns = 1.0;
varying flat vec2 what;
varying highp vec3 place;
varying float life;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1.0, 0.0)), f.x), mix(dice(i + vec2(0.0, 1.0)), dice(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	what = UV2;
	life = 0.0;
	if (UV2.x < 0.5 || UV2.x > 1.5) {
		vec3 foot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 to_eye = CAMERA_POSITION_WORLD - foot;
		vec3 side = normalize(vec3(to_eye.z, 0.0, -to_eye.x) + vec3(1e-5, 0.0, 0.0));
		vec2 size = COLOR.rg;
		vec3 up = vec3(0.0, 1.0, 0.0);
		if (UV2.x > 2.5) {                               // steam: rises, gets wide, goes
			life = fract(t * 0.35 + UV2.y);
			foot += vec3(0.05 * life + 0.02 * sin(t * 1.3 + UV2.y * 40.0), 0.34 * life, 0.03 * sin(t * 0.9 + UV2.y * 20.0));
			size *= 0.35 + life;
		} else if (UV2.x > 1.5) {                        // a spark: up, round, out
			float every = 1.7 + UV2.y * 2.1;
			float turn = floor(t / every + UV2.y * 7.0);
			life = fract(t / every + UV2.y * 7.0);
			float a = dice(vec2(turn, UV2.y)) * TAU;
			foot += vec3(cos(a + life * 5.0), 0.0, sin(a + life * 5.0)) * (0.05 + 0.16 * life) + vec3(0.0, 1.15 * life * (0.6 + 0.4 * UV2.y), 0.0);
			up = normalize(cross(to_eye, side));
			up *= sign(up.y);
			life = life < 0.75 && dice(vec2(turn, UV2.y + 3.0)) > 0.35 ? life : 1.0;
		} else {
			size.y *= 0.86 + 0.10 * sin(t * 1.7 + UV2.y * 9.0) + 0.08 * sin(t * 2.9 + UV2.y * 23.0) + 0.09 * sin(t * 13.0 + UV2.y * 31.0);
		}
		vec3 p = foot + side * UV.x * size.x + up * UV.y * size.y;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	}
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = vec3(0.0);
	if (what.x < 0.5) {
		float y = UV.y;
		float x = UV.x + (cloud(vec2(what.y * 17.0, y * 2.2 - t * 1.9)) - 0.5) * 1.5 * y;
		float wide = 0.62 * pow(max(1.0 - y, 0.0), 0.62) * smoothstep(-0.12, 0.22, y);
		float body = 1.0 - smoothstep(0.0, 1.0, abs(x) / max(wide, 0.01));
		float tongue = cloud(vec2(x * 2.6 + what.y * 31.0, y * 3.2 - t * 2.6)) * 0.65 + cloud(vec2(x * 6.0 + what.y * 7.0, y * 7.0 - t * 5.0)) * 0.35;
		float heat = body * (0.55 + 0.9 * tongue) - y * 0.42;
		float a = smoothstep(0.12, 0.42, heat);
		c = mix(vec3(0.75, 0.10, 0.012), vec3(1.0, 0.42, 0.07), smoothstep(0.15, 0.5, heat));
		c = mix(c, vec3(1.0, 0.78, 0.36), smoothstep(0.5, 0.95, heat));
		c *= a * (0.55 + 0.9 * smoothstep(0.2, 0.9, heat));
		c = mix(c, vec3(0.05, 0.09, 0.35) * a, (1.0 - smoothstep(0.0, 0.10, y)) * 0.6);
	} else if (what.x < 1.5) {                           // embers breathe
		float crack = cloud(place.xz * 55.0 + place.y * 40.0);
		float breath = 0.65 + 0.35 * sin(t * 0.9 + crack * 9.0);
		c = mix(vec3(0.55, 0.045, 0.004), vec3(1.0, 0.36, 0.05), smoothstep(0.45, 0.85, crack)) * smoothstep(0.30, 0.7, crack) * breath * COLOR.a * 0.55;
	} else if (what.x < 2.5) {
		vec2 q = vec2(UV.x, UV.y * 2.0 - 1.0);
		c = vec3(1.0, 0.40, 0.08) * 2.0 * smoothstep(1.0, 0.0, length(q)) * (1.0 - smoothstep(0.3, 0.75, life));
	} else {
		vec2 q = vec2(UV.x, UV.y * 2.0 - 1.0);
		float puff = cloud(q * 1.8 + vec2(what.y * 19.0, -t * 0.7));
		c = vec3(0.30, 0.20, 0.13) * 0.20 * smoothstep(1.0, 0.1, length(q)) * puff * smoothstep(0.0, 0.15, life) * (1.0 - life);
	}
	ALBEDO = c * burns * exp(-fog_along(place, CAMERA_POSITION_WORLD));
}
