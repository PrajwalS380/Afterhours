shader_type spatial;
// One material for every PartKit object (D-1210). Each vertex carries its own finish, so a bike, a gun or a crate
// with dozens of finishes (clear-coated paint, chrome, cast aluminium, rubber, leather, polymer) is one draw call.
//   COLOR.rgb = colour
//   UV2       = (metallic, roughness)
//   UV        = (clear coat amount, grain strength)
// Grain: a fine bump (sand-cast metal, stippled polymer, leather) from a small noise map, projected along the
// surface's main axis in the object's own metres, so it needs no UVs and stays the same size on every object.

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float grain_scale = 24.0;
instance uniform vec4 tint = vec4(1.0, 1.0, 1.0, 0.0);   // weapon skins: recolour toward tint.rgb by tint.a
// Ceiling fans (D-1222): turn the whole mesh about its own vertical axis at `spin` rad/s. Each copy gets its own
// speed and phase from where it stands, and about one in four is switched off. 0 = still (everything else).
uniform float spin = 0.0;

varying vec3 obj_pos;
varying vec3 obj_n;

void vertex() {
	if (spin > 0.0) {
		vec3 at = MODEL_MATRIX[3].xyz;
		float h = fract(sin(dot(at.xz, vec2(12.9898, 78.233))) * 43758.5453);
		float rate = h < 0.25 ? 0.0 : spin * (0.7 + 0.6 * h);
		float a = TIME * rate + h * 6.2832;
		float c = cos(a);
		float s = sin(a);
		mat2 r = mat2(vec2(c, s), vec2(-s, c));
		VERTEX.xz = r * VERTEX.xz;
		NORMAL.xz = r * NORMAL.xz;
	}
	obj_pos = VERTEX;
	obj_n = NORMAL;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	if (tint.a > 0.0) {
		float lum = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
		ALBEDO = mix(COLOR.rgb, tint.rgb * clamp(0.55 + lum * 2.5, 0.0, 1.4), tint.a);
	}
	METALLIC = UV2.x;
	ROUGHNESS = UV2.y;
	CLEARCOAT = UV.x;
	CLEARCOAT_ROUGHNESS = 0.07;
	if (UV.y > 0.001) {
		vec3 an = abs(obj_n);
		vec2 p;
		vec3 a;
		vec3 b;
		if (an.x > an.y && an.x > an.z) { p = obj_pos.yz; a = vec3(0.0, 1.0, 0.0); b = vec3(0.0, 0.0, 1.0); }
		else if (an.y > an.z) { p = obj_pos.xz; a = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, 1.0); }
		else { p = obj_pos.xy; a = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 1.0, 0.0); }
		vec2 g = texture(grain_tex, p * grain_scale).xy * 2.0 - 1.0;
		g += (texture(grain_tex, p * grain_scale * 2.7 + 0.37).xy * 2.0 - 1.0) * 0.5;
		vec3 off = (a * g.x + b * g.y) * UV.y * 0.35;
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * off));
	}
}
