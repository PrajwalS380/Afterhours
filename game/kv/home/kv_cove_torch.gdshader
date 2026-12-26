shader_type spatial;
// Torches on the fort, the ship's lamp, the lantern: a small flame and its glow in the wet air. UV2 = size in metres, own number.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform float all_lights = 1.0;
uniform highp float now = 0.0;

void vertex() {
	vec4 at = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	at.xy += UV * UV2.x;
	POSITION = PROJECTION_MATRIX * at;
}

void fragment() {
	float n = UV2.y;
	float live = 0.80 + 0.10 * sin(now * 7.1 + n * 40.0) + 0.10 * sin(now * 13.3 + n * 71.0);
	float r = length(UV);
	vec2 f = vec2(UV.x + 0.03 * sin(now * 9.0 + n * 50.0) * (UV.y + 0.1), UV.y - 0.05);
	float flame = smoothstep(0.11, 0.02, length(f * vec2(1.9, f.y > 0.0 ? 0.75 : 1.5)));
	flame *= 1.0 - smoothstep(0.05, 0.0, abs(UV2.x - 1.9));      // your own fire has real flames: only its glow
	ALBEDO = (vec3(1.0, 0.36, 0.08) * pow(max(1.0 - r, 0.0), 3.2) * 0.42 + vec3(1.5, 0.95, 0.45) * flame) * live * all_lights;
}
