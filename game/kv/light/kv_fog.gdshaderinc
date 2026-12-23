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

vec4 fog_on(highp vec3 at, highp vec3 eye) {
	return vec4(fog_colour, 1.0 - exp(-fog_along(at, eye)));
}

// For sky, sea and the far city. The fog of the lanes ends after 60 m or above the roofs. In the usual night haze (166 m)
// nothing changes: the far city has its own haze for that.
float fog_far(vec3 way, float as_far, highp vec3 eye) {
	float path = min(as_far, min(60.0, FOG_FALL / max(way.y, 0.01)));
	return 1.0 - exp(-max(fog_thick - 0.0181, 0.0) * exp(-(eye.y - FOG_FOOT) / FOG_FALL) * path);
}
