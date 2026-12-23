shader_type spatial;
// Beach sand (C-13): soft heaps, wind ripples, ground people have walked over, pale grains that catch the light,
// bits of shell, pebbles and dry weed. Fine parts fade with distance so the beach doesn't shimmer.
#include "res://game/art/shaders/own_surface.gdshaderinc"

// Trodden hollows: one per cell, soft rims. xy = which way the ground leans there, z = how deep.
vec3 steps(vec2 p) {
	vec2 cell = floor(p);
	vec3 sum = vec3(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 h = h22(c);
			float ang = h.x * 6.2832;
			vec2 d = p - c - 0.2 - 0.6 * h;
			d = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * d * vec2(1.0, 1.9);
			float r = length(d) / 0.42;
			if (r < 1.0) {
				float k = (1.0 - r * r) * h.y;
				sum += vec3(d / 0.42 * k * 2.2, k);
			}
		}
	}
	return sum;
}

void fragment() {
	vec3 a;
	vec3 b;
	vec2 p = plane(a, b);
	float px = length(fwidth(p));
	float near = 1.0 - smoothstep(0.0015, 0.006, px);
	float mid = 1.0 - smoothstep(0.02, 0.09, px);
	float broad = cloud(p * 0.021);
	float patch_ = cloud(p * 0.13 + 0.3);
	float walked = smoothstep(0.38, 0.56, cloud(p * 0.05 + 0.71));
	vec3 st = steps(p / 0.45) * walked * mid;
	float bow = cloud(p * 0.09 + 0.17) * 27.0 + cloud(p * 0.31) * 6.0;       // wind ripples, bending, 9 cm apart
	float blown = (1.0 - walked) * smoothstep(0.35, 0.6, patch_) * mid;
	float phase = p.y * 68.0 + p.x * 14.0 + bow;
	vec2 g1 = lean2(p * 0.9);
	vec2 g2 = lean(p * 6.0);
	vec2 g3 = lean(p * 21.0 + 0.4);
	vec3 col = mix(vec3(0.25, 0.19, 0.12), vec3(0.36, 0.29, 0.195), patch_ * 0.6 + broad * 0.4);
	col *= 1.0 + (g2.x + g3.x * 1.5 * near) * 0.5;
	col *= 1.0 - 0.16 * clamp(st.z, 0.0, 1.0) + 0.06 * sin(phase) * blown;
	col *= 1.0 - 0.14 * smoothstep(0.5, 0.7, cloud(p * 0.037 + 0.52));
	// Bits lying about: one thing in some of the 9 cm cells: shell, pebble or weed
	vec2 c = floor(p / 0.09);
	vec2 h = h22(c + 11.0);
	vec2 d = (fract(p / 0.09) - 0.3 - 0.4 * h) * 0.09;
	float kind = h21(c + 5.0);
	float size = 0.003 + 0.007 * h.x;
	d = mat2(vec2(cos(h.y * 6.28), sin(h.y * 6.28)), vec2(-sin(h.y * 6.28), cos(h.y * 6.28))) * d;
	float bit = (1.0 - smoothstep(size * 0.8, size + px, length(d * vec2(1.0, kind > 0.985 ? 4.0 : 1.4)))) * step(0.93, kind) * mid;
	vec3 bitcol = kind > 0.985 ? vec3(0.05, 0.045, 0.02) : (kind > 0.96 ? vec3(0.62, 0.55, 0.46) : vec3(0.16, 0.14, 0.12));
	col = tinted(mix(col, bitcol, bit)) * (1.0 - 0.5 * porosity * wetness);
	float glint = step(0.985, h21(floor(p * 900.0))) * near;                 // mica
	vec3 off = a * (g1.x * 0.35 + g2.x * 0.5 + g3.x * 0.6 * near + st.x * 0.6) + b * (g1.y * 0.35 + g2.y * 0.5 + g3.y * 0.6 * near + st.y * 0.6);
	off += b * cos(phase) * 0.16 * blown;
	off += (a * d.x + b * d.y) / size * 0.6 * bit;
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.95, 0.4, wetness * (1.0 - 0.45 * porosity)), 0.25, max(glint, bit * step(0.96, kind) * 0.5));
	SPECULAR = 0.3;
	AO = 1.0 - 0.25 * clamp(st.z, 0.0, 1.0);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * off);
}
