shader_type spatial;
// Rain that hangs in the air around somebody who stopped (K-34): the time there stands. When they wake, it falls.
// VERTEX: x, z the drop's place in a ring from 0 to 1, y its height. UV: the corner. INSTANCE_CUSTOM: s since they woke (−1: not yet), own number, how much is shown.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
#include "res://game/kv/water/kv_rain.gdshaderinc"
#include "res://game/kv/light/kv_fog.gdshaderinc"
varying vec3 light;

void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	highp vec3 at = VERTEX;
	float woke = INSTANCE_CUSTOM.x;
	if (woke > 0.0) {
		at.y -= 4.9 * woke * woke;
	}
	float far = distance(at, eye);
	float gone = step(MODEL_MATRIX[3].y, at.y) * INSTANCE_CUSTOM.z * smoothstep(0.5, 1.2, far) * smoothstep(26.0, 14.0, far);
	light = (light_on(at, eye) * 3.5 + vec3(0.10, 0.12, 0.14)) * through_fog(far) * gone;
	float size = max(0.0085, far * 0.0011);
	light *= 0.0085 / size;
	vec3 across = normalize(cross(at - eye, vec3(0.0, 1.0, 0.0)) + vec3(1e-5));
	vec3 high = normalize(cross(across, at - eye));
	VERTEX = gone > 0.0 ? at + (across * (UV.x * 2.0 - 1.0) + high * (UV.y * 2.0 - 1.0)) * size : eye - vec3(0.0, 1000.0, 0.0);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float rim = smoothstep(1.0, 0.75, r) * (0.25 + 0.75 * smoothstep(0.35, 0.9, r));      // the world upside down in it: a bright edge
	float spark = smoothstep(0.45, 0.0, distance(q, vec2(-0.3, 0.4)));
	ALBEDO = light * (rim + 1.8 * spark);
}
