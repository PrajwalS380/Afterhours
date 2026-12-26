shader_type spatial;
// Dust in the light of windows and lamps (K-50). COLOR: the light, a: how much. UV: across and along, 0 at the lamp.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

varying vec3 place;

float chance(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float cloud(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(chance(i), chance(i + vec3(1, 0, 0)), f.x), mix(chance(i + vec3(0, 1, 0)), chance(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(chance(i + vec3(0, 0, 1)), chance(i + vec3(1, 0, 1)), f.x), mix(chance(i + vec3(0, 1, 1)), chance(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	float a = smoothstep(0.0, 0.55, side) * smoothstep(1.0, 0.25, UV.y) * smoothstep(0.0, 0.06, UV.y);
	a *= 0.45 + 0.75 * cloud(place * 1.3 + vec3(TIME * 0.05, -TIME * 0.03, TIME * 0.04));
	a *= smoothstep(0.3, 1.8, distance(place, CAMERA_POSITION_WORLD));       // never a white wall before the eye
	ALBEDO = COLOR.rgb * COLOR.a * a;
}
