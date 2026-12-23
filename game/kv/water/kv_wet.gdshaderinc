// Water on the ground (K-15): puddles that grow, water that runs, and what both of them mirror. KvWet sets the numbers.
uniform sampler2D water_tex : filter_linear, repeat_disable;           // KvGroundWater: when, how much, which way
uniform vec2 water_from;
uniform vec2 water_size;                                               // metres
uniform float filled : hint_range(0.0, 1.0) = 0.0;                     // 0 dry, 1 after ten minutes of the heaviest rain
uniform float running : hint_range(0.0, 1.0) = 0.0;
uniform highp float water_clock = 0.0;                                 // stands still at 3:17
uniform highp vec4 lamp_at[8];                                         // w: reach
uniform vec4 lamp_light[8];
uniform int lamps = 0;
uniform vec4 people[6];                                                // x, z, height, 1 = somebody is there
uniform bool walls = true;                                             // houses in the mirror. Off on weak phones
uniform float half_lane = 1.6;
uniform vec3 sky_glow : source_color = vec3(0.16, 0.2, 0.25);
varying float kv_shine;

vec4 water_at(vec2 xz) {
	vec2 uv = (xz - water_from) / water_size;
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
		return vec4(1.0, 0.0, 0.5, 0.5);
	}
	return texture(water_tex, uv);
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
		sum += vec2(sin(xz.x * 31.0 + water_clock * 5.0 + sin(xz.y * 17.0)), sin(xz.y * 27.0 - water_clock * 4.3 + sin(xz.x * 21.0))) * 0.006 * stand;
	}
	return vec2(sum.x, -sum.y);
}

// What wet ground shows: for each lamp near you its own long streak, the lit walls of the lane, and the sky between them.
vec3 mirrored(highp vec3 at, vec3 to_eye, vec3 up, float rough, float clean) {
	float nv = max(dot(up, to_eye), 0.02);
	float back = 0.02 + 0.98 * pow(1.0 - nv, 5.0);                     // seen flat, water is a mirror
	vec3 ray = reflect(-to_eye, up);
	ray.y = max(ray.y, 0.02);
	float a = max(rough * rough, 0.0025);
	vec3 wall = vec3(0.0);
	highp vec3 hit = at;
	float high = 99.0;
	if (walls && abs(at.z) < half_lane + 0.1) {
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
			shine *= 1.0 - (1.0 - smoothstep(0.17, 0.27, beside)) * step(way.y * t, people[p].z) * step(0.001, t);
		}
		sum += lamp_light[i].rgb * shine * edge * max(l.y, 0.0) * 14.0;
		if (high < 9.0) {
			vec3 w = lamp_at[i].xyz - hit;
			float w2 = dot(w, w);
			wall += lamp_light[i].rgb * edge * 0.11 * (0.35 + 0.65 * abs(w.z) / sqrt(w2 + 0.01)) / (0.5 + w2);
		}
	}
	vec3 around = mix(sky_glow, wall + sky_glow * 0.12, 1.0 - smoothstep(6.5, 9.5, high));
	return (sum + around * back) * clean;
}
