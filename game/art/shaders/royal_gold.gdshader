shader_type canvas_item;
// Gold leaf for the wordmark and crests (D-1556): light and dark bands like polished metal, and a glint that sweeps by.
uniform float top = 0.0;
uniform float tall = 100.0;
uniform float wide = 900.0;
uniform float shine = 1.0;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float y = clamp((at.y - top) / tall, 0.0, 1.0);
	vec3 c = mix(vec3(1.0, 0.93, 0.68), vec3(0.96, 0.72, 0.30), smoothstep(0.0, 0.42, y));
	c = mix(c, vec3(0.55, 0.30, 0.08), smoothstep(0.42, 0.52, y));
	c = mix(c, vec3(1.0, 0.80, 0.42), smoothstep(0.52, 0.86, y));
	c = mix(c, vec3(0.74, 0.46, 0.16), smoothstep(0.86, 1.0, y));
	float s = fract(TIME * 0.16) * 2.6 - 0.8;
	float d = (at.x + at.y * 0.45) / wide - s;
	c += vec3(1.0, 0.95, 0.8) * exp(-d * d * 420.0) * 0.9 * shine;
	COLOR = vec4(c * COLOR.rgb, COLOR.a);
}
