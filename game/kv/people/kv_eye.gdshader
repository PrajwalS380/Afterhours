shader_type spatial;
// The eye: a clear dome over a brown ring that lies deeper, a wet line, and the shade of the lids (baked into the points: kv_face.py).
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 iris : source_color = vec3(0.16, 0.075, 0.035);
const vec2 MID_A = vec2(0.705, 0.297);
const vec2 MID_B = vec2(0.290, 0.708);

void fragment() {
	vec2 mid = distance(UV, MID_A) < distance(UV, MID_B) ? MID_A : MID_B;
	vec2 d = (UV - mid) / 0.1165;
	float r = length(d);
	vec3 white = texture(albedo_tex, UV).rgb;
	white = white * vec3(0.86, 0.80, 0.74) * (1.0 - 0.35 * smoothstep(1.2, 2.3, r));
	float ray = 0.5 + 0.5 * sin(atan(d.y, d.x) * 34.0 + sin(r * 9.0) * 1.5);
	vec3 ring = iris * (0.55 + 0.75 * smoothstep(0.95, 0.45, r) + 0.35 * ray * smoothstep(0.35, 0.6, r));
	ring *= 1.0 - 0.80 * smoothstep(0.80, 0.98, r);            // the dark rim
	ring *= smoothstep(0.30, 0.37, r);                         // the pupil, wide at night
	vec3 c = mix(ring, white, smoothstep(0.93, 1.06, r));
	float shade = COLOR.r;
	ALBEDO = c * mix(0.10, 1.0, smoothstep(0.05, 0.75, shade));
	ROUGHNESS = mix(0.05, 0.16, smoothstep(0.9, 1.3, r));
	SPECULAR = 0.6 * smoothstep(0.02, 0.35, shade);
}
