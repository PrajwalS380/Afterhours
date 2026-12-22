shader_type spatial;
// A campfire flame (D-1274): a soft tongue that always turns to face you (round its own upright), rising and
// splitting into licks that tear off at the top. Hottest and palest at the root, orange through the body, a thin
// red at the tips; the shape flows upward all the time and no two flames share a pattern. Additive and unshaded.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform float seed = 0.0;
uniform float speed = 1.0;
uniform float gain = 1.0;                 // dimmer where the scene's exposure is high (D-1556)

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
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return s;
}

void vertex() {
	// Turn to the camera round the upright only (like a Y billboard), keeping the quad's own size.
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 right = normalize(cross(up, INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(INV_VIEW_MATRIX[0].xyz, up));
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * sx, 0.0), vec4(up * sy, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float y = 1.0 - UV.y;                     // 0 at the root … 1 at the top of the quad
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * 1.7 * speed + seed * 13.0;
	vec2 q = vec2(x * 1.6 + seed * 5.0, y * 2.4 - t);
	float n = fbm(q);
	float m = fbm(q * 2.1 + vec2(0.0, -t * 0.6));
	// Sway: the whole tongue leans and wanders more the higher it goes.
	float bend = (n - 0.5) * 0.9 * y + sin(t * 0.7 + seed) * 0.08 * y;
	float w = pow(max(1.0 - y, 0.0), 0.65) * (0.55 + 0.6 * n);
	float d = abs(x - bend) / max(w, 0.001);
	float body = smoothstep(1.0, 0.45, d);
	float top = 1.0 - smoothstep(0.45, 0.95, y + (m - 0.5) * 0.55);    // licks tearing off at ragged heights
	float root = smoothstep(0.0, 0.12, y);
	float a = body * top * root;
	float core = smoothstep(0.55, 0.0, d) * pow(max(1.0 - y, 0.0), 1.6) * root;
	vec3 red = vec3(0.75, 0.12, 0.02);
	vec3 orange = vec3(1.0, 0.42, 0.08);
	vec3 pale = vec3(1.0, 0.86, 0.55);
	float heat = clamp(a * (1.1 - y) + core * 0.9, 0.0, 1.0);
	vec3 col = mix(red, orange, smoothstep(0.05, 0.45, heat));
	col = mix(col, pale, smoothstep(0.5, 0.95, heat));
	ALBEDO = col * a * (1.3 + core * 2.2) * gain;
}
