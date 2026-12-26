// A small sky for polished things: lamps of a lane at night, roofs, a pale gap of sky, wet ground. Without it silver would be black.
vec3 around(vec3 r, float rough) {
	float up = r.y;
	float turn = atan(r.z, r.x);
	float w = 0.02 + rough * 0.5;
	vec3 c = mix(vec3(0.012, 0.018, 0.030), vec3(0.10, 0.15, 0.22), smoothstep(0.1 - w, 0.95, up));
	c += vec3(0.55, 0.68, 0.85) * smoothstep(0.55 - w, 0.62 + w, up) * smoothstep(0.86 + w, 0.78 - w, up) * (0.6 + 0.4 * sin(turn * 2.0 + 0.7));       // the sky between two roofs
	c += vec3(1.0, 0.70, 0.38) * smoothstep(0.07 + w, 0.02, abs(up - 0.20)) * smoothstep(0.2 - w, 0.7 + w, sin(turn * 4.0)) * 1.1;                       // a row of lamps
	c += mix(vec3(0.07, 0.065, 0.06), storm_c * 0.16, 0.6) * smoothstep(0.02 + w, -0.14 - w, up) * smoothstep(-1.15, -0.30, up);                             // wet stones, and its own light
	return c;
}
