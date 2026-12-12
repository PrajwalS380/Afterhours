shader_type spatial;
// Burning wood and charcoal (D-1274): black char split into a crazed pattern of small blocks, the cracks between
// them glowing orange; the glow breathes slowly and unevenly, as a draught moves over the fire. Vertex colour is
// the char colour; its alpha is how hot the piece is (0 = cold char, 1 = the heart of the fire).
render_mode cull_back;

varying vec3 lp;

float hash3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float heat = COLOR.a;
	// Alligator char: thin lines where the noise crosses its middle, at two scales.
	float n1 = vnoise(lp * 70.0);
	float n2 = vnoise(lp * 28.0 + 3.7);
	float crack = max(1.0 - smoothstep(0.0, 0.07, abs(n1 - 0.5)), 0.7 * (1.0 - smoothstep(0.0, 0.05, abs(n2 - 0.5))));
	float breath = 0.6 + 0.4 * sin(TIME * 1.3 + vnoise(lp * 4.0 + vec3(0.0, TIME * 0.35, 0.0)) * 6.28);
	float glow = heat * (crack * 0.85 + 0.18 * heat * heat) * breath;
	vec3 ash = vec3(0.42, 0.4, 0.38);
	float grey = smoothstep(0.62, 0.8, vnoise(lp * 26.0 + 9.0)) * (1.0 - heat) * 0.6;   // white ash on the cooler char
	ALBEDO = mix(COLOR.rgb, ash, grey) * (1.0 - crack * heat * 0.8);
	ROUGHNESS = 0.95;
	EMISSION = (vec3(1.0, 0.26, 0.04) * glow * 1.6 + vec3(1.0, 0.6, 0.22) * glow * glow * 1.0);
}
