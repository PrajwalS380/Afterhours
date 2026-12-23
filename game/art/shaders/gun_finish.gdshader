shader_type spatial;
// The guns' own finish (D-3005). Same vertex layout as part_finish.gdshader (COLOR, UV2 = metallic + roughness,
// UV = coat + grain), plus what you only see on something held in front of your eyes for a whole match:
//   - edges worn to bare metal (or polished plastic), found from how tightly the surface curves
//   - hairline scratches, finger grease that changes the shine, oil on the steel
//   - patterns cut into it: grain 1..2 = checkering, 2..3 = grooves across the gun
//   - coat -0.75 = oiled walnut with its growth rings and pores
//   - drops and wet shine in the rain (rain_amount, times this gun's own `wet`)
// Sizes are the gun's own metres, so they are right both in the hands (0.35 scale) and on the ground.

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
instance uniform vec4 tint = vec4(1.0, 1.0, 1.0, 0.0);   // weapon skins: recolour toward tint.rgb by tint.a
instance uniform float wet = 1.0;                        // 0 = under a roof
global uniform float rain_amount;

varying vec3 obj_pos;
varying vec3 obj_n;

void vertex() {
	obj_pos = VERTEX;
	obj_n = NORMAL;
}

void fragment() {
	vec3 col = COLOR.rgb;
	float metal = UV2.x;
	float rough = UV2.y;
	float coat = max(UV.x, 0.0);
	float grain = fract(UV.y);
	float cut = floor(UV.y);
	bool wood = UV.x < -0.5;

	// the plane this spot faces: p.x runs along the gun, p.y across it
	vec3 an = abs(obj_n);
	vec2 p;
	vec3 a;
	vec3 b;
	if (an.x > an.y && an.x > an.z) { p = obj_pos.zy; a = vec3(0.0, 0.0, 1.0); b = vec3(0.0, 1.0, 0.0); }
	else if (an.y > an.z) { p = obj_pos.zx; a = vec3(0.0, 0.0, 1.0); b = vec3(1.0, 0.0, 0.0); }
	else { p = obj_pos.xy; a = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 1.0, 0.0); }

	// fades fine patterns out before they shimmer
	float px = length(fwidth(obj_pos));
	float near = 1.0 - smoothstep(0.0004, 0.0012, px);

	vec3 n1 = texture(grain_tex, p * 9.0).xyz;          // patches a few centimetres across
	vec3 n2 = texture(grain_tex, p * 31.0 + 0.37).xyz;
	float blot = n1.x * 0.6 + n2.y * 0.4;

	if (wood) {
		// rings seen lengthwise: distance from the heart of the plank, wandering along the grain
		float z = obj_pos.z;
		float wander = sin(z * 9.0 + 0.8) * 0.006 + sin(z * 23.0) * 0.0018 + sin(z * 51.0 + obj_pos.y * 40.0) * 0.0006;
		float r = length(obj_pos.xy * vec2(1.0, 0.7) + vec2(0.05, 0.05 + wander));
		float ring = 0.5 + 0.5 * sin(r * 1500.0 + sin(r * 310.0) * 2.2);
		float pore = texture(grain_tex, vec2(p.x * 2.6, p.y * 88.0)).x;
		col *= mix(0.72, 1.16, ring * 0.45 + n1.x * 0.35 + pore * 0.2);
		col = mix(col, col * vec3(0.42, 0.36, 0.34), smoothstep(0.6, 0.74, pore) * 0.6 * near);
		rough = mix(rough, rough + 0.16, pore);
	}
	if (tint.a > 0.0) {
		float lum = dot(col, vec3(0.3, 0.59, 0.11));
		col = mix(col, tint.rgb * clamp(0.55 + lum * 2.5, 0.0, 1.4), tint.a);
	}

	// worn edges: how fast the normal turns over the surface, 1/metres, convex only
	vec3 dn1 = dFdx(obj_n);
	vec3 dn2 = dFdy(obj_n);
	vec3 dp1 = dFdx(obj_pos);
	vec3 dp2 = dFdy(obj_pos);
	float bend = max(dot(dn1, dp1) / max(dot(dp1, dp1), 1e-12), dot(dn2, dp2) / max(dot(dp2, dp2), 1e-12));
	float worn = smoothstep(150.0, 520.0, bend * (0.45 + 1.1 * blot)) * near;
	// hairlines, mostly along the gun, a few across; only where hands and slings rub
	float line = smoothstep(0.735, 0.8, texture(grain_tex, vec2(p.x * 4.0 + p.y * 1.4, p.y * 170.0 - p.x * 17.0)).x);
	line = max(line, smoothstep(0.76, 0.82, texture(grain_tex, vec2(p.x * 150.0 + p.y * 60.0, p.y * 5.0)).y));
	line *= smoothstep(0.42, 0.62, blot) * near;
	float bare = 0.0;
	if (metal > 0.5) {
		bare = clamp(worn * 0.75 + line * 0.4, 0.0, 1.0);
		col = mix(col, vec3(0.36, 0.36, 0.37), bare);
		rough = mix(rough, 0.3, bare);
		metal = mix(metal, 1.0, bare);
		rough += (blot - 0.5) * 0.34;                     // finger grease and oil
		col *= mix(0.86, 1.1, n1.y);
	} else {
		bare = clamp(worn * 0.4 + line * 0.3, 0.0, 1.0);
		col = mix(col, col * 1.5 + 0.02, bare);
		rough = mix(rough, 0.4, worn * 0.5) + (blot - 0.5) * 0.26;
	}

	vec3 off = vec3(0.0);
	if (cut > 1.5) {
		float t = fract(p.x / 0.0019) - 0.5;              // grooves across the gun
		off += a * sign(t) * smoothstep(0.1, 0.4, abs(t)) * 0.75 * near;
		col *= mix(1.0, 0.45 + 0.75 * smoothstep(0.5, 0.2, abs(t)), near);
	} else if (cut > 0.5) {
		vec2 q = vec2(p.x * 0.72 + p.y, p.x * 0.72 - p.y) / 0.0021;
		vec2 f = fract(q) - 0.5;                          // little pyramids, their valleys dark with grime
		vec2 s = sign(f) * smoothstep(0.03, 0.2, abs(f));
		off += (a * (s.x + s.y) * 0.72 + b * (s.x - s.y)) * 0.42 * near;
		col *= mix(0.86, 0.42 + 0.72 * smoothstep(0.5, 0.3, max(abs(f.x), abs(f.y))), near);
	} else if (grain > 0.001) {
		vec2 g = texture(grain_tex, p * 24.0).xy * 2.0 - 1.0;
		g += (texture(grain_tex, p * 96.0 + 0.37).xy * 2.0 - 1.0) * 0.8 * near;
		off += (a * g.x + b * g.y) * grain * 0.3;
	}

	// rain: beads on upright and flat faces, everything a little darker and shinier
	float w = rain_amount * wet;
	if (w > 0.01) {
		vec2 cell = p / 0.0062;
		vec2 id = floor(cell);
		vec2 h = fract(sin(vec2(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3)))) * 43758.5453);
		vec2 d = fract(cell) - 0.5 - (h - 0.5) * 0.5;
		float size = 0.1 + 0.2 * h.x;
		float bead = smoothstep(size, size * 0.7, length(d)) * step(h.y, 0.34 * w) * near;
		off = mix(off, (a * d.x + b * d.y) * (1.6 / size) * 0.5, bead);
		rough = mix(mix(rough, 0.24, 0.35 * w), 0.04, bead);
		col *= 1.0 - 0.18 * w + 0.12 * bead;
		coat = max(coat, 0.3 * w);
	}

	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = 0.5;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.07;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * off));
}
