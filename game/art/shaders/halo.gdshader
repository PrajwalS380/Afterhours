// A lamp's glow in humid air (Realism Book Ch 17.5): a soft billboard around each street lamp.
// Size = 1.5 m × (1 + 2 × haze). Added on top of the scene, so it only ever brightens.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.56, 0.24);
uniform float energy = 1.0;

void vertex() {
	// Always face the camera, keep the node's scale.
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s.x, INV_VIEW_MATRIX[1] * s.y, INV_VIEW_MATRIX[2] * s.z, MODEL_MATRIX[3]);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float core = exp(-d * d * 22.0);
	float wide = exp(-d * d * 3.2) * 0.12;
	float near = smoothstep(1.0, 4.0, length(VERTEX));
	ALBEDO = near * color * (core + wide) * smoothstep(1.0, 0.85, d) * energy;
}
