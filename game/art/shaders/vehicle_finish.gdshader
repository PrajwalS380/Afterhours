shader_type spatial;
// The cars' and boats' own surface (C-16). It reads the same finishes from the vertices as part_finish and adds what a
// vehicle on a wet Indian street has: metal flakes under a clear coat with a little orange peel, shut lines pressed into
// the panels, road dirt along the foot and fans of spray behind the wheels, rain beads, dents and chipped paint as it is
// hit; on a boat a scum line and moving water light on the hull.
//   COLOR.rgb = colour, UV2 = (metallic, roughness), UV = (clear coat, grain). Paint is clear coat 1.

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;   // two channels of small bumps
uniform sampler2D soft_tex : filter_linear_mipmap, repeat_enable;    // big soft clouds, 0..1
uniform float grain_scale = 24.0;
uniform vec4 body = vec4(-9.0, 9.0, 0.3, 0.8);    // front z, rear z, the foot's height, half the width
uniform vec3 wheels = vec3(0.0, 0.0, -1.0);       // front and rear axle z, the arch's radius (negative = none)
uniform vec4 shut = vec4(0.0);                    // shut lines on the sides: up to three at these z; w = how many
uniform vec2 shut_y = vec2(0.0);                  // from this height to that one
uniform float dirt : hint_range(0.0, 1.0) = 0.5;
uniform float is_wheel = 0.0;                     // 1 = a wheel, about its own axle: brake dust and road dirt
uniform float waterline = -1.0;                   // a boat's (negative = a car)
instance uniform vec4 tint = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform float hurt = 0.0;                // 0 = as new … 1 = beaten up
global uniform float rain_amount;

varying vec3 obj_pos;
varying vec3 obj_n;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	obj_pos = VERTEX;
	obj_n = NORMAL;
}

