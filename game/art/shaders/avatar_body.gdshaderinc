// The realistic person's body (SYS-W15, D-1142). One material for skin, cloth, denim, hair, shoes, the gun and the
// face's eyes, lids, lips and brows (AVA-012):
// UV.x says which (BodySculpt.MAT_*), UV2 is the rest-pose position in metres for fine detail that doesn't swim
// when the body moves. Vertex colours are the look's colours (sRGB). `detail` 0 on the Low tier skips the noise.

uniform float detail : hint_range(0.0, 1.0) = 1.0;

varying float v_mat;
varying float v_detail;   // AVA-004 skin detail bits: 1 freckles, 2 moles, 4 scar, 8 age lines

void vertex() {
	v_mat = UV.x;
	v_detail = UV.y;
}

bool bit(float bits, float b) {
	return mod(floor(bits / b + 0.001), 2.0) > 0.5;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec3 c = COLOR.rgb;
	c = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));   // sRGB to linear
	vec2 d = UV2;
	float rough = 0.7;
	float spec = 0.4;
	float metal = 0.0;
	float m = v_mat;
	if (m < 0.5) {
		// Skin: a little mottling, soft sheen, light through thin skin (ears, nose, fingers) on the warm side.
		float n = mix(0.5, vnoise(d * 160.0) * 0.6 + vnoise(d * 900.0) * 0.4, detail);
		c *= 0.94 + 0.1 * n;
		float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
		rough = 0.5 + 0.12 * n - 0.08 * (1.0 - smoothstep(0.02, 0.2, lum));   // deep tones keep a sheen at night
		spec = 0.32 + 0.16 * (1.0 - smoothstep(0.02, 0.2, lum));
		bool face = d.y > 1.62;
		if (bit(v_detail, 1.0) && face) {
			float f = vnoise(d * 420.0);
			c *= 1.0 - 0.22 * smoothstep(0.72, 0.8, f) * smoothstep(1.66, 1.72, d.y);
		}
		if (bit(v_detail, 2.0)) {
			c *= 1.0 - 0.45 * smoothstep(0.955, 0.97, vnoise(d * 95.0 + 7.3));
		}
		if (bit(v_detail, 4.0) && face) {
			// A healed scar across the left cheek: a thin, slightly lighter line.
			vec2 a = vec2(-0.135, 1.705);
			vec2 b = vec2(-0.105, 1.675);
			vec2 pa = d - a;
			vec2 ba = b - a;
			float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
			float line = 1.0 - smoothstep(0.0008, 0.0022, length(pa - ba * t));
			c = mix(c, c * vec3(1.18, 1.05, 1.02), line);
			rough += 0.15 * line;
		}
		if (bit(v_detail, 8.0) && face) {
			// Age: fine lines on the forehead and at the eyes, a little less colour.
			float bands = smoothstep(0.75, 1.0, sin(d.y * 900.0)) * smoothstep(1.765, 1.775, d.y) * (1.0 - smoothstep(1.8, 1.81, d.y));
			float crow = smoothstep(0.8, 1.0, sin((d.x + d.y) * 1400.0)) * (1.0 - smoothstep(0.0, 0.012, abs(d.y - 1.73)));
			c *= 1.0 - 0.12 * (bands + crow * 0.6) * detail;
			c = mix(c, vec3(dot(c, vec3(0.33))), 0.12);
		}
		BACKLIGHT = c * vec3(0.55, 0.2, 0.12) * detail;
		RIM = 0.15 * detail;
		RIM_TINT = 0.6;
	} else if (m < 1.5) {
		// Cloth (jersey / jacket): fine knit and soft fuzz at grazing angles.
		float k = mix(0.5, vnoise(vec2(d.x * 700.0, d.y * 260.0)) * 0.5 + vnoise(d * 60.0) * 0.5, detail);
		c *= 0.88 + 0.2 * k;
		rough = 0.88;
		spec = 0.25;
		RIM = 0.35 * detail;
		RIM_TINT = 0.8;
	} else if (m < 2.5) {
		// Hair: strands running down the head, darker roots, glossy highlights.
		float s = mix(0.5, vnoise(vec2(d.x * 900.0, d.y * 40.0)) * 0.7 + vnoise(vec2(d.x * 2500.0, d.y * 90.0)) * 0.3, detail);
		c *= 0.55 + 0.75 * s;
		rough = 0.38 + 0.2 * (1.0 - s);
		spec = 0.55;
	} else if (m < 3.5) {
		// Shoes: leather and rubber.
		rough = 0.42 + 0.15 * vnoise(d * 200.0) * detail;
		spec = 0.45;
	} else if (m < 4.5) {
		// The gun's finish: worn painted metal.
		rough = 0.35 + 0.2 * vnoise(d * 120.0) * detail;
		metal = 0.55;
		spec = 0.5;
	} else if (m > 5.5) {
		// Eyes (the face mesh, AVA-012): wet and glossy.
		rough = 0.12;
		spec = 0.6;
	} else {
		// Denim: diagonal twill, faded highs.
		float tw = sin((d.x + d.y) * 2400.0) * 0.5 + 0.5;
		float f = vnoise(d * vec2(40.0, 12.0));
		c *= mix(1.0, 0.86 + 0.14 * tw, detail) * (0.9 + 0.22 * f * detail);
		rough = 0.82;
		spec = 0.28;
		RIM = 0.2 * detail;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
}
