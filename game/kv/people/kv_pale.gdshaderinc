// The Stopped (K-34): no colour left, and a crust of salt on whatever looks up. pale = 0 costs one comparison.
uniform float pale : hint_range(0.0, 1.0) = 0.0;

vec3 paled(vec3 c, float grain, float up) {
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	vec3 grey = mix(c, vec3(l) * vec3(0.92, 1.0, 1.07), 0.72) * 0.85 + vec3(0.030, 0.034, 0.037);
	float crust = smoothstep(0.42, 0.85, grain * 0.62 + max(up, 0.0) * 0.52);
	return mix(c, mix(grey, vec3(0.42, 0.46, 0.49), crust * 0.85), pale);
}
