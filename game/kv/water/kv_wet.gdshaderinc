// Water on the ground (K-15): puddles that grow, water that runs, and what both of them mirror. KvWet sets the numbers.
uniform sampler2D water_tex : filter_linear, repeat_disable;           // KvGroundWater: when, how much, which way
uniform vec2 water_from;
uniform vec2 water_size;                                               // metres
uniform float filled : hint_range(0.0, 1.0) = 0.0;                     // 0 dry, 1 after ten minutes of the heaviest rain
uniform float running : hint_range(0.0, 1.0) = 0.0;
uniform float torrent : hint_range(0.0, 1.0) = 0.0;                    // the great storm: the whole lane is a stream (K-31)
uniform highp float water_clock = 0.0;                                 // stands still at 3:17
uniform highp vec4 lamp_at[8];                                         // w: reach
uniform vec4 lamp_light[8];
uniform int lamps = 0;
uniform float lamp_power = 1.6;                                        // light_energy of the lamps
uniform vec4 people[6];                                                // x, z, height, 1 = somebody is there
uniform float half_lane = 1.6;
uniform vec3 sky_glow : source_color = vec3(0.20, 0.25, 0.31);
varying float kv_shine;

vec4 water_at(vec2 xz) {
	vec2 uv = (xz - water_from) / water_size;
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
		return vec4(1.0, 0.0, 0.5, 0.5);
	}
	return texture(water_tex, uv);
}

float throw_(highp vec2 p) {
	highp vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Each square gets one drop at a time, at its own place. A ring runs out from it and dies.
vec2 rings_at(highp vec2 xz, float size, float each_s, float seed_) {
	highp vec2 cell = floor(xz / size);
	highp float t = water_clock * each_s + throw_(cell + seed_) * 9.0;
	highp float turn = floor(t);
	float age = t - turn;
	vec2 middle = vec2(throw_(cell + turn * 0.37 + seed_), throw_(cell.yx - turn * 0.61 + seed_)) * 0.4 + 0.3;
	vec2 to = (xz / size - cell - middle);
	float r = length(to);
	float ring = (r - age * 0.42) * 26.0;
	return to / max(r, 0.01) * sin(ring) * exp(-ring * ring * 0.10) * (1.0 - age) * 0.30 * smoothstep(0.5, 0.38, max(abs(xz.x / size - cell.x - 0.5), abs(xz.y / size - cell.y - 0.5)));
}

// What lamps give a flat, dull thing here, as the engine does it. For meshes so long that the engine would leave out lamps.
vec3 lit_flat(highp vec3 at) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < lamps; i++) {
		vec3 way = lamp_at[i].xyz - at;
		float d = length(way);
		float q = d / lamp_at[i].w;
		float edge = max(1.0 - q * q * q * q, 0.0);
		sum += lamp_light[i].rgb * lamp_power * edge * edge / max(d, 0.1) * max(way.y / d, 0.0);
	}
	return sum;
}

// Slopes of the water: ripples that go with the stream, and nearly nothing on a puddle.
vec2 waves_at(vec2 xz, vec2 way, float runs, float stand) {
	vec2 w = (way - 0.5) * 2.0;
	vec2 side = vec2(-w.y, w.x);
	float along = dot(xz, w);
	float across = dot(xz, side);
	vec2 sum = vec2(0.0);
	if (runs > 0.01) {
		float t = water_clock;
		float a = sin(along * 58.0 - t * 21.0 + sin(across * 37.0) * 1.7);
		float b = sin(along * 23.0 - t * 11.0 + sin(across * 71.0 + along * 9.0) * 1.3);
		sum += (w * (a * 0.10 + b * 0.09) + side * sin(across * 90.0 + a * 2.0) * 0.10) * runs;
	}
	if (stand > 0.01) {
		vec2 calm = vec2(sin(xz.x * 11.0 + water_clock * 1.9 + sin(xz.y * 7.0)), sin(xz.y * 9.0 - water_clock * 1.6 + sin(xz.x * 8.0))) * 0.004;
		sum += (calm + (rings_at(xz, 0.21, 1.9, 3.0) + rings_at(xz + 7.3, 0.13, 2.7, 8.0)) * smoothstep(0.0, 0.5, running)) * stand;
	}
	return vec2(sum.x, -sum.y);
}

