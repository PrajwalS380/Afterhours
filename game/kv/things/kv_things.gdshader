shader_type spatial;
// Everything people own (K-09, K-10): one drawing for any number of things. The makers put the colour, already dark in the
// corners, into the points of the shape and say what it is made of: UV2.x = the kind, UV2.y = its pattern. UV = metres.
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float dust : hint_range(0.0, 1.0), instance_index(0) = 0.08;      // what stands in a house for years has 0.35
instance uniform float wet : hint_range(0.0, 1.0), instance_index(1) = 0.0;
instance uniform float outside : hint_range(0.0, 1.0), instance_index(3) = 0.0;       // 1: no roof above it, so frost lies on it (D-1838)
#ifdef KV_FADE
instance uniform float share : hint_range(0.0, 1.0), instance_index(2) = 1.0;         // things come dot by dot (K-11)
#endif

#include "res://game/kv/light/kv_fog.gdshaderinc"

instance uniform vec4 room_light : source_color, instance_index(4) = vec4(1.0, 0.72, 0.42, 0.0);      // of the lit room it stands in (K-37); a: how much

varying vec3 place;
varying vec3 own;                                               // in the thing itself: rust and dirt don't swim when it moves
varying vec3 own_facing;
varying vec3 facing;
varying flat vec2 made;

const int MATT = 0; const int WOOD = 1; const int CLOTH = 2; const int PAINT = 3; const int METAL = 4; const int GLAZE = 5;
const int WRITTEN = 6; const int LEATHER = 7; const int ENAMEL = 8; const int WOVEN = 9; const int GLOW = 10; const int RUST = 11;

vec3 linear(vec3 c) {
	return pow(c, vec3(2.2));
}

float line(float at, float every, float thick, float soft) {
	float q = abs(fract(at / every + 0.5) - 0.5) * every;
	return (1.0 - smoothstep(thick - soft, thick + soft, q)) * clamp(1.4 - soft * 3.0 / every, 0.0, 1.0);
}

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

#ifdef KV_FLOAT
#include "res://game/kv/water/kv_float.gdshaderinc"
#endif

void vertex() {
	own = VERTEX;
#ifdef KV_FLOAT
	float_on(VERTEX, NORMAL, TANGENT, BINORMAL, CUSTOM0, CUSTOM1);
#endif
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own_facing = NORMAL;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	made = UV2;
}

