shader_type spatial;
// Glass for PartKit's "glass" finish (D-1484): the vertex colour is the tint and how see-through it is face-on;
// toward grazing angles it turns into a mirror (Fresnel), as real glass does, so windscreens and windows read as
// glass with the sky and lights in them instead of empty openings.
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - facing, 4.0);
	ALBEDO = COLOR.rgb * (1.0 - 0.6 * fres);
	METALLIC = 0.0;
	ROUGHNESS = 0.035;
	SPECULAR = 0.65;
	ALPHA = clamp(COLOR.a + fres * 0.7, 0.0, 0.96);
}
