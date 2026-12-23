shader_type spatial;
// At most five drops on the camera, never in the middle (chapter 49). Placed right on the screen. Can be turned off.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
#include "kv_rain.gdshaderinc"
uniform float drops : hint_range(0.0, 1.0) = 0.0;
varying vec3 light;
varying float seen;

void vertex() {
	float own = VERTEX.x;
	highp float t = clock / 5.0 + own * 9.0;
	highp float turn = mod(floor(t), 1024.0);
	float age = fract(t);
	float side = dice(vec2(own * 91.0, turn)) < 0.5 ? -1.0 : 1.0;
	vec2 at = vec2(side * (0.5 + 0.45 * dice(vec2(turn, own * 37.0))), dice(vec2(own * 53.0, turn + 5.0)) * 1.7 - 0.7);
	at.y -= max(age - 0.35, 0.0) * 0.35 * own;                          // the heavy ones slide
	float big = 0.014 + 0.018 * dice(vec2(turn, own * 71.0));
	seen = step(dice(vec2(own * 29.0, turn + 3.0)), drops) * smoothstep(0.0, 0.02, age) * (1.0 - smoothstep(0.55, 1.0, age));
	light = light_on(CAMERA_POSITION_WORLD + CAMERA_DIRECTION_WORLD * 2.0, CAMERA_POSITION_WORLD);
	vec2 screen = at + UV * big * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.15);
	POSITION = vec4(screen, 0.5, 1.0);
	if (seen <= 0.0) {
		POSITION = vec4(3.0, 3.0, 0.5, 1.0);
	}
}

void fragment() {
	// a drop turns the picture upside down: dark where the sky would be, light at its foot
	float r = length(UV);
	float body = smoothstep(1.0, 0.8, r);
	float foot = smoothstep(0.1, 0.9, -UV.y) * smoothstep(1.0, 0.7, r);
	float glint = smoothstep(0.28, 0.05, length(UV - vec2(-0.35, 0.4)));
	ALBEDO = light * (0.25 + 1.4 * foot + 2.0 * glint);
	ALPHA = body * seen * (0.22 + 0.35 * foot + 0.4 * glint);
}
