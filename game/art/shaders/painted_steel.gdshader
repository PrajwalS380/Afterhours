shader_type spatial;
// Painted sheet steel outdoors (C-13): paint in the owner's colour, chalky from the sun, scraped, with rust that
// starts at seams and scratches and runs down. Pressed ribs on upright faces when `rib` > 0 (a container's side),
// flat welded sheets otherwise. `rusted` = how much of it has gone.
#include "res://game/art/shaders/own_surface.gdshaderinc"

uniform vec3 paint : source_color = vec3(0.3, 0.38, 0.33);
uniform float rusted : hint_range(0.0, 1.0) = 0.4;
uniform float rib = 0.0;

void fragment() {
	vec3 a;
	vec3 b;
	vec2 p = plane(a, b);
	bool upright = abs(wnorm.y) < 0.6;
	float px = length(fwidth(p));
	float near = 1.0 - smoothstep(0.003, 0.012, px);
	vec3 off = vec3(0.0);
	float fold = 0.0;
	float shade = 1.0;
	if (rib > 0.0 && upright) {                                             // folded, not wavy: flat, slope, flat, slope
		float u = fract(p.x / rib);
		float out_ = smoothstep(0.0, 0.16, u) - smoothstep(0.5, 0.66, u);
		float web = step(u, 0.16) - step(0.5, u) * step(u, 0.66);
		float far = 1.0 - smoothstep(0.015, 0.06, px);
		fold = (smoothstep(0.04, 0.0, abs(u - 0.66)) + smoothstep(0.04, 0.0, min(u, 1.0 - u))) * far;
		shade = mix(0.9, 0.76 + 0.24 * out_, far) * (1.0 - 0.3 * fold);
		off -= a * web * 0.75 * far;
	}
	float big = cloud(p * 0.13);
	float mid = cloud(p * 0.61 + 0.2);
	vec2 g1 = lean2(p * 1.3);
	vec2 g2 = lean(p * 9.0);
	float run = cloud(vec2(p.x * 2.3, p.y * 0.07)) * 0.6 + cloud(vec2(p.x * 7.0, p.y * 0.16)) * 0.4;
	vec2 sheet = abs(fract(p / vec2(2.4, 1.3) + 0.13) - 0.5) * vec2(2.4, 1.3);
	float seam_d = min(1.2 - sheet.x, 0.65 - sheet.y);
	float flat_ = rib > 0.0 ? 0.0 : 1.0;
	float seam = flat_ * line(seam_d, 0.004, px);
	float t = mid * 0.5 + big * 0.3 + (g1.x + 0.5) * 0.2 + g2.y * 0.12 + fold * 0.05 + (1.0 - smoothstep(0.0, 0.09, seam_d)) * 0.07 * flat_;
	float cut = mix(0.8, 0.52, rusted);
	float gone = smoothstep(cut, cut + 0.02, t);
	float rim = smoothstep(cut - 0.035, cut, t) * (1.0 - gone);
	float below = smoothstep(cut - 0.14, cut, mid * 0.5 + big * 0.3 + 0.1) * smoothstep(0.5, 0.66, run) * (upright ? 1.0 : 0.2);
	vec3 pc = mix(paint, tint.rgb, tint_amount);
	pc = mix(pc, vec3(dot(pc, vec3(0.33))) + 0.01, 0.12) * mix(0.38, 0.72, big * 0.5 + mid * 0.3 + (g2.x + 0.5) * 0.2);
	float scrape = smoothstep(0.17, 0.23, lean(vec2(p.x * 0.7 + p.y * 0.2, p.y * 13.0)).x) * smoothstep(0.45, 0.6, big) * near;
	pc = mix(pc, vec3(0.2), scrape * 0.5);
	vec3 rust = mix(vec3(0.03, 0.013, 0.007), vec3(0.115, 0.047, 0.018), clamp((g2.x + 0.5) * 0.7 + (g1.y + 0.5) * 0.5 - 0.1, 0.0, 1.0));
	vec3 col = mix(pc, vec3(0.1, 0.042, 0.018), max(rim * 0.8, below * 0.55 * smoothstep(0.1, 0.6, rusted)));
	col = mix(mix(col, rust, gone), vec3(0.03), seam * 0.7) * shade * brightness;
	float w = wetness * (upright ? 0.45 + 0.55 * run : 1.0);
	col *= 1.0 - w * mix(0.16, 0.45, max(gone, porosity));
	off += (a * g1.x + b * g1.y) * 0.1 + (a * g2.x + b * g2.y) * mix(0.08, 0.7, gone) * near;
	ALBEDO = col;
	METALLIC = metal * 0.3 * (1.0 - gone);                                    // paint over steel, not bare metal
	ROUGHNESS = mix(mix(0.5 + 0.25 * (mid - 0.5), 0.92, max(gone, rim)), mix(0.14, 0.4, gone), w);
	SPECULAR = 0.5;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * off);
}
