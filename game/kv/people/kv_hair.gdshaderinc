// Hair on cards (chapter 25): the picture gives the strands and their gaps; light runs along them in two soft bands.
uniform sampler2D strands : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color = vec3(0.05, 0.035, 0.028);
uniform float cut = 0.42;
uniform float lively = 0.45;            // how much one strand differs from the next. Wide locks need little, or they look like a bar code
uniform bool grown = false;            // hairs on the face: both sides of a card are lit like the skin they stand on
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform bool covered = false;           // a hat (K-32): hair above `under` isn't drawn
uniform float under = 9.0;
uniform float slope = 0.0;
uniform float behind = -9.0;            // under a hood: hair farther back than this isn't drawn
uniform vec4 hood = vec4(0.0);          // height of the eyes, from there to its top, its rim, how deep: what stands out of it isn't drawn
uniform mat4 head_back = mat4(1.0);     // from the body's space to the resting head
#include "res://game/kv/people/kv_pale.gdshaderinc"
uniform vec3 jig = vec3(0.0);           // m: hair stays behind when the head moves (KvBounce)
uniform float hangs = 9.0;              // the height from which it hangs free: the longer, the more it swings
varying float high;
varying float back_;
varying vec2 in_hood;                   // across and up, 1 is the cloth
varying vec3 along;
varying float strand;

void vertex() {
	vec3 calm = (head_back * vec4(VERTEX, 1.0)).xyz;
	high = calm.y + calm.z * slope;                       // hats sit lower at the back
	back_ = calm.z;
	in_hood = vec2(0.0);
	if (hood.w > 0.0) {                                   // the same line as KvPieceShapes' hood
		float shut = pow(clamp(((hood.z - calm.z) / hood.w - 0.30) / 0.70, 0.0, 1.0), 2.3);
		float k = max(sqrt(1.0 - shut), 0.05);
		in_hood = vec2(calm.x / 0.100, max(calm.y - hood.x, 0.0) / hood.y) / k;
	}
	float free_ = clamp((hangs - calm.y) / 0.16, 0.0, 1.6);
	VERTEX += jig * free_ * free_;
	along = normalize((MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz);
}

void fragment() {
	if (covered && (high > under || back_ < behind || dot(in_hood, in_hood) > 0.86)) {
		discard;
	}
	vec4 s = texture(strands, UV);
	float l = dot(s.rgb, vec3(0.3, 0.6, 0.1));
	float fine = fract(sin(floor(UV.x * 620.0) * 78.233) * 43758.5453);
	ALBEDO = dye * (0.35 + 2.4 * l + 0.20 + lively * (fine - 0.5)) * (1.0 - 0.4 * wet);
	ALBEDO = mix(ALBEDO, vec3(0.20, 0.215, 0.23) * (0.45 + 1.7 * l + 0.35 * lively * (fine - 0.5)), pale);
	strand = 0.25 + (fine - 0.5) * lively + l * 1.2;
#ifdef SOFT
	ALPHA = smoothstep(0.05, 0.80, s.a);
#else
	ALPHA = s.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
#endif
	ROUGHNESS = mix(0.62, 0.30, wet);
	SPECULAR = 0.3 + 0.35 * fine;
	if (grown && !FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	NORMAL = normalize(NORMAL + along * (fine - 0.5) * 0.8 * lively);
}

void light() {
	float nl = clamp(dot(NORMAL, LIGHT) * 0.65 + 0.35, 0.0, 1.0);
	DIFFUSE_LIGHT += vec3(nl) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float th1 = dot(normalize(along + NORMAL * (0.02 + 0.30 * strand)), h);
	float th2 = dot(normalize(along - NORMAL * (0.30 - 0.25 * strand)), h);
	float a = pow(sqrt(max(1.0 - th1 * th1, 0.0)), mix(70.0, 140.0, 1.0 - ROUGHNESS));
	float b = pow(sqrt(max(1.0 - th2 * th2, 0.0)), 22.0);
	SPECULAR_LIGHT += (vec3(0.012) * a * strand + ALBEDO * 0.22 * b * strand) * SPECULAR_AMOUNT * nl * nl * ATTENUATION * LIGHT_COLOR;
}
