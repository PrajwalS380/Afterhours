shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
// The Night Market's light on its own wet stone (D-3008): one additive sheet over the whole lane. Every stall lamp's pool,
// the spill from the open shops, and the mirror image of lamps, name boards, shops and lanterns in the damp flags. The
// stalls stand in even rows, so each pixel only looks at the nearest ones: no light slots and no list to run through.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 stall_light[18];                   // left side then right side, 9 each (linear; black = no stall lamp)
uniform vec4 shop_light[24];                    // rgb = the name board's colour, a = 1 when the shop is open; 12 a side
uniform vec3 lantern_hue[4];
uniform float strength = 1.0;
uniform bool lanterns = true;                   // off on the Low tier
const float STALL_X = 11.9;
const float SHOP_X = 14.5;
const float SLOT0 = -21.0;
const float SLOT = 5.25;
const vec2 FLAG = vec2(1.1, 0.75);
const vec3 WARM = vec3(1.0, 0.62, 0.3);

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

int shop_at(float z, float side, out float dz) {
	float g = floor((z + 24.0) / 12.0);                            // the houses are 12 m wide, three shops each
	float f = clamp(round((z - (-18.0 + g * 12.0)) / 3.86), -1.0, 1.0);
	dz = z - (-18.4 + g * 12.0 + f * 3.86);                        // the doors stand 0.4 m off the middle
	return int(clamp(g, 0.0, 3.0) * 3.0 + f + 1.0) + (side > 0.0 ? 12 : 0);
}

