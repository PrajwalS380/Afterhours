shader_type spatial;
// Water that runs down walls below edges, and curtains where a gutter is broken. UV: metres along and down.
// UV2: own number, 1 = curtain. COLOR.r: 1 at the edge, 0 where it ends.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
#include "kv_rain.gdshaderinc"
uniform float reach = 25.0;
uniform float running : hint_range(0.0, 1.0) = 1.0;
varying vec3 light;

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1.0, 0.0)), f.x), mix(dice(i + vec2(0.0, 1.0)), dice(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	highp vec3 eye = CAMERA_POSITION_WORLD;
	float far = distance(VERTEX, eye);
	light = light_on(VERTEX, eye) * (1.0 - smoothstep(0.6, 1.0, far / reach)) * through_fog(far) * running;
}

void fragment() {
	vec2 p = UV;
	highp float t = mod(clock, 512.0);
	float a;
	if (UV2.y > 0.5) {
		// falling threads: they pull apart on the way down
		float gone = 1.0 - COLOR.r;
		float thread = soft(vec2(p.x * 42.0 + UV2.x * 90.0, p.y * 0.7 - t * 3.0));
		float lumps = soft(vec2(p.x * 26.0 + 7.0, sqrt(p.y + 0.05) * 9.0 - t * 7.0));
		a = smoothstep(0.35 + gone * 0.25, 0.95, thread * 0.6 + lumps * 0.5) * 1.1;
	} else {
		float wind = (soft(vec2(p.y * 2.3, UV2.x * 40.0)) - 0.5) * 0.09;
		float lane = soft(vec2((p.x + wind) * 21.0, UV2.x * 57.0));
		float film = soft(vec2((p.x + wind) * 21.0, p.y * 3.0 - t * (0.7 + UV2.x)));
		a = smoothstep(0.62, 0.86, lane) * (0.25 + 0.75 * film * film) * COLOR.r * 0.5;
	}
	ALBEDO = light * a * (UV2.y > 0.5 ? 2.5 : 1.6);
}
