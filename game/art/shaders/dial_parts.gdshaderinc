// Lines and seven-segment figures for lit instruments: the cars' cluster (D-1605), the auto's meter (D-3001).

float bar(vec2 p, vec2 a, vec2 b, float w) {      // a line from a to b, w wide
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	float d = length(p - a - ab * t) - w * 0.5;
	return 1.0 - smoothstep(-fwidth(d) * 0.5, fwidth(d) * 0.5 + 0.00001, d);
}

// One seven-segment figure, 1 unit high, 0.56 wide, its middle at the origin.
float digit(vec2 p, int n) {
	int m[10] = int[10](119, 36, 93, 109, 46, 107, 123, 37, 127, 111);   // bits: top, up-left, up-right, middle, low-left, low-right, bottom
	int s = m[n];
	float w = 0.13;
	float x = 0.23;
	float r = 0.0;
	if ((s & 1) != 0) r = max(r, bar(p, vec2(-x + 0.1, 0.44), vec2(x - 0.1, 0.44), w));
	if ((s & 2) != 0) r = max(r, bar(p, vec2(-x, 0.36), vec2(-x, 0.08), w));
	if ((s & 4) != 0) r = max(r, bar(p, vec2(x, 0.36), vec2(x, 0.08), w));
	if ((s & 8) != 0) r = max(r, bar(p, vec2(-x + 0.1, 0.0), vec2(x - 0.1, 0.0), w));
	if ((s & 16) != 0) r = max(r, bar(p, vec2(-x, -0.08), vec2(-x, -0.36), w));
	if ((s & 32) != 0) r = max(r, bar(p, vec2(x, -0.08), vec2(x, -0.36), w));
	if ((s & 64) != 0) r = max(r, bar(p, vec2(-x + 0.1, -0.44), vec2(x - 0.1, -0.44), w));
	return r;
}

float number(vec2 p, float size, int v, int places, int least) {   // right-aligned at p's origin
	p /= size;
	float r = 0.0;
	for (int i = 0; i < places; i++) {
		if (v > 0 || i < least) {
			r = max(r, digit(p + vec2(0.36 + float(i) * 0.72, 0.0), v % 10));
		}
		v /= 10;
	}
	return r;
}
