// The flood (K-21): how high its waves stand. KvFlood.wave() is the same in code: change both together.
uniform float level = 0.0;                   // metres above low tide
uniform float wind_waves : hint_range(0.0, 1.0) = 0.5;

uniform vec2 surge = vec2(-99.0, 0.0);       // the great storm (K-31): where a big wave is now, and its height. Only seen: KvFlood.wave() leaves it out

float surge_at(highp vec2 xz, float deep) {
	float d = (xz.x - surge.x + 0.35 * sin(xz.y * 1.7 + surge.x)) / 1.5;
	return surge.y * exp(-d * d * (d > 0.0 ? 5.0 : 0.6)) * smoothstep(0.02, 0.25, deep);      // steep in front, long behind
}

// Three waves that run up the lane from the harbour. Never higher than 6 cm; where it's shallow they die.
vec3 wave_at(highp vec2 xz, float deep) {    // height, slope in x, slope in z
	float tall = 0.06 * wind_waves * smoothstep(0.02, 0.45, deep);
	highp float a = xz.x * 2.1 + xz.y * 0.35 - water_clock * 1.7;
	highp float b = xz.x * 3.7 - xz.y * 1.3 - water_clock * 2.6 + 1.0;
	highp float c = xz.x * 0.9 + xz.y * 2.9 + water_clock * 1.1 + 4.0;
	return tall * vec3(0.5 * sin(a) + 0.3 * sin(b) + 0.2 * sin(c), 1.05 * cos(a) + 1.11 * cos(b) + 0.18 * cos(c), 0.175 * cos(a) - 0.39 * cos(b) + 0.58 * cos(c));
}
