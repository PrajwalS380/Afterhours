// What the flood leaves on everything it touched (K-21): fine mud up to a sharp line. A hand above that line it only got damp.
uniform float flood_now = -9.0;             // metres above low tide; KvFlood tells every surface through KvFog.tell
uniform float flood_was = -9.0;             // the highest it ever stood

// n: grain here, wide: the same grain eight metres wide, relief: how high this point of the surface stands out
float mud_on(inout vec3 c, inout float damp, inout float film, float y, float up, float n, float wide, float relief) {
	if (y > flood_was + 0.5) {
		return 0.0;
	}
	float over = y - flood_was - (n - 0.5) * 0.05 - (wide - 0.5) * 0.09;
	float edge = mix(0.012, 0.085, up);                        // on a floor it thins out, on a wall it ends
	float mud = smoothstep(edge, -edge, over) * (0.85 - 0.40 * smoothstep(0.35, 0.75, relief * 0.5 + n * 0.6) * (1.0 - up));
	c = mix(c, vec3(0.300, 0.205, 0.112) * (0.75 + 0.5 * wide), mud * 0.88);
	c = mix(c, vec3(0.050, 0.036, 0.024), 0.75 * (1.0 - up) * smoothstep(0.024, 0.0, abs(over)));      // the scum line itself: on walls only, a floor at its height would be all line
	damp = max(damp, max(smoothstep(0.35, 0.0, over + (n - 0.5) * 0.3) * 0.7, smoothstep(0.12, 0.03, y - flood_now)));
	film = max(film, smoothstep(0.09, 0.02, y - flood_now));
	return mud;
}
