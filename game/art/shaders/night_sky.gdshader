// Kalapur's monsoon night sky (Realism Book Ch 14, 16): low clouds lit orange from below by the city's sodium
// lamps, darker towards the top. When the city goes dark the glow drops; lightning lights the clouds from inside.
shader_type sky;

uniform vec3 zenith : source_color = vec3(0.010, 0.013, 0.024);
uniform vec3 city_glow : source_color = vec3(0.2, 0.12, 0.07);
uniform float glow = 1.0;            // 0 = blackout
uniform float flash = 0.0;           // lightning
uniform sampler2D cloud_noise : filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	vec2 cuv = d.xz / (d.y + 0.12) * 0.18 + vec2(TIME * 0.0035, TIME * 0.0015);
	float c = texture(cloud_noise, cuv).r * 0.7 + texture(cloud_noise, cuv * 2.9 + 3.1).r * 0.3;
	float clouds = smoothstep(0.3, 0.75, c);
	vec3 base = mix(city_glow * glow, zenith, pow(up, 0.38));
	vec3 lit = mix(zenith * 1.6, city_glow * 0.95 * glow, exp(-up * 3.5));
	vec3 col = mix(base, lit, clouds * 0.85);
	col += vec3(0.72, 0.78, 1.0) * flash * (0.25 + clouds * 2.0);
	if (d.y < 0.0) {
		col = city_glow * glow * 0.5 * exp(d.y * 6.0);
	}
	COLOR = col;
}
