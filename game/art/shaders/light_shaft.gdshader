// The cone of light under a lamp or in front of headlights (Realism Book Ch 15.1, 17.2): on phones there is no
// real volumetric fog, so a soft cone is drawn instead. Rain is only visible inside it, falling as thin streaks.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.56, 0.24);
uniform float energy = 0.16;
uniform float height = 6.0;          // the cone mesh's height; the light is at the top (+y)
uniform float rain : hint_range(0.0, 1.0) = 1.0;

varying vec3 lp;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float body = pow(facing, 2.0);                                  // soft edges, no hard cone outline
	float along = clamp(lp.y / height + 0.5, 0.0, 1.0);             // 1 at the lamp, 0 on the ground
	float fall = mix(0.15, 1.0, along * along) * smoothstep(1.0, 0.92, along);
	vec2 q = vec2(atan(lp.z, lp.x) * 9.0, lp.y * 0.9 + TIME * 7.5);
	vec2 cell = floor(q);
	float lane = smoothstep(0.12, 0.0, abs(fract(q.x) - 0.5) - 0.02);
	float drop = step(0.82, h21(cell)) * smoothstep(0.0, 0.6, fract(q.y)) * lane;
	float near = smoothstep(1.5, 8.0, length(VERTEX));              // fade out when the camera is inside the cone
	ALBEDO = near * color * energy * body * fall * (0.75 + rain * drop * 2.5);
}
