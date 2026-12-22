// Lamplight falling down a wall (D-1562 round, L-518): a tube light's glow on the paint under it, drawn as a soft
// additive sheet a finger off the wall. COLOR.rgb = the light, COLOR.a = how bright. No real light is spent on it,
// so a whole street of shop tubes costs one draw per block. `power` goes to 0 when the sector's power is cut.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float power = 1.0;

void fragment() {
	// a tube that buzzes: one in seven dips now and then (each by its own colour's last digits, fixed per lamp)
	float id = UV2.x;
	float dip = step(0.86, fract(id * 7.31)) * step(0.55, fract(TIME * 0.7 + id)) * step(0.4, fract(sin(floor(TIME * 18.0) + id * 91.0) * 437.5));
	ALBEDO = COLOR.rgb * COLOR.a * (COLOR.a > 0.9 ? 3.0 : 1.0) * power * (1.0 - 0.75 * dip);
}
