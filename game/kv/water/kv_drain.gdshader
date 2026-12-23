shader_type spatial;
// The water in the lane's drain: brown, quick, with the lamps in it. UV2.x: how high it stands for the heaviest rain.
render_mode depth_draw_opaque;
#include "kv_wet.gdshaderinc"
#include "res://game/kv/light/kv_fog.gdshaderinc"
varying highp vec3 place;
varying float high;

void vertex() {
	high = UV2.x * pow(running, 0.62);
	VERTEX.y += high;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// x, y: slopes. z: threads of froth, drawn out by the stream and torn where it folds.
vec3 stream(highp float a, float wide) {
	return vec3(sin(a * 14.0 + sin(wide * 0.9) * 1.4) * 0.14 + sin(a * 37.0 + wide * 0.6) * 0.12,
		sin(a * 9.0 + wide * 0.8) * 0.16 + sin(a * 51.0 - wide * 0.9) * 0.09,
		sin(wide * 0.75 + sin(a * 3.1) * 1.8) * 0.5 + sin(wide * 1.7 - sin(a * 7.3 + 1.0) * 2.2) * 0.35 + sin(a * 11.7 + wide * 0.3) * 0.35);
}

void fragment() {
	if (high < 0.002) {
		discard;
	}
	vec2 xz = place.xz;
	highp float t = water_clock;
	float across = UV.x;                                               // 0 to 1 over the drain
	float mid = 1.0 - pow(abs(across * 2.0 - 1.0), 3.0);               // slower along the walls
	float wide = (xz.y - 1.5) * 40.0;
	// Two streams, quick and slow, each with one speed over the whole width. One stream with a changing speed would be
	// drawn out into finer and finer lines the longer the night lasts.
	highp float along = xz.x + t * 1.6;                                // it runs to the harbour, −x
	vec3 quick = stream(along, wide);
	vec3 slow = stream(xz.x * 1.1 + 4.0 + t * 0.9, -wide);
	vec3 both = mix(slow, quick, smoothstep(0.25, 0.85, mid));
	vec2 s = both.xy;
	// every few stones something sticks out: the water folds behind it and stays there
	float stone = fract(sin(floor(xz.x / 0.62) * 91.7) * 4375.5);
	float behind = fract(xz.x / 0.62) - stone * 0.7;
	float fold = step(0.45, stone) * exp(-behind * behind * 60.0) * mid;
	s += vec2(sin(xz.x * 63.0 + t * 1.5), sin(wide * 1.5 + t * 2.0)) * fold * 0.22;
	float foam = smoothstep(0.62, 0.95, fold * (0.6 + 0.5 * sin(along * 33.0 + wide * 1.1)));
	foam = max(foam, smoothstep(0.9, 1.0, abs(across * 2.0 - 1.0)) * 0.35 * smoothstep(0.2, 1.0, sin(along * 11.0)));
	foam = max(foam, smoothstep(0.45, 0.95, both.z) * 0.85);
	vec3 up = normalize(vec3(-s.x, 1.0, -s.y));
	ALBEDO = mix(vec3(0.150, 0.118, 0.078), vec3(0.60, 0.56, 0.48), foam * 0.8);
	ROUGHNESS = 0.12;
	SPECULAR = 0.0;                                                    // mirrored() does it
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	EMISSION = ALBEDO * lit_flat(place) * mix(0.25, 0.6, clamp(high / 0.12, 0.0, 1.0)) * (1.0 + s.x * 1.5 + s.y) + mirrored(place, normalize(CAMERA_POSITION_WORLD - place), up, 0.16, 1.0 - foam * 0.7);
	kv_shine = 1.0;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}

void light() {                                                       // lit_flat() did it: the mesh is as long as the lane
	DIFFUSE_LIGHT += vec3(0.0);
}
