shader_type spatial;
// A step in the snow (K-44). The plate lies flat on the snow; the hole in it is felt out along the line of sight, so its far wall
// is seen and its near one hides the bottom. INSTANCE_CUSTOM: kind, side, how deep (parts of its size), its own luck.
render_mode cull_back, depth_draw_never;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
varying vec4 own;
varying highp vec3 place;
varying vec3 ray;               // from the eye, in the plate's own metres (parts of its size)

void vertex() {
	own = INSTANCE_CUSTOM;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to = place - CAMERA_POSITION_WORLD;
	vec3 x = MODEL_MATRIX[0].xyz;
	vec3 z = MODEL_MATRIX[2].xyz;
	float s = length(x);
	ray = vec3(dot(to, x) / s, dot(to, normalize(MODEL_MATRIX[1].xyz)), dot(to, z) / s);
}

float egg(vec2 p, vec2 at, vec2 r) {
	return (length((p - at) / r) - 1.0) * min(r.x, r.y);
}

// How far from the edge of the print: below 0 it's trodden in
float print_(vec2 p, float ragged) {
	float d;
	if (own.x < 0.5) {
		p.x *= own.y;
		p.x += p.y * p.y * 0.35 - 0.01;                                           // a foot is bent
		d = min(egg(p, vec2(0.0, -0.10), vec2(0.105, 0.165)), egg(p, vec2(0.0, 0.155), vec2(0.082, 0.090)));
		d = min(d, max(abs(p.x) - 0.062, abs(p.y - 0.05) - 0.12));
	} else {
		d = egg(p, vec2(0.0, 0.07), vec2(0.215, 0.150));
		for (int i = 0; i < 5; i++) {
			float a = (float(i) - 2.0) * 0.42;
			d = min(d, egg(p, vec2(sin(a) * 0.235, 0.07 - cos(a) * 0.235), vec2(0.056, 0.070)));
			d = min(d, egg(p, vec2(sin(a) * 0.315, 0.05 - cos(a) * 0.325), vec2(0.014, 0.030)));       // claws
		}
	}
	return d + ragged;
}

float high(vec2 p) {
	float r = (texture(grain_tex, p * 0.9 + own.w * 7.0).b - 0.5) * 0.05 * (0.4 + own.z);
	float d = print_(p, r);
	float hole = -own.z * smoothstep(0.012, -0.030 - own.z * 0.05, d);
	float rim = 0.011 * (0.3 + own.z) * smoothstep(0.10, 0.015, d) * smoothstep(-0.01, 0.02, d);
	return hole + rim;
}

void fragment() {
	vec2 p = UV - 0.5;
	vec3 r = normalize(ray);
	vec2 step_ = r.xz / max(-r.y, 0.12) * own.z / 9.0;
	float y = 0.0;
	float h = high(p);
	float over = y - h;                 // how far the line of sight is above the snow
	for (int i = 0; i < 9 && h < y - 0.002; i++) {
		over = y - h;
		p += step_;
		y -= own.z / 9.0;
		h = high(p);
	}
	if (h > y) {                        // it went in between two steps: back to where, or the wall shows stairs
		p -= step_ * clamp((h - y) / max(h - y + over, 0.0001), 0.0, 1.0);
	}
	float e = 0.012;
	vec2 slope = vec2(high(p + vec2(e, 0.0)) - high(p - vec2(e, 0.0)), high(p + vec2(0.0, e)) - high(p - vec2(0.0, e))) / (2.0 * e);
	float d = print_(p, 0.0);
	float in_ = smoothstep(0.01, -0.05, d);
	vec3 g = texture(grain_tex, place.xz * 1.3).rgb;
	vec3 c = mix(vec3(0.70, 0.75, 0.81), vec3(0.42, 0.50, 0.62), in_ * smoothstep(0.02, 0.35, own.z)) * (0.92 + 0.16 * g.b);
	// tread and heel, where it isn't too deep to see
	if (own.x < 0.5) {
		c *= 1.0 - 0.16 * in_ * smoothstep(0.35, 0.65, abs(fract(p.y * 21.0) - 0.5) * 2.0);
	}
	ALBEDO = c * 0.80;                  // as bright as the trodden snow it lies on (kv_mountain.gdshader)
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	vec3 n = normalize(vec3(-slope.x * 0.8, 1.0, -slope.y * 0.8));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(MODEL_MATRIX[0].xyz) * n.x + normalize(MODEL_MATRIX[1].xyz) * n.y + normalize(MODEL_MATRIX[2].xyz) * n.z, 0.0)).xyz);
	AO = 1.0 - 0.55 * in_ * smoothstep(0.0, 0.4, own.z);
	AO_LIGHT_AFFECT = 0.5;
	ALPHA = smoothstep(0.115, 0.03, print_(UV - 0.5, (g.b - 0.5) * 0.05)) * (1.0 - smoothstep(30.0, 45.0, distance(place, CAMERA_POSITION_WORLD)));
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
