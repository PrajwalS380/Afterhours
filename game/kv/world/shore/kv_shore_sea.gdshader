shader_type spatial;
// The sea along the island's steps. UV2.x: m to the water's edge. Swells roll in, stand up where it gets shallow, break,
// run up the stone and leave lace behind. 60 m out it becomes the far sea of KvFar, by the same colours.
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;
uniform float rough : hint_range(0.0, 1.0) = 0.35;      // the wind on it
uniform vec3 haze_colour = vec3(0.021, 0.022, 0.024);
uniform float haze = 0.00042;
uniform vec3 bolt_way = vec3(-1.0, 0.0, 0.0);
uniform float flash = 0.0;
uniform vec4 standing[10];                              // at the Salt Pans, the nearest to the eye: x, z, half its width, its height
uniform int stands = 0;
uniform sampler2D heights : filter_nearest, repeat_disable;      // the island's ground, as kv_ground.gdshader has it

// m from the brine down to the pan's floor, on the same triangles as the ground
float deep(vec2 p) {
	vec2 g = (p - vec2(-36.0, -320.0)) / 2.0;
	ivec2 k = ivec2(floor(g));
	vec2 f = fract(g);
	float b = texelFetch(heights, k + ivec2(1, 0), 0).r;
	float c = texelFetch(heights, k + ivec2(0, 1), 0).r;
	float h = f.x + f.y <= 1.0 ? texelFetch(heights, k, 0).r * (1.0 - f.x - f.y) + b * f.x + c * f.y
		: texelFetch(heights, k + ivec2(1, 1), 0).r * (f.x + f.y - 1.0) + c * (1.0 - f.x) + b * (1.0 - f.y);
	return 1.0 - h;
}

varying vec3 w;
varying float off;

// The Salt Pans (K-66): shut off from the sea by dams. 1 where the brine stands still
const vec3 PANS = vec3(110.0, -190.0, 82.0);
float still(vec2 p) {
	return smoothstep(PANS.z, PANS.z - 9.0, distance(p, PANS.xy));
}

// where in its roll the swell is here: 1 at the crest
float roll(vec2 p, float d) {
	float late = textureLod(noise, p * 0.006, 0.0).r * 2.6;                 // crests are no straight lines
	return fract(d / 13.0 + now / 6.5 + late);
}

float lift(vec2 p, float d) {
	float r = roll(p, d);
	float crest = pow(0.5 + 0.5 * cos(6.2832 * (r - 0.12 * exp(-d / 14.0))), 2.5);
	float grows = smoothstep(0.0, 5.0, d) * mix(1.0, 0.45, smoothstep(12.0, 50.0, d));
	float chop = (textureLod(noise, p * 0.05 + now * vec2(0.012, 0.018), 0.0).r - 0.5) * 0.30;
	float wash = (0.5 + 0.5 * sin(6.2832 * (now / 6.5) + textureLod(noise, p * 0.012, 0.0).r * 16.0)) * smoothstep(7.0, 0.0, d);      // over the next step and off again
	return (1.0 - still(p)) * (wash * (0.13 + 0.16 * rough) + (crest * (0.22 + 0.75 * rough) * grows + chop * (0.5 + rough)) * smoothstep(62.0, 45.0, d));
}

// Bubbles right before the eye: 0 in the middle of one, near 0.7 where three meet
float bubble(vec2 p) {
	vec2 cell = floor(p);
	vec2 in_ = p - cell;
	float best = 4.0;
	for (int i = 0; i < 9; i++) {
		vec2 o = vec2(float(i % 3), float(i / 3)) - 1.0;
		vec2 k = fract((cell + o) * vec2(0.1031, 0.1030));
		k += dot(k, k.yx + 33.33);
		vec2 d = o + fract((k.xx + k.yx) * k.xy * vec2(1.0, 1.7)) - in_;
		best = min(best, dot(d, d));
	}
	return sqrt(best);
}

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	off = UV2.x;
	VERTEX.y += lift(w.xz, off) - 0.10 * smoothstep(50.0, 62.0, off);
	w.y += lift(w.xz, off);
}

