shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled;
// Dust, smoke, ash and spray (K-29): always turned to the eye, and lit evenly from all sides, as fine things in the air are.
uniform vec4 colour : source_color = vec4(0.5, 0.45, 0.38, 0.35);
uniform sampler2D round_tex : filter_linear_mipmap;
uniform float glows = 0.0;

#include "res://game/kv/light/kv_fog.gdshaderinc"

varying vec3 place;

void vertex() {
	float s = sin(INSTANCE_CUSTOM.x);
	float c = cos(INSTANCE_CUSTOM.x);
	VERTEX.xy = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy * length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	place = MODEL_MATRIX[3].xyz;
}

void fragment() {
	vec4 t = texture(round_tex, UV);
	ALBEDO = colour.rgb;
	ALPHA = t.a * colour.a * COLOR.a;
	EMISSION = colour.rgb * (0.012 + glows);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}

void light() {
	DIFFUSE_LIGHT += 0.45 * ATTENUATION * LIGHT_COLOR / PI;
}
