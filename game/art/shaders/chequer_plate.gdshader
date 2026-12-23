shader_type spatial;
// Chequer plate (C-13): a rolled steel floor with raised bars, each turned the other way from its neighbour. Tops
// polished by shoes, dirt and old paint between them, scuffs, dull patches. Sheets of 1.2 m with a weld seam.
#include "res://game/art/shaders/own_surface.gdshaderinc"

uniform float pitch = 0.036;

void fragment() {
	vec3 a;
	vec3 b;
	vec2 p = plane(a, b);
	float px = length(fwidth(p));
	float near = 1.0 - smoothstep(0.002, 0.006, px);
	vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p / pitch;
	vec2 id = floor(q);
	vec2 f = fract(q) - 0.5;
	bool turned = mod(id.x + id.y, 2.0) > 0.5;
	vec2 l = (turned ? f.yx : f) * pitch;                                   // l.x along the bar
	vec2 d = l - vec2(clamp(l.x, -0.0105, 0.0105), 0.0);
	float r = length(d) / 0.0042;
	float bar = mix(1.0 - smoothstep(0.75, 1.0 + px / 0.0042, r), 0.2, 1.0 - near);
	vec2 dir = d / max(length(d), 1e-5) * smoothstep(0.25, 0.8, r) * (1.0 - smoothstep(0.95, 1.15, r));
	if (turned) {
		dir = dir.yx;
	}
	dir = mat2(vec2(0.7071, -0.7071), vec2(0.7071, 0.7071)) * dir;
	float blot = cloud(p * 0.5) * 0.6 + cloud(p * 2.3 + 0.4) * 0.4;
	float worn = smoothstep(0.25, 0.8, blot);
	float scuff = smoothstep(0.13, 0.2, lean(vec2(p.x * 2.0 + p.y * 3.0, p.y * 40.0 - p.x * 12.0)).x) * near;
	vec3 steel = vec3(0.2, 0.2, 0.2) * mix(0.65, 1.0, blot);
	vec3 low = mix(vec3(0.045, 0.041, 0.036), steel * 0.6, worn * 0.5);      // grime in the hollows
	vec3 col = mix(low, steel, bar * (0.55 + 0.45 * worn));
	float bright = bar * worn * (1.0 - smoothstep(0.1, 0.7, r));
	col = mix(col, vec3(0.38, 0.38, 0.385), max(bright * 0.6, scuff * 0.3));
	float rust = smoothstep(0.62, 0.7, cloud(p * 1.1 + 0.63)) * (1.0 - bar);
	col = mix(col, vec3(0.07, 0.032, 0.016), rust * 0.6);
	vec2 sheet = abs(fract(p / 1.2) - 0.5) * 1.2;
	float seam = line(0.6 - max(sheet.x, sheet.y), 0.002, px);
	col = tinted(mix(col, vec3(0.05), seam * 0.7)) * (1.0 - 0.3 * wetness);
	ALBEDO = col;
	METALLIC = metal * mix(0.35, 1.0, clamp(bar + worn * 0.3, 0.0, 1.0)) * (1.0 - rust);
	ROUGHNESS = mix(mix(mix(0.72, 0.42, bar), 0.27, bright) + (blot - 0.5) * 0.18 + rust * 0.2, 0.12, wetness);
	SPECULAR = 0.5;
	AO = mix(0.75, 1.0, bar);
	vec2 g = lean(p * 14.0);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * ((a * dir.x + b * dir.y) * 0.8 * near + (a * g.x + b * g.y) * 0.18));
}
