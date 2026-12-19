shader_type spatial;
// Drips off the roofs in the rain (realism pass, D-1253): water running off a roof's edge falls in beads. Each strip
// hangs from a roof edge to the ground; beads fall down it at a steady pace, each strip with its own rhythm, and only
// some of the strips drip at all. Unshaded, faces the camera like the rain streaks, fades with distance and stops
// when it isn't raining (the `rain_amount` global, set by Weather).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

global uniform float rain_amount;
uniform vec4 tint : source_color = vec4(0.78, 0.84, 0.95, 0.7);
uniform float bead_gap = 1.1;       // metres between beads on a strip
uniform float fall_speed = 5.5;     // metres a second (they start slow; this is the average)
varying float cam_d;
varying float seed;
varying float height_m;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)) * length(MODEL_MATRIX[0].xyz), 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
			MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	cam_d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	seed = hash(MODEL_MATRIX[3].xz);
	height_m = length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	// UV.y: 0 at the roof edge, 1 at the ground. Distance fallen in metres:
	float fallen = UV.y * height_m;
	float active = step(0.45, seed);                       // about half the strips drip
	float t = TIME * fall_speed / bead_gap + seed * 17.0;
	float phase = fract(fallen / bead_gap - t);            // 0 just behind a bead, rising up its tail
	float bead = smoothstep(0.8, 0.985, phase) * (1.0 - smoothstep(0.985, 1.0, phase));
	float tail = smoothstep(0.55, 0.985, phase) * 0.25;
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	across = across * across;
	float ends = smoothstep(0.0, 0.25, fallen) * (1.0 - smoothstep(height_m - 0.15, height_m, fallen));
	float near = smoothstep(0.6, 2.0, cam_d);
	float far = 1.0 - smoothstep(22.0, 32.0, cam_d);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * max(bead, tail) * across * ends * near * far * active * clamp(rain_amount * 1.4, 0.0, 1.0);
}
