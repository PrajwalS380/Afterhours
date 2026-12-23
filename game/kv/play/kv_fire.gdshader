shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// A small wood fire on one card that turns to you. Two layers of noise climb; the edge eats them away.

uniform sampler2D noise : repeat_enable, filter_linear;

void vertex() {
	vec3 to = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	to.y = 0.0;
	to = normalize(to);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to));
	vec3 at = MODEL_MATRIX[3].xyz + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float a = texture(noise, vec2(p.x * 0.22 + 0.1, p.y * 0.30 - TIME * 0.62)).r;
	float b = texture(noise, vec2(p.x * 0.48 + 0.6, p.y * 0.62 - TIME * 1.05)).r;
	p.x += (a - 0.5) * 0.75 * p.y;
	float wide = 0.80 * pow(1.0 - p.y, 0.72) * smoothstep(0.0, 0.14, p.y + 0.06);
	float body = 1.0 - smoothstep(wide * 0.35, wide + 0.001, abs(p.x));
	float heat = body * smoothstep(0.24 + 0.52 * p.y, 0.78 + 0.25 * p.y, a * 0.6 + b * 0.55 + 0.22);
	vec3 c = mix(vec3(0.85, 0.12, 0.01), vec3(1.0, 0.50, 0.08), smoothstep(0.05, 0.5, heat));
	c = mix(c, vec3(1.0, 0.86, 0.48), smoothstep(0.5, 1.0, heat));
	ALBEDO = c * heat * 1.9;
}
