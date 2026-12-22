// The harbour at night (realism pass, D-1490). The phone renderer has no screen-space reflections, so the sea was a
// flat black slab. Here: two layers of small wind waves drifting in different directions bend the normal (computed
// from a height noise by finite differences), the sky's city glow is reflected by Fresnel (bright at a grazing
// angle, dark looking straight down), and a smooth surface lets every lamp's specular break into a long glittering
// streak across the ripples, the way lights shine on real water.
shader_type spatial;
render_mode cull_back;

uniform vec3 deep : source_color = vec3(0.006, 0.014, 0.02);
uniform vec3 horizon : source_color = vec3(0.2, 0.125, 0.075);   // the city glow low in the sky (D-1516: less orange)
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
	// D-1516: the wave field is finer than a pixel far out, so a crest's reflection is an average over many facets:
	// fade the Fresnel peak with distance and let the far water take the mean sky instead of hard orange flecks
	// (it read as lava).
	float dist = length(CAMERA_POSITION_WORLD - world_pos);
	float far = smoothstep(15.0, 90.0, dist);
	vec3 mean_sky = mix(horizon, zenith, 0.55) * glow;
	sky = mix(sky, mean_sky, far * 0.6);
	fres = mix(fres, min(fres, 0.35), far);
	// D-1552: most of the colour goes out of the glow in the water. Mirrored as it is, the city's orange came out as
	// hard rust streaks on black, like oil; a night harbour is slate, only warm toward the lit horizon. And the water
	// itself scatters a little light back, so the troughs are deep green-blue instead of nothing.
	sky = mix(dot(sky, vec3(0.3, 0.55, 0.15)) * vec3(0.8, 1.0, 1.2), sky, 0.22);
	ALBEDO = deep;
	EMISSION = sky * fres * 0.6 + vec3(0.0028, 0.0052, 0.0066) * (0.7 + 0.9 * h0) * mix(0.4, 1.0, glow);
	ROUGHNESS = 0.07;
	SPECULAR = 0.5;
	METALLIC = 0.0;
}