void fragment() {
#ifdef KV_HOLE
	if (in_hole((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) {
		discard;
	}
#endif
#ifdef KV_FADE
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= share) {
		discard;
	}
#endif
	int kind = int(made.x + 0.5);
	int pattern = int(mod(made.y + 0.5, 16.0));                 // 16 more: it stands in a lit room
	vec3 c = linear(COLOR.rgb);
	float rough = COLOR.a;
	float metal = 0.0;
	float porous = 0.15;                                         // how much rain it drinks
	vec3 light_out = vec3(0.0);
	float dot_m = max(length(fwidth(UV)), 1e-5);                 // how many metres one dot of the screen covers
	float near = 1.0 - smoothstep(0.0015, 0.006, dot_m);
	float close = 1.0 - smoothstep(0.0002, 0.0007, dot_m);       // held before the eyes
	vec3 g = texture(grain_tex, UV * 2.5).rgb;
	vec3 fine = texture(grain_tex, UV * 13.0 + 0.3).rgb;
	vec3 tiny = texture(grain_tex, UV * 47.0 + 0.7).rgb;
	vec2 slope = (g.rg - 0.5) * 0.35 * near + (tiny.rg - 0.5) * 0.12 * close;
	float tone = (g.b - 0.5) * 0.3 + (fine.b - 0.5) * 0.25 * near + (tiny.b - 0.5) * 0.12 * close;
	if (kind == WOOD) {                                          // long fibres, rings that run together, pores when near
		float w = texture(grain_tex, UV * vec2(0.55, 5.5) + 0.17).b;
		float f = texture(grain_tex, UV * vec2(2.2, 38.0)).b;
		float p = texture(grain_tex, UV * vec2(9.0, 160.0) + 0.4).b;
		float ring = 0.5 + 0.5 * sin((w * 5.0 + UV.y * 26.0) * 6.283);
		float s = (w - 0.5) * 1.1 + (f - 0.5) * 0.9 * near + (p - 0.5) * 0.7 * close + (ring - 0.5) * 0.22;
		c *= pattern == 1 ? 1.0 + s * 0.45 : clamp(1.0 + s, 0.35, 1.6);
		c = mix(c, c * vec3(1.06, 0.98, 0.88), ring * 0.5);
		rough += (f - 0.5) * 0.25;
		slope = vec2(0.0, (f - 0.5) * 0.5 * near + (p - 0.5) * 0.5 * close);
		porous = 0.7;
	} else if (kind == CLOTH) {                                  // threads when near, and what was woven or printed on it
		vec2 t = UV;
		float soft = dot_m * 0.8;
		vec3 light_ = mix(c, vec3(0.75, 0.68, 0.52), 0.65);
		if (pattern == 1) {
			c = mix(c, light_, line(t.x, 0.035, 0.0045, soft));
		} else if (pattern == 2) {
			c = mix(c, c * 0.45, 0.5 * line(t.x, 0.05, 0.012, soft) + 0.5 * line(t.y, 0.05, 0.012, soft));
		} else if (pattern == 3) {
			vec2 q = fract(t / 0.03 + vec2(floor(t.y / 0.03) * 0.5, 0.0)) - 0.5;
			c = mix(c, light_, (1.0 - smoothstep(0.17, 0.22 + soft * 20.0, length(q))) * clamp(1.0 - soft * 40.0, 0.25, 1.0));
		} else if (pattern == 4) {                               // a border of gold thread
			float border = line(t.y - 0.03, 0.42, 0.022, soft) - line(t.y - 0.03, 0.42, 0.012, soft) * 0.6;
			c = mix(c, vec3(0.52, 0.36, 0.11), clamp(border, 0.0, 1.0));
		} else if (pattern == 6) {                               // the ribbon of a medal
			c = mix(c, vec3(0.62, 0.55, 0.4), line(t.x, 0.032, 0.0036, soft) + line(t.x + 0.009, 0.032, 0.0009, soft));
		}
		float every = pattern == 5 ? 0.0011 : 0.00055;           // gauze is open, shirts are tight
		vec2 thread = abs(fract(UV / every) - 0.5) * 2.0;
		float seen = 1.0 - smoothstep(every * 0.18, every * 0.5, dot_m);
		float over = mod(floor(UV.x / every) + floor(UV.y / every), 2.0);
		float h = mix(thread.x, thread.y, over);
		c *= 1.0 + tone * 0.55 - h * h * (pattern == 5 ? 0.55 : 0.3) * seen;
		slope = (g.rg - 0.5) * 0.8 + (over > 0.5 ? vec2(0.0, fract(UV.y / every) - 0.5) : vec2(fract(UV.x / every) - 0.5, 0.0)) * 0.7 * seen;
		rough = max(rough, 0.6);
		SPECULAR = 0.25;
		porous = 0.9;
	} else if (kind == PAINT) {                                  // paint on steel, worn thin where edges are touched, chipped, scratched
		c *= 1.0 + tone * 0.4;
		float chip = smoothstep(0.66, 0.74, fine.b * 0.5 + g.b * 0.5);
		if (pattern == 1) {
			float s = texture(grain_tex, UV * vec2(1.7, 31.0) + 0.6).b;
			float scratch = smoothstep(0.72, 0.78, s) * near;
			c = mix(c, c * 1.7 + 0.02, scratch * 0.6);
			rough += scratch * 0.2 + (fine.b - 0.5) * 0.25;
			slope += vec2(0.0, scratch * 0.25);
		}
		vec3 under = mix(vec3(0.13, 0.07, 0.04), vec3(0.22, 0.21, 0.2), step(0.5, tiny.b));
		c = mix(c, under, chip * 0.8);
		rough = mix(rough + tone * 0.4, 0.8, chip);
	} else if (kind == METAL) {
		metal = 0.88;
		porous = 0.0;
		c *= 1.0 + tone * 0.12;
		rough = clamp(rough + tone * 0.4 + (fine.b - 0.5) * 0.2, 0.08, 1.0);
		if (pattern == 1) {                                      // years of fingers: dull clouds, dark in its hollows
			float old = smoothstep(0.42, 0.66, g.b * 0.6 + texture(grain_tex, own.xy * 6.0 + own.z * 4.0).b * 0.4);
			c = mix(c, c * vec3(0.55, 0.5, 0.45), old * 0.5);
			rough = mix(rough, rough + 0.25, old);
		} else if (pattern == 2) {                               // a mirror that goes blind
			float blind = smoothstep(0.6, 0.72, g.b * 0.7 + fine.b * 0.3);
			c = mix(c, vec3(0.05, 0.045, 0.035), blind);
			metal = 0.55 * (1.0 - blind);
			rough = mix(0.04, 0.6, blind);
			slope *= 0.1;
		} else if (pattern == 3) {                               // scoured with ash, round and round
			float lid = smoothstep(0.6, 0.8, abs(own_facing.y));
			float s = texture(grain_tex, mix(vec2(own.y * 46.0, atan(own.x, own.z) * 0.15), vec2(length(own.xz) * 46.0, atan(own.x, own.z) * 0.15), lid)).b;
			slope += mix(vec2(0.0, 1.0), normalize(own.xz + 1e-5), lid) * (s - 0.5) * 0.35 * near;
			rough += (s - 0.5) * 0.3;
		} else if (pattern == 4) {                               // beaten: a flat for every stroke of the hammer
			vec2 q = UV / 0.014;
			q.x += 0.5 * mod(floor(q.y), 2.0);
			vec2 r = fract(q) - 0.5 + (vec2(dice(floor(q)), dice(floor(q) + 7.0)) - 0.5) * 0.3;
			float d = dot(r, r);
			slope += r * 1.3 * smoothstep(0.3, 0.12, d) * near;
			c *= 1.0 - 0.18 * smoothstep(0.1, 0.3, d);
		} else if (pattern == 5) {                               // fine ruled lines
			slope.y += (fract(UV.y / 0.0011) - 0.5) * 0.5 * (1.0 - smoothstep(0.0002, 0.0005, dot_m));
		} else if (pattern == 6) {                               // zinc flowers
			vec2 q = UV / 0.013;
			vec2 mine = vec2(0.0);
			float best = 9.0;
			for (int i = 0; i < 9; i++) {
				vec2 k = floor(q) + vec2(float(i % 3 - 1), float(i / 3 - 1));
				float d = length(k + 0.5 + (vec2(dice(k), dice(k + 7.0)) - 0.5) * 0.9 - q);
				if (d < best) {
					best = d;
					mine = k;
				}
			}
			c *= 0.88 + 0.22 * dice(mine);
			rough += (dice(mine + 3.0) - 0.5) * 0.2;
		} else if (pattern == 8) {                               // machined, oiled, carried for years: hair lines along it, no clouds
			float hair = texture(grain_tex, UV * vec2(3.0, 90.0) + 0.2).b;
			c *= 1.0 - tone * 0.05 + (hair - 0.5) * 0.10 * near;
			rough += (hair - 0.5) * 0.16 * near + smoothstep(0.55, 0.7, g.b) * 0.10;
			slope = vec2(0.0, (hair - 0.5) * 0.22 * close) + (tiny.rg - 0.5) * 0.05 * close;
		} else if (pattern == 9) {                               // blued steel: hands, holster and years rub it down to silver
			float hair = texture(grain_tex, UV * vec2(3.0, 90.0) + 0.2).b;
			float rub = smoothstep(0.40, 0.75, texture(grain_tex, own.zy * vec2(1.3, 2.2) + own.x).b * 0.75 + g.b * 0.12 + hair * 0.13);
			c = mix(c, vec3(0.26, 0.26, 0.26), rub * 0.55);
			c *= 1.0 + (hair - 0.5) * 0.10 * near;
			rough += rub * 0.06 + (hair - 0.5) * 0.14 * near;
			slope = vec2(0.0, (hair - 0.5) * 0.18 * close) + (tiny.rg - 0.5) * 0.05 * close;
		} else if (pattern == 7) {                               // struck: something that was once a picture
			float s = texture(grain_tex, own.xz * 34.0).b;
			slope += (texture(grain_tex, own.xz * 34.0).rg - 0.5) * 1.4 * close;
			c *= 0.75 + 0.5 * s;
		}
	} else if (kind == GLAZE) {
		porous = 0.0;
		rough = clamp(rough + (fine.b - 0.5) * 0.12, 0.04, 1.0);
		slope *= 0.4;
		if (pattern == 1) {                                      // scuffed plastic, or ice
			c *= 1.0 + tone * 0.5;
			rough += smoothstep(0.5, 0.7, fine.b) * 0.3;
		} else if (pattern == 2) {                               // scales, pale below
			vec2 q = UV / 0.0042;
			q.x += 0.5 * mod(floor(q.y), 2.0);
			vec2 r = fract(q) - 0.5;
			float seen = 1.0 - smoothstep(0.0007, 0.0022, dot_m);
			c = mix(c, vec3(0.62, 0.63, 0.62), smoothstep(0.25, -0.6, facing.y));
			c *= 1.0 - smoothstep(0.36, 0.5, length(r)) * 0.4 * seen;
			slope += r * 0.6 * seen;
			metal = 0.35;
		} else if (pattern == 3) {                               // a net of fine cracks
			float s = abs(texture(grain_tex, UV * 8.0).b - 0.5) + abs(texture(grain_tex, UV * 5.3 + 0.4).b - 0.5) * 0.4;
			c = mix(c * vec3(0.5, 0.42, 0.32), c, smoothstep(0.004, 0.02 + dot_m * 12.0, s) * 0.5 + 0.5);
		} else if (pattern == 5) {                               // tea, oil: no dust stays, a paler ring at the glass
			slope = vec2(0.0);
			rough = 0.04;
		} else if (pattern == 4) {                               // many layers seen from the edge
			c *= 0.85 + 0.3 * texture(grain_tex, vec2(length(own.xz) * 90.0, 0.3)).b;
		}
	} else if (kind == WRITTEN) {                                // a hand, a printer, a stamp. Nobody can read it, everybody knows what it is
		float soft = dot_m * 0.7;
		vec3 ink = vec3(0.03, 0.035, 0.07);
		porous = 0.9;
		c *= 1.0 + tone * 0.3;
		float old = smoothstep(0.45, 0.85, g.b) * 0.8;
		if (pattern == 0) {
			float row = floor(UV.y / 0.0085);
			float word = step(0.32, fract(sin(row * 17.3 + floor(UV.x / 0.013) * 5.1) * 437.5));
			float wave = sin(UV.x * 2900.0 + row * 9.0) * 0.6 + sin(UV.x * 1700.0 + row * 31.0) * 0.4;
			float hand = line(UV.y + wave * 0.0012 * close, 0.0085, mix(0.0014, 0.00042, close), soft);
			c = mix(c, ink, 0.75 * hand * word * mix(0.7, 1.0, close));
		} else if (pattern == 1) {                               // the edges of many pages
			c *= 0.82 + 0.18 * sin((abs(facing.y) > 0.5 ? UV.x : own.y) * 5200.0) * (1.0 - smoothstep(0.0002, 0.0006, dot_m));
		} else if (pattern == 2) {                               // a measuring tape
			c = mix(c, ink, line(UV.x, 0.01, 0.0007, soft) * 0.8 + line(UV.x, 0.002, 0.00018, soft) * 0.5 * step(0.5, fract(-UV.y / 0.016)));
		} else if (pattern == 3) {                               // days of a month
			vec2 q = floor(UV / vec2(0.036, 0.034));
			vec2 r = fract(UV / vec2(0.036, 0.034));
			float n = step(0.25, r.x) * step(r.x, 0.75) * step(0.25, r.y) * step(r.y, 0.75);
			vec3 day = fract(sin(q.x * 3.1 + q.y * 7.7) * 91.7) > 0.86 ? vec3(0.45, 0.04, 0.03) : ink;
			c = mix(c, day, n * 0.6 * step(0.35, fine.r * 0.5 + 0.5 * dice(floor(UV * vec2(900.0, 700.0)))));
		} else if (pattern == 4) {                               // columns of print, a heading, one grey picture
			vec2 q = vec2(mod(UV.x, 0.058), UV.y);
			float row = floor(UV.y / 0.0034);
			float col = floor(UV.x / 0.058);
			float block = step(0.004, q.x) * step(q.x, 0.054);
			float word = step(0.2, dice(vec2(floor(q.x / 0.0052), row + col * 7.0)));
			float text = line(UV.y, 0.0034, 0.00085, soft) * word * mix(0.55, step(0.35, dice(floor(UV * vec2(1300.0, 900.0)))), close);
			float head = step(0.16, UV.y) * step(UV.y, 0.185) * step(0.25, dice(vec2(floor(UV.x / 0.016), 3.0)));
			vec2 p = (UV - vec2(0.087, 0.05)) / vec2(0.05, 0.035);
			float shot = step(max(abs(p.x), abs(p.y)), 1.0);
			text = mix(0.32 * word, text, clamp(1.6 - dot_m / 0.0006, 0.0, 1.0));   // from further away print is grey, not gone
			c = mix(c, ink, block * text * 0.75 * (1.0 - shot) * (1.0 - step(0.155, UV.y)));
			c = mix(c, ink, head * 0.8);
			c = mix(c, mix(ink, c, 0.3 + 0.5 * smoothstep(-0.5, 0.9, -p.y + (g.b - 0.5) * 2.0)), shot);
		} else if (pattern == 5) {                               // a photograph: someone before a wall, not looking at us
			vec2 p = UV / 0.05;
			float grey = 0.5 - 0.16 * p.y + (g.b - 0.5) * 0.2;
			float body = smoothstep(-0.03, 0.03, p.y - 0.3 - 0.55 * p.x * p.x - 0.5 * pow(abs(p.x), 6.0));
			grey = mix(grey, 0.2 + 0.05 * sin(p.x * 21.0 + p.y * 6.0) + 0.1 * (0.5 - p.x), body);
			float open = smoothstep(0.03, -0.03, abs(p.x - 0.01) - 0.2 + (p.y - 0.28) * 0.55);
			grey = mix(grey, 0.72, body * open);                 // a pale shirt between the sides of a dark coat
			vec2 h = p - vec2(0.02, -0.17);
			float neck = smoothstep(0.02, -0.02, abs(h.x) - 0.115) * step(0.1, h.y) * smoothstep(0.02, -0.02, h.y - 0.5 + abs(h.x));
			grey = mix(grey, 0.26, neck);
			float hair = smoothstep(0.03, -0.03, length((h - vec2(-0.01, -0.07)) * vec2(1.12, 0.92)) - 0.3);
			grey = mix(grey, 0.08 + 0.05 * smoothstep(-0.2, 0.2, h.x), hair);
			float jaw = smoothstep(0.02, -0.02, length((h - vec2(0.02, 0.03)) * vec2(1.32 + 0.5 * max(h.y, 0.0), 0.95)) - 0.285);
			float light_ = 0.34 + 0.24 * smoothstep(-0.2, 0.2, h.x);
			light_ -= 0.17 * smoothstep(0.035, 0.0, abs(h.y - 0.005)) * smoothstep(0.045, 0.02, abs(abs(h.x - 0.04) - 0.095));
			light_ -= 0.09 * smoothstep(0.02, 0.0, abs(h.y + 0.045)) * smoothstep(0.06, 0.035, abs(abs(h.x - 0.04) - 0.095));
			light_ -= 0.1 * smoothstep(0.02, 0.0, abs(h.x - 0.075 + h.y * 0.2)) * step(0.0, h.y) * step(h.y, 0.12);
			light_ -= 0.13 * smoothstep(0.016, 0.0, abs(h.y - 0.185)) * smoothstep(0.075, 0.04, abs(h.x - 0.04));
			grey = mix(grey, light_, jaw * smoothstep(-0.17, -0.12, h.y - 0.18 * h.x));
			c *= grey * 1.2;
			c = mix(c, vec3(0.6, 0.55, 0.44), line(UV.x * 0.8 + UV.y - 0.052, 1.0, 0.0002, soft) * 0.8);
		} else if (pattern == 6) {                               // streets, water, one way drawn in red
			vec2 p = own.xz + (texture(grain_tex, own.xz * 4.0).rg - 0.5) * 0.02;
			float street = line(p.x + p.y * 0.3, 0.021, 0.0009, soft) + line(p.y - p.x * 0.22, 0.017, 0.0008, soft) + line(p.x * 0.7 - p.y, 0.047, 0.0016, soft);
			float sea = smoothstep(0.0, 0.0012, p.x * 0.5 + p.y - 0.052);
			c = mix(c, vec3(0.2, 0.3, 0.34), sea * 0.55);
			c = mix(c, ink, clamp(street, 0.0, 1.0) * (1.0 - sea) * 0.6);
			float way = 1.0 - smoothstep(0.0006, 0.0008 + soft, abs(own.z + 0.02 - 0.018 * sin(own.x * 62.0)));
			c = mix(c, vec3(0.42, 0.04, 0.03), way * 0.85 * step(-0.075, own.x) * step(own.x, 0.045));
		} else if (pattern == 7) {                               // a form: frame, lines to write on, a round stamp
			vec2 e = abs(fract(UV / vec2(0.05, 0.03) + 0.5) - 0.5);
			float frame = line(UV.y, 0.0075, 0.00022, soft) * 0.55;
			float wave = line(UV.y + 0.0011 * sin(UV.x * 700.0), 0.0022, 0.00016, soft) * 0.4 * close;
			float word = line(UV.y + 0.0022, 0.0075, 0.0007, soft) * step(0.4, dice(vec2(floor(UV.x / 0.0042), floor(UV.y / 0.0075))));
			c = mix(c, ink, clamp(frame + wave + word * 0.7, 0.0, 1.0) * 0.7);
			float r = length(UV - vec2(0.018, 0.006));
			float stamp = line(r - 0.0085, 1.0, 0.0006, soft) + line(r - 0.0062, 1.0, 0.0003, soft) + step(r, 0.0055) * line(UV.y + UV.x * 0.4, 0.0026, 0.0007, soft);
			c = mix(c, vec3(0.3, 0.05, 0.12), clamp(stamp, 0.0, 1.0) * 0.6 * step(0.35, fine.b));
		} else if (pattern == 8) {                               // printed loud: bands and a disc, no letters
			vec3 pale = vec3(0.68, 0.56, 0.32);
			float band = step(abs(fract(UV.y / 0.19 + 0.5) - 0.5), 0.09) - step(abs(fract(UV.y / 0.19 + 0.5) - 0.5), 0.07);
			float disc = 1.0 - smoothstep(0.012, 0.0125 + soft, length(vec2(fract(UV.x / 0.052) - 0.5, fract(UV.y / 0.095 + 0.5) - 0.5) * vec2(0.052, 0.095)));
			c = mix(c, pale, clamp(band + disc, 0.0, 1.0) * 0.85);
		} else if (pattern == 9) {                               // the face of a clock: yellow outside, spots of age
			c *= mix(1.0, 0.85, smoothstep(0.1, 0.9, g.b));
			c = mix(c, vec3(0.2, 0.13, 0.06), smoothstep(0.72, 0.78, fine.b) * 0.35);
			old *= 0.25;
		} else if (pattern == 10) {                              // typed
			float row = floor(UV.y / 0.0084);
			float at = floor(UV.x / 0.0026);
			vec2 r = fract(UV / vec2(0.0026, 0.0084));
			float letter = step(0.18, r.x) * step(r.x, 0.86) * step(0.32, r.y) * step(r.y, 0.68) * step(0.22, dice(vec2(at, row)));
			float inside = step(0.42, dice(floor(r * vec2(4.0, 5.0)) + vec2(at, row) * 9.0));
			c = mix(c, ink, letter * mix(0.42, inside * 0.9, close));
		}
		c = mix(c, c * vec3(0.8, 0.66, 0.46), old * 0.55);       // tea, thumbs, years
		SPECULAR = 0.3;
	} else if (kind == LEATHER) {
		float s = texture(grain_tex, UV * 9.0).b;
		float crack = 1.0 - smoothstep(0.0, 0.03, abs(s - 0.5));
		if (pattern == 1) {                                      // waxed canvas
			vec2 t = abs(fract(UV / 0.0011) - 0.5);
			c *= 1.0 - 0.3 * max(t.x, t.y) * close;
			crack *= 0.3;
		}
		c *= (1.0 + tone * 0.6) * (1.0 - crack * 0.35 * near);
		slope += (texture(grain_tex, UV * 21.0).rg - 0.5) * 0.7 * near;
		rough += (g.b - 0.5) * 0.35;
		porous = 0.35;
	} else if (kind == ENAMEL) {
		porous = 0.0;
		slope *= 0.15;
		c *= 1.0 + tone * 0.12;
		if (pattern == 1) {                                      // where it fell: black iron, a brown ring
			float s = g.b * 0.65 + fine.b * 0.35;
			c = mix(c, vec3(0.3, 0.17, 0.08), smoothstep(0.655, 0.69, s));
			c = mix(c, vec3(0.02), smoothstep(0.69, 0.7, s));
			rough = mix(rough, 0.75, smoothstep(0.68, 0.7, s));
		}
	} else if (kind == WOVEN) {
		porous = 0.9;
		SPECULAR = 0.2;
		if (pattern == 1) {                                      // twisted: the strands run round it
			float w = fract((UV.x + UV.y * 0.9) / 0.0042) - 0.5;
			float seen = 1.0 - smoothstep(0.0008, 0.0024, dot_m);
			c *= 1.0 + tone - 1.5 * w * w * seen;
			slope += vec2(w, w * 0.9) * 0.8 * seen;
		} else if (pattern == 2) {                               // straw
			float w = texture(grain_tex, vec2(UV.x * 1.2, UV.y * 60.0)).b;
			c *= 0.75 + 0.5 * w;
		} else {
			float every = pattern == 3 ? 0.0085 : 0.0024;
			vec2 q = UV / every;
			float over = mod(floor(q.x) + floor(q.y), 2.0);
			vec2 r = fract(q) - 0.5;
			float w = over > 0.5 ? r.y : r.x;
			float seen = 1.0 - smoothstep(every * 0.2, every * 0.6, dot_m);
			c *= (1.0 + tone * 0.8) * (1.0 - (2.2 * w * w + 0.12 * over) * seen) * (0.86 + 0.28 * dice(over > 0.5 ? vec2(floor(q.y), 1.0) : vec2(floor(q.x), 5.0)));
			slope += (over > 0.5 ? vec2(0.0, w) : vec2(w, 0.0)) * 1.1 * seen;
		}
	} else if (kind == GLOW) {
		light_out = c * 2.6;
		c = vec3(0.02);
	} else if (kind == RUST) {
		float s = g.b * 0.6 + fine.b * 0.4;
		float eats = pattern == 1 ? smoothstep(0.5, 0.6, s + 0.13 * smoothstep(0.12, 0.0, own.y) - 0.02) : 0.75;
		vec3 red = mix(vec3(0.17, 0.065, 0.028), vec3(0.07, 0.035, 0.022), smoothstep(0.4, 0.65, tiny.b * 0.5 + fine.b * 0.5));
		c = mix(c * (1.0 + tone * 0.4), red, eats);
		rough = mix(0.5, 0.95, eats);
		slope += (fine.rg - 0.5) * 0.7 * eats;
		porous = 0.4;
	} else {                                                     // plain: crumbs, stone, chalk
		c *= 1.0 + tone * (pattern == 0 ? 0.6 : 1.1);
		if (pattern == 2) {
			c *= 0.82 + 0.4 * step(0.5, tiny.b) * near;
		}
		slope += (fine.rg - 0.5) * (pattern == 0 ? 0.0 : 0.6) * near;
		porous = 0.6;
	}
	// what lies still gets grey from above; rain takes that away
	float lies = smoothstep(0.75, 0.97, facing.y) * dust * (kind == GLOW || (kind == GLAZE && pattern == 5) ? 0.0 : 1.0) * smoothstep(0.35, 0.7, g.b * 0.6 + texture(grain_tex, place.xz * 0.7).b * 0.6) * (1.0 - wet);
	c = mix(c, vec3(0.14, 0.125, 0.105), lies * 0.45);
	rough = mix(rough, 0.95, lies * 0.6);
	metal *= 1.0 - lies * 0.5;
	if (wet > 0.01) {                                            // what drinks gets dark, what doesn't carries drops
		c *= mix(vec3(1.0), mix(vec3(0.96), vec3(0.5, 0.48, 0.46), porous), wet);
		rough = mix(rough, mix(rough * 0.55, 0.42, porous), wet);
		vec2 q = UV / 0.0065;
		vec2 at = floor(q);
		vec2 r = fract(q) - 0.5 - (vec2(dice(at), dice(at + 11.0)) - 0.5) * 0.45;
		float size = 0.1 + 0.24 * dice(at + 5.0);
		float drop = (1.0 - smoothstep(size * 0.85, size, length(r))) * step(0.35, dice(at + 3.0)) * wet * (1.0 - porous) * near;
		slope = mix(slope * mix(1.0, 0.5, wet), r / size * 0.9, drop);
		rough = mix(rough, 0.03, drop);
		c *= 1.0 - drop * 0.12;
		SPECULAR = 0.5;
	}
	if (outside > 0.0) {
		rime_on(c, rough, smoothstep(0.35, 0.85, facing.y), 1.0 - outside, g.b, fine.b, texture(grain_tex, (facing.y > 0.6 ? place.xz : vec2(place.x + place.z, place.y)) * 0.23).b, 0.0);
	}
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	METALLIC = metal;
	EMISSION = light_out + (made.y > 15.5 ? ALBEDO * room_light.rgb * room_light.a * 0.7 : vec3(0.0));
	NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
