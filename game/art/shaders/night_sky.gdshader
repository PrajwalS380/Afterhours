// Kalapur's monsoon night sky (Realism Book Ch 14, 16): low clouds lit orange from below by the city's sodium
// lamps, darker towards the top. When the city goes dark the glow drops; lightning lights the clouds from inside.
// D-1271: a layered cloud deck (four octaves, warped so it rolls instead of blotting) with dense dark cores and
// thinner edges that catch the glow; grey rain shafts hanging under the clouds near the horizon; less glow over the
// sea than over the city (`sea_dir`); and a faint dither so the dark gradients never show bands.
shader_type sky;

global uniform float rain_amount;
uniform vec3 zenith : source_color = vec3(0.010, 0.013, 0.024);
uniform vec3 city_glow : source_color = vec3(0.2, 0.12, 0.07);
uniform float glow = 1.0;            // 0 = blackout
uniform float flash = 0.0;           // lightning
uniform float dawn = 0.0;            // 0 = night, 1 = deep-blue dawn (first night's ending)
uniform vec2 sea_dir = vec2(0.0);    // where the sea is (x, z); zero = city all round
uniform vec3 moon_dir = vec3(0.452, 0.616, 0.6455);   // L-518: the moon behind the broken deck; NightKit.moon_dir() (C-10)
uniform float moon = 1.0;            // 0 = no moon (storms, indoors)
uniform sampler2D cloud_noise : filter_linear_mipmap, repeat_enable;

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * texture(cloud_noise, p).r;
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return s / 0.9375;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	// The city's glow round the horizon: weaker out over the sea.
	float land = 1.0;
	if (dot(sea_dir, sea_dir) > 0.0) {
		land = 0.5 + 0.5 * smoothstep(0.7, -0.3, dot(normalize(d.xz + vec2(1e-4)), normalize(sea_dir)));
	}
	vec3 cg = city_glow * glow * land;
	vec2 cuv = d.xz / (d.y + 0.12) * 0.18 + vec2(TIME * 0.0035, TIME * 0.0015);
	vec2 warp = vec2(texture(cloud_noise, cuv * 0.6 + 5.3).r, texture(cloud_noise, cuv * 0.6 + 1.9).r) - 0.5;
	float c = fbm(cuv + warp * 0.3);
	float clouds = smoothstep(0.3, 0.7, c);
	float thick = smoothstep(0.5, 0.85, c);
	float under = exp(-up * 3.5);                                  // lit from below: strongest near the horizon
	vec3 base = mix(cg * 0.6, zenith, pow(up, 0.38));               // the gaps between clouds: darker
	vec3 lit = mix(zenith * 2.2, cg * (0.9 + 0.5 * thick), under);  // their undersides: lit by the city
	vec3 col = mix(base, lit, clouds * 0.88);
	col *= 1.0 - thick * 0.22 * (1.0 - under);                     // the dense cores are darker overhead
	col += cg * clouds * (1.0 - thick) * 0.22 * under;             // thin edges scatter the glow
	// L-518: moonlight. Deep blue air in the gaps with a few stars, silver on the thin edges of the clouds, brightest
	// round the moon, which itself shows through where the deck is thin. Heavy rain closes the deck.
	vec3 md = normalize(moon_dir);
	float m_cos = max(dot(d, md), 0.0);
	float m_near = pow(m_cos, 6.0);
	float m_close = pow(m_cos, 60.0);
	float veil = moon * (1.0 - dawn) * (1.0 - 0.45 * rain_amount) * smoothstep(-0.02, 0.12, d.y);
	float gap = 1.0 - clouds;
	float edge = clouds * (1.0 - thick);
	col += veil * gap * mix(vec3(0.010, 0.019, 0.042), vec3(0.03, 0.05, 0.095), m_near);
	col += veil * edge * vec3(0.05, 0.062, 0.088) * (0.45 + 1.8 * m_near + 5.0 * m_close);
	col += veil * thick * vec3(0.012, 0.015, 0.023) * (0.5 + m_near);
	float disc = smoothstep(0.99989, 0.99993, m_cos);
	col += veil * (disc * vec3(1.6, 1.62, 1.55) + pow(m_cos, 900.0) * vec3(0.3, 0.33, 0.4)) * mix(0.9, 0.1, clouds) * (1.0 - 0.8 * thick);
	vec2 sg = vec2(atan(d.x, d.z) * 90.0, d.y * 95.0);
	float star = step(0.985, hash(floor(sg))) * smoothstep(0.32, 0.0, length(fract(sg) - 0.5));
	col += veil * star * gap * gap * smoothstep(0.1, 0.4, d.y) * vec3(0.16, 0.18, 0.22);
	// Rain shafts: darker grey curtains hanging under the clouds near the horizon, drifting slowly.
	float az = atan(d.x, d.z);
	float shaft = smoothstep(0.55, 0.8, texture(cloud_noise, vec2(az * 1.1 + TIME * 0.002, 0.37)).r);
	shaft *= smoothstep(0.0, 0.03, up) * exp(-up * 8.0);
	col = mix(col, col * 0.62 + zenith * 0.4, shaft * 0.55);
	col += vec3(0.72, 0.78, 1.0) * flash * (0.25 + clouds * 2.0 + thick * 1.5);
	// Dawn (blue hour): the sky turns deep blue from the top, a pale band rises at the horizon, clouds go grey-blue.
	vec3 blue_hour = mix(vec3(0.20, 0.27, 0.42), vec3(0.03, 0.06, 0.16), pow(up, 0.55));
	blue_hour = mix(blue_hour, vec3(0.30, 0.34, 0.44), clouds * 0.6 * (1.0 - up * 0.5));
	blue_hour += vec3(0.30, 0.20, 0.16) * exp(-up * 14.0) * 0.6;
	col = mix(col, blue_hour, dawn);
	if (d.y < 0.0) {
		col = mix(cg * 0.5, vec3(0.12, 0.16, 0.24), dawn) * exp(d.y * 6.0);
	}
	if (!AT_CUBEMAP_PASS) {
		col += (hash(SCREEN_UV * 1931.0 + fract(TIME)) - 0.5) * (1.0 / 255.0);   // dither against banding
	}
	COLOR = max(col, vec3(0.0));
}
