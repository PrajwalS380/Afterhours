shader_type spatial;
// One layer of falling drops around the camera (chapter 49), one draw: each quad finds its place from its own number.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float reach = 6.0;
uniform float fall = 9.0;

void vertex() {
	vec3 home = fract(sin(vec3(float(INSTANCE_ID) * 12.99, float(INSTANCE_ID) * 78.23, float(INSTANCE_ID) * 37.72)) * 43758.5);
	vec3 box = vec3(reach * 2.0, 8.0, reach * 2.0);
	vec3 at = home * box + vec3(0.8, -fall, 0.0) * TIME;
	vec3 rel = mod(at - CAMERA_POSITION_WORLD, box) - box * 0.5;
	vec3 across = normalize(cross(rel, vec3(0.0, 1.0, 0.0)) + vec3(1e-4));
	VERTEX = CAMERA_POSITION_WORLD + rel + across * VERTEX.x + normalize(vec3(-0.09, 1.0, 0.0)) * VERTEX.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = vec3(0.10, 0.11, 0.12) * (1.0 - abs(UV.x - 0.5) * 2.0);
}
