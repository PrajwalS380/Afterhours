// The cone of light under a lamp or in front of headlights (Realism Book Ch 15.1, 17.2): on phones there is no
// real volumetric fog, so a soft cone is drawn instead. Rain is only visible inside it (C-07, D-3011): two curtains of
// hair-thin streaks at different depths, leaning with the wind, brightest near the lamp and gone at the cone's edge;
// under the lamp's head a small cloud of fine spray. Streaks too thin for the screen fade out, they never flicker.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.56, 0.24);
uniform float energy = 0.16;
uniform float height = 6.0;          // the cone mesh's height; the light is at the top (+y)
uniform float rain : hint_range(0.0, 1.0) = 1.0;
global uniform float rain_amount;
#include "res://game/art/shaders/rain_cover.gdshaderinc"

varying vec3 lp;
varying float open_sky;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

// One curtain of drops: `n` lanes round the cone, streaks `len` metres long.
float curtain(float turn, float y, float n, float len, float speed, float seed) {
	float x = turn * n + y * 0.35;                                  // the wind's lean
	float lane = floor(x);
	float r = h21(vec2(lane, seed));
	float w = fwidth(turn) * n;
	float thin = max(0.05, w * 0.7);
	float line = smoothstep(thin, 0.0, abs(fract(x) - 0.2 - 0.6 * r)) * min(1.0, 0.05 / thin * 1.6);
	float t = y / len + TIME * speed * (0.85 + 0.3 * r) / len + r * 17.0;
	float drop = step(0.62, h21(vec2(lane, floor(t) + seed)));
	float tail = fract(t);
	return line * drop * smoothstep(0.0, 0.15, tail) * (1.0 - tail) * 1.6;
}

void vertex() {
	lp = VERTEX;
	open_sky = 1.0 - rain_covered(MODEL_MATRIX[3].xyz);              // a lamp or a marker under a roof has no rain in it (C-09)
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float body = pow(facing, 2.0);                                  // soft edges, no hard cone outline
	float along = clamp(lp.y / height + 0.5, 0.0, 1.0);             // 1 at the lamp, 0 on the ground
	float fall = mix(0.12, 1.0, along * along) * smoothstep(1.0, 0.92, along);
	float near = smoothstep(1.5, 8.0, length(VERTEX));              // fade out when the camera is inside the cone
	float wet = rain * open_sky * smoothstep(0.02, 0.5, rain_amount);
	// the angle round the cone, measured from the side nearest the viewer so its seam is never seen
	vec3 to_eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	float turn = atan(lp.z, lp.x) - atan(to_eye.z, to_eye.x);
	turn = fract(turn / 6.2832 + 0.5) - 0.5;
	float lp_y = lp.y;
	float drops = 0.0;
	if (wet > 0.0) {
		float side = FRONT_FACING ? 0.0 : 31.0;
		drops = curtain(turn, lp_y, 90.0, 0.55, 8.5, side + 3.0) + 0.6 * curtain(turn, lp_y, 170.0, 0.35, 7.5, side + 8.0);
	}
	float spray = wet * pow(along, 6.0) * smoothstep(1.0, 0.9, along) * (0.8 + 0.4 * sin(TIME * 1.3 + lp.y * 3.0 + turn * 9.0));
	ALBEDO = near * color * energy * body * (fall * (0.7 + drops * 8.0 * wet) + spray * 1.6);
}
