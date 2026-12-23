shader_type spatial;
// A headlamp behind its clear cover (C-16). The cover is one smooth shape; what lies behind it is worked out per pixel, so it
// has depth from every side at no triangles: two faceted reflector bowls, a projector lens in the outer one, a bulb in
// the inner one, a light guide along the foot and the ribbed amber part at the corner.
//   Lamp space: x toward the wing, y up, z out of the car, metres, 0 = the lamp's middle.

uniform vec3 centre = vec3(0.6, 0.7, -1.8);      // the right-hand lamp's; the left one is its mirror picture
uniform float lean = 0.0;                         // how far the nose slopes back, radians
uniform float on = 0.0;                           // 0 = off, 1 = dipped beam
instance uniform vec4 tint = vec4(1.0, 1.0, 1.0, 0.0);

varying vec3 lp;
varying vec3 cam;

vec3 to_lamp(vec3 v, float s) {
	float c = cos(lean);
	float n = sin(lean);
	return vec3(v.x * s, c * v.y + n * v.z, -(-n * v.y + c * v.z));
}

void vertex() {
	float s = VERTEX.x < 0.0 ? -1.0 : 1.0;
	vec3 c = vec3(centre.x * s, centre.y, centre.z);
	lp = to_lamp(VERTEX - c, s);
	cam = to_lamp((inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - c, s);
}

// Where a ray from `o` along `d` meets a bowl of radius R and depth D open toward +z, its middle at the origin.
vec3 bowl(vec3 o, vec3 d, float R, float D) {
	float k = R * R / D;
	float a = dot(d.xy, d.xy);
	float b = 2.0 * dot(o.xy, d.xy) - k * d.z;
	float c = dot(o.xy, o.xy) - k * (o.z + D);
	float t = a < 1e-5 ? -c / b : (-b + sqrt(max(b * b - 4.0 * a * c, 0.0))) / (2.0 * a);
	return o + d * t;
}

void fragment() {
	vec3 d = normalize(lp - cam);
	vec3 col = vec3(0.012);
	vec3 n = vec3(0.0, 0.0, 1.0);
	float metal = 0.0;
	float rough = 0.35;
	vec3 glow = vec3(0.0);
	const vec3 WARM = vec3(1.0, 0.93, 0.8);
	d.z = min(d.z, -0.05);
	vec3 o = lp + d * ((0.0 - lp.z) / d.z);               // where the ray passes the bezel's face
	vec2 q1 = o.xy - vec2(0.045, 0.004);
	vec2 q2 = o.xy - vec2(-0.055, 0.004);
	bool one = dot(q1, q1) < 0.052 * 0.052;
	bool two = !one && dot(q2, q2) < 0.045 * 0.045;
	if (one || two) {
		float R = one ? 0.052 : 0.045;
		float D = one ? 0.05 : 0.04;
		vec3 h = bowl(vec3(one ? q1 : q2, 0.0), d, R, D);
		float r = length(h.xy);
		float ang = atan(h.y, h.x);
		float cells = 18.0;
		float fa = (floor(ang / 6.2832 * cells) + 0.5) / cells * 6.2832;
		float fr = (floor(r / R * 4.0) + 0.5) / 4.0 * R;
		vec2 fv = vec2(cos(fa), sin(fa)) * mix(r, fr, 0.8);
		n = normalize(vec3(-2.0 * fv * D / (R * R), 1.0));
		col = vec3(0.78, 0.79, 0.8);
		metal = 0.85;
		rough = 0.1;
		float seam = min(abs(fract(ang / 6.2832 * cells + 0.5) - 0.5) / cells * 6.2832 * r, abs(fract(r / R * 4.0 + 0.5) - 0.5) / 4.0 * R);
		col *= mix(0.45, 1.0, smoothstep(0.0, 0.0011, seam));
		col *= mix(0.35, 1.0, smoothstep(-D, -D * 0.35, h.z));   // deep in the bowl less light comes in
		glow = WARM * on * (0.1 + 1.1 * pow(max(dot(reflect(d, n), vec3(0.0, 0.0, 1.0)), 0.0), 3.0));
		if (one) {                                       // the projector: a glass ball in a chrome ring
			vec3 oc = vec3(q1, 0.0) - vec3(0.0, 0.0, -0.03);
			float b = dot(oc, d);
			float c = dot(oc, oc) - 0.0275 * 0.0275;
			float disc = b * b - c;
			if (disc > 0.0) {
				vec3 sp = oc + d * (-b - sqrt(disc));
				n = sp / 0.0275;
				float rim = length(sp.xy);
				if (rim > 0.0235) {
					col = vec3(0.5, 0.51, 0.52);
				} else {
					col = vec3(0.02, 0.026, 0.035);
					metal = 0.4;
					rough = 0.03;
					glow = WARM * on * 5.0 * smoothstep(-0.012, 0.006, -sp.y + 0.004);   // cut off along the top, as a dipped beam is
				}
			}
		} else if (r < 0.0085) {
			col = vec3(0.5, 0.5, 0.45);
			metal = 0.0;
			glow = WARM * on * 1.2;
		}
	} else {
		float ring = min(abs(length(q1) - 0.054), abs(length(q2) - 0.047));
		if (ring < 0.0022) {
			col = vec3(0.6, 0.61, 0.62);
			metal = 0.9;
			rough = 0.15;
		}
		if (abs(o.y + 0.055) < 0.0045 && abs(o.x + 0.005) < 0.125) {      // the light guide
			col = vec3(0.4);
			glow = WARM * (0.05 + on * 2.6);
		}
		if (o.x > 0.108) {                                              // the indicator, ribbed amber
			float rib = sin(o.y * 900.0);
			col = vec3(0.55, 0.2, 0.015) * (0.75 + 0.25 * rib);
			n = normalize(vec3(0.0, rib * 0.4, 1.0));
			rough = 0.15;
		}
	}
	float cs = cos(lean);
	float sn = sin(lean);
	vec3 on_car = vec3(n.x, cs * n.y + sn * n.z, sn * n.y - cs * n.z);
	float s = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).x < 0.0 ? -1.0 : 1.0;
	on_car.x *= s;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * on_car));
	col = mix(col, tint.rgb * 0.4, tint.a);
	ALBEDO = col;
	METALLIC = metal * (1.0 - tint.a);
	ROUGHNESS = rough;
	EMISSION = glow * (1.0 - tint.a);
	CLEARCOAT = (one || two ? 1.0 : 0.45) * (1.0 - tint.a);             // the cover's own shine
	CLEARCOAT_ROUGHNESS = 0.03;
}
