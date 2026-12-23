shader_type spatial;
// The outside trim of LAST CALL's main buildings (D-3012): vertices as in part_finish (COLOR, UV2 = metal and roughness,
// UV = coat and grain; a coat of -0.25 is old plaster), and besides
//   grain 60 = a lit face: signs, lamps; dark when `power` is 0
//   CUSTOM0 = the lamp over the door on this wall (world xyz) and its warmth (w; below 0 there is none)
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float power = 1.0;
global uniform float rain_amount;

varying vec4 lamp;
varying vec3 wpos;
varying vec3 wn;

void vertex() {
	lamp = CUSTOM0;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 col = COLOR.rgb;
	ROUGHNESS = UV2.y;
	METALLIC = UV2.x;
	SPECULAR = 0.4;
	float al = wpos.x + wpos.z;
	float side = 1.0 - abs(n.y);
	float blot = texture(grain_tex, vec2(al, wpos.y) * 0.031).x * 0.6 + texture(grain_tex, vec2(al, wpos.y) * 0.13 + 0.4).y * 0.4;
	float run = texture(grain_tex, vec2(al * 0.37, wpos.y * 0.021)).x;
	float old = UV.x < -0.1 ? 1.0 : 0.45;
	col *= mix(1.0, mix(0.62, 1.04, smoothstep(0.25, 0.7, blot)), old);
	col *= mix(vec3(1.0), vec3(0.62, 0.62, 0.56), smoothstep(0.52, 0.72, run) * side * old * smoothstep(0.6, 3.0, wpos.y));
	col *= mix(vec3(1.0), vec3(0.5, 0.52, 0.48), smoothstep(0.5, 1.0, n.y) * old);
	col *= mix(0.6, 1.0, smoothstep(0.0, 0.7, wpos.y));                      // the street's splashes at its foot
	ROUGHNESS = mix(ROUGHNESS, ROUGHNESS * 0.6, rain_amount);
	if (UV.y > 50.0) {
		ALBEDO = COLOR.rgb * mix(0.3, 0.6, 1.0 - power);
		EMISSION = COLOR.rgb * 1.8 * power;
	} else {
		ALBEDO = col * (1.0 - 0.15 * rain_amount);
		if (lamp.w > -0.5) {
			vec3 to = lamp.xyz - wpos;
			float d2 = dot(to, to);
			float lit = max(dot(n, to) / sqrt(d2 + 0.01), 0.0) * 0.8 + 0.12;
			EMISSION = ALBEDO * mix(vec3(0.8, 0.95, 1.0), vec3(1.0, 0.72, 0.4), lamp.w) * lit * 1.6 / (0.6 + d2) * smoothstep(5.0, 2.5, sqrt(d2)) * power;
		}
	}
}
