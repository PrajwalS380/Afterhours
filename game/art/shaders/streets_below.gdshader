// D-1600: the city's streets seen from a roof: a grid of roads with pools of lamp light, traffic crawling along them
// (white one way, red the other), dark blocks between. One flat sheet far below; no lights, no lava.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float block = 38.0;
varying vec3 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

vec3 road(vec2 p, float lane_seed) {
	float id = floor(p.x / block + 0.5);
	float x = p.x - id * block;                                  // metres off this road's middle
	float on = smoothstep(6.5, 5.5, abs(x));
	float cell = floor(p.y / 16.0);
	float y = fract(p.y / 16.0) - 0.5;
	float side = hash(vec2(id, cell)) > 0.5 ? 1.0 : -1.0;
	vec2 to_lamp = vec2(x - side * 4.0, y * 16.0);
	float lamp = exp(-dot(to_lamp, to_lamp) * 0.011);
	vec3 c = vec3(0.62, 0.45, 0.25) * lamp * (on * 0.8 + 0.2);
	float dir = x > 0.0 ? 1.0 : -1.0;                            // keep left
	float speed = 5.0 + 4.0 * hash(vec2(id, dir + lane_seed));
	float q = p.y + dir * TIME * speed + hash(vec2(id, lane_seed)) * 90.0;
	float car = floor(q / 13.0);
	float has = step(0.45, hash(vec2(car, id * 3.1 + dir)));
	float cy = (fract(q / 13.0) - 0.5) * 13.0;
	float spot = exp(-(cy * cy * 0.55 + pow(abs(abs(x) - 2.6), 2.0) * 0.9)) * has * on;
	c += (dir > 0.0 ? vec3(0.62, 0.6, 0.5) : vec3(0.42, 0.045, 0.02)) * spot;
	return c;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = vec3(0.012, 0.013, 0.017);
	c += road(wp.xz, 1.0) + road(wp.zx + vec2(11.0, 4.0), 2.0);
	float d = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	ALBEDO = mix(c, vec3(0.05, 0.043, 0.038), smoothstep(60.0, 330.0, d));
}
