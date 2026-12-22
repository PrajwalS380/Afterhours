shader_type spatial;
// Carved palace stone (D-1556): ivory marble with faint veins, worn darker in its hollows, a soft glow where light
// enters the edges. The part's own colour comes from its vertices.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 op;
varying vec3 on;

void vertex() {
	op = VERTEX;
	on = NORMAL;
}

void fragment() {
	vec3 w = pow(abs(on), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec2 a = abs(on.x) > 0.7 ? op.zy : (abs(on.y) > 0.7 ? op.xz : op.xy);
	float n = texture(noise_tex, a * 0.32).r;
	float m = texture(noise_tex, a * 0.9 + n * 0.5).r;
	float vein = pow(1.0 - abs(m * 2.0 - 1.0), 14.0);
	ALBEDO = COLOR.rgb * (0.82 + 0.3 * n) * mix(vec3(1.0), vec3(0.66, 0.55, 0.48), vein * 0.6);
	ROUGHNESS = 0.34 + 0.25 * n;
	SPECULAR = 0.5;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * vec3(1.0, 0.5, 0.34) * edge * 0.10;
}
