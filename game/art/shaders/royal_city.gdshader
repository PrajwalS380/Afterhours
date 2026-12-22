shader_type spatial;
render_mode unshaded, shadows_disabled;
// Far towers and hills (D-1556): a dusk haze by distance, warm sky on the sun side, small windows lit in ones and rows.
uniform vec3 sun_dir = vec3(0.32, 0.03, -0.95);
uniform float window_lit = 0.24;
varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float dist = length(wp - CAMERA_POSITION_WORLD);
	vec3 n = normalize(wn);
	float warm = clamp(dot(n, normalize(vec3(sun_dir.x, 0.25, sun_dir.z * -0.35))) * 0.6 + 0.4, 0.0, 1.0);
	vec3 c = mix(vec3(0.02, 0.013, 0.045), vec3(0.12, 0.045, 0.07), warm) * COLOR.rgb;
	float u = abs(n.x) > abs(n.z) ? wp.z : wp.x;
	vec2 g = vec2(u / 2.1, wp.y / 3.4);
	vec2 id = floor(g);
	vec2 f = fract(g);
	float floor_on = hash(vec2(id.y, floor(u / 40.0))) * 0.35;
	float on = step(1.0 - window_lit - floor_on * 0.5, hash(id + floor(wp.xz / 30.0)));
	float pane = step(0.18, f.x) * step(f.x, 0.82) * step(0.28, f.y) * step(f.y, 0.78) * step(abs(n.y), 0.5) * COLOR.a;
	float far_fade = 1.0 - smoothstep(180.0, 700.0, dist) * 0.55;
	vec3 lamp = mix(vec3(1.0, 0.62, 0.26), vec3(1.0, 0.84, 0.6), hash(id * 1.7));
	c += lamp * on * pane * (0.5 + 1.1 * hash(id + 3.1)) * far_fade;
	float haze = 1.0 - exp(-dist * 0.0021);
	float toward = pow(max(dot(normalize(wp - CAMERA_POSITION_WORLD), normalize(sun_dir)), 0.0), 5.0);
	ALBEDO = mix(c, mix(vec3(0.13, 0.05, 0.12), vec3(0.5, 0.22, 0.12), toward), haze * (0.82 - 0.35 * smoothstep(0.0, 160.0, wp.y)));
}
