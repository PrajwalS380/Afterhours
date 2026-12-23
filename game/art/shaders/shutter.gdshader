// A shop's roller shutter, down for the night (C-07, D-3010). One material for the whole unit, so a block's shutters
// stay one draw: the frame, bar and lock carry a PartKit finish in their vertices (see part_finish.gdshader), and a
// "grain" of 10 or more marks the parts this shader draws itself:
//   10 the curtain: curved slats 8 cm high, dents, paint in one of five faded colours, rust from the foot up, and on
//      about half of them a painted name from StreetPrint's sheet. Slats smaller than a couple of pixels melt into
//      their average, so a shutter across the road is calm instead of crawling with lines;
//   20 the bar, handles and lock: ride up with the curtain;
//   30 the lit shop seen under a shutter that was left a little open (about one in six);
//   40 the doorstep that catches that light.
// Everything that differs comes from where the shutter stands.
shader_type spatial;

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float ajar_share = 0.17;
global uniform float rain_amount;

const float SLAT = 0.08;
const float AJAR = 0.42;

varying vec3 p;
varying flat vec4 rnd;
varying flat float lift;
varying vec3 eye;

float h1(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	vec2 at = floor(MODEL_MATRIX[3].xz * 4.0 + 0.5);
	rnd = vec4(h1(at), h1(at + 7.1), h1(at + 19.7), h1(at + 41.3));
	lift = rnd.w < ajar_share ? AJAR * (0.7 + 0.6 * rnd.x) : 0.0;
	if (UV.y > 19.0 && UV.y < 21.0) { VERTEX.y += lift; }
	if (UV.y > 9.0 && UV.y < 11.0) { VERTEX.y = max(VERTEX.y, lift); }
	if (UV.y > 29.0 && UV.y < 31.0) { VERTEX.y *= lift / 0.6; }
	p = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	METALLIC = UV2.x;
	ROUGHNESS = UV2.y;
	mat3 to_view = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX);
	if (UV.y > 35.0) {
		ALBEDO *= 0.7;
		EMISSION = vec3(1.0, 0.66, 0.34) * 0.5 * step(0.01, lift) * (1.0 - smoothstep(0.2, 1.1, abs(p.x)));
	} else if (UV.y > 25.0) {
		// through the gap: a floor running back, the foot of a counter, all in lamplight
		vec3 dir = normalize(p - eye);
		float back = clamp((p.y - 0.0) / max(-dir.y, 0.02), 0.0, 4.0);       // metres to where the look meets the floor
		vec2 f = p.xz + dir.xz * back;
		float tile = mod(floor(f.x / 0.3) + floor(f.y / 0.3), 2.0);
		float deep = smoothstep(4.0, 0.5, back);
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		EMISSION = mix(vec3(0.75, 0.42, 0.18), vec3(1.0, 0.72, 0.42) * (0.55 + 0.25 * tile), deep) * 0.75 * smoothstep(1.12, 0.95, abs(p.x));
	} else if (UV.y > 5.0) {
		float y = p.y - lift;
		float px = fwidth(p.y) / SLAT + 1e-4;
		float fine = 1.0 - smoothstep(0.16, 0.42, px);
		float s = fract(y / SLAT);
		float bow = cos(s * 6.2832);                                       // curved out in the middle, hooked at the joint
		float joint = 1.0 - smoothstep(0.05, 0.12, min(s, 1.0 - s));
		// paint: grey steel, sea green, blue, cream, brown, always old
		int k = int(rnd.x * 6.0);
		vec3 paint = k == 0 ? vec3(0.1, 0.22, 0.2) : (k == 1 ? vec3(0.1, 0.17, 0.3) : (k == 2 ? vec3(0.42, 0.38, 0.28) : (k == 3 ? vec3(0.2, 0.15, 0.1) : vec3(0.28, 0.295, 0.29))));
		vec2 g = vec2(p.x + rnd.y * 9.0, y);
		float blot = texture(grain_tex, g * 0.21).x * 0.6 + texture(grain_tex, g * 0.9).y * 0.4;
		float run = texture(grain_tex, vec2(g.x * 1.3, g.y * 0.07)).x;
		vec3 c = paint * mix(0.75, 1.12, smoothstep(0.3, 0.68, blot)) * mix(1.0, 0.72, smoothstep(0.5, 0.7, run));
		// the shop's name, by a sign painter who was in a hurry
		float metal = 0.35;
		if (rnd.z < 0.6) {
			int n = int(rnd.y * 8.0);
			vec2 q = vec2(p.x / 1.9 + 0.5, (1.62 - y) / 0.24);
			if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) {
				vec2 uv = vec2(float(n - (n / 2) * 2) * 0.5, 0.75 + float(n / 2) * 0.0625) + q * vec2(0.5, 0.0625);
				float ink = textureLod(sheet, uv, max(0.0, log2(fwidth(p.x) / 1.9 * 512.0))).a * smoothstep(0.34, 0.5, blot) * 0.85;
				vec3 col = k == 2 ? vec3(0.1, 0.15, 0.3) : vec3(0.72, 0.68, 0.54);
				c = mix(c, col, ink);
				metal = mix(metal, 0.0, ink);
			}
		}
		// rust: up from the wet foot, and bleeding out of the joints here and there
		float rust = smoothstep(0.42, 0.62, blot + 0.42 * exp(-y * 3.2) - 0.16 + 0.1 * rnd.z * joint);
		c = mix(c, mix(vec3(0.16, 0.08, 0.04), vec3(0.3, 0.16, 0.07), blot), rust * 0.75);
		c *= mix(0.9, mix(1.04, 0.42, joint), fine);
		// where someone leaned a bicycle or backed a van
		vec2 bend = vec2(0.0);
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			vec2 d = p.xy - vec2((h1(rnd.xy * 91.0 + fi) - 0.5) * 1.9, 0.3 + h1(rnd.yz * 57.0 + fi) * 1.1);
			bend += d * exp(-dot(d, d) * mix(14.0, 50.0, h1(rnd.zx * 33.0 + fi))) * 3.0;
		}
		vec3 n = normalize(vec3(bend.x, bend.y - sin(s * 6.2832) * -0.55 * fine, 1.0));
		NORMAL = normalize(to_view * n);
		ALBEDO = c;
		METALLIC = metal * (1.0 - rust);
		ROUGHNESS = mix(mix(0.42, 0.55, blot), 0.85, rust) + 0.12 * (1.0 - fine) - 0.1 * rain_amount;
	}
}
