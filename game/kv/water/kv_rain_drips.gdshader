shader_type spatial;
// Drips from real edges, still for 4 minutes after rain. VERTEX: the edge. UV corner, UV2 (own number, metres
// to fall). One quad is first the hanging drop, then the falling one, then its ring.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
#include "kv_rain.gdshaderinc"
uniform float reach = 25.0;
uniform float drip : hint_range(0.0, 1.0) = 1.0;
varying vec3 light;
varying flat float ring;                     // below 0: a drop. 0 to 1: age of the ring

void vertex() {
	highp vec3 edge = VERTEX;
	vec2 corner = UV;
	float own = UV2.x;
	float deep = UV2.y;
	highp vec3 eye = CAMERA_POSITION_WORLD;
	float down_s = sqrt(deep / 4.9);
	float hang_s = 0.35 + own * 0.9;
	float all_s = hang_s + down_s + 0.3;
	highp float n = clock / all_s + own * 13.0;
	float t = fract(n) * all_s;
	float shows = step(dice(vec2(own * 517.0, mod(floor(n), 2048.0))), drip);
	float far = distance(edge.xz, eye.xz);
	ring = -1.0;
	light = vec3(0.0);
	if (shows == 0.0 || far > reach) {
		VERTEX = eye - vec3(0.0, 1000.0, 0.0);
	} else {
		highp vec3 at = edge;
		float half_long = 0.004;
		float w = 0.0028;
		if (t < hang_s) {
			w *= sqrt(t / hang_s);
			half_long = w * 1.3;
			at.y -= half_long;
		} else if (t < hang_s + down_s) {
			float f = t - hang_s;
			half_long = max(0.0036, 9.8 * f * 0.011 * speed);
			at.y -= min(4.9 * f * f, deep - half_long);
		} else {
			ring = (t - hang_s - down_s) / 0.3;
			at.y -= deep - 0.008;
		}
		highp vec3 rel = at - eye;
		float d = length(rel);
		if (ring < 0.0) {
			float dot_m = dot_size(PROJECTION_MATRIX, d, VIEWPORT_SIZE.y);
			float seen = max(w, dot_m * 0.6);
			vec3 across = normalize(cross(rel, vec3(0.0, 1.0, 0.0)) + vec3(1e-5));
			VERTEX = at + across * seen * corner.x + vec3(0.0, half_long * corner.y, 0.0);
			light = light_on(at, eye) * 2.2 * (w / seen);
		} else {
			VERTEX = at + vec3(corner.x, 0.0, corner.y) * 0.07;
			light = light_on(at, eye) * 0.9;
		}
		light *= (1.0 - smoothstep(0.7, 1.0, far / reach)) * through_fog(d);
	}
}

void fragment() {
	float a;
	if (ring < 0.0) {
		a = (1.0 - UV.x * UV.x) * (1.0 - UV.y * UV.y);
	} else {
		a = smoothstep(0.16, 0.0, abs(length(UV) - sqrt(ring) * 0.85)) * (1.0 - ring) * (1.0 - ring);
	}
	ALBEDO = light * a;
}
