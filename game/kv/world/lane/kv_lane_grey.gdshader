shader_type spatial;
// Grey block with a line for each metre and a stronger one every five, so that sizes can be read. Height counts from low tide.
uniform vec3 colour : source_color = vec3(0.6);
varying vec3 at;
varying vec3 out_;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_ = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float lines(vec2 p, float each, float wide) {
	vec2 d = abs(fract(p / each - 0.5) - 0.5) * each;
	vec2 w = fwidth(p);
	vec2 l = 1.0 - smoothstep(vec2(wide), vec2(wide) + w * 1.5, d);
	return max(l.x, l.y) * clamp(1.3 - max(w.x, w.y) / each * 6.0, 0.0, 1.0);
}

void fragment() {
	vec3 n = abs(out_);
	vec2 p = n.y > 0.6 ? at.xz : n.x > n.z ? at.zy : at.xy;
	float l = max(lines(p, 1.0, 0.006) * 0.3, lines(p, 5.0, 0.015) * 0.6);
	ALBEDO = colour * (1.0 - l) * (n.y > 0.6 ? 1.15 : n.x > n.z ? 0.72 : 0.95);   // sides differ, also in shadow
	ROUGHNESS = 0.9;
}
