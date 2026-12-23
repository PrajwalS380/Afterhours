shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Steam off a pot or a pan (D-3008): a soft column that turns to face you, curls as it climbs and thins to nothing. It is lit
// by the stall's bulb, so it is warm near the pot. INSTANCE_CUSTOM.x = its own phase.
uniform vec3 tint : source_color = vec3(1.0, 0.82, 0.62);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying float seed;

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 right = normalize(cross(up, INV_VIEW_MATRIX[2].xyz));
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * sx, 0.0), vec4(up * sy, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME * 0.22 + seed * 5.0;
	float bend = (texture(grain, vec2(y * 0.18 - t * 0.35, seed)).r - 0.5) * 0.9 * y;
	float x = (UV.x * 2.0 - 1.0 - bend) / (0.22 + 0.7 * y);
	float puff = texture(grain, vec2(x * 0.16 + seed, y * 0.3 - t)).r * 0.65 + texture(grain, vec2(x * 0.4 - seed, y * 0.8 - t * 1.7)).r * 0.35;
	float a = smoothstep(1.0, 0.1, abs(x)) * smoothstep(0.0, 0.12, y) * pow(1.0 - y, 1.3) * smoothstep(0.38, 0.72, puff);
	ALBEDO = tint * a * mix(0.34, 0.1, y);
}
