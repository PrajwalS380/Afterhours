shader_type spatial;
render_mode unshaded, shadows_disabled;
// The bay far below the terrace (D-1556): dusk colours mirrored in slow swell, a broken path of gold under the sun.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir = vec3(0.32, 0.03, -0.95);
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 to = wp - CAMERA_POSITION_WORLD;
	float dist = length(to);
	vec3 d = to / dist;
	float t = TIME;
	vec2 p = wp.xz;
	vec2 e = vec2(texture(noise_tex, p * 0.011 + vec2(t * 0.004, 0.0)).r, texture(noise_tex, p * 0.013 - vec2(0.0, t * 0.005)).r) - 0.5;
	e += (vec2(texture(noise_tex, p * 0.05 + t * 0.011).r, texture(noise_tex, p * 0.045 - t * 0.012).r) - 0.5) * 0.6;
	vec3 n = normalize(vec3(e.x * 0.55, 1.0, e.y * 0.55));
	vec3 r = reflect(d, n);
	float h = clamp(r.y, 0.0, 1.0);
	float toward = pow(max(dot(normalize(vec3(r.x, 0.0, r.z)), normalize(vec3(sun_dir.x, 0.0, sun_dir.z))), 0.0), 6.0);
	vec3 low = mix(vec3(0.42, 0.14, 0.2), vec3(1.0, 0.55, 0.24), toward);
	vec3 c = mix(low, vec3(0.1, 0.045, 0.16), smoothstep(0.0, 0.42, h));
	c *= 0.3 + 0.25 * pow(1.0 - clamp(-d.y, 0.0, 1.0), 5.0);
	float glint = pow(max(dot(r, normalize(sun_dir + vec3(0.0, 0.05, 0.0))), 0.0), 160.0);
	c += vec3(1.0, 0.66, 0.3) * glint * 2.4;
	ALBEDO = mix(c, vec3(0.36, 0.15, 0.12), smoothstep(250.0, 1500.0, dist) * 0.65);
}