void fragment() {
	vec3 to = w - CAMERA_POSITION_WORLD;
	float far = length(to);
	float calm = still(w.xz);
	vec3 way = to / max(far, 0.01);
	vec2 q = w.xz;
	vec2 e = vec2(0.18, 0.0);
	float fine = exp(-far * 0.03);
	vec2 s1 = now * vec2(0.012, 0.017);
	vec2 s2 = now * vec2(-0.021, -0.008);
	float a = texture(noise, q * 0.10 + s1).r + texture(noise, q * 0.27 + s2).r * 0.55 * fine;
	float ax = texture(noise, (q + e) * 0.10 + s1).r + texture(noise, (q + e) * 0.27 + s2).r * 0.55 * fine;
	float az = texture(noise, (q + e.yx) * 0.10 + s1).r + texture(noise, (q + e.yx) * 0.27 + s2).r * 0.55 * fine;
	float h = lift(q, off);
	vec2 ripple = vec2(0.0);
	float near = exp(-far * 0.10);
	if (near > 0.05) {                                                        // close by: the small ripples the wind makes, two trains that cross
		vec2 u = q * vec2(1.15, 0.85) + now * vec2(0.10, 0.06);
		vec2 v = q * vec2(2.6, 3.4) + now * vec2(-0.13, 0.17);
		float ru = texture(noise, u).r;
		float rv = texture(noise, v).r;
		ripple = vec2(ru - texture(noise, u + vec2(0.030, 0.0)).r, ru - texture(noise, u + vec2(0.0, 0.030)).r) * 1.5;
		ripple += vec2(rv - texture(noise, v + vec2(0.035, 0.0)).r, rv - texture(noise, v + vec2(0.0, 0.035)).r) * 1.1;
		ripple *= near;
	}
	ripple *= 1.0 - 0.75 * calm;
	float stirs = 2.4 * (1.0 - 0.88 * calm);
	vec3 n = normalize(vec3((a - ax) * stirs + ripple.x, 1.0, (a - az) * stirs + ripple.y));
	float side = 1.0 - max(dot(-way, n), 0.0);
	float mirror = 0.03 + 0.97 * pow(side, 5.0);
	vec3 up = reflect(way, n);
	vec3 sky = mix(vec3(0.050, 0.060, 0.070), vec3(0.012, 0.018, 0.028), clamp(up.y * 2.5, 0.0, 1.0)) * (1.0 + 9.0 * flash);
	vec3 body = mix(vec3(0.010, 0.020, 0.021), vec3(0.0022, 0.0048, 0.0060), smoothstep(0.0, 12.0, off));      // sand shines through
	body += vec3(0.010, 0.022, 0.021) * smoothstep(0.35, 0.95, h);                                             // and a thin crest lets light through
	if (calm > 0.0) {                                                         // brine: milky, here a little warmer, there greener, never red; towards its edge a crust of crystals
		float thick = texture(noise, q * 0.021 + 0.4).r;
		vec3 milk = mix(vec3(0.0215, 0.0215, 0.0212), vec3(0.0095, 0.0170, 0.0168), smoothstep(0.35, 0.65, thick));
		float seed = texture(noise, mat2(vec2(0.83, 0.55), vec2(-0.55, 0.83)) * q * 1.37).r * 0.55 + texture(noise, q.yx * vec2(-2.9, 3.3) + 0.3).r * 0.45;
		float large = texture(noise, q * 0.047 + 0.7).r;                       // rafts of it: few and large out in the middle, closed at the edge
		float down = deep(q);
		float dense = smoothstep(0.15, 0.03, down + (texture(noise, q * 0.31).r - 0.5) * 0.12);
		float raft = large * 0.80 + seed * 0.20;
		float crust = max(smoothstep(0.66, 0.70, raft), smoothstep(0.66 - 0.40 * dense, 0.80 - 0.40 * dense, large * 0.35 + seed * 0.65) * smoothstep(0.02, 0.4, dense));
		float grain = texture(noise, mat2(vec2(0.45, 0.89), vec2(-0.89, 0.45)) * q * 7.7).r - 0.5;
		body = mix(body, mix(milk, vec3(0.046, 0.060, 0.082) * (0.60 + 0.55 * seed + 0.9 * grain * exp(-far * 0.12)), crust), calm);
		// right at its edge the same white crystals as on the ground (kv_ground.gdshader): so no straight line shows where the two meet
		float e1 = texture(noise, q * 1.9).r;
		float e2 = texture(noise, q.yx * 6.1 + 0.3).r;
		float rim = smoothstep(0.045, -0.005, down - 0.035 + (texture(noise, q * 0.37 + 0.6).r - 0.5) * 0.09 + (e1 - 0.5) * 0.10 + (e2 - 0.5) * 0.05);
		body = mix(body, vec3(0.120, 0.180, 0.300) * (0.55 + 0.5 * e2 + 0.35 * e1), rim * calm * 0.95);
		crust = max(crust, rim);
		mirror = mix(mirror, min(mirror * 1.25 + 0.05, 1.0), calm) * (1.0 - 0.92 * crust * calm);
		// what stands beside it hangs upside down in it: the nearest heaps and huts, as round hills and square towers
		vec3 to_sky = reflect(way, normalize(vec3(n.x * 0.35, 1.0, n.z * 0.35)));
		vec2 dir = normalize(to_sky.xz + vec2(1e-5));
		float climbs = to_sky.y / max(length(to_sky.xz), 1e-3);
		float first = 1e5;
		for (int i = 0; i < stands; i++) {
			vec2 o = standing[i].xy - q;
			float t = dot(o, dir);
			if (t > 0.0 && t < first) {
				float side_ = abs(dot(o, vec2(-dir.y, dir.x)));
				float y = (climbs * t - 0.75) / abs(standing[i].w);              // they stand on dams that are 0.75 m high
				bool hut = standing[i].w > 2.5;
				float wide = standing[i].z * (hut ? step(y, 1.0) : sqrt(max(1.0 - y, 0.0)) * step(y, 1.0));
				float in_ = smoothstep(wide, wide * 0.93 - 0.05, side_);
				if (in_ > 0.01 && wide > 0.0) {
					sky = mix(sky, (hut ? vec3(0.030, 0.040, 0.050) : y > 0.45 && standing[i].w > 1.1 ? vec3(0.018, 0.019, 0.015) : vec3(0.055, 0.078, 0.115)) * (y < 0.0 ? 0.45 : 1.0), in_);
					first = t;
				}
			}
		}
	}
	vec3 c = mix(body, sky, mirror);
	c += vec3(0.62, 0.72, 1.0) * flash * 0.9 * pow(max(dot(normalize(way.xz), normalize(bolt_way.xz)), 0.0), 40.0) * smoothstep(0.6, 1.1, a);

	// foam: what breaks at the crest, what is left behind it, and the edge that runs up the stone and back
	float r = roll(q, off);
	float breaks = smoothstep(16.0 + 14.0 * rough, 5.0, off);
	float open = smoothstep(0.62, 0.72, a * 0.62) * rough * 0.6;             // white horses further out
	float foam = open * 0.5;
	if (off < 32.0 && calm < 1.0) {
		vec2 drift = s1 * 0.6;
		float wide = texture(noise, q * 0.17 + drift).r;
		float mid = texture(noise, q * 0.62 - s2 * 0.4 + 0.3).r;
		float tiny = mix(0.5, texture(noise, q * 2.9 + drift * 3.0).r, exp(-far * 0.05));
		float grain = mix(0.5, texture(noise, q * 8.3 - s2).r, exp(-far * 0.16));
		float crest = smoothstep(0.16, 0.02, abs(r - 0.02)) * breaks;
		float left = smoothstep(0.75, 0.0, fract(1.0 - r)) * breaks;
		float runs = 1.0 + 1.6 * (0.5 + 0.5 * sin(6.2832 * (now / 6.5) + texture(noise, q * 0.012).r * 16.0));
		float edge = smoothstep(runs, runs * 0.25, off);
		float much = max(crest, edge * (0.20 + 0.42 * wide));
		// bubbles: where there is much of it a skin with small holes, where it dissolves only threads between them
		float holes = wide * 0.30 + mid * 0.34 + tiny * 0.22 + grain * 0.14;
		float skin = smoothstep(0.50 - 0.20 * much, 0.76 - 0.20 * much, holes) * smoothstep(0.05, 0.6, much);      // it thins out, it isn't cut off
		skin *= 0.62 + 0.38 * smoothstep(0.36, 0.62, tiny * 0.6 + grain * 0.4);
		float thread = smoothstep(0.085, 0.0, abs(mid * 0.55 + tiny * 0.30 + wide * 0.15 - 0.5)) * left * smoothstep(0.42, 0.58, wide);
		foam = max(foam, max(skin * (0.62 + 0.9 * (grain - 0.42) + 0.5 * (tiny - 0.5)), thread * 0.42));
		float close = smoothstep(7.0, 2.5, far) * smoothstep(0.03, 0.12, foam);
		if (close > 0.0) {                                                     // from near it is bubbles: walls where it is thin, froth where it is thick
			vec2 swim = q + s1 * 1.5 + (vec2(tiny, grain) - 0.5) * 0.10;
			float big = bubble(swim * 17.0);
			float small = bubble(swim * 41.0 + 7.0);
			float thin = clamp(foam * 1.15, 0.0, 1.0);
			float walls = max(smoothstep(0.80 - 0.75 * thin, 1.02 - 0.72 * thin, big), 0.8 * smoothstep(0.86 - 0.66 * thin, 1.04 - 0.62 * thin, small));
			foam = mix(foam, clamp(walls * (0.55 + 0.6 * foam), 0.0, 1.0), close);
		}
		c *= 1.0 - 0.35 * smoothstep(0.0, 0.5, much) * (1.0 - skin);           // the holes are deep
	}
	c = mix(c, vec3(0.105, 0.120, 0.130) * (1.0 + 6.0 * flash), clamp(foam, 0.0, 0.92) * (1.0 - calm));

	// the far sea's own colour from here on
	float flat_ = length(to.xz);
	vec3 d = way;
	float wave = texture(noise, q * vec2(0.011, 0.019) - vec2(now * 0.010, 0.0)).r;
	vec3 out_ = mix(vec3(0.0022, 0.0040, 0.0055), vec3(0.050, 0.060, 0.070), pow(1.0 - abs(d.y), 9.0) * (0.55 + 0.9 * wave));
	c = mix(c, out_, smoothstep(34.0, 60.0, off) * (1.0 - calm));
	c = mix(haze_colour * (1.0 + 3.0 * flash), c, exp(-flat_ * haze * 0.8));
	ALBEDO = mix(c, fog_colour, fog_far(d, flat_, CAMERA_POSITION_WORLD));
}
