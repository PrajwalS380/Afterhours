// The plaza fountain's pool (D-1503). It was a flat cyan disc glowing evenly, like a lit plastic lid. Here: fine
// ripples drifting across it, rings spreading from where each of the four spouts lands, the night sky reflected by
// Fresnel (bright at a grazing angle), and the water's body lit from below by lamps set in the basin wall: teal near
// the wall, darker toward the middle, with soft moving caustic light on top.
shader_type spatial;
render_mode cull_back;

uniform vec3 deep : source_color = vec3(0.004, 0.02, 0.026);
uniform vec3 lamp : source_color = vec3(0.05, 0.32, 0.4);       // the underwater lamps' light in the water
uniform vec3 horizon : source_color = vec3(0.24, 0.13, 0.065);
uniform vec3 zenith : source_color = vec3(0.012, 0.013, 0.022);
uniform vec3 centre = vec3(0.0);                                // the fountain's centre (world)
uniform float radius = 2.25;                                    // the pool's radius
uniform float land_r = 1.8;                                     // where the spouts land, from the centre
uniform sampler2D ripple_noise : filter_linear_mipmap, repeat_enable;

varying vec3 world_pos;

float height(vec2 p, float t) {
	float a = texture(ripple_noise, p * 0.6 + vec2(t * 0.03, t * 0.02)).r;
	float b = texture(ripple_noise, p * 1.7 + vec2(-t * 0.05, t * 0.04)).r;
	float h = a * 0.6 + b * 0.4;
	vec2 q = p - centre.xz;
	for (int i = 0; i < 4; i++) {
		float ang = 0.7853982 + float(i) * 1.5707963;
		vec2 land = vec2(cos(ang), sin(ang)) * land_r;
		float d = length(q - land);
		h += sin(d * 38.0 - t * 7.0) * exp(-d * 2.6) * 0.05;   // rings spreading from each splash
	}
	return h;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float t = TIME;
	float e = 0.02;
	float h0 = height(p, t);
	float hx = height(p + vec2(e, 0.0), t);
	float hz = height(p + vec2(0.0, e), t);
	vec3 n = normalize(vec3(-(hx - h0) / e * 0.05, 1.0, -(hz - h0) / e * 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - world_pos);
	float fres = 0.02 + 0.98 * pow(1.0 - clamp(dot(n, to_eye), 0.0, 1.0), 5.0);
	vec3 r = reflect(-to_eye, n);
	vec3 sky = mix(horizon, zenith, pow(clamp(r.y, 0.0, 1.0), 0.38));
	float from_c = length(p - centre.xz) / radius;
	float wall_light = smoothstep(0.35, 1.0, from_c);               // the lamps are in the wall
	float caustic = texture(ripple_noise, p * 2.4 + vec2(t * 0.06, -t * 0.05)).r;
	caustic = smoothstep(0.55, 0.8, caustic) * 0.6;
	vec3 body = lamp * (0.18 + 0.82 * wall_light) * (0.75 + caustic);
	ALBEDO = deep;
	EMISSION = body * (1.0 - fres) + sky * fres * 0.8;
	ROUGHNESS = 0.06;
	SPECULAR = 0.5;
	METALLIC = 0.0;
}
