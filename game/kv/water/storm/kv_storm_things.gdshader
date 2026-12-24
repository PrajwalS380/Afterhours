shader_type spatial;
// Everything the storm carries or pulls at, in one draw (K-31). CUSTOM0: kind, its own number, x of its line, place on the line.
//   0 a leaf  1 paper  2 a sheet of tin  3 washing on its line until it tears  4 the line
// VERTEX is the thing's own shape. For washing: x along the line, y down from it.
render_mode cull_disabled, unshaded, shadows_disabled, world_vertex_coords;
#include "kv_storm.gdshaderinc"
uniform float wind = 2.0;                                              // m/s, also on a still night: washing always hangs there
uniform float torn = 0.0;                                              // seconds since the great storm began
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 holes[16];                                                // K-33: x of the line, along it, m below it, own number
uniform int hole_count = 0;
varying flat float line_x;
varying float along_;
varying vec3 light;
varying vec3 dye;
varying vec2 cloth;
varying flat vec2 what;
varying highp vec3 place;

const float WAY = 134.0;                                               // m a flying thing goes before it begins again

// Where a flying thing is after `u` metres. Also in KvStorm.tin_at().
highp vec3 flies(int kind, float own, highp float u, out float low) {
	float x = u - 12.0;
	float hop = 7.0 + 5.0 * own;
	float h = abs(sin(PI * u / hop + own * 9.0));
	low = h;
	float y = kind == 2 ? 0.10 + (0.5 + 1.5 * own) * h : (kind == 0 ? 0.15 + 3.6 * fract(own * 13.7) * (0.55 + 0.45 * sin(u * 0.7 + own * 30.0)) : 0.4 + 2.2 * (0.5 + 0.5 * sin(u * 0.33 + own * 20.0)));
	float z = kind == 2 ? 0.75 * sin(u * 0.19 + own * 17.0) : 1.35 * sin(u * (0.21 + 0.2 * own) + own * 50.0);
	return vec3(x, street_at(x) + y, z);
}

void vertex() {
	int kind = int(CUSTOM0.x + 0.5);
	float own = CUSTOM0.y;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	highp vec3 at = vec3(0.0);
	bool shown = true;
	what = vec2(CUSTOM0.x, own);
	cloth = UV;
	line_x = CUSTOM0.z;
	along_ = VERTEX.x;
	dye = COLOR.rgb;
	if (kind < 3) {
		float quick = kind == 2 ? 8.5 + own * 2.0 : (kind == 0 ? 7.0 + own * 6.0 : 6.0 + 4.0 * own);
		highp float u = mod(own * WAY * 7.0 + storm_clock * quick, WAY);
		float low;
		at = flies(kind, own, u, low);
		vec3 axis = normalize(vec3(sin(own * 40.0) * 0.5, sin(own * 71.0) * 0.4, kind == 2 ? 1.6 : cos(own * 90.0)));
		float hop = 7.0 + 5.0 * own;
		float a = kind == 2 ? -PI * u / hop - own * 9.0 : -u * (1.1 + 2.0 * own);
		if (kind == 1) {
			p.y += 0.05 * sin(p.x * 14.0 + storm_clock * 19.0 + own * 9.0);
		}
		mat3 r = turn_about(axis, a);
		p = r * p;
		n = r * n;
		shown = storm * (kind == 0 ? 1.0 : 0.9) > fract(own * 5.77) * 0.8 + 0.08;
	} else {
		float x0 = CUSTOM0.z;
		float along = VERTEX.x;                                          // −1.6 to 1.6 across the lane
		float g = gust_at(x0);
		float blow = wind * (0.35 + 0.9 * g * smoothstep(3.0, 12.0, wind));      // m/s here and now
		float sag = 0.16 * (1.0 - along * along / (LANE_HALF * LANE_HALF));
		float pull = clamp(blow * blow / 160.0, 0.0, 1.0);
		float hum = 0.035 * pull * sin(storm_clock * 17.0 + x0) * (1.0 - along * along / (LANE_HALF * LANE_HALF));
		highp vec3 line = vec3(x0 + 0.28 * along + sag * pull * 1.6 + hum, street_at(x0) + CUSTOM0.w - sag * (1.0 - 0.5 * pull) + hum, along);
		at = line;
		if (kind == 4) {
			p = NORMAL * 0.004 * max(1.0, distance(line, CAMERA_POSITION_WORLD) * 0.16);
		} else {
			float tears = 4.0 + 80.0 * fract(own * 7.13);
			float gone = torn - tears;
			// it swings up in the wind; waves run down through it, larger to the free end
			float lift = atan(blow * blow / 26.0);
			float d = VERTEX.y;                                           // m below the line
			float beat = storm_clock * (5.0 + 0.62 * blow) + own * 30.0;
			float wild = clamp(blow / 11.0, 0.06, 1.0);
			vec3 sum = vec3(0.0);
			vec3 last = vec3(0.0, -1.0, 0.0);
			float side = sin(along * 5.0 + own * 11.0 + beat * 0.45);
			for (int i = 0; i < 5; i++) {
				float s = d * (float(i) + 0.5) / 5.0;
				float a = lift + (0.85 * sin(s * 6.5 - beat * 1.7 + side * 0.9) + 0.35 * sin(s * 13.0 - beat * 2.9)) * wild * (0.35 + 0.65 * s);
				last = vec3(sin(a), -cos(a), 0.18 * wild * side * s);
				sum += last * d / 5.0;
			}
			p = sum;
			n = normalize(cross(last, vec3(0.28, 0.0, 1.0)));
			if (gone > 0.0) {                                             // one corner first, then all of it
				float free = smoothstep(0.0, 0.9, gone);
				highp float u = max(gone - 0.6, 0.0);
				vec3 mid = vec3(0.0, -0.45, along - floor(along) - 0.5);
				mat3 r = turn_about(normalize(vec3(0.3, 0.5, 1.0)), -u * (3.0 + 2.0 * own));
				float mix_ = smoothstep(0.0, 0.6, u);
				p = mix(p + vec3(0.6, -0.25, 0.0) * free * d, r * (p - mid) * (1.0 - 0.25 * sin(u * 6.0 + d * 5.0)) + mid, mix_);
				n = mix(n, r * n, mix_);
				at.x += 1.5 * u * u / (1.0 + 0.16 * u);
				at.y += (0.5 + own) * u + 0.6 * sin(u * 2.3 + own * 9.0) * mix_;
				at.z = mix(at.z, at.z * 0.6 + 0.6 * sin(u * 1.7 + own * 20.0), mix_);
				shown = u < 16.0;
			}
		}
	}
	if (kind < 4) {                                                      // it goes over your head, never across your eyes
		highp vec3 off = at - CAMERA_POSITION_WORLD;
		at.y += smoothstep(kind == 0 ? 0.7 : 3.2, 0.4, length(off.xz)) * (kind == 0 ? 0.4 : max(1.5 - off.y, 0.0)) * (kind == 3 && torn < 4.0 ? 0.0 : 1.0);
	}
	place = at + p;
	NORMAL = n;
	light = min(light_thin(place, normalize(n)), vec3(1.6));
	VERTEX = shown ? place : CAMERA_POSITION_WORLD - vec3(0.0, 1000.0, 0.0);
}

