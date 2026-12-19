shader_type spatial;
// Campfire smoke (D-1274): a faint grey column that turns to face you, rising slowly, curling and widening as it
// climbs and thinning out to nothing. Lit from below by the fire, so its root is warm. Drawn see-through, never
// thick enough to hide a face.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.07 + vec2(4.1, 1.3);
		a *= 0.5;
	}
	return s;
}

void vertex() {
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 right = normalize(cross(up, INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(INV_VIEW_MATRIX[0].xyz, up));
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * sx, 0.0), vec4(up * sy, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * 0.35 + seed * 7.0;
	float drift = (fbm(vec2(y * 1.3 - t * 0.5, seed)) - 0.5) * 0.7 * y;
	float w = 0.18 + 0.75 * y;
	float d = abs(x - drift) / w;
	float puff = fbm(vec2(x * 2.2 + seed, y * 3.0 - t * 1.6));
	float a = smoothstep(1.0, 0.2, d) * smoothstep(0.0, 0.15, y) * (1.0 - smoothstep(0.35, 1.0, y));
	a *= smoothstep(0.3, 0.75, puff);
	vec3 col = mix(vec3(0.3, 0.17, 0.09), vec3(0.07, 0.07, 0.075), smoothstep(0.05, 0.35, y));
	ALBEDO = col;
	ALPHA = a * 0.12;
}
