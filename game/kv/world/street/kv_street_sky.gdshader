shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// A tropical sky for the street (K-55): towers of cloud by day, a closed ceiling in rain, haze lit by a town at night.
uniform vec3 high = vec3(0.12, 0.27, 0.62);
uniform vec3 low = vec3(0.62, 0.72, 0.82);
uniform vec3 cloud = vec3(1.15, 1.08, 0.98);
uniform vec3 cloud_dark = vec3(0.46, 0.52, 0.60);
uniform vec3 sun_way = vec3(-0.52, 0.66, 0.54);
uniform vec3 sun_colour = vec3(3.0, 2.6, 2.0);
uniform float cover : hint_range(0.0, 1.0) = 0.5;

float chance(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 t = fract(p);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(chance(i), chance(i + vec2(1.0, 0.0)), t.x), mix(chance(i + vec2(0.0, 1.0)), chance(i + vec2(1.0, 1.0)), t.x), t.y);
}
float heap(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 6; i++) {
		s += a * soft(p);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 3.1;
		a *= 0.5;
	}
	return s;
}
varying vec3 way;
void vertex() {
	way = VERTEX;                                                          // a ball round the lens
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = 0.0;                                                      // behind everything
}
void fragment() {
	vec3 d = normalize(way);
	float y = max(d.y, 0.0);
	vec3 c = mix(low, high, 1.0 - exp(-y * 3.2));
	vec2 p = d.xz / (y + 0.16) * 0.9;
	float n = heap(p + 7.3);
	float n2 = heap(p + 7.3 + normalize(sun_way.xz) * 0.16);
	float k = smoothstep(0.72 - cover * 0.6, 0.90 - cover * 0.5, n) * smoothstep(0.0, 0.06, d.y);
	vec3 cl = mix(cloud_dark, cloud, clamp(0.55 + (n - n2) * 3.2 + (1.0 - n) * 0.3, 0.0, 1.0));
	cl = mix(low, cl, smoothstep(0.0, 0.35, y));
	c = mix(c, cl, k);
	float s = max(dot(d, normalize(sun_way)), 0.0);
	c += sun_colour * (pow(s, 900.0) * 6.0 * (1.0 - k) + pow(s, 12.0) * 0.10);
	ALBEDO = c;
}
