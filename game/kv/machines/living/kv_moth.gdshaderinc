// One moth's wings as a drawing (K-52): its ghost over the lane and the print it leaves on a wall use the same one.
// q: right, forwards, 1 is the tip of its wing. → how far out in its wing (below 1 inside), which wing (1 upper), how much of a clear pane
vec3 moth_wings(vec2 q) {
	q.x = abs(q.x);
	float r = length(q);
	float a = atan(q.y, q.x + 0.0001);
	float upper = 0.98 * pow(max(cos((a - 0.50) * 1.45), 0.0), 0.62) * (1.0 + 0.06 * cos((a - 0.70) * 10.0));
	float lower = 0.74 * pow(max(cos((a + 0.88) * 1.55), 0.0), 0.55) * (1.0 + 0.035 * cos(a * 16.0));
	float k = min(r / max(upper, 0.02), r / max(lower, 0.02));
	float which = step(r / max(upper, 0.02), r / max(lower, 0.02));
	vec2 p = (q - (which > 0.5 ? vec2(0.52, 0.27) : vec2(0.36, -0.36))) * vec2(1.0, 1.5);
	float pane = smoothstep(0.125, 0.105, max(length(p), abs(p.x) * 1.15 + p.y * 0.7));
	return vec3(k, which, pane);
}
