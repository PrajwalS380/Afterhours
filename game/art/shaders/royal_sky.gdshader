shader_type sky;
// The Royal Terrace's sky (D-1556): the last ten minutes of dusk, all from our own noise. Deep indigo overhead, rose and
// molten gold at the sea line, two layers of clouds lit from under by the sun that has just gone, first stars, a thin moon.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 zenith : source_color = vec3(0.045, 0.04, 0.16);
uniform vec3 mid : source_color = vec3(0.34, 0.13, 0.36);
uniform vec3 rose : source_color = vec3(0.93, 0.34, 0.30);
uniform vec3 gold : source_color = vec3(1.0, 0.70, 0.30);
uniform vec3 sun_dir = vec3(0.32, 0.03, -0.95);
uniform float energy = 0.5;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud(vec2 uv, float t) {
	float n = texture(noise_tex, uv + vec2(t, 0.0)).r * 0.55;
	n += texture(noise_tex, uv * 2.3 - vec2(t * 1.4, 0.13)).r * 0.28;
	n += texture(noise_tex, uv * 5.7 + vec2(t * 2.0, 0.4)).r * 0.17;
	return n;
}

vec3 dome(vec3 d, vec3 s) {
	float h = max(d.y, 0.0);
	float near = max(dot(normalize(vec3(d.x, 0.0, d.z)), normalize(vec3(s.x, 0.0, s.z))), 0.0);
	vec3 low = mix(rose * 0.75, gold * 1.35, pow(near, 3.0));
	vec3 c = mix(low, mix(rose, mid, 0.45), smoothstep(0.0, 0.16, h));
	c = mix(c, mid, smoothstep(0.09, 0.34, h));
	c = mix(c, zenith, smoothstep(0.26, 0.85, h));
	c += gold * pow(max(dot(d, s), 0.0), 18.0) * 0.55;
	c += vec3(1.0, 0.82, 0.55) * pow(max(dot(d, s), 0.0), 420.0) * 1.6;
	return c;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 s = normalize(sun_dir);
		float ca = 0.0;
		vec3 cc = vec3(0.0);
		if (d.y > 0.0) {
			vec2 uv = d.xz / (d.y + 0.16) * 0.085;
			float t = TIME * 0.0009;
			float n = cloud(uv * vec2(0.55, 1.0), t);
			float toward = cloud((uv + normalize(s.xz) * 0.014) * vec2(0.55, 1.0), t);
			ca = smoothstep(0.50, 0.68, n) * smoothstep(0.0, 0.08, d.y);
			float lit = clamp(0.5 + (n - toward) * 6.0, 0.0, 1.0);     // the side facing the sun burns
			float near = pow(max(dot(d, s), 0.0), 2.0);
			vec3 dark = mix(vec3(0.13, 0.07, 0.2), vec3(0.32, 0.12, 0.2), near);
			vec3 hot = mix(vec3(0.95, 0.38, 0.38), vec3(1.6, 0.86, 0.42), near);
			cc = mix(dark, hot, lit * mix(0.35, 1.0, near) * (1.0 - smoothstep(0.35, 0.8, d.y) * 0.6));
			cc += gold * near * (1.0 - ca) * 0.5;                          // silver-lining, but gold
			float hi = cloud(uv * vec2(0.9, 3.4) + 0.37, t * 0.6);        // high thin streaks
			float ha = smoothstep(0.52, 0.8, hi) * 0.45 * smoothstep(0.05, 0.2, d.y);
			cc = mix(mix(vec3(0.85, 0.4, 0.5), vec3(1.2, 0.7, 0.45), near), cc, ca);
			ca = max(ca * 0.92, ha);
		}
		vec3 c = dome(d, s);
		vec2 g = d.xz / (abs(d.y) + 0.35) * 170.0;
		float st = step(0.9965, hash(floor(g))) * (1.0 - smoothstep(0.0, 0.45, length(fract(g) - 0.5)));
		c += vec3(0.9, 0.9, 1.0) * st * smoothstep(0.28, 0.7, d.y) * (0.6 + 0.4 * sin(TIME * 1.7 + hash(floor(g.yx)) * 40.0));
		vec3 md = normalize(vec3(-0.42, 0.36, -0.83));
		float disc = smoothstep(0.99972, 0.99982, dot(d, md));
		float bite = smoothstep(0.99972, 0.99984, dot(d, normalize(md + vec3(-0.009, 0.007, 0.0))));
		c += vec3(1.0, 0.93, 0.8) * disc * (1.0 - bite) * 2.2 + vec3(0.5, 0.42, 0.6) * pow(max(dot(d, md), 0.0), 900.0) * 0.25;
		c = mix(c, cc, ca);
		if (d.y < 0.0) {
			c = mix(dome(vec3(d.x, 0.0, d.z), s) * 0.6, vec3(0.03, 0.025, 0.06), 1.0 - smoothstep(-0.3, 0.0, d.y));
		}
		COLOR = c * energy;
}
