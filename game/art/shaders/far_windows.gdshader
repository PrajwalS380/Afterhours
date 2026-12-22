shader_type spatial;
// Far windows (D-1477). Each sector's window models are switched off together by their distance to the sector's
// centre, so past ~100 m whole blocks of flats turned into blank walls. These are simple window cards (frame, sill, a
// dark or lit pane) for every window in the map, one mesh, a few centimetres proud of the wall; each pixel fades in
// only past `near_m` from the eye, where they stand in for the detailed windows. Unlit: the colour is the look.
render_mode unshaded, cull_back, shadows_disabled;

uniform float near_m = 62.0;
uniform float fade_m = 14.0;

void fragment() {
	float d = length(VERTEX);
	float a = clamp((d - near_m) / fade_m, 0.0, 1.0);
	float n = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	if (n >= a) {
		discard;
	}
	ALBEDO = COLOR.rgb;
}
