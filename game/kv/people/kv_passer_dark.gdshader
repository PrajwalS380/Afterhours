shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;
// The dark below somebody's feet: without it they float.
varying flat float shown;

void vertex() {
	shown = COLOR.r;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = 0.55 * shown * pow(max(1.0 - d, 0.0), 1.3);
}
