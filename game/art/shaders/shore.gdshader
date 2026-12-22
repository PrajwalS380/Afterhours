// D-1600: surf running up a beach at night. Two waves roll in and slide back, each a lace of foam that is thick at its
// front and thins out behind, over a wet sheen on the sand. Laid flat over the waterline; +UV.y runs up the beach.
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float up = 1.0 - UV.y;                                       // 0 out at sea, 1 at the top of the beach
	float bend = texture(noise_tex, vec2(wp.x * 0.013, 0.31)).r - 0.5;
	float ragged = texture(noise_tex, vec2(wp.x * 0.09, TIME * 0.01)).r - 0.5;
	float lace = texture(noise_tex, wp.xz * 0.16 + vec2(0.0, TIME * 0.02)).r;
	float fine = texture(noise_tex, wp.xz * 0.61 - vec2(TIME * 0.015, 0.0)).r;
	float foam = 0.0;
	float wet = 0.0;
	for (int i = 0; i < 2; i++) {
		float p = fract(TIME * 0.085 + float(i) * 0.5 + bend * 0.12);
		float run = sin(p * PI);                                  // up the sand, and back
		float front = mix(0.12, 0.86, run) + bend * 0.1 + ragged * 0.05;
		float behind = front - up;
		float body = smoothstep(0.0, 0.012, behind);
		float line = body * exp(-behind * 38.0);
		float net = body * exp(-behind * 7.0) * smoothstep(0.46, 0.62, lace * 0.65 + fine * 0.35);
		foam = max(foam, (line * (0.55 + 0.45 * fine) + net * 0.6) * smoothstep(0.0, 0.2, run));
		wet = max(wet, body);
	}
	wet = max(wet, smoothstep(0.88, 0.7, up + bend * 0.1) * 0.85);
	ALBEDO = mix(vec3(0.012, 0.016, 0.02), vec3(0.72, 0.77, 0.82), foam);
	EMISSION = vec3(0.05, 0.062, 0.075) * foam;                   // moonlit foam never goes black
	ROUGHNESS = mix(0.06, 0.8, foam);
	SPECULAR = 0.6;
	ALPHA = clamp(max(wet * 0.72, foam), 0.0, 1.0) * smoothstep(0.0, 0.1, up);
}