// The stream over the stones: x, y its slopes, z threads of froth. It runs to the harbour, −x, quicker in the cart ruts, and
// folds behind every joint between two stones.
vec3 torrent_at(highp vec2 xz) {
	highp float t = water_clock;
	float z = xz.y;
	float bend = sin(z * 9.0) * 0.35;
	highp float quick = xz.x + t * 2.3 + bend;
	highp float slow = xz.x * 1.13 + t * 1.25 - bend * 1.7;
	float a = sin(quick * 7.0 + sin(z * 7.3) * 1.9), b = sin(slow * 12.0 + sin(z * 13.0 + 1.0) * 1.6), c = sin(quick * 23.0 + z * 11.0);
	vec2 s = vec2(a * 0.10 + b * 0.09 + c * 0.05, sin(z * 17.0 + a * 1.5) * 0.08 + sin(z * 31.0 - b * 2.0) * 0.05);
	float fold = sin(xz.x * 8.4 + sin(z * 4.0) * 0.8);                                 // stands still where the ground does
	s.x += fold * 0.10;
	float froth = sin(z * 21.0 + sin(quick * 2.1) * 2.6) * 0.5 + sin(z * 43.0 - sin(slow * 3.7 + 1.0) * 2.1) * 0.35 + c * 0.22 + fold * 0.25;
	return vec3(s, smoothstep(0.62, 1.05, froth));
}

// What wet ground shows: for each lamp near you its own long streak, the lit walls of the lane, and the sky between them.
vec3 mirrored(highp vec3 at, vec3 to_eye, vec3 up, float rough, float clean) {
	float nv = max(dot(up, to_eye), 0.02);
	float back = 0.03 + 0.97 * pow(1.0 - nv, 4.0);                     // seen flat, water is a mirror
	vec3 ray = reflect(-to_eye, up);
	ray.y = max(ray.y, 0.02);
	float a = max(rough * rough, 0.0025);
	vec3 wall = vec3(0.0);
	highp vec3 hit = at;
	float high = 99.0;
	if (abs(at.z) < half_lane + 0.1) {
		float far = (sign(ray.z) * half_lane - at.z) / (abs(ray.z) < 0.001 ? 0.001 : ray.z);
		hit = at + ray * min(far, 60.0);
		high = hit.y - at.y;
	}
	vec3 sum = vec3(0.0);
	for (int i = 0; i < lamps; i++) {
		vec3 way = lamp_at[i].xyz - at;
		float far2 = dot(way, way);
		float reach = lamp_at[i].w * 3.0;
		float edge = clamp(1.0 - far2 / (reach * reach), 0.0, 1.0);
		if (edge <= 0.0) {
			continue;
		}
		vec3 l = way / sqrt(far2);
		vec3 h = normalize(l + to_eye);
		float nh = dot(up, h);
		float d = nh * nh * (a * a - 1.0) + 1.0;
		float f = 0.02 + 0.98 * pow(1.0 - max(dot(l, h), 0.0), 5.0);
		float shine = min(a * a / (PI * d * d), 400.0) * f * 0.25 / max(nv, 0.12) / (0.6 + far2);
		for (int p = 0; p < 6; p++) {                                  // somebody stands between this point and the lamp
			if (people[p].w < 0.5) {
				break;
			}
			vec2 o = people[p].xy - at.xz;
			float t = clamp(dot(o, way.xz) / max(dot(way.xz, way.xz), 0.01), 0.0, 1.0);
			float beside = length(o - way.xz * t);
			shine *= 1.0 - (1.0 - smoothstep(0.17, 0.27, beside)) * (1.0 - smoothstep(people[p].z - 0.45, people[p].z + 0.05, way.y * t)) * step(0.001, t);
		}
		sum += lamp_light[i].rgb * shine * edge * max(l.y, 0.0) * 34.0;
		if (high < 9.0) {
			vec3 w = lamp_at[i].xyz - hit;
			float w2 = dot(w, w);
			wall += lamp_light[i].rgb * edge * 1.1 * (0.35 + 0.65 * abs(w.z) / sqrt(w2 + 0.01)) / (0.5 + w2);
		}
	}
	vec3 around = mix(sky_glow, wall + sky_glow * 0.12, 1.0 - smoothstep(6.5, 9.5, high));
#ifdef KV_OPEN_SHED
	around = mix(around, sky_glow, at.x < 9.4 ? smoothstep(0.2, 1.7, at.x < 0.0 ? abs(at.z) - at.x * 0.6 : at.z) : 0.0);      // no wall on the harbour's side: the mirror fades into the sky
#endif
	return sum * clean + around * back * clean * clean;
}