void fragment() {
	int kind = int(what.x + 0.5);
	vec3 c = dye;
	if (kind == 2) {                                                      // corrugated, rust from its edges
		float wave = sin(cloth.x * TAU / 0.076);
		c *= 0.72 + 0.38 * wave;
		float rust = smoothstep(0.35, 0.05, min(min(cloth.x, 0.8 - cloth.x), min(cloth.y, 1.7 - cloth.y))) * 0.6;
		rust = smoothstep(0.35, 0.75, rust + texture(grain_tex, cloth * 0.7).b * 0.55);
		c = mix(c, vec3(0.17, 0.065, 0.028) * (0.7 + 0.5 * wave * 0.4), rust);
	} else if (kind == 3) {
		int look = int(what.y * 97.0) % 4;
		vec2 m = cloth;
		for (int i = 0; i < hole_count; i++) {
			if (abs(holes[i].x - line_x) < 0.1) {
				vec2 q = (vec2(along_, m.y) - holes[i].yz) * vec2(1.0, 0.7);
				float w = holes[i].w;                                 // torn along a thread, one thread further each time
				float side = 0.004 * sin(q.y * 310.0 + w * 40.0) + 0.003 * sin(q.y * 730.0 + w * 9.0);
				if (abs(q.x + side + q.y * (w - 0.5) * 0.7) < (0.007 + 0.006 * w) * (1.0 - pow(abs(q.y) / (0.018 + 0.016 * w), 2.0))) {
					discard;
				}
			}
		}
		if (look == 1) {
			c = mix(c, vec3(0.62, 0.60, 0.54), step(0.72, fract(m.x * 9.0)));
		} else if (look == 2) {
			c = mix(c, c * 0.35, step(0.55, fract(m.x * 7.0)) * 0.6 + step(0.55, fract(m.y * 7.0)) * 0.4);
		} else if (look == 3) {
			c = mix(c, vec3(0.70, 0.55, 0.20), step(m.y, 0.10) + step(0.86, m.y));
		}
		c *= 1.0 - 0.35 * smoothstep(0.012, 0.0, min(m.y, 1.0));
	}
	ALBEDO = c * light;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
