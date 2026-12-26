// Stepwell's skin (K-52): old green sandstone, lamplight in its hall, water that stands in its stock and throws light on the stairs.
// Places are (right, to the muzzle, up).
const float WELL_X = 0.0262;                                    // its rim: this far to the side
const float WELL_DEEP = 0.0236;
const float WELL_RISES = 0.0110;                                // m the water comes up from the first round to the last
const float WELL_AXIS = 0.0360;

vec2 well_turned(vec2 v, float a) {
	return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

// runs_.y: whole hundredths how much you aim. full_: how much is in the gun
void well_moves(inout vec3 v, inout vec3 n, inout vec3 t, inout vec3 b, float way, float much, vec4 life_, vec2 runs_, float lives, float tank_, float full_) {
	if (way < 0.5) {
		return;
	}
	float side = v.x < 0.0 ? -1.0 : 1.0;
	if (way > 3.5) {                                            // flames
		float k = much * much;
		v.x += 0.0014 * k * sin(life_.x * 9.0 + v.y * 170.0) * lives;
		v.y += 0.0014 * k * sin(life_.x * 7.3 + v.y * 90.0) * lives - 0.004 * k * life_.w * (1.0 - tank_);
		v.z += 0.0010 * k * sin(life_.x * 13.0 + v.y * 60.0) * lives;
	} else if (way > 2.5) {                                     // water that turns in its tower
		float a = life_.x * 1.6;
		v.xz = well_turned(v.xz - vec2(0.0, WELL_AXIS), a) + vec2(0.0, WELL_AXIS);
		n.xz = well_turned(n.xz, a);
		t.xz = well_turned(t.xz, a);
		b.xz = well_turned(b.xz, a);
	} else if (way > 1.5) {                                     // its stairs shift: every second one goes along, the others back
		float aims = floor(runs_.y) / 100.0;
		float step_ = floor(much * 4.0 + 0.1);
		float odd = mod(step_, 2.0) * 2.0 - 1.0;
		v.y += odd * 0.0030 * aims * smoothstep(0.03, 0.15, much);
		v.x -= side * 0.0012 * odd * aims * smoothstep(0.03, 0.15, much);
	} else if (tank_ < 0.5) {                                   // the water rises, round after round, and jumps with the shot
		v.x += side * (WELL_RISES * (1.0 - full_) + 0.0004 * sin(life_.x * 2.1 + v.y * 80.0) * lives + 0.0030 * life_.w);
	}
}

// Light that water throws on a wall
float well_light(vec2 p, float s) {
	p *= 95.0;
	float a = sin(p.x + 1.7 * sin(p.y * 0.8 + s * 0.9)) + sin(p.y * 1.2 + 1.5 * sin(p.x * 0.7 - s * 0.7)) + sin((p.x + p.y) * 0.8 + s * 0.5);
	return pow(1.0 - abs(a) / 3.0, 5.0);
}

// told_.w says of what: 0 stone, 1 water, 2 flame, 3 brass, 4 root, 5 burnt clay
vec3 well_skin(vec3 p, vec3 looks, vec4 told_, float fine, float speck, float broad, float ridge, float groove, float open_, float edge_on, vec4 life_, vec2 runs_, vec3 brass, vec3 brass_low, vec3 stone, vec3 stone_low, vec3 teal, vec3 fire, vec3 pale, vec3 light, float lit_, float full_, float gone_, float tank_, out vec3 glows, out float bare, out float dull) {
	int what = int(told_.w / 0.006 + 0.5);
	float aims = floor(runs_.y) / 100.0;
	float lamp = 0.80 + 0.10 * sin(life_.x * 9.0) + 0.10 * sin(life_.x * 5.7 + 1.0);
	glows = vec3(0.0);
	bare = 0.0;
	if (what == 0) {
		vec3 c = mix(stone_low, stone, smoothstep(0.05, 0.85, open_) * (0.62 + 0.38 * broad));
		c = mix(c, stone * vec3(1.25, 1.02, 0.70), smoothstep(0.52, 0.66, broad) * 0.45);      // veins of a warmer stone
		c = mix(c, pale, ridge * (0.55 + 0.35 * speck) * 0.75);  // worn pale where feet and hands have been
		if (tank_ < 0.5 && p.y < -0.150 && told_.z < 0.5) {     // each block came from another place in the quarry
			float row = floor((p.z + 0.1100) / 0.0120);
			float along = floor((p.y + 0.4000) / 0.0250 + mod(row, 2.0) * 0.5 + 0.13 * sin(row * 7.1));
			float own = fract(sin(along * 12.99 + row * 78.23) * 43.7);
			c *= mix(vec3(0.72, 0.80, 0.78), vec3(1.28, 1.16, 0.98), own);
		}
		float moss = smoothstep(0.40, 0.75, groove + 0.5 * (1.0 - open_)) * smoothstep(0.40, 0.55, fine * 0.5 + broad * 0.5);
		c = mix(c, vec3(0.035, 0.075, 0.018), moss * 0.75);
		c *= 0.70 + 0.45 * speck;
		dull = 0.62 + 0.25 * speck;
		if (tank_ > 0.5) {
			float inside = step(abs(p.x), 0.1030) * step(abs(p.y), 0.0590) * step(0.004, p.z) * step(p.z, 0.0590);
			float line = mix(0.012, 0.054, full_ / 0.85);
			float soaked = inside * smoothstep(line + 0.012, line - 0.002, p.z) + inside * 0.4;
			c *= 1.0 - 0.45 * soaked;
			dull = mix(dull, 0.20, soaked);
			glows = mix(teal, light, 0.3) * inside * (0.05 + 0.40 * well_light(p.xy + p.z * 0.7, life_.x)) * (1.0 - gone_) * (0.35 + 0.65 * full_ + 0.6 * life_.w) * (0.4 + 0.6 * open_);
			vec2 l = vec2(min(abs(abs(p.x) - 0.015), min(abs(abs(p.x) - 0.045), abs(abs(p.x) - 0.075))), p.z - 0.042);
			glows += fire * exp(-dot(l, l) * 5200.0) * step(0.0595, abs(p.y)) * lamp * 0.38 * (1.0 - smoothstep(0.0, 0.3, gone_));
			return c;
		}
		if (told_.z > 1.5 && told_.z < 2.5) {                   // in the well
			float down_ = WELL_X - abs(p.x);
			float line = WELL_DEEP * 0.75 - 0.0014 - WELL_RISES * (1.0 - full_);
			float soaked = smoothstep(line - 0.0030, line - 0.0004, down_);
			c = mix(c * (1.0 - 0.30 * down_ / WELL_DEEP), vec3(0.02, 0.05, 0.035), 0.5 * soaked);
			dull = mix(dull, 0.18, max(soaked, 0.35 * smoothstep(line - 0.008, line, down_)));
			float near_ = exp(-max(line - down_, 0.0) * 110.0);
			glows = mix(teal, light, 0.35) * near_ * (0.10 + 0.95 * well_light(p.yz + down_ * 0.8, life_.x)) * (0.55 + 0.45 * life_.y + 1.0 * aims + 2.5 * life_.w + lit_) * (0.35 + 0.65 * open_);
		}
		if (p.y > 0.142 && p.y < 0.40 && p.z < 0.034) {         // in its hall: lamps on the floor, light under the arches
			float bay = abs(fract((p.y - 0.149) / 0.030) - 0.5) * 0.030;
			float in_ = smoothstep(0.0175, 0.0100, abs(p.x));
			float d = length(vec2(bay, max(p.z - 0.014, 0.0)));
			glows += fire * in_ * exp(-d * 70.0) * lamp * (1.15 + 0.6 * life_.y + 0.8 * lit_);
			glows += fire * (1.0 - in_) * exp(-length(vec2(bay, p.z - 0.013)) * 120.0) * lamp * (0.32 + 0.2 * life_.y);
		}
		if (p.y > 0.445) {                                      // from its tower comes the light of the water
			float r = length(vec2(p.x, p.z - WELL_AXIS));
			glows += mix(teal, light, 0.3) * smoothstep(0.0175, 0.0125, r) * smoothstep(0.075, 0.030, abs(p.y - 0.515)) * (0.10 + 0.5 * well_light(p.xy + life_.x * 0.004, life_.x)) * (0.6 + aims + 2.0 * life_.w + lit_);
		}
		return c;
	}
	if (what == 1) {
		dull = 0.04;
		vec2 q = told_.z > 2.5 ? vec2(atan(p.x, p.z - WELL_AXIS) * 0.016, p.y) : tank_ > 0.5 ? p.xy * 0.55 : p.yz;
		vec2 deep_ = q + looks.yz * 0.004;
		float w = well_light(deep_, life_.x * 1.4);
		float rings = 0.0;
		if (life_.w > 0.0 && told_.z < 2.5) {
			vec2 c = tank_ > 0.5 ? p.xy * 0.55 : p.yz - vec2(-0.278, -0.033);
			rings = smoothstep(0.7, 1.0, sin(length(c) * 620.0 + life_.w * 30.0)) * life_.w;
		}
		float gone = tank_ > 0.5 ? 1.0 - gone_ : 1.0;
		glows = (teal * (0.10 + 0.16 * life_.y + 0.35 * aims + 0.4 * lit_) + mix(teal, light, 0.6) * w * (0.40 + 0.6 * aims) + light * (rings * 0.7 + life_.w * 0.25)) * gone;
		if (tank_ > 0.5) {
			glows *= 0.75;
		}
		return teal * 0.05;
	}
	if (what == 2) {
		dull = 1.0;
		float k = told_.y;
		glows = mix(fire * vec3(1.0, 0.55, 0.30), mix(fire, vec3(1.0, 0.86, 0.55), 0.6), smoothstep(0.9, 0.2, k)) * (1.9 - 0.8 * k) * lamp * (1.0 - smoothstep(0.0, 0.3, gone_)) * (0.5 + 0.5 * pow(1.0 - edge_on, 0.5));
		return vec3(0.0);
	}
	if (what == 3) {
		bare = 1.0;
		dull = 0.28 + 0.24 * speck;
		return mix(brass_low, brass, smoothstep(0.1, 0.7, open_) * (0.55 + 0.6 * ridge + 0.2 * fine));
	}
	if (what == 4) {
		dull = 0.72;
		return mix(vec3(0.026, 0.018, 0.013), vec3(0.24, 0.17, 0.115), fine * (0.35 + 0.65 * open_) + 0.35 * ridge) * (0.7 + 0.5 * speck);
	}
	dull = 0.7;
	glows = fire * 0.10 * lamp * (1.0 - gone_);
	return vec3(0.34, 0.12, 0.055) * (0.4 + 0.6 * open_) * (0.7 + 0.5 * speck);
}
