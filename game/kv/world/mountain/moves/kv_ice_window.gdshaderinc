// The hole in the ice is a window (K-44): the mountain's ice isn't cut, so what lies in the hole is drawn a little nearer to the
// eye than it is, and only where one looks through the hole's edge.
uniform vec2 edge[8];                // the hole's corners, m from its middle, in turn
uniform highp vec3 middle;           // where it is, on the ice

vec4 nearer(mat4 projection, vec3 seen, float by) {
	vec4 c = projection * vec4(seen, 1.0);
	vec4 n = projection * vec4(seen * max(1.0 - by / max(length(seen), 0.01), 0.3), 1.0);
	return vec4(c.xy, n.z / n.w * c.w, c.w);
}

bool in_hole(vec2 p) {
	bool in_ = false;
	for (int i = 0; i < 8; i++) {
		vec2 a = edge[i];
		vec2 b = edge[(i + 1) % 8];
		if ((a.y > p.y) != (b.y > p.y) && p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
			in_ = !in_;
		}
	}
	return in_;
}

float to_edge(vec2 p) {
	float d = 100.0;
	for (int i = 0; i < 8; i++) {
		vec2 a = edge[i];
		vec2 ab = edge[(i + 1) % 8] - a;
		d = min(d, length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0)));
	}
	return d;
}
