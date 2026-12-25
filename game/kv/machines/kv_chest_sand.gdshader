shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;
// The bank of sand and small stones the tide threw round a sea chest (K-49). COLOR: r wet, g under the water's way, a how much sand there is.
uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 sand : source_color = vec3(0.45, 0.39, 0.32);
uniform float ran = 0.0;                                        // 0 … 1: how far the chest's water has come
uniform float shine : hint_range(0.0, 1.0) = 0.0;               // what falls on it from inside

varying vec3 own;

void vertex() {
	own = VERTEX;
}

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5);
}

void fragment() {
	vec2 p = own.xz;
	vec3 g = texture(grain_tex, p * 0.9).rgb;
	vec3 fine = texture(grain_tex, p * 5.0 + 0.3).rgb;
	vec3 tiny = texture(grain_tex, p * 27.0).rgb;
	float ripple = sin((p.y * 1.0 + g.b * 0.16 + p.x * 0.25) * 74.0);
	vec3 c = sand * (0.72 + 0.35 * g.b + 0.35 * fine.b) * (0.90 + 0.08 * ripple);
	c *= 0.75 + 0.5 * tiny.b;
	vec2 slope = (fine.rg - 0.5) * 0.5 + (tiny.rg - 0.5) * 0.7 + vec2(0.0, ripple * 0.10);
	// pebbles: round, each its own grey
	float stone = 0.0;
	for (int k = 0; k < 2; k++) {
		float size = k == 0 ? 0.052 : 0.024;
		vec2 q = p / size + float(k) * 7.3;
		vec2 at = floor(q);
		vec2 r = fract(q) - 0.5 - (vec2(dice(at), dice(at + 9.0)) - 0.5) * 0.4;
		float big = (0.16 + 0.24 * dice(at + 3.0)) * step(0.62 - 0.25 * (1.0 - COLOR.a), dice(at + 21.0));
		r *= mat2(vec2(1.0, 0.3), vec2(-0.3, 1.2));
		float in_ = 1.0 - smoothstep(big * 0.86, big, length(r));
		c = mix(c, vec3(0.17, 0.17, 0.18) * (0.5 + dice(at + 31.0)) * (0.8 + 0.4 * fine.b), in_);
		c *= 1.0 - 0.45 * (1.0 - in_) * (1.0 - smoothstep(big, big * 1.5 + 0.001, length(r)));
		slope = mix(slope, r / max(big, 0.05) * 0.95, in_);
		stone = max(stone, in_);
	}
	float reach = smoothstep(0.0, 0.25, ran * 1.35 - (1.0 - COLOR.g) - g.b * 0.18);
	float wet = clamp(COLOR.r * 0.65 + reach * step(0.01, COLOR.g), 0.0, 1.0);
	c *= mix(1.0, 0.46, wet);
	ROUGHNESS = mix(0.95, 0.24, wet * smoothstep(0.35, 0.60, g.b * 0.5 + 0.35 * wet + stone * 0.1));
	SPECULAR = mix(0.25, 0.6, wet);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz * 0.55 * (1.0 - reach * 0.6));
	ALBEDO = c;
	ALPHA = smoothstep(0.10, 0.55, COLOR.a + (fine.b - 0.5) * 0.35 + (g.b - 0.5) * 0.5 + stone * 0.25);
}
