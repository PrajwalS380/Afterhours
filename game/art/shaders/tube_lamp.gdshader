shader_type spatial;
render_mode unshaded;
// A lit tube light (D-1222): steady white, except about one in seven, which is dying and drops out now and then.
// The choice and the rhythm come from where the tube stands, so every phone sees the same tubes flicker.

uniform vec3 glow = vec3(1.6, 1.7, 1.75);
varying float pick;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	pick = fract(sin(dot(at.xz + at.yy, vec2(39.346, 11.135))) * 43758.5453);
}

void fragment() {
	float f = 1.0;
	if (pick < 0.15) {
		float t = TIME * 9.0 + pick * 200.0;
		float n = fract(sin(floor(t) * 91.345 + pick * 17.0) * 4375.5453);
		float burst = step(0.82, fract(TIME * 0.13 + pick * 3.0));   // flickers in bursts, steady in between
		f = mix(1.0, n < 0.45 ? 0.12 : 0.9, burst);
	}
	ALBEDO = glow * f;
}
