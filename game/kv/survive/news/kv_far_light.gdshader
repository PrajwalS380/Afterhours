shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, shadows_disabled, cull_disabled;
// A light far over the sea: a small warm heart, a wide breath of mist, and its streak on the water below.
uniform float strength = 1.0;

void vertex() {
	mat4 turn = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float big = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * turn * mat4(vec4(big, 0.0, 0.0, 0.0), vec4(0.0, big, 0.0, 0.0), vec4(0.0, 0.0, big, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float edge = smoothstep(1.0, 0.4, d);
	float heart = exp(-d * d * 420.0) * 3.0;
	float breath = exp(-d * 5.5) * 0.35;
	float wide = exp(-abs(p.y) * 60.0) * exp(-abs(p.x) * 4.0) * 0.25;
	ALBEDO = (vec3(1.0, 0.78, 0.50) * heart + vec3(1.0, 0.52, 0.24) * (breath + wide)) * edge * strength * (0.92 + 0.08 * sin(TIME * 2.3));
}
