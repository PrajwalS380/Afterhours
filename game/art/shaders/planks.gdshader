shader_type spatial;
// Old plank floor (C-13): boards of 14 cm along z, each its own shade, length and bow, nailed at the ends, with
// fibres, knots, splits, dark gaps. Rain soaks the wood and stands in the gaps.
#include "res://game/art/shaders/own_surface.gdshaderinc"

uniform float board = 0.14;

void fragment() {
	vec3 a;
	vec3 b;
	vec2 p = plane(a, b);
	float px = length(fwidth(p));
	float near = 1.0 - smoothstep(0.002, 0.008, px);
	float row = floor(p.x / board);
	float across = fract(p.x / board);
	float h = h21(vec2(row, 3.0));
	float len = 2.2 + 1.5 * h;
	float at = p.y / len + h * 7.0;
	float id = floor(at);
	float end = min(fract(at), 1.0 - fract(at)) * len;
	vec2 q = h22(vec2(row, id));
	float edge = min(across, 1.0 - across) * board;
	float gap = clamp(line(edge, 0.0028, px) + line(end, 0.002, px), 0.0, 1.0);
	vec2 f = vec2(p.y + q.x * 19.0, p.x + q.y * 7.0);                       // x along the fibres
	float wander = cloud(f * vec2(0.22, 0.8)) - 0.5;
	float ring = 0.5 + 0.5 * sin((f.y + wander * 0.16) * 330.0);
	float fibre = texture(slope_tex, vec2(f.x * 0.5, f.y * 16.0)).x;
	float fibre2 = texture(slope_tex, vec2(f.x * 1.7, f.y * 47.0)).y;
	float split_ = smoothstep(0.64, 0.7, texture(slope_tex, vec2(f.x * 0.22, f.y * 7.0 + 0.3)).y);
	vec2 kc = vec2(fract(f.x / 0.9) - 0.5, across - 0.3 - 0.4 * q.y) * vec2(0.9, board);
	float knot = (1.0 - smoothstep(0.006, 0.02, length(kc * vec2(0.6, 1.0)))) * step(0.45, h21(vec2(row, floor(f.x / 0.9))));
	vec3 col = mix(vec3(0.105, 0.058, 0.028), vec3(0.23, 0.145, 0.08), q.x);
	col = mix(col, vec3(0.17, 0.15, 0.125), 0.2 + 0.45 * q.y * q.y);             // greyed by sun and salt
	col *= mix(0.55, 1.3, ring * 0.2 * near + 0.12 + fibre * 0.45 + fibre2 * 0.3 * near);
	col *= mix(0.72, 1.12, cloud(p * 0.33));
	col *= 1.0 - 0.6 * max(knot, split_ * 0.8);
	float dirt = smoothstep(0.45, 0.75, cloud(p * 0.11 + 0.4));
	col = mix(col, vec3(0.055, 0.045, 0.034), dirt * 0.45 + (1.0 - smoothstep(0.0, 0.02, edge)) * 0.35);
	vec2 nail = vec2(end - 0.03, (abs(across - 0.5) - 0.28) * board);       // two nails at each end of a board
	float head = (1.0 - smoothstep(0.0035, 0.0045 + px, length(nail))) * near;
	col = mix(col, vec3(0.06, 0.045, 0.035), head);
	col = tinted(col) * (1.0 - 0.9 * gap);
	float w = wetness * mix(0.55, 1.0, cloud(p * 0.23 + 0.2));
	col *= 1.0 - 0.5 * porosity * w;
	vec3 off = a * (fibre - 0.5) * 0.8 * near + b * (fibre2 - 0.5) * 0.15 * near;
	off += a * (across - 0.5) * 0.10 * (0.4 + q.x);                         // cupped boards, each tilted its own way
	off += a * (q.y - 0.5) * 0.05 + b * (q.x - 0.5) * 0.02;
	off += a * sign(across - 0.5) * (1.0 - smoothstep(0.003, 0.009, edge)) * 0.7 * near;
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.78 + 0.2 * (fibre - 0.5), 0.24, w * (1.0 - 0.45 * porosity)), 0.1, gap * wetness * 0.7);
	METALLIC = head * 0.5;
	SPECULAR = 0.4;
	AO = 1.0 - 0.8 * gap;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * off);
}
