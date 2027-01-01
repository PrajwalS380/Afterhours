// Fog as a rule (K-17): at `fog` metres a person has 5% of their contrast left, on every phone. KvFog sets the numbers.
// Thickest near the water, thinner on the roofs. The path from eye to point is added up exactly, not in steps.
uniform vec3 fog_colour = vec3(0.0066, 0.0100, 0.0144);               // linear
uniform float fog_thick = 0.018;                                       // at the lane's middle: 3 / metres
const float FOG_FOOT = 4.5;                                            // height of the lane's middle, eyes and knees between
const float FOG_FALL = 8.5;                                            // so many metres higher it's 2.7 times thinner

float fog_along(highp vec3 at, highp vec3 eye) {
	float up = (at.y - eye.y) / FOG_FALL;
	float mean = abs(up) < 0.01 ? 1.0 - up * 0.5 : (1.0 - exp(-up)) / up;
	return fog_thick * exp(-(eye.y - FOG_FOOT) / FOG_FALL) * mean * distance(at, eye);
}

// Frost nights (D-1838): white lies on whatever looks up and has no roof, thinner where people tread, and creeps into rough walls.
uniform float rime : hint_range(0.0, 1.0) = 0.0;

void rime_on(inout vec3 c, inout float rough_, float up, float shelter, float relief, float n, float wide, float trodden) {
	if (rime < 0.005) {
		return;
	}
	float rime_lies = up * smoothstep(0.62, 0.85, rime * 0.75 + wide * 0.42 + n * 0.12 + (1.0 - relief) * 0.10 - trodden * 0.35);
	float rime_wall = (1.0 - up) * rime * 0.55 * smoothstep(0.50, 0.75, n * 0.5 + wide * 0.6);
	float rime_k = (rime_lies * 0.94 + rime_wall) * (1.0 - smoothstep(0.3, 0.8, shelter));
	c = mix(c, vec3(0.60, 0.65, 0.70) * (0.86 + 0.28 * n), rime_k);
	rough_ = mix(rough_, 0.85, rime_k);
}

vec4 fog_on(highp vec3 at, highp vec3 eye) {
	return vec4(fog_colour, 1.0 - exp(-fog_along(at, eye)));
}

// For sky, sea and the far city. The fog of the lanes ends after 60 m or above the roofs. In the usual night haze (166 m)
// nothing changes: the far city has its own haze for that.
float fog_far(vec3 way, float as_far, highp vec3 eye) {
	float path = min(as_far, min(60.0, FOG_FALL / max(way.y, 0.01)));
	return 1.0 - exp(-max(fog_thick - 0.0181, 0.0) * exp(-(eye.y - FOG_FOOT) / FOG_FALL) * path);
}
