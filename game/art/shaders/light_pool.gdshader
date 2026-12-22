shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Light pools (D-1512): the glow a ceiling lamp throws on the floor under it, where the phone has no light slot
// left for a real light. One quad per lamp, UV -1..1 across it; soft fall-off, brighter in a core, with the
// floor's own wetness breaking it up a little. Added on top of what is drawn, so it never darkens anything.
uniform vec3 tint : source_color = vec3(0.86, 0.93, 1.0);
uniform float strength = 0.075;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float fall = clamp(1.0 - r, 0.0, 1.0);
	fall = fall * fall * (0.8 + 0.2 * fall);   // a broad, even spill that overlaps its neighbours
	float n = texture(grain, UV * 3.0).r;
	ALBEDO = tint * strength * fall * mix(0.5, 1.3, n);
}
