shader_type spatial;
// A market stall under its own bulbs (D-3008). part_finish.gdshader's vertex finishes (COLOR = colour, UV2 = metallic and
// roughness, UV.x = clear coat) plus up to two lamps that hang inside the stall, worked out here in the stall's own
// metres. Every copy of an instanced stall is lit from inside and not one of the phone's 8 light slots is used.
uniform vec3 lamp_a = vec3(0.0, 2.0, 0.0);
uniform vec3 lamp_b = vec3(0.0, 2.0, 0.0);
uniform vec3 lamp_color : source_color = vec3(1.0, 0.72, 0.4);
uniform float lamp_power = 1.0;
// cloth in the wind, as in part_finish (0 = still)
uniform float sway = 0.0;
uniform vec4 sway_box = vec4(1.0, 1.0, 1.0, 0.0);
global uniform float rain_amount;

varying vec3 obj_pos;
varying vec3 obj_n;
varying vec3 obj_eye;

void vertex() {
	if (sway > 0.0) {
		float h = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(39.346, 11.135))) * 43758.5453) * 6.2832;
		float wind = sin(TIME * 1.6 + h + VERTEX.x * 1.4) * 0.65 + sin(TIME * 2.7 + h * 1.7 + VERTEX.z * 2.3) * 0.35;
		vec2 q = clamp(abs(VERTEX.xz) / sway_box.xy, 0.0, 1.0);
		VERTEX.y += wind * sway * (0.6 + 0.8 * rain_amount) * (1.0 - q.x * q.x) * (1.0 - q.y * q.y);
	}
	obj_pos = VERTEX;
	obj_n = NORMAL;
	obj_eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

vec3 lamp(vec3 at, vec3 n, vec3 v, vec3 col, float metal, float rough) {
	vec3 d = at - obj_pos;
	float d2 = dot(d, d) + 0.05;
	vec3 l = d / sqrt(d2);
	float ndl = dot(n, l);
	// a bare bulb 0.4 m away must not burn the cloth white: the fall-off is softer than the real square
	float fall = 1.0 / (0.35 + d2);
	float front = max(ndl, 0.0) * 0.85 + 0.15;                      // the rest of the stall throws some light back
	float through = max(-ndl, 0.0) * 0.12;                          // thin cloth glows on its far side
	float gloss = pow(max(dot(n, normalize(l + v)), 0.0), mix(90.0, 6.0, rough)) * step(0.0, ndl) * mix(1.6, 0.06, rough);
	return (col * (front + through) * (1.0 - 0.45 * metal) + mix(vec3(1.0), col, metal) * gloss) * fall;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	METALLIC = UV2.x;
	ROUGHNESS = UV2.y;
	CLEARCOAT = max(UV.x, 0.0) * 0.5;
	CLEARCOAT_ROUGHNESS = 0.2;
	vec3 n = normalize(obj_n);
	vec3 v = normalize(obj_eye - obj_pos);
	vec3 e = lamp(lamp_a, n, v, COLOR.rgb, UV2.x, UV2.y);
	if (lamp_a.x != lamp_b.x) {
		e = (e + lamp(lamp_b, n, v, COLOR.rgb, UV2.x, UV2.y)) * 0.7;
	}
	EMISSION = e * lamp_color * lamp_power;
}
