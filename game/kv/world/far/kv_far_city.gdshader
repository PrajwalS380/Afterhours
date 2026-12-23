shader_type spatial;
// All far houses and the ground they stand on, one draw. UV = metres on the wall, UV2 = (size of a window cell, how many
// are lit), COLOR = (own number, warm or cold light, 1 = ground). Windows go on and off slowly.
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 haze_colour = vec3(0.021, 0.022, 0.024);
uniform float haze = 0.00042;
uniform float loom = 1.6;                 // far things are drawn a little higher, as an eye remembers them
uniform vec3 bolt_way = vec3(-1.0, 0.0, 0.0);
uniform float flash = 0.0;
uniform float now = 0.0;
varying float far;
varying vec3 out_way;
varying float gone;                       // into the fog of the lanes

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	vec3 w = VERTEX;
	far = length(w.xz - CAMERA_POSITION_WORLD.xz);
	w.y *= mix(1.0, loom, smoothstep(500.0, 2000.0, far));
	out_way = NORMAL;
	vec3 to = w - CAMERA_POSITION_WORLD;
	gone = fog_far(normalize(to), length(to), CAMERA_POSITION_WORLD);
	VERTEX = w;
}

void fragment() {
	float ground = COLOR.b;
	float own = floor(COLOR.r * 255.0 + 0.5) / 255.0;
	float sky = 0.5 + 0.5 * out_way.y;
	vec3 paint = mix(vec3(0.0085, 0.0074, 0.0066), vec3(0.0052, 0.0082, 0.0096), fract(own * 7.3));
	vec3 wall = mix(paint, vec3(0.013, 0.016, 0.020), step(0.9, out_way.y)) * (0.6 + 0.8 * own);
	wall *= 0.72 + 0.56 * texture(noise, UV * vec2(0.021, 0.006) + own).r;      // rain streaks
	wall += vec3(0.50, 0.60, 0.85) * flash * (0.02 + 0.22 * max(dot(out_way, normalize(bolt_way + vec3(0.0, 0.5, 0.0))), 0.0));
	vec2 cell = UV / UV2.x;
	vec2 id = floor(cell);
	vec2 f = fract(cell);
	float h = hash(id + floor(own * 91.0));
	float when = floor(now / 47.0 + h * 9.0);
	float side = step(0.5, 1.0 - ground) * step(abs(out_way.y), 0.5);
	float on = step(hash(id + floor(own * 237.0) + when * 3.0), UV2.y) * side;
	vec2 e = fwidth(cell) + 0.02;
	vec2 in_window = smoothstep(vec2(0.26) - e, vec2(0.26) + e, f) * smoothstep(vec2(0.26) - e, vec2(0.26) + e, 1.0 - f);
	vec3 light = mix(vec3(1.0, 0.62, 0.27), vec3(0.62, 0.86, 1.0), step(1.0 - COLOR.g, h)) * (0.35 + 0.65 * hash(id.yx + 5.0));
	float pane = in_window.x * in_window.y;
	float near = step(UV2.x, 4.0) * smoothstep(0.10, 0.02, e.x);
	wall *= 1.0 - 0.6 * pane * side * step(UV2.x, 8.0);                          // a dark window is darker than its wall
	vec2 bars = smoothstep(vec2(0.015), vec2(0.03), abs(f - vec2(0.5, 0.58)));    // frame, curtain, a room's falling light
	light *= mix(1.0, bars.x * bars.y * mix(0.35, 1.0, step(0.36 + 0.2 * h, f.x)) * mix(0.55, 1.1, f.y), near);
	float thin = exp(-far * haze);
	vec3 c = mix(haze_colour * (1.0 + 3.0 * flash), wall, thin);
	c += light * on * pane * mix(0.62, 0.42, near) * sqrt(thin);
	ALBEDO = mix(c, fog_colour, gone);
}
