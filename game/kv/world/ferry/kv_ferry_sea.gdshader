shader_type spatial;
// The water round the ferry (K-50). It runs past the ship: `gone` metres so far. Foam where the bow cuts it, a wake, the lamps
// of deck and quay in it, and at its rim it becomes the far sea of KvFar.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float gone = 0.0;
uniform float fast = 0.0;                 // 0 … 1
uniform float aside = 0.0;                // m the quay is away already
uniform vec4 lamps[8];                    // over the water; a: how strong, below 0: it goes with the quay

varying vec3 w;
varying vec3 o;

float half_wide(float z) {
	return z > -3.0 ? 4.6 : 4.6 * pow(max(sin(clamp((z + 13.0) / 10.0, 0.0, 1.0) * 1.5708), 0.0), 0.72);
}

float height(vec2 p) {
	vec2 q = p - vec2(0.0, gone);
	return (textureLod(noise, q * 0.021 + TIME * vec2(0.008, 0.011), 0.0).r - 0.5) * 0.55 + (textureLod(noise, q * 0.07 - TIME * vec2(0.014, 0.006), 0.0).r - 0.5) * 0.20;
}

void vertex() {
	o = VERTEX;
	VERTEX.y += height(o.xz) * smoothstep(75.0, 30.0, length(o.xz)) - 0.05;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = o.xz - vec2(0.0, gone);
	vec3 way = normalize(w - CAMERA_POSITION_WORLD);
	float s = 0.10;
	float a = texture(noise, q * s + TIME * vec2(0.012, 0.017)).r + texture(noise, q * s * 2.7 - TIME * vec2(0.021, 0.008)).r * 0.55;
	float ax = texture(noise, (q + vec2(0.16, 0.0)) * s + TIME * vec2(0.012, 0.017)).r + texture(noise, (q + vec2(0.16, 0.0)) * s * 2.7 - TIME * vec2(0.021, 0.008)).r * 0.55;
	float az = texture(noise, (q + vec2(0.0, 0.16)) * s + TIME * vec2(0.012, 0.017)).r + texture(noise, (q + vec2(0.0, 0.16)) * s * 2.7 - TIME * vec2(0.021, 0.008)).r * 0.55;
	vec3 n = normalize(vec3((a - ax) * 2.6, 1.0, (a - az) * 2.6));
	float side = 1.0 - max(dot(-way, n), 0.0);
	float mirror = 0.03 + 0.97 * pow(side, 5.0);
	vec3 up = reflect(way, n);
	vec3 sky = mix(vec3(0.050, 0.060, 0.070), vec3(0.012, 0.018, 0.028), clamp(up.y * 2.5, 0.0, 1.0));
	vec3 c = mix(vec3(0.0022, 0.0052, 0.0060), sky, mirror);
	for (int i = 0; i < 8; i++) {
		vec3 l = lamps[i].xyz + (lamps[i].a < 0.0 ? vec3(aside, 0.0, gone) : vec3(0.0));
		vec3 to = l - o;
		float d2 = dot(to, to);
		float k = max(dot(up, to * inversesqrt(d2)), 0.0);
		vec3 tone = lamps[i].a < 0.0 ? vec3(1.0, 0.58, 0.20) : vec3(1.0, 0.66, 0.34);
		c += tone * abs(lamps[i].a) * (pow(k, 90.0) * 1.1 * (mirror + 0.10) + 0.010 * max(n.y, 0.0) * to.y * 8.0 / d2 * 0.4);
	}
	// foam: along the ship's side, and two arms from the bow
	float off = abs(o.x) - half_wide(o.z);
	float bub = texture(noise, q * 0.33).r * 0.6 + texture(noise, q * 0.9 + 0.3).r * 0.4;
	float along = o.z + 13.0;
	float skin = smoothstep(0.75 + 0.03 * max(along, 0.0) * fast, 0.0, off) * step(-13.5, o.z) * step(o.z, 24.0) * (0.25 + 0.75 * fast);
	float arm = smoothstep(1.1, 0.0, abs(off - 0.34 * along)) * smoothstep(0.0, 3.0, along) * smoothstep(46.0, 8.0, along) * fast * 0.8;
	float tail = smoothstep(6.0, 3.0, abs(o.x)) * smoothstep(20.0, 24.0, o.z) * smoothstep(75.0, 30.0, o.z) * fast;
	float much = clamp(max(skin, max(arm, tail)), 0.0, 1.0);
	float foam = smoothstep(0.62, 0.40, bub + 0.32 * (1.0 - much)) * smoothstep(0.02, 0.35, much);
	c = mix(c, vec3(0.085, 0.095, 0.10) + vec3(0.16, 0.10, 0.045) * smoothstep(14.0, 2.0, length(o.xz - vec2(0.0, 5.0)) - 6.0), foam * 0.85);
	float rim = smoothstep(45.0, 74.0, length(o.xz));
	ALBEDO = mix(c, vec3(0.021, 0.024, 0.028) * (0.6 + 0.5 * a), rim * 0.8);
}
