shader_type spatial;
render_mode cull_back;
// Road and yard paint (D-1517): vertex colour, a little gloss when wet, and a faint ambient term standing in for
// the city glow bounced off a wet yard, which the phone's light budget does not reach. Without it white paint
// on an unlit yard stayed as black as the asphalt.
global uniform float rain_amount;
uniform float ambient = 0.05;

void fragment() {
	vec3 c = COLOR.rgb * COLOR.rgb;   // the colours are written in sRGB
	ALBEDO = c;
	EMISSION = c * ambient;
	ROUGHNESS = mix(0.55, 0.25, rain_amount);
	SPECULAR = 0.5;
}
