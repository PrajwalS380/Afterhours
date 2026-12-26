shader_type spatial;
// Burning gas at a muzzle, for two pictures. UV.y 0 at the muzzle … 1 at its end (tongue), or round a middle (star).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float seed = 0.0;
uniform vec3 hot : source_color = vec3(1.0, 0.93, 0.78);
uniform vec3 cool : source_color = vec3(1.0, 0.42, 0.10);
uniform float power = 5.0;
varying flat float star;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1)) + seed * 17.7) * 9371.13); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { star = COLOR.r; }

void fragment() {
	float n = noise(UV * vec2(5.0, 7.0)) * 0.6 + noise(UV * vec2(13.0, 17.0)) * 0.4;
	float k;
	float halo = 0.0;
	if (star > 0.5) {
		vec2 p = UV * 2.0 - 1.0;
		float a = atan(p.y, p.x);
		float spokes = pow(abs(sin(a * 1.5 + seed * 6.0)), 5.0) * 0.40 + pow(abs(sin(a * 3.5 + seed * 11.0)), 7.0) * 0.22;
		float far = 0.26 + 0.55 * spokes * (0.35 + 1.1 * noise(vec2(a * 2.2, seed * 9.0))) + 0.34 * (n - 0.5);
		float r = length(p);
		k = (1.0 - r / max(far, 0.05)) * 0.9;
		halo = exp(-r * r * 7.0) * 0.10 * smoothstep(1.0, 0.7, r);
	} else {
		float up = UV.y;
		float x = abs(UV.x * 2.0 - 1.0);
		// first the narrow jet, then the ball where the gas meets the air and burns again
		float wide = 0.16 * smoothstep(0.0, 0.10, up) + 0.66 * exp(-pow((up - 0.42) / 0.22, 2.0)) * (0.5 + n) + 0.10 * (1.0 - up);
		k = (1.0 - x / wide) * smoothstep(1.0, 0.55, up + 0.55 * (n - 0.45));
	}
	k = clamp(k, 0.0, 1.0);
	float body = smoothstep(0.0, 0.55, k + 0.35 * (n - 0.5) * step(0.001, k));
	ALBEDO = mix(cool, hot, smoothstep(0.25, 0.85, k)) * power * body * mix(0.18, 1.0, k) + cool * halo * power;
}
