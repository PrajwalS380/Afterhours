shader_type spatial;
// Glass of shot lamps (K-36): falls by itself, from its first speed (COLOR) and the time it takes (INSTANCE_CUSTOM.w), then lies there.
render_mode cull_disabled, skip_vertex_transform;
#include "kv_fog.gdshaderinc"
uniform highp float clock = 0.0;
uniform highp float began[22];
varying highp vec3 place;
varying flat float own;

void vertex() {
	own = fract(INSTANCE_CUSTOM.x * 7.3 + INSTANCE_CUSTOM.z);
	float s = clamp(clock - began[int(COLOR.w + 0.5)], 0.0, INSTANCE_CUSTOM.w);
	float turn = (INSTANCE_CUSTOM.w - s) * INSTANCE_CUSTOM.z;              // it ends lying flat
	vec3 axis = normalize(vec3(INSTANCE_CUSTOM.x, 0.2, INSTANCE_CUSTOM.y));
	mat3 lies = mat3(MODEL_MATRIX);
	vec3 p = lies * VERTEX;
	vec3 n = normalize(lies * NORMAL);
	float c = cos(turn);
	float q = sin(turn);
	p = p * c + cross(axis, p) * q + axis * dot(axis, p) * (1.0 - c);
	n = n * c + cross(axis, n) * q + axis * dot(axis, n) * (1.0 - c);
	place = MODEL_MATRIX[3].xyz + COLOR.xyz * s - vec3(0.0, 4.9 * s * s, 0.0) + p;
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float edge = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = mix(vec3(0.05, 0.06, 0.055), vec3(0.42, 0.47, 0.45), edge);     // what one sees through it, and its thick green rim
	// each has its own broken faces: one of them always gives back a bit of sky, another one with every step you take
	vec3 up = normalize(CAMERA_POSITION_WORLD - place);
	float glint = pow(0.5 + 0.5 * sin(dot(up, vec3(31.0, 19.0, 37.0)) + own * 40.0), 12.0);
	EMISSION = fog_colour * 6.0 + vec3(0.30, 0.36, 0.40) * glint * 0.55;
	ROUGHNESS = 0.06;
	SPECULAR = 1.0;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