void fragment() {
	vec3 sum = vec3(0.0);
	float n = texture(grain, wp.xz * 0.8).r;
	float n2 = texture(grain, wp.xz * 0.23 + 0.31).r;
	float hollow = texture(grain, wp.xz * 0.014 + 0.21).r + (n - 0.5) * 0.05;   // the same hollows as the stone's shader
	float puddle = smoothstep(0.62, 0.66, hollow);
	float damp = smoothstep(0.48, 0.63, hollow);
	float side = wp.x > 0.0 ? 1.0 : -1.0;
	int base = side > 0.0 ? 9 : 0;

	// pools: light falling on the stone, by the real cosine law, from the two nearest stall lamps on this side
	float s = clamp((wp.z - SLOT0) / SLOT, 0.0, 8.0);
	float i0 = floor(s);
	for (int k = 0; k < 2; k++) {
		float i = min(i0 + float(k), 8.0);
		vec3 to = vec3(side * STALL_X - wp.x, 2.0, SLOT0 + i * SLOT - wp.z);
		float d2 = dot(to, to);
		sum += stall_light[base + int(i)] * (4.2 / (d2 * sqrt(d2) * 0.45 + 1.0)) * (k == 1 && i == i0 ? 0.0 : 1.0);
	}
	// spill from an open shop: a patch of light in front of its door
	float dz;
	int sh = shop_at(wp.z, side, dz);
	float out_m = SHOP_X - abs(wp.x);
	sum += WARM * shop_light[sh].a * 0.8 * smoothstep(1.5 + out_m * 0.35, 0.6, abs(dz)) * exp(-out_m * 0.33);
	// the strings of bulbs overhead: a low even glow with soft bars across the lane
	sum += WARM * (0.06 + 0.04 * cos(wp.z * 1.5708)) * smoothstep(13.5, 9.0, abs(wp.x));
	// it falls on the same flags as the stone's own shader draws: 1.1 × 0.75 m slabs, dark joints, each slab a shade apart
	vec2 aa = fwidth(wp.xz) + 0.001;
	vec2 g = abs(fract(wp.xz / FLAG + 0.5) - 0.5) * FLAG;
	float joint = (1.0 - smoothstep(0.008, 0.008 + aa.x, g.x) * smoothstep(0.008, 0.008 + aa.y, g.y)) * (1.0 - clamp(length(aa) * 20.0, 0.0, 1.0));
	vec2 slab = floor(wp.xz / FLAG);
	float shade = fract(sin(dot(slab, vec2(12.9898, 78.233))) * 43758.5453);
	sum *= vec3(0.92, 0.94, 1.0) * mix(0.8, 1.12, n) * mix(0.72, 1.1, shade) * mix(0.7, 1.15, n2) * (1.0 - 0.6 * joint);
	sum *= mix(1.0, 0.62, damp) * mix(1.0, 0.5, puddle) * 0.24;

	// the mirror image: the line of sight bounced off the ground
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
	float f = pow(1.0 - clamp(-v.y, 0.0, 1.0), 4.0);
	float wet = mix(0.16 + 0.3 * damp, 1.0, puddle) * (0.05 + 0.95 * f);
	vec2 rip = (vec2(n, n2) - 0.5) * mix(0.16, 0.03, puddle);
	vec3 r = normalize(vec3(v.x + rip.x, max(-v.y, 0.004), v.z + rip.y));
	float blur = mix(3.2, 1.0, puddle);                              // damp stone smears a light up and down, water is sharp
	vec3 mir = vec3(0.0);
	float rs = r.x > 0.0 ? 1.0 : -1.0;
	int rb = rs > 0.0 ? 9 : 0;
	float ax = max(abs(r.x), 0.02);
	{
		float t = (STALL_X - wp.x * rs) / ax;                       // the row of stall lamps on the side we look towards
		vec2 h = vec2(wp.z + r.z * t, r.y * t);
		float i = clamp(round((h.x - SLOT0) / SLOT), 0.0, 8.0);
		vec2 d = vec2(h.x - (SLOT0 + i * SLOT), h.y - 1.95);
		float near = exp(-t * 0.03);
		mir += stall_light[rb + int(i)] * near * (2.6 * exp(-d.x * d.x * 9.0 / blur - d.y * d.y * 9.0 / (blur * blur)) + 0.35 * exp(-dot(d, d) * 0.8));
	}
	{
		float t = (SHOP_X - wp.x * rs) / ax;                        // the shop row behind: lit doors and name boards
		vec2 h = vec2(wp.z + r.z * t, r.y * t);
		float dd;
		int j = shop_at(h.x, rs, dd);
		float inside = step(abs(h.x), 24.0) * exp(-t * 0.025);
		float soft = 0.08 * blur;
		float board = smoothstep(1.3 + soft, 1.3 - soft, abs(dd)) * smoothstep(0.32 + soft * 2.0, 0.32 - soft, abs(h.y - 3.25));
		float door = smoothstep(1.05 + soft, 1.05 - soft, abs(dd)) * smoothstep(2.0 + soft * 3.0, 2.0 - soft, h.y);
		mir += (shop_light[j].rgb * board * 0.9 + WARM * shop_light[j].a * door * 0.7) * inside;
	}
	if (lanterns) {
		// paper lanterns: strings across the lane at z = ±8, ±14 and ±20
		float dirz = r.z > 0.0 ? 1.0 : -1.0;
		float az = max(abs(r.z), 0.02);
		for (int k = 0; k < 2; k++) {
			float m = wp.z * dirz + float(k) * 6.0;
			float zs = m < -20.0 ? -20.0 : (m < -14.0 ? -14.0 : (m < -8.0 ? -8.0 : (m < 8.0 ? 8.0 : (m < 14.0 ? 14.0 : 20.0))));
			float t = (zs - wp.z * dirz) / az;
			if (t <= 0.0) { continue; }
			vec2 h = vec2(wp.x + r.x * t, r.y * t);
			float u = h.x / 12.3;
			float li = floor((u + 1.0) * 5.5);
			float c = (li + 0.5) / 5.5 - 1.0;
			vec2 d = vec2(h.x - c * 12.3, h.y - (4.9 - 0.55 * (1.0 - c * c)));
			mir += lantern_hue[int(mod(li, 4.0))] * step(abs(u), 1.0) * exp(-t * 0.03) * exp(-d.x * d.x * 26.0 / blur - d.y * d.y * 18.0 / (blur * blur)) * 1.1;
		}
	}
	sum += mir * wet;
	float edge = smoothstep(28.0, 24.5, abs(wp.z));
	ALBEDO = sum * strength * edge;
}
