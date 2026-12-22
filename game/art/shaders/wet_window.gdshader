shader_type canvas_item;
// A window at night (D-1556), all drawn here: city lights out of focus behind wet glass, drops that bend the light and
// slide down. `pulse` lights the room with each ring of the phone.
uniform float pulse = 0.0;
uniform float aspect = 2.2;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 lights(vec2 p) {
	vec3 c = mix(vec3(0.035, 0.03, 0.075), vec3(0.16, 0.06, 0.12), smoothstep(-0.1, 0.95, p.y));
	for (int l = 0; l < 3; l++) {
		float s = 3.0 + float(l) * 2.3;
		vec2 q = p * s + float(l) * 7.7;
		vec2 id = floor(q);
		for (int i = -1; i <= 1; i++) {
			for (int j = -1; j <= 1; j++) {
				vec2 cell = id + vec2(float(i), float(j));
				float h = hash(cell);
				vec2 at = cell + 0.5 + 0.35 * (vec2(hash(cell + 1.3), hash(cell + 2.9)) - 0.5);
				float r = 0.16 + 0.24 * hash(cell + 5.1);
				float d = length(q - at);
				float disc = (1.0 - smoothstep(r * 0.86, r, d)) * (0.65 + 0.5 * smoothstep(r * 0.55, r, d));
				float low = smoothstep(0.15, 0.6, at.y / s + 0.15 * h - float(l) * 7.7 / s);
				vec3 tint = h < 0.55 ? vec3(1.0, 0.55, 0.2) : (h < 0.75 ? vec3(1.0, 0.86, 0.62) : (h < 0.9 ? vec3(1.0, 0.2, 0.32) : vec3(0.3, 0.75, 1.0)));
				float tw = 0.8 + 0.2 * sin(TIME * (0.6 + h * 2.0) + h * 40.0);
				c += tint * disc * step(0.45, hash(cell + 9.2)) * low * tw * (0.34 - float(l) * 0.07);
			}
		}
	}
	return c;
}

// xy = how the drop bends the view, z = its rim shine
vec3 drops(vec2 p, float scale, float slide) {
	vec2 q = p * vec2(scale, scale * 0.45);
	float col = floor(q.x);
	q.y -= TIME * slide * (0.4 + hash(vec2(col, 3.0)));
	vec2 id = floor(q);
	float h = hash(id);
	vec2 at = vec2(0.3 + 0.4 * h, 0.35 + 0.3 * hash(id + 4.0));
	vec2 d = (fract(q) - at) / vec2(1.0, 0.45);
	float r = (0.07 + 0.13 * hash(id + 8.0)) * step(0.35, h);
	if (r < 0.01) {
		return vec3(0.0);           // no drop here
	}
	float m = 1.0 - smoothstep(r * 0.6, r, length(d));
	return vec3(d / max(r, 0.01) * m, m * smoothstep(0.0, 1.0, dot(normalize(d + 1e-4), vec2(-0.6, -0.8))));
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	vec3 a = drops(p, 9.0, 0.22);
	vec3 b = drops(p + 3.7, 21.0, 0.05);
	vec3 e = drops(p + 9.1, 40.0, 0.0);
	vec2 bend = a.xy * 0.22 + b.xy * 0.12 + e.xy * 0.06;
	vec3 c = lights(p - bend);
	c += vec3(1.0, 0.85, 0.75) * (a.z + b.z * 0.7 + e.z * 0.4) * 0.12;
	float vig = 1.0 - smoothstep(0.25, 1.25, length((UV - 0.5) * vec2(1.5, 1.35)));
	c *= mix(0.35, 1.0, vig);
	c += vec3(0.10, 0.34, 0.42) * pulse * exp(-dot((UV - vec2(0.5, 0.5)) * vec2(2.6, 1.8), (UV - vec2(0.5, 0.5)) * vec2(2.6, 1.8))) * 1.3;
	COLOR = vec4(c, 1.0);
}
