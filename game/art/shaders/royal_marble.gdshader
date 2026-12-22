shader_type spatial;
// The terrace floor (D-1556): polished ivory and black marble with brass inlay round a sixteen-petal medallion, all drawn
// here, mirroring the real scene through `mirror_tex` (a second camera under the floor; off on the Low tier).
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D mirror_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float mirror = 1.0;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float line(float d, float w) {
	float f = fwidth(d) + 0.0004;
	return 1.0 - smoothstep(w - f, w + f, abs(d));
}

void fragment() {
	vec2 p = wp.xz;
	float r = length(p);
	float a = atan(p.y, p.x);
	float warp = texture(noise_tex, p * 0.11).r;
	float v1 = texture(noise_tex, p * 0.23 + warp * 0.55).r;
	float v2 = texture(noise_tex, p * 0.61 - warp * 0.8).r;
	float vein = pow(1.0 - abs(v1 * 2.0 - 1.0), 9.0) * 0.8 + pow(1.0 - abs(v2 * 2.0 - 1.0), 16.0) * 0.5;
	vec3 ivory = mix(vec3(0.40, 0.35, 0.30), vec3(0.17, 0.13, 0.12), clamp(vein, 0.0, 1.0)) * (0.86 + 0.22 * warp);
	vec3 black = mix(vec3(0.018, 0.014, 0.02), vec3(0.42, 0.32, 0.2), clamp(vein * 0.55, 0.0, 1.0));
	vec3 green = mix(vec3(0.012, 0.06, 0.05), vec3(0.2, 0.4, 0.32), clamp(vein * 0.5, 0.0, 1.0));
	// tiles laid square, 1.2 m, with small black corner stones
	vec2 q = p / 1.2;
	vec2 c = abs(fract(q) - 0.5);
	float stone = step(0.86, c.x + c.y);
	vec3 col = mix(ivory * (0.92 + 0.12 * fract(sin(dot(floor(q), vec2(12.9, 78.2))) * 437.5)), black, stone);
	float brass = line(c.x + c.y - 0.86, 0.012);
	float joint = max(line(0.5 - c.x, 0.0022), line(0.5 - c.y, 0.0022)) * (1.0 - stone);
	// the medallion under the hero
	if (r < 2.52) {
		float petal = 1.18 + 0.34 * abs(cos(a * 8.0));
		float inner = 0.55 + 0.22 * abs(cos(a * 8.0 + 1.5708));
		col = r < 2.4 ? black : green;
		col = r < 2.12 ? ivory : col;
		col = r < petal ? green : col;
		col = r < petal - 0.12 ? ivory * 1.05 : col;
		col = r < inner ? black : col;
		float beads = length(vec2(fract(a * 32.0 / 6.28318) - 0.5, (r - 2.26) * 5.1)) - 0.24;
		brass = max(line(r - 2.5, 0.02), max(line(r - 2.4, 0.008), line(r - 2.12, 0.014)));
		brass = max(brass, max(line(r - petal, 0.012), line(r - inner, 0.012)));
		brass = max(brass, 1.0 - smoothstep(-0.02, 0.03, beads));
		float ray = abs(fract(a * 16.0 / 6.28318) - 0.5) * 6.28318 * r / 16.0;
		brass = max(brass, (1.0 - smoothstep(0.004, 0.009, abs(ray))) * step(petal, r) * step(r, 2.12));
		brass = max(brass, line(r - 0.2, 0.01) + step(r, 0.05));
		joint = 0.0;
	}
	brass = clamp(brass, 0.0, 1.0);
	col = mix(col * (1.0 - joint * 0.7), vec3(0.83, 0.55, 0.2), brass);
	ALBEDO = col;
	METALLIC = brass * 0.9;
	float worn = texture(noise_tex, p * 0.37 + 0.3).r;
	ROUGHNESS = mix(0.1 + worn * 0.16, 0.24, brass);
	SPECULAR = mix(0.5, 0.12, mirror);
	float fres = 0.09 + 0.75 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	vec2 suv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + (vec2(worn, v1) - 0.5) * 0.006;
	vec3 m = textureLod(mirror_tex, suv, 0.6 + worn * 2.2).rgb;
	EMISSION = m * fres * mirror * mix(vec3(1.0), vec3(1.0, 0.75, 0.42), brass);
	ALBEDO *= 1.0 - fres * mirror * 0.8;
}
