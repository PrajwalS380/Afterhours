shader_type spatial;
// The water in the lane's drain: brown, quick, with the lamps in it. UV2.x: how high it stands for the heaviest rain.
render_mode depth_draw_opaque;
#include "kv_wet.gdshaderinc"
varying highp vec3 place;
varying float high;

void vertex() {
	high = UV2.x * pow(running, 0.62);
	VERTEX.y += high;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (high < 0.002) {
		discard;
	}
	vec2 xz = place.xz;
	highp float t = water_clock;
	float across = UV.x;                                               // 0 to 1 over the drain
	float mid = 1.0 - pow(abs(across * 2.0 - 1.0), 3.0);               // slower along the walls
	highp float along = xz.x + t * (0.9 + 0.7 * mid);                  // it runs to the harbour, −x
	float wide = xz.y * 40.0;
	vec2 s = vec2(0.0);
	s.x += sin(along * 14.0 + sin(wide * 0.9) * 1.4) * 0.09 + sin(along * 37.0 + wide * 1.7) * 0.07;
	s.y += sin(along * 9.0 + wide * 2.3) * 0.10 + sin(along * 51.0 - wide * 3.1) * 0.05;
	// every few stones something sticks out: the water folds behind it and stays there
	float stone = fract(sin(floor(xz.x / 0.62) * 91.7) * 4375.5);
	float behind = fract(xz.x / 0.62) - stone * 0.7;
	float fold = step(0.45, stone) * exp(-behind * behind * 60.0) * mid;
	s += vec2(sin(xz.x * 63.0 + t * 1.5), sin(wide * 5.0 + t * 2.0)) * fold * 0.22;
	float foam = smoothstep(0.62, 0.95, fold * (0.6 + 0.5 * sin(along * 33.0 + wide * 4.0)));
	foam = max(foam, smoothstep(0.9, 1.0, abs(across * 2.0 - 1.0)) * 0.35 * smoothstep(0.2, 1.0, sin(along * 11.0)));
	vec3 up = normalize(vec3(-s.x, 1.0, -s.y));
	ALBEDO = mix(vec3(0.040, 0.031, 0.021), vec3(0.30, 0.28, 0.24), foam * 0.6);
	ROUGHNESS = 0.12;
	SPECULAR = 0.0;                                                    // mirrored() does it
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	EMISSION = mirrored(place, normalize(CAMERA_POSITION_WORLD - place), up, 0.16, 1.0 - foam * 0.7);
	kv_shine = 1.0;
}

void light() {
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * LIGHT_COLOR * ATTENUATION / PI;
}
