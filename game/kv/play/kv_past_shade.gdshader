shader_type spatial;
// People of the past: you see what they do, not who they are. Dark cloth, no face, bare hands in the candle light.
uniform vec3 head = vec3(0.0);
uniform vec3 hand_l = vec3(0.0);
uniform vec3 hand_r = vec3(0.0);
uniform float here : hint_range(0.0, 1.0) = 1.0;
uniform float skin = 0.0;
varying vec3 at;

float grain(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (grain(FRAGCOORD.xy) > here * 1.02) {
		discard;
	}
	float hands = skin * (1.0 - smoothstep(0.15, 0.24, min(distance(at, hand_l), distance(at, hand_r)))) * smoothstep(0.16, 0.30, distance(at, head));
	ALBEDO = mix(vec3(0.030, 0.026, 0.022), vec3(0.46, 0.33, 0.24), hands);
	ROUGHNESS = mix(1.0, 0.55, hands);
	SPECULAR = 0.2 * hands;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.10, 0.062, 0.030) * rim * (1.0 - hands);
}
