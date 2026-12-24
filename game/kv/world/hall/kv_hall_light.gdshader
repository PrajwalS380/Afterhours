shader_type spatial;
// The lights of the last shelter that everybody has to see through rain and fog (K-30), one draw that only adds light.
// VERTEX = the lamp, UV = corner (-1 … 1), COLOR = its light, COLOR.a × 10 = metres. UV2.x: 0 … 24 a lamp of the crane, 100 burns
// always, 101 since the bell, 200 the beam into the sky (UV.y goes up, UV2.y = its height in metres).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float lit[25];                                   // 0 a free place … 1 taken, more while it goes on
uniform float beam = 0.0;
uniform float full = 0.0;                                // the share of places taken: the beam goes from cold to warm

uniform highp float t = 0.0;
varying flat float kind;
varying vec3 tint;
varying float far;
varying highp float up;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	kind = UV2.x;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - at;
	far = length(to_eye);
	tint = COLOR.rgb;
	float r = COLOR.a * 10.0;
	up = 0.0;
	if (kind > 150.0) {
		vec3 side = normalize(vec3(to_eye.z, 0.0, -to_eye.x) + vec3(1e-5, 0.0, 0.0));
		float h = 0.5 + 0.5 * UV.y;
		up = h * UV2.y;
		at += side * UV.x * mix(0.9, 9.0, h) + vec3(0.0, up, 0.0);
		tint *= mix(vec3(0.62, 0.95, 1.35), vec3(1.25, 0.86, 0.50), full) * beam;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	} else {
		float on = kind < 50.0 ? lit[int(kind + 0.5)] : 1.0 + 0.06 * sin(t * 7.0 + VERTEX.x * 9.0) + 0.04 * sin(t * 13.0 + VERTEX.z * 5.0);
		if (kind < 50.0) {                                 // a free place is a small cold point, a taken one a warm lamp
			tint = mix(vec3(0.16, 0.36, 0.44), tint, clamp(on, 0.0, 1.0)) * max(on, 1.0);
			r *= mix(0.55, 1.0, clamp(on, 0.0, 1.0));
		} else {
			tint *= on * (kind > 100.5 ? beam : 1.0);
		}
		r = max(r, far * 0.0098 * (kind < 50.0 ? mix(0.62, 1.0, clamp(on, 0.0, 1.0)) : 0.35));      // still a lamp from the harbour
		vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
		v += normalize(-v) * 0.10;                           // before its own glass
		v.xy += UV * r;
		VERTEX = (inverse(MODELVIEW_MATRIX) * vec4(v, 1.0)).xyz;
	}
}

void fragment() {
	if (kind > 150.0) {
		float edge = exp(-UV.x * UV.x * 6.5) * smoothstep(1.0, 0.75, abs(UV.x));
		float rain = 0.88 + 0.24 * dice(floor(vec2(UV.x * 34.0, up * 3.0 + t * 22.0)));     // drops cross the light
		ALBEDO = tint * edge * rain * exp(-up * 0.035) * smoothstep(0.0, 1.5, up + 0.6);
	} else {
		float q = length(UV);
		ALBEDO = tint * (pow(max(1.0 - q, 0.0), 2.6) * 0.75 + smoothstep(0.26, 0.10, q) * 1.6);
	}
}
