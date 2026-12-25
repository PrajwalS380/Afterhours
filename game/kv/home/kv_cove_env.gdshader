shader_type sky;
// Only for the light on the person: the same photographed sky all round, small.
uniform sampler2D env : filter_linear, repeat_enable;
uniform float turn = 0.0;
uniform float k = 1.0;

void sky() {
	vec3 d = EYEDIR;
	float u = -atan(-d.z * cos(turn) + d.x * sin(turn), d.x * cos(turn) + d.z * sin(turn)) / TAU + 0.5;
	vec3 c = textureLod(env, vec2(u, acos(clamp(d.y, -1.0, 1.0)) / PI), 0.0).rgb;
	COLOR = c * c * 4.0 * k;
}
