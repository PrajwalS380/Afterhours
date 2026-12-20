// The harbour at night (realism pass, D-1490). The phone renderer has no screen-space reflections, so the sea was a
// flat black slab. Here: two layers of small wind waves drifting in different directions bend the normal (computed
// from a height noise by finite differences), the sky's city glow is reflected by Fresnel (bright at a grazing
// angle, dark looking straight down), and a smooth surface lets every lamp's specular break into a long glittering
// streak across the ripples, the way lights shine on real water.
shader_type spatial;
render_mode cull_back;

uniform vec3 deep : source_color = vec3(0.006, 0.014, 0.02);
uniform vec3 horizon : source_color = vec3(0.24, 0.13, 0.065);   // the city glow low in the sky
uniform vec3 zenith : source_color = vec3(0.012, 0.013, 0.022);
uniform float wave_strength = 0.22;
uniform float glow = 1.0;               // 0 = blackout (power cut)
uniform sampler2D wave_noise : filter_linear_mipmap, repeat_enable;

varying vec3 world_pos;

float height(vec2 p, float t) {
	float a = texture(wave_noise, p * 0.08 + vec2(t * 0.006, t * 0.004)).r;
	float b = texture(wave_noise, p * 0.25 + vec2(-t * 0.011, t * 0.008)).r;
	float c = texture(wave_noise, p * 0.7 + vec2(t * 0.019, -t * 0.015)).r;
	return a * 0.55 + b * 0.3 + c * 0.15;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float t = TIME;
	float e = 0.05;
	float h0 = height(p, t);
	float hx = height(p + vec2(e, 0.0), t);
	float hz = height(p + vec2(0.0, e), t);
	vec3 n = normalize(vec3(-(hx - h0) / e * wave_strength, 1.0, -(hz - h0) / e * wave_strength));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - world_pos);
	float fres = 0.02 + 0.98 * pow(1.0 - clamp(dot(n, to_eye), 0.0, 1.0), 5.0);
	vec3 r = reflect(-to_eye, n);
	float up = clamp(r.y, 0.0, 1.0);
	vec3 sky = mix(horizon, zenith, pow(up, 0.38)) * glow;
	ALBEDO = deep;
	EMISSION = sky * fres * 0.7;
	ROUGHNESS = 0.07;
	SPECULAR = 0.5;
	METALLIC = 0.0;
}
