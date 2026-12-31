// Where the cloth above the belt meets the skirt below it (KvCoat.meets): both have the same reach there, so a coat is one line.
uniform float ring[13];                   // m from the middle, for each strand; all 0: there is no skirt
uniform vec3 ring_mid = vec3(0.0);        // the middle at the belt, from the neck

// `rest`: from the neck, when nothing moves. Gives m outward: `grow` far above the belt, the skirt's reach at the belt.
float meets(vec3 rest, bool trunk, float grow) {
	if (ring[0] <= 0.0 || !trunk) {
		return grow;
	}
	vec2 d = rest.xz - ring_mid.xz;
	float a = atan(d.x, d.y);
	a = a < 0.0 ? a + 6.28319 : a;
	float x = clamp(((a - 3.14159) / (3.14159 * 1.05) + 1.0) * 6.0, 0.0, 11.999);
	float want = mix(ring[int(x)], ring[int(x) + 1], fract(x)) - 0.003 - length(d);
	return mix(grow, clamp(want, 0.0, 0.07), 1.0 - smoothstep(0.0, 0.17, rest.y - ring_mid.y));
}
