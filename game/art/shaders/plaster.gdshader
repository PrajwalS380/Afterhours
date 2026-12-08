// Painted lime plaster, the inside and outside of a chawl (Realism Book Ch 2): a coat of colour, patches where it
// has peeled to grey plaster, damp stains near the floor and at the ceiling from the monsoon, and fine grain.
shader_type spatial;

uniform vec3 paint : source_color = vec3(0.33, 0.50, 0.49);
uniform vec3 under : source_color = vec3(0.55, 0.53, 0.48);
uniform float floor_y = 0.0;         // world height of this room's floor
uniform float room_h = 3.0;
uniform float peel : hint_range(0.0, 1.0) = 0.35;
uniform sampler2D grain_noise : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 p = n.y > 0.5 ? world_pos.xz : (n.x > 0.5 ? world_pos.zy : world_pos.xy);
	float g = texture(grain_noise, p * 2.3).r;
	float big = texture(grain_noise, p * 0.17).r;
	float peeled = smoothstep(0.78 - peel * 0.25, 0.8 - peel * 0.25, big * 0.75 + g * 0.25);
	float h = world_pos.y - floor_y;
	float damp = smoothstep(0.7, 0.0, h) * (0.6 + 0.4 * texture(grain_noise, vec2(p.x * 0.8, h * 0.3)).r);
	float top = smoothstep(room_h - 0.5, room_h, h) * smoothstep(0.45, 0.7, big);
	vec3 col = mix(paint * (0.88 + 0.24 * g), under * (0.8 + 0.3 * g), peeled);
	col *= mix(1.0, 0.62, clamp(damp + top, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = mix(0.82, 0.6, damp);
	SPECULAR = 0.35;
}