void fragment() {
	vec3 col = COLOR.rgb;
	float metal = UV2.x;
	float rough = UV2.y;
	float coat = max(UV.x, 0.0);
	float is_paint = step(0.9, UV.x);
	if (tint.a > 0.0) {
		float lum = dot(col, vec3(0.3, 0.59, 0.11));
		col = mix(col, tint.rgb * clamp(0.55 + lum * 2.5, 0.0, 1.4), tint.a);
		coat *= 1.0 - tint.a;
		rough = mix(rough, 0.8, tint.a);
	}
	// the surface's main plane, in the object's own metres
	vec3 an = abs(obj_n);
	vec2 p;
	vec3 a;
	vec3 b;
	if (an.x > an.y && an.x > an.z) { p = obj_pos.zy; a = vec3(0.0, 0.0, 1.0); b = vec3(0.0, 1.0, 0.0); }
	else if (an.y > an.z) { p = obj_pos.xz; a = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, 1.0); }
	else { p = obj_pos.xy; a = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 1.0, 0.0); }
	float px = max(fwidth(p.x), fwidth(p.y)) + 1e-6;     // metres a pixel covers here
	vec2 bend = vec2(0.0);                                 // how the surface tips along a and b
	float soft = texture(soft_tex, p * 0.9 + 0.13).x;
	bool outside = is_wheel > 0.5 || is_paint > 0.5 || abs(obj_pos.x) > body.w * 0.93 || obj_pos.z < body.x + 0.35 || obj_pos.z > body.y - 0.3;

	if (is_paint > 0.5) {
		float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		col *= mix(0.62, 1.12, nv);                         // a metallic goes deeper as it turns away
		float near = 1.0 - smoothstep(0.0007, 0.0024, px);
		if (near > 0.0) {                                  // flakes, only where a pixel is about as small as one
			vec2 q = p * 620.0;
			float h = hash(floor(q));
			bend += (vec2(h, hash(floor(q) + 7.7)) - 0.5) * 0.13 * near;
			col *= 1.0 + near * 0.4 * step(0.95, h);
		}
		vec2 peel = texture(grain_tex, p * 3.1).xy * 2.0 - 1.0;
		bend += peel * 0.012;
		if (shut.w > 0.5 && an.x > 0.55) {                  // the doors' shut lines: a dark gap between two rounded edges
			float d = 9.0;
			float side = 0.0;
			float lo = 9.0;
			float hi = -9.0;
			for (int i = 0; i < 3; i++) {
				if (float(i) < shut.w) {
					float e = obj_pos.z - shut[i];
					if (abs(e) < abs(d)) { d = e; }
					lo = min(lo, shut[i]);
					hi = max(hi, shut[i]);
				}
			}
			bool tall = obj_pos.y > shut_y.x && obj_pos.y < shut_y.y;
			float e2 = obj_pos.y - shut_y.x;
			bool foot = obj_pos.z > lo && obj_pos.z < hi;
			float ds = tall ? abs(d) : 9.0;
			vec2 toward = vec2(sign(d), 0.0);
			if (foot && abs(e2) < ds) { ds = abs(e2); toward = vec2(0.0, sign(e2)); }
			float gap = clamp((0.0026 + px * 0.5 - ds) / px, 0.0, 1.0) * clamp(0.0052 / px, 0.6, 1.0);
			float edge = (1.0 - smoothstep(0.0026, 0.0085 + px, ds)) * (1.0 - gap);
			bend -= toward * edge * 0.75;
			col *= 1.0 - 0.94 * gap;
			coat *= 1.0 - gap;
			metal *= 1.0 - gap;
			rough = mix(rough, 0.95, gap);
		}
	}

	if (hurt > 0.01 && outside && is_wheel < 0.5) {          // dents: a few broad hollows, creased at the rim, the paint chipped there
		vec2 s = p * 0.2 + vec2(0.31, 0.07) + step(0.5, an.x) * sign(obj_n.x) * 0.23;
		const float STEP = 0.016;
		float n0 = textureLod(soft_tex, s, 2.0).x;
		vec2 g = vec2(textureLod(soft_tex, s + vec2(STEP, 0.0), 2.0).x - textureLod(soft_tex, s - vec2(STEP, 0.0), 2.0).x,
			textureLod(soft_tex, s + vec2(0.0, STEP), 2.0).x - textureLod(soft_tex, s - vec2(0.0, STEP), 2.0).x) / (2.0 * STEP);
		float at = 0.72 - 0.2 * hurt;
		float in_dent = smoothstep(at - 0.03, at + 0.04, n0);
		bend += g * 0.11 * in_dent * (0.5 + hurt);
		if (is_paint > 0.5) {
			float crumb = texture(soft_tex, p * 3.1).x * 0.55 + texture(soft_tex, p * 11.0 + 0.3).x * 0.45;
			float rim = smoothstep(0.045, 0.0, abs(n0 - at)) * hurt;
			float chip = smoothstep(0.7, 0.72, crumb * 0.72 + rim * 0.4);
			float bare = smoothstep(0.745, 0.765, crumb * 0.72 + rim * 0.4);
			float lane = floor(p.y * 170.0 + texture(soft_tex, vec2(p.x * 0.2, 0.3)).x * 40.0);
			float scratch = step(0.955, hash(vec2(lane, 3.0))) * smoothstep(at - 0.12, at, n0) * step(hash(vec2(lane, 8.0)), hurt) * smoothstep(0.0045, 0.0015, px);
			chip = max(chip, scratch);
			col = mix(col, vec3(0.3, 0.3, 0.29), chip);       // primer
			col = mix(col, vec3(0.13, 0.095, 0.075), bare * chip);
			metal = mix(metal, 0.1 + bare * 0.4, chip);
			rough = mix(rough, 0.6, chip);
			coat *= 1.0 - chip;
		}
	}

	if (outside && dirt > 0.0) {
		float blot = texture(soft_tex, p * 2.3).x * 0.6 + texture(grain_tex, p * 0.9).y * 0.4;
		float g = 0.0;
		if (is_wheel > 0.5) {
			float r = length(obj_pos.yz);
			g = 0.35 + 0.5 * blot + 0.4 * smoothstep(0.12, 0.05, r);   // brake dust round the hub
			g *= 0.45;
		} else if (waterline < 0.0) {
			g = smoothstep(0.5, 0.0, obj_pos.y - body.z + (blot - 0.5) * 0.35) * 0.8;
			if (wheels.z > 0.0) {
				for (int i = 0; i < 2; i++) {                 // the fan each wheel throws up behind itself
					float back = obj_pos.z - wheels[i] - wheels.z * 0.75;
					float up = obj_pos.y - body.z;
					float fan = smoothstep(-0.05, 0.08, back) * smoothstep(0.95, 0.1, back + max(up, 0.0) * 1.1);
					g = max(g, fan * (0.45 + 0.75 * blot));
				}
			}
			g = max(g, smoothstep(0.55, 0.0, body.y - obj_pos.z) * step(obj_pos.y, body.z + 0.62) * (0.2 + 0.5 * blot));   // the tail sucks it up
		}
		g = clamp(g * dirt * 1.35, 0.0, 0.9);
		col = mix(col, vec3(0.15, 0.122, 0.092) * (0.7 + 0.5 * blot) * (1.0 - 0.4 * rain_amount), g);
		coat *= 1.0 - g;
		metal *= 1.0 - g * 0.8;
		rough = mix(rough, mix(0.85, 0.42, rain_amount), g);
	}

	if (waterline > 0.0) {
		float up = obj_pos.y - waterline;
		float blot = texture(soft_tex, vec2(p.x * 1.7, p.y * 6.0)).x;
		float line = smoothstep(0.07, 0.0, abs(up + 0.01) - blot * 0.03) * smoothstep(0.25, 0.6, blot + 0.15);
		if (an.y < 0.8 && obj_n.x * obj_pos.x > -0.02) {
			col = mix(col, vec3(0.05, 0.062, 0.03), line * 0.55);          // the scum line
			float run = texture(soft_tex, vec2(p.x * 4.1, p.y * 0.35)).x;
			col *= 1.0 - 0.3 * smoothstep(0.55, 0.75, run) * smoothstep(0.7, 0.05, up);   // rust and salt running down
			rough = mix(rough, 0.08, smoothstep(0.16, 0.0, up));             // wet to a hand above the water
			float t = TIME * 0.55;
			float w1 = texture(soft_tex, p * vec2(0.9, 1.6) + vec2(t * 0.11, t * 0.07)).x;
			float w2 = texture(soft_tex, p * vec2(1.1, 1.9) - vec2(t * 0.09, -t * 0.05)).x;
			float caustic = smoothstep(0.075, 0.0, abs(w1 - w2)) * smoothstep(0.75, 0.0, up) * step(0.0, up);
			col *= 1.0 + 0.55 * caustic;                                    // light thrown up by the water
		}
	}

	if (rain_amount > 0.02 && coat > 0.2) {                    // beads on waxed paint, runs down the sides
		float near = 1.0 - smoothstep(0.0016, 0.0045, px);
		if (near > 0.0) {
			for (int i = 0; i < 2; i++) {
				float size = i == 0 ? 105.0 : 58.0;
				vec2 q = p * size + float(i) * 3.7;
				vec2 id = floor(q);
				float h = hash(id + float(i) * 17.0);
				vec2 c = vec2(0.3 + 0.4 * h, 0.3 + 0.4 * hash(id + 3.1));
				vec2 d = fract(q) - c;
				float r = 0.06 + 0.2 * pow(hash(id + 9.4), 2.0);
				float on = step(h, 0.55 * rain_amount) * step(length(d), r);
				bend += d / r * on * 0.42 * near * smoothstep(1.0, 0.7, length(d) / r);
				col *= 1.0 - 0.12 * on * near;
			}
		}
		rough = mix(rough, 0.12, rain_amount * 0.5 * smoothstep(0.4, 0.9, obj_n.y));
	}

	if (UV.y > 0.001) {
		vec2 g = texture(grain_tex, p * grain_scale).xy * 2.0 - 1.0;
		g += (texture(grain_tex, p * grain_scale * 2.7 + 0.37).xy * 2.0 - 1.0) * 0.5;
		bend += g * UV.y * 0.35;
	}
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * (a * bend.x + b * bend.y)));
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = rough;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.05;
}
