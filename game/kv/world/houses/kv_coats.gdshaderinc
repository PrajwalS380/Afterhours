// Painted walls (K-07, chapter 46, pass 8): brick, plaster, and up to five coats of paint. The house maker says for each corner
// which list of coats it wears and how deep it is broken (vertex alpha: 32 for each list, 0 to 28 deep). Here the edges get
// ragged, with real thickness. The order can't be wrong: deeper always means older.
uniform sampler2D brick_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick_form : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 coats[40];                    // eight lists of five, the newest first: colour as seen on a screen, roughness
uniform vec4 coat_lists[8];                // number of coats, how high the newest one goes, 1 = tiles, plaster in mm

float chance2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float blobs(vec2 p) {
	vec2 i = floor(p);
	vec2 t = fract(p);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(chance2(i), chance2(i + vec2(1.0, 0.0)), t.x), mix(chance2(i + vec2(0.0, 1.0)), chance2(i + vec2(1.0, 1.0)), t.x), t.y) - 0.5;
}

// large tongues of 20 cm, flakes of 6 cm, crumbs of 1 cm. Around 0, mostly within 0.7
float steps_of(vec2 uv, float dot_m) {
	vec2 bent = uv + vec2(blobs(uv * 9.0), blobs(uv.yx * 9.0 + 7.0)) * 0.05;
	return blobs(bent * 4.7) * 0.95 + blobs(bent * 16.0 + 3.0) * 0.5 * (1.0 - smoothstep(0.02, 0.06, dot_m)) + blobs(uv * 75.0) * 0.22 * (1.0 - smoothstep(0.004, 0.012, dot_m));
}

// c, f: colour and form of plaster, given; colour and form of what shows here, returned.
void lay_coats(sampler2D grain, vec2 uv, float alpha, float high, float far, inout vec3 c, inout vec3 f, inout float rough, inout float soak) {
	float a = alpha * 255.0;
	int which = clamp(int((a + 1.5) / 32.0), 0, 7);
	float broken = clamp((a - float(which) * 32.0) / 28.0, 0.0, 1.0);
	vec4 list = coat_lists[which];
	float count = list.x;
	float ragged = steps_of(uv, length(fwidth(uv)));
	float loose = smoothstep(0.02, 0.3, broken) * (1.0 - smoothstep(0.93, 1.0, broken) * 0.6);
	// where one coat comes off, the next often comes with it: some bands get wide, some vanish
	float along = broken * (count + 1.0) + blobs(uv * 2.3 + 11.0) * loose * 2.2 + ragged * loose * min(count, 3.0);
	float deep = 0.5 + along + sin(along * 6.2832 / max(count, 2.0) + float(which)) * 0.45 * loose + max(ragged - 0.6, 0.0) * 6.0;
	deep = clamp(deep, 0.0, count + 1.99);
	// the newest coat ends where an arm ends, or tiles where the tiler stopped
	float top = list.y + (list.z > 0.5 ? 0.0 : (texture(grain, vec2(uv.x * 0.21, 0.4)).b - 0.5) * 0.35);
	float past = high - top;
	if (past > 0.0) {
		deep = max(deep, 1.0 + min(past * 4.0, 0.45));
	}
	float layer = floor(deep);
	float into = deep - layer;                                  // 0: just below the edge of the layer above, 1: about to break through
	// slope at the edges: how fast it gets deeper here
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float det = dx.x * dy.y - dx.y * dy.x;
	vec2 d = vec2(dFdx(deep), dFdy(deep));
	vec2 grad = abs(det) > 1e-12 ? vec2(d.x * dy.y - d.y * dx.y, d.y * dx.x - d.x * dy.x) / det : vec2(0.0);
	float width = max(fwidth(deep), 0.02);
	float edge = layer > 0.5 ? 1.0 - smoothstep(0.0, max(0.09, width), into) : 0.0;
	bool brick = layer > count + 0.5;
	bool plaster = !brick && layer > count - 0.5;
	float thick = brick ? 1.0 : plaster ? 0.35 : 0.16;            // 13 mm of plaster, but paint is thin
	vec2 out_of = normalize(grad + vec2(1e-5));
	if (brick) {
		vec2 b = uv / 4.08;
		vec2 gx = dFdx(b);
		vec2 gy = dFdy(b);
		float row = floor(b.y * 48.0);
		b.x += fract(sin(row * 12.9898) * 43758.5453) + fract(sin((floor(row / 48.0) + 0.5) * 12.9898) * 43758.5453);
		c = textureGrad(brick_colour, b, gx, gy).rgb;
		f = textureGrad(brick_form, b, gx, gy).rgb;
		c = mix(c, vec3(0.42, 0.37, 0.31), 0.35 * (1.0 - smoothstep(0.1, 0.7, into)));       // crumbs of plaster still stick to it
		rough = 0.92;
		soak = 0.6;
	} else {
		float stain = dot(c, vec3(0.333)) / 0.466;                 // the picture is white lime: only its changes are taken
		if (plaster) {
			c = vec3(0.40, 0.355, 0.29) * mix(1.0, stain, 0.5) * (0.92 + 0.16 * texture(grain, uv * 1.7).b);
			rough = 0.93;
			soak = 0.65;
		} else {
			vec4 paint = coats[which * 5 + clamp(int(layer), 0, 4)];
			vec3 own = pow(paint.rgb, vec3(2.2));
			rough = paint.a;
			soak = paint.a > 0.8 ? 0.65 : 0.2;
			if (list.z > 0.5 && layer < 0.5) {                    // glazed tiles of 15 cm, some a little darker
				vec2 t = uv / 0.15;
				vec2 q = abs(fract(t) - 0.5);
				float gap = smoothstep(0.482 - fwidth(t.x), 0.49, max(q.x, q.y));
				own *= 0.9 + 0.14 * fract(sin(dot(floor(t), vec2(12.9898, 78.233))) * 43758.5453);
				c = mix(own, vec3(0.24, 0.22, 0.19), gap * 0.8);
				rough = mix(rough, 0.9, gap);
				f = vec3(0.5, 0.5, 0.7 - 0.4 * gap);
			} else {
				c = own * mix(1.0, stain, 0.55);
				f = mix(vec3(0.5, 0.5, f.b), f, paint.a);
			}
		}
	}
	f.rg += vec2(out_of.x, -out_of.y) * edge * thick * 0.5 * (1.0 - far * 0.5);
	c *= 1.0 - edge * thick * 0.6;                                // the layer above throws a small shadow
	float lip = smoothstep(1.0 - max(0.1, width), 1.0, into) * (brick ? 0.0 : 1.0);
	c = mix(c, c * 1.12 + 0.012, lip * 0.6);                      // and its own edge is clean and light
}
