class_name StandInHuman
extends Node3D
## A stand-in person built from simple shapes with real proportions (1.78 m) and code-driven animation:
## walk/run cycle timed to the real ground speed (no foot sliding), crouch, prone crawl, downed, and a
## two-handed weapon hold that follows the aim. It is NOT final art: it gives matches readable people
## (scale, silhouette, what they are doing) until rigged characters arrive. Feet at the origin, facing -Z.
##
## Two ways to use it:
##   • walking = true: it walks forward by itself (art corner);
##   • driven = true: a PlayerBody moves it; it measures its own speed and copies `pose`, `armed`,
##     `aim_pitch` (Step 1.11).

enum Pose { STAND, CROUCH, PRONE, DOWNED, SIT, SWIM }

const STRIDE := 1.5            ## m per full walk cycle (two steps)

## Skeleton: [bone, parent, position relative to the parent at rest]. Feet at the origin.
const BONES := [
	["hips", "", Vector3(0, 0.95, 0)], ["torso", "hips", Vector3.ZERO], ["neck", "torso", Vector3(0, 0.6, 0)],
	["head", "neck", Vector3(0, 0.1 - BodyLoft.HEAD_DROP, 0)],   # D-1461: 3.5 cm lower, a real neck length
	["shoulder_l", "torso", Vector3(-0.2, 0.52, 0)], ["elbow_l", "shoulder_l", Vector3(0, -0.29, 0)],
	["shoulder_r", "torso", Vector3(0.2, 0.52, 0)], ["elbow_r", "shoulder_r", Vector3(0, -0.29, 0)],
	["hip_l", "hips", Vector3(-0.095, -0.05, 0)], ["knee_l", "hip_l", Vector3(0, -0.43, 0)],
	["hip_r", "hips", Vector3(0.095, -0.05, 0)], ["knee_r", "hip_r", Vector3(0, -0.43, 0)],
	["ankle_l", "knee_l", Vector3(0, -0.39, 0)], ["ankle_r", "knee_r", Vector3(0, -0.39, 0)],   # the feet roll (D-1264)
	["gun", "torso", Vector3(0.15, 0.65, -0.06)],    # the right shoulder pocket, where a stock sits (D-1210); high enough for the cheek to reach the stock (D-1310)
]
const LIMB_JOINTS := ["hip_l", "hip_r", "knee_l", "knee_r", "shoulder_l", "shoulder_r", "elbow_l", "elbow_r", "ankle_l", "ankle_r"]

@export var walking := false
@export var speed := 1.35                 ## m/s when walking by itself
@export var jacket := Color("1d2230")
@export var trousers := Color("23252b")
@export var skin := Color("a8785a")
@export var hair := Color("16110e")
@export var accent := Color("ff3d7f")    ## scarf/strap colour (team colour in matches)
@export var hair_style := "short"        ## AvatarRecipe.HAIR_STYLES
@export var facial_hair := "none"        ## AvatarRecipe.FACIAL
@export var body := "male"               ## AvatarRecipe.BODIES: whose realistic body stands here up close (MatchPerson)
@export var build := "regular"           ## slim | regular | broad (looks only: hitboxes never change)
@export var top_cut := "jacket"          ## BodyLoft.CUTS: jacket | tee | hoodie | kurta (AVA-007; looks only)
@export var sole := Color("d8d6d0")       ## trainer soles
@export var mask_style := ""             ## AVA-013: AvatarRecipe.MASKS, or "" = face shown
@export var headwear := ""               ## AvatarRecipe.HEADWEAR: "", cap, beanie, headband ("glasses" = old name for eyewear)
@export var eyewear := ""                ## AvatarRecipe.EYEWEAR: "", glasses, shades (AVA-007, D-1200)
@export var shoes := "trainer"           ## AvatarRecipe.SHOES: trainer, boot, loafer
@export var accessory := ""              ## AvatarRecipe.ACCESSORIES: "", watch, chain, earrings
@export var gun_color := Color("1a1b1e")  ## weapon finish (store previews)

var driven := false
var emote := ""                           ## AVA-009 emotes, plus "wave", "laugh", "shrug", "peace" (DATE-002/008, Afterparty); "" = none
var _emote_t := 0.0
var pose: Pose = Pose.STAND
var armed := false
var aim_pitch := 0.0
var live_face := {}                      ## PHN-005: shape → weight from an avatar video call; overrides the expression
var expression := ""                      ## AVA-012: force a face ("smile", "laugh", "surprise", "sad", "wink"); "" = from the emote
var reach_side := 1.0                     ## where my partner is for paired emotes (DATE-007): 1 = my right, −1 = left
var sprinting := false
var climb := {}                            ## what the hands and feet are on (ClimbPose, D-1612)
var throw_u := 0.0                         ## how far through throwing something with the left arm (0 = not)
var care := ""                            ## the med being used ("" = none) and how far through it (D-1610)
var care_u := 0.0
var tending := false                       ## getting a teammate back up (D-1610)
var reload_u := 0.0                        ## how far through a reload (0 = not reloading, D-1609)
var seating := {}                         ## in a vehicle (D-1606): hips, recline, feet and hands in this body's space; {} = not
var restraint := ""                       ## DR-058: "hands_up", "cuffed", "stunned"; "" = free
var fight := ""                           ## DR-019 fists: "guard", "jab", "jab_hit", "heavy_load", "heavy_hit", "grab", "block",
										##   "dodge", "stagger", "down", "ko"; "" = not fighting
var animate := true                       ## false = frozen (far away, not worth animating)

var _phase := 0.0
var _idle := 0.0
var _life := 0.0                          ## this person's own timing for breathing and shifting weight (D-1263)
var _speed := 0.0
var _moves := BodyMoves.new()             ## sitting, sleeping, going prone, jumping, landing, breathing (L-517)
var _turn := BodyTurn.new()               ## feet, hips and chest following where the person looks and walks (L-517)
var _last_pos := Vector3.INF
var _skel: Skeleton3D
var _mesh: MeshInstance3D
var _bone := {}                           ## bone name → index
var _cur := {}                            ## current value of every animated channel
var _gun_shown := false
var gun_attachments := {}
var gun_id := "": set = set_gun_id          ## which gun the hands hold (WeaponData id); "" = the Kestrel
var _gun_mount: BoneAttachment3D
var _gun: GunLook
var _accent_mat: StandardMaterial3D
const STRAP_GLOW := 0.07
var _face: MeshInstance3D                 ## AVA-012: eyes, lids, brows and mouth with blend shapes
var _face_w := {}                         ## blend shape → current weight
var _hair: MeshInstance3D                 ## SYS-W15: hair cards over the cap, up close only (HairCards)
var _blink_in := 3.0
var _low_tier := false
var _flinch := 0.0                       ## a hit's jolt (DR-019 realism: procedural reaction on the hit bone), decays fast
var _flinch_side := 1.0


## Builds the whole person as ONE skinned mesh on a small skeleton: 2 draw calls (body + glowing strap)
## instead of one per body part — matters on phones when several people are close.
func _ready() -> void:
	_life = float(get_instance_id() % 997) * 0.0137
	_skel = Skeleton3D.new()
	add_child(_skel)
	var global_rest := {}
	for b in BONES:
		var idx := _skel.add_bone(b[0])
		_bone[b[0]] = idx
		if b[1] != "":
			_skel.set_bone_parent(idx, _bone[b[1]])
		_skel.set_bone_rest(idx, Transform3D(Basis(), b[2]))
		global_rest[b[0]] = (global_rest.get(b[1], Vector3.ZERO) as Vector3) + (b[2] as Vector3)
	_skel.reset_bone_poses()

	var shoe: Color = {"boot": Color("3b2718"), "loafer": Color("4a2716")}.get(shoes, Color("0d0d0f"))
	var sole_c: Color = {"boot": Color("17120e"), "loafer": Color("2a170d")}.get(shoes, sole)
	# [bone, mesh, offset from the bone, colour, scale, surface (0 body, 1 strap)]
	var w: float = {"slim": 0.88, "regular": 1.0, "broad": 1.14}.get(build, 1.0)   # body width (AVA-006 visuals)
	# [bone, mesh, offset from the bone, colour, scale, surface (0 body, 1 strap)]
	# The body, head, nose, arms, legs, hands and shoes are one shaped skin (BodyLoft, SYS-W15 v1); only the ears, hair, the
	# sling (ClothesLook.sling), masks and headwear are still simple shapes. The gun is a real model on the hands' bone (GunLook, D-1210).
	var parts := [
		# The ears (AVA-012 AC4 review, D-1195); the head itself is a loft (BodyLoft.head, D-1227).
		# Shaped ears (rim, fold, bowl, lobe, tragus: StandInFace.ear, D-1248), tilted back a little as real ears are.
		["head", StandInFace.ear(-1.0), Vector3(-0.086, 0.105, 0.005), Color(skin.darkened(0.06), BodyLoft.KIND.skin), Vector3.ONE, 0, Basis(Vector3.RIGHT, -0.22)],
		["head", StandInFace.ear(1.0), Vector3(0.086, 0.105, 0.005), Color(skin.darkened(0.06), BodyLoft.KIND.skin), Vector3.ONE, 0, Basis(Vector3.RIGHT, -0.22)],
		# The nose grows out of the face's skin: bridge, rounded tip, nostril wings and nostrils (D-1259).
		["head", StandInFace.nose_mesh(Color(skin, BodyLoft.KIND.skin)), Vector3.ZERO, Color(skin, BodyLoft.KIND.skin), Vector3.ONE, 0],
	]
	for side in [-1.0, 1.0]:   # fingernails, a little paler than the skin (D-1251)
		var el := "elbow_l" if side < 0.0 else "elbow_r"
		for n: Array in BodyLoft.nails(side):
			parts.append([el, _nail, (n[0] as Vector3) - global_rest[el], Color(skin.lerp(Color(0.93, 0.78, 0.74), 0.4), BodyLoft.KIND.skin), n[1], 0])
	_add_hair(parts)
	_add_mask(parts)
	_add_headwear(parts)
	_add_wearables(parts, global_rest)
	var colors := {"skin": skin, "top": jacket, "trim": jacket.darkened(0.12), "bottom": trousers, "shoe": shoe, "sole": sole_c}

	var mesh := ArrayMesh.new()
	for surface in 2:
		var st := SurfaceTool.new()
		st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in parts:
			if part[5] == surface:
				_add_part(st, part, global_rest[part[0]])
		if surface == 1:
			_add_sling(st, w)
		if surface == 0:
			for loft in BodyLoft.all(w, top_cut if top_cut in BodyLoft.CUTS else "jacket", shoes if shoes in BodyLoft.SHOE_STYLES else "trainer"):
				BodyLoft.add(st, loft[0], loft[1], _bone, colors, loft[2] if loft.size() > 2 else BodyLoft.SIDES, loft.size() > 2)
			st.generate_tangents()   # the cloth weave is a normal map (PEOPLE shader)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	mesh.surface_set_material(0, body_material(Graphics.tier == Graphics.Tier.LOW))
	_accent_mat = StandardMaterial3D.new()
	_accent_mat.albedo_color = accent
	_accent_mat.vertex_color_use_as_albedo = true   # the sling's buckles and flap are shades of the team colour
	# D-1333: nylon webbing, not a light: matte, with only a faint lift so the team colour still reads at night.
	# (A strong glow drew the strap, buckles and bag as one flat pink shape.)
	_accent_mat.roughness = 0.82
	_accent_mat.emission_enabled = true
	_accent_mat.emission = accent
	_accent_mat.emission_energy_multiplier = STRAP_GLOW
	mesh.surface_set_material(1, _accent_mat)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = mesh
	_skel.add_child(_mesh)
	_mesh.skeleton = NodePath("..")
	_mesh.skin = _skel.create_skin_from_rest_transforms()
	_mesh.extra_cull_margin = 1.0   # poses (prone, aiming) reach outside the rest-pose bounds
	_mount_gun()
	_show_gun(false)
	_low_tier = Graphics.tier == Graphics.Tier.LOW
	for sname in StandInFace.SHAPES:
		_face_w[sname] = 0.0
	if MatchPerson.usable():   # L-517: up close, the realistic person; the light shape above only from MatchPerson.NEAR_M on
		_person = MatchPerson.mount(self, _skel, _worn(global_rest, w))
		_mount_gear()
		_switch_person()
		return
	_face = MeshInstance3D.new()
	_face.name = "Face"
	_face.mesh = StandInFace.build(global_rest.head, _bone.head, skin, hair)
	if Graphics.tier != Graphics.Tier.LOW:
		_face.material_override = face_material()   # lids and lips shade like the skin they sit on
	_skel.add_child(_face)
	_face.skeleton = NodePath("..")
	_face.skin = _mesh.skin
	_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_face.extra_cull_margin = 1.0
	_face.visibility_range_end = FACE_RANGE_M
	if HairCards.has_cards(hair_style):
		_hair = MeshInstance3D.new()
		_hair.name = "HairCards"
		_hair.mesh = HairCards.build(global_rest.head, _bone.head, hair_style, hair, headwear in ["cap", "beanie"])
		_skel.add_child(_hair)
		_hair.skeleton = NodePath("..")
		_hair.skin = _mesh.skin
		_hair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hair.extra_cull_margin = 1.0
		_hair.visibility_range_end = HairCards.NEAR_M
	_mount_shoes(global_rest)
	_mount_clothes(global_rest)
	_mount_gear()


var _person: Array[MeshInstance3D] = []    ## the realistic person's meshes (MatchPerson), empty where the light shape is used


## What the realistic person wears over its own clothes: mask, hat, glasses, accessory, hood and the sling.
func _worn(global_rest: Dictionary, w: float) -> ArrayMesh:
	var parts := []
	_add_mask(parts)
	for p: Array in parts:
		p[2] = (p[2] as Vector3) + MatchPerson.MASK_SHIFT
	var masked := parts.size()
	var hat := headwear
	headwear = ""                       # glasses and masks first: they sit on this face's own eyes and nose
	_add_headwear(parts)
	for p: Array in parts.slice(masked):
		p[2] = (p[2] as Vector3) + MatchPerson.FACE_SHIFT
	headwear = hat
	var eyes := eyewear
	eyewear = ""
	if hat != "glasses":
		_add_headwear(parts)
	eyewear = eyes
	_add_wearables(parts, global_rest)
	var mesh := ArrayMesh.new()
	for surface in 2:
		var st := SurfaceTool.new()
		st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := surface == 1
		for part in parts:
			if part[5] == surface:
				_add_part(st, part, global_rest[part[0]])
				any = true
		if surface == 1:
			_add_sling(st, w, MatchPerson.sling(self, w))
		elif top_cut == "hoodie":
			BodyLoft.add(st, BodyLoft.hood(w), Vector3.UP, _bone, {"skin": skin, "top": jacket, "trim": jacket, "bottom": trousers, "shoe": jacket, "sole": jacket})
			any = true
		if any:
			if surface == 0:
				st.generate_tangents()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
			mesh.surface_set_material(mesh.get_surface_count() - 1, _accent_mat if surface == 1 else body_material(false))
	return mesh


## The body's one material. Medium/High: the PEOPLE shader (skin, cloth, shoes and hair each shade their own way);
## Low: one plain material (cheapest on budget phones, SYS-W15 "simpler skin per tier").
static func body_material(low: bool) -> Material:
	if low:
		var plain := StandardMaterial3D.new()
		plain.vertex_color_use_as_albedo = true
		plain.vertex_color_is_srgb = true   # our colours are normal (sRGB) colours
		plain.roughness = 0.65
		return plain
	if _people_shader == null:
		_people_shader = Shader.new()
		_people_shader.code = PEOPLE
	var m := ShaderMaterial.new()
	m.shader = _people_shader
	return m


static var _people_shader: Shader
static var _face_mat: ShaderMaterial


## The face's material on Medium/High: the PEOPLE shader, drawn from both sides (the lips are thin strips).
static func face_material() -> Material:
	if _face_mat == null:
		var sh := Shader.new()
		sh.code = PEOPLE.replace("shader_type spatial;\n", "shader_type spatial;\nrender_mode cull_disabled;\n")
		_face_mat = ShaderMaterial.new()
		_face_mat.shader = sh
	return _face_mat

const PEOPLE := """
shader_type spatial;
// People (SYS-W15, D-1192). The vertex colour is the colour (sRGB); its alpha says what the surface is:
// 0.8 skin, 0.6 top, 0.4 bottom, 0.2 shoe, 0.0 hair, 1.0 plain, 0.95 eyes. UV is in metres on the body (round, along).
varying float kind;
void vertex() {
	kind = COLOR.a;
}
vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}
float weave(vec2 uv, float f) {
	return sin(uv.x * f) * sin(uv.y * f * 1.1);
}
// Cloth creases (D-1266): uv in metres (round the limb, along it); -1 valley .. 1 ridge.
float crease(vec2 uv) {
	float a = sin(uv.y * 110.0 + uv.x * 22.0 + sin(uv.x * 31.0) * 1.4);
	float b = sin(uv.y * 80.0 - uv.x * 30.0 + 1.3 + sin(uv.x * 17.0 + uv.y * 9.0) * 1.1);
	return a * 0.6 + b * 0.4;
}
// Value noise for skin (D-1254): pores in the normal, blotches in the tone.
float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 base = to_linear(COLOR.rgb);
	ALBEDO = base;
	ROUGHNESS = 0.65;
	SPECULAR = 0.4;
	if (kind > 0.9) {
		// plain parts (gun, masks, headwear): as before. Eyes (0.95, D-1258): wet, so they catch a sharp highlight.
		if (kind < 0.975) {
			ROUGHNESS = 0.08;
			SPECULAR = 0.5;
			CLEARCOAT = 0.6;
			CLEARCOAT_ROUGHNESS = 0.03;
		}
	} else if (kind > 0.7) {
		// Skin: soft, a little sheen at grazing angles, warm light bleeding through the edges (a cheap stand-in for
		// subsurface scattering, which phones can't afford).
		// Skin detail (D-1254): faint blotches in the tone (a little redder in places, a little paler in others),
		// pores in the normal that fade out once they are smaller than a pixel, and a sheen that varies with them.
		float blot = vnoise(UV * 22.0) * 0.6 + vnoise(UV * 61.0) * 0.4;
		ALBEDO = base * mix(vec3(1.03, 0.985, 0.975), vec3(0.97, 1.01, 1.015), blot);
		float pf = 1400.0;
		float pore_fade = 1.0 - smoothstep(0.5, 1.4, fwidth(UV.x * pf) + fwidth(UV.y * pf));
		// D-1496: parts with no UVs (the nose, the ears) have no tangents to bend a normal map along: the pores bent
		// their normals at random and the rim lit the nose's sides white.
		float has_uv = step(1e-6, abs(UV.x) + abs(UV.y));
		pore_fade *= has_uv;
		float e = 0.0004;
		float h = vnoise(UV * pf);
		vec2 slope = vec2(vnoise((UV + vec2(e, 0.0)) * pf) - h, vnoise((UV + vec2(0.0, e)) * pf) - h) * 0.35 * pore_fade;
		NORMAL_MAP = normalize(vec3(-slope, 1.0)) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 0.5;
		// D-1440: skin is matte (about 0.6), a little oilier down the nose; it read as plastic at 0.46.
		ROUGHNESS = 0.56 + 0.12 * blot + 0.06 * h * pore_fade;
		SPECULAR = mix(0.12, 0.3, has_uv);
		RIM = 0.15 * has_uv;   // the nose's sides face away head-on: a rim there lit a white ring (D-1496)
		RIM_TINT = 0.6;
		BACKLIGHT = base * vec3(0.25, 0.08, 0.05);
	} else if (kind > 0.1) {
		// Cloth: a fine weave in the normal and soft fuzz at the edges; trousers a coarser twill; shoes a faint grain.
		bool shoe = kind < 0.3;
		bool bottom = kind > 0.3 && kind < 0.5;
		float f = bottom ? 700.0 : 1000.0;
		float e = 0.001;
		float h = weave(UV, f);
		// The weave fades out once it is smaller than a pixel (no shimmering dots at a distance).
		float fade = 1.0 - smoothstep(0.6, 1.6, fwidth(UV.x * f) + fwidth(UV.y * f));
		vec2 slope = vec2(weave(UV + vec2(e, 0.0), f) - h, weave(UV + vec2(0.0, e), f) - h) * (shoe ? 0.18 * fade : 0.5 * fade);
		// Creases where the cloth bends (D-1266): UV2.x says how much (joints, the hem, the lap, the waist); two sets
		// of soft wavy ridges a few centimetres apart, slanting across the limb, darker in their valleys.
		float fold = UV2.x;
		if (fold > 0.01) {
			float ce = 0.002;
			float c0 = crease(UV);
			vec2 cs = vec2(crease(UV + vec2(ce, 0.0)) - c0, crease(UV + vec2(0.0, ce)) - c0) / ce;
			slope += cs * fold * 0.012;
			ALBEDO *= 1.0 - 0.5 * fold * smoothstep(-0.2, -0.95, c0);
		}
		NORMAL_MAP = normalize(vec3(-slope, 1.0)) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 0.6;
		ROUGHNESS = shoe ? 0.68 : (bottom ? 0.78 : 0.86);   // D-1465/D-1529: shoes satin leather and mesh, not patent
		SPECULAR = shoe ? 0.4 : 0.3;
		RIM = shoe ? 0.0 : 0.35;
		RIM_TINT = 0.9;
	} else {
		// Hair: a soft sheen, not a glossy helmet. Only a faint rim: the long hair's fall is thin, so seen edge-on
		// all of it is "grazing" and a strong rim lit it as a white sheet (D-1249).
		// The scalp (D-1260) carries UVs round the head (x) and down from the crown (y): fine strands of slightly
		// different shade run along y, catching the light strand by strand; they fade out when smaller than a pixel.
		if (abs(UV.x) + abs(UV.y) > 0.0) {
			float sf = 2200.0;
			float fade = 1.0 - smoothstep(0.5, 1.4, fwidth(UV.x * sf));
			float s = vnoise(vec2(UV.x * sf, UV.y * 30.0));
			float clump = vnoise(vec2(UV.x * 160.0, UV.y * 5.0)) * 0.65 + vnoise(vec2(UV.x * 420.0, UV.y * 12.0)) * 0.35;
			ALBEDO = base * mix(1.0, mix(0.72, 1.18, s), fade) * mix(0.68, 1.22, clump);
			float e = 0.0006;
			float ds = vnoise(vec2((UV.x + e) * sf, UV.y * 30.0)) - s;
			NORMAL_MAP = normalize(vec3(-ds * 0.9 * fade, 0.0, 1.0)) * 0.5 + 0.5;
			NORMAL_MAP_DEPTH = 0.6;
			// The sheen band (D-1363): hair reads by a soft highlight stretched across the strands (the tangent runs
			// round the head, the strands down it). Without it short dark hair was a flat dome. Broken up by the
			// clumps so it is not a painted stripe.
			ANISOTROPY = 0.85;
			ROUGHNESS = mix(0.58, 0.8, clump);
			SPECULAR = 0.3 * mix(1.0, mix(0.45, 1.25, s), fade) * mix(1.25, 0.7, clump);
		} else {
			ROUGHNESS = 0.78;
			SPECULAR = 0.2;
		}
		RIM = 0.05;
		RIM_TINT = 0.2;
	}
}
"""


## Hair style and facial hair (AVA-005 basics) as simple shapes on the head bone.
func _add_hair(parts: Array) -> void:
	var hair := Color(self.hair, BodyLoft.KIND.hair)   # shaded as hair (PEOPLE shader)
	# The hair on the scalp follows the head to a real hairline and thins into the skin there (HairCards.scalp,
	# D-1260); the bun, the long fall, the ponytail's tie and the braid are still shapes on top of it.
	if HairCards.SCALP_DEPTH.has(hair_style):
		parts.append(["head", HairCards.scalp(hair_style, self.hair, skin), Vector3.ZERO, hair, Vector3.ONE, 0])
	match hair_style:
		"long":
			# The fall of hair down the back: rounded and thinning towards the ends, as stretched spheres (as capsules it
			# rendered as a glaring white sheet seen side-on, D-1249).
			parts.append(["head", _sphere(0.088), Vector3(0, -0.005, 0.062), hair, Vector3(1.0, 1.7, 0.5), 0])
			parts.append(["head", _sphere(0.07), Vector3(0, -0.07, 0.07), hair.darkened(0.08), Vector3(1.0, 1.43, 0.42), 0])
		"bun":
			parts.append(["head", _sphere(0.05), Vector3(0, 0.215, 0.09), hair, Vector3.ONE, 0])
		"ponytail":
			parts.append(["head", _sphere(0.022), Vector3(0, 0.12, 0.115), hair.darkened(0.3), Vector3.ONE, 0])   # the tie
		"braid":   # one braid down the back, as a chain of small knots
			for k in 9:
				parts.append(["head", _sphere(0.026 - k * 0.0012), Vector3(0.006 * (1 if k % 2 == 0 else -1), 0.08 - k * 0.042, 0.118 + k * 0.004),
					hair, Vector3(1.0, 1.35, 0.85), 0])
	match facial_hair:
		# Shells grown over the shaped jaw, chin and upper lip, thinning out at their edges (StandInFace.beard, D-1250).
		"stubble": parts.append(["head", StandInFace.beard("stubble", skin.lerp(hair, 0.55), skin), Vector3.ZERO, Color(skin.lerp(hair, 0.55), BodyLoft.KIND.hair), Vector3.ONE, 0])
		"beard": parts.append(["head", StandInFace.beard("beard", self.hair, skin), Vector3.ZERO, hair, Vector3.ONE, 0])
		"moustache": parts.append(["head", StandInFace.beard("moustache", self.hair, skin), Vector3.ZERO, hair, Vector3.ONE, 0])


## AVA-013: a stylised mask over the face (Slow Reveal). Purely visual; "neon" glows in the accent colour.
const MASK_COLORS := {"fox": Color("d9622b"), "cat": Color("1b1b22"), "plain": Color("e8e4da"), "neon": Color("ff3d7f")}


func _add_mask(parts: Array) -> void:
	if not MASK_COLORS.has(mask_style):
		return
	var c: Color = MASK_COLORS[mask_style]
	var glow := 1 if mask_style == "neon" else 0
	if mask_style == "plain":
		parts.append(["head", _box(Vector3(0.17, 0.2, 0.03)), Vector3(0, 0.08, -0.1), c, Vector3.ONE, 0])
		return
	parts.append(["head", _box(Vector3(0.18, 0.075, 0.03)), Vector3(0, 0.11, -0.1), c, Vector3.ONE, glow])
	if mask_style == "fox" or mask_style == "cat":
		var tall := 1.9 if mask_style == "fox" else 1.3
		for side in [-1.0, 1.0]:
			parts.append(["head", _sphere(0.03), Vector3(0.06 * side, 0.22, -0.01), c, Vector3(0.8, tall, 0.5), 0])
## Headwear and eyewear on the head bone (AVA-007 slots, D-1200; ECO-005 store previews). Looks only.
func _add_headwear(parts: Array) -> void:
	match headwear:
		"cap":   # six panels, a button, the strap at the back, a curved peak (HeadwearLook, D-1483)
			var cloth := Color(accent.darkened(0.3), BodyLoft.KIND.top)
			parts.append(["head", HeadwearLook.cap(accent.darkened(0.3), hair_style), Vector3.ZERO, cloth, Vector3.ONE, 0])
		"beanie":   # knitted, pulled down over the ears with a ribbed cuff (HeadwearLook, D-1483)
			var knit := Color(accent.darkened(0.35), BodyLoft.KIND.top)   # shaded like cloth, with the weave
			parts.append(["head", HeadwearLook.beanie(accent.darkened(0.35), hair_style), Vector3.ZERO, knit, Vector3.ONE, 0])
		"headband":
			parts.append(["head", _headband(), Vector3.ZERO, Color(accent, BodyLoft.KIND.top), Vector3.ONE, 0])
	var eyes := eyewear if eyewear != "" else ("glasses" if headwear == "glasses" else "")
	if eyes == "":
		return
	# Thin round rims facing forward, a bridge, and arms back to the ears.
	var frame := Color("1a1a1e") if eyes == "glasses" else Color("101012")
	var face := Basis(Vector3.RIGHT, PI / 2)   # a torus lies flat; turn it to stand up facing forward
	for x in [-0.038, 0.038]:
		if eyes == "shades":   # dark lenses inside the rims
			parts.append(["head", _cylinder(0.0205, 0.003), Vector3(x, 0.108, -0.106), Color("060608"), Vector3.ONE, 0, face])
		parts.append(["head", _torus(0.019, 0.0235), Vector3(x, 0.108, -0.105), frame, Vector3(1.0, 1.0, 0.85), 0, face])
	parts.append(["head", _box(Vector3(0.016, 0.004, 0.006)), Vector3(0, 0.113, -0.107), frame, Vector3.ONE, 0])
	for x in [-0.075, 0.075]:   # hinges, then the arms back to the ears
		parts.append(["head", _box(Vector3(0.022, 0.006, 0.006)), Vector3(x * 0.82, 0.112, -0.102), frame, Vector3.ONE, 0])
		parts.append(["head", _box(Vector3(0.005, 0.006, 0.1)), Vector3(x * 1.2, 0.113, -0.05), frame, Vector3.ONE, 0])


## A watch on the left wrist, a thin chain at the neck, or small earrings (AVA-007 accessories, D-1200).
func _add_wearables(parts: Array, rest: Dictionary) -> void:
	var gold := Color("c9a34e")
	match accessory:
		"watch":
			var at := Vector3(-0.2, 0.955, -0.004) - (rest["elbow_l"] as Vector3)
			parts.append(["elbow_l", _torus(0.024, 0.031), at, Color("1c1c20"), Vector3(1.0, 0.45, 0.85), 0])
			parts.append(["elbow_l", _box(Vector3(0.012, 0.03, 0.026)), at + Vector3(-0.028, 0, 0), Color("b9bcc4"), Vector3.ONE, 0])
		"chain":
			# just above the collar, resting on the neck (the neck bone sits at the collar line)
			parts.append(["neck", _torus(0.0575, 0.0625), Vector3(0, 0.012, 0.006), gold, Vector3(1.0, 1.0, 1.06), 0])
		"earrings":
			for x in [-0.091, 0.091]:
				parts.append(["head", _sphere(0.0065), Vector3(x, 0.07, -0.004), gold, Vector3.ONE, 0])


static func _cylinder(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 16
	c.rings = 1
	return c


## A headband that hugs the head (D-1306): a flat strip 3 cm wide following the skull's own cross-section at each
## angle (StandInFace.HEAD_C / HEAD_R, head bone frame), 7 mm out for the hair, a little higher at the brow than at
## the back, with rounded edges. (A torus is round, the skull isn't: it floated ~2 cm off the head like a halo.)
static var _band_mesh: ArrayMesh


static func _headband() -> ArrayMesh:
	if _band_mesh != null:
		return _band_mesh
	var c := StandInFace.HEAD_C
	var r := StandInFace.HEAD_R
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_a := 40
	var prof := [[-0.015, 0.0055], [-0.012, 0.0078], [0.0, 0.009], [0.012, 0.0078], [0.015, 0.0055]]   # [height, out]
	var rows := []
	for i in n_a + 1:
		var a := TAU * i / n_a
		var front := 0.5 + 0.5 * cos(a)                       # 1 at the brow (−z, a = 0), 0 at the back (D-1495: was flipped)
		var mid := lerpf(0.152, 0.185, front)                  # D-1495: high on the forehead, clear of the brows
		# D-1502: off the forehead it sits on hair, not skin: further out there (1.45× at the sides and back), so the hair's
		# cards and shell no longer poke through it in dark streaks above the ears.
		var lift := lerpf(1.45, 1.0, smoothstep(0.6, 0.95, front))
		var row := []
		for q: Array in prof:
			var y: float = mid + float(q[0])
			var v := (y - c.y) / r.y
			var f := sqrt(maxf(0.0, 1.0 - v * v))
			var dir := Vector3(sin(a) * r.x * f, 0, -cos(a) * r.z * f)
			var n := Vector3(sin(a) / (r.x * f), 0, -cos(a) / (r.z * f)).normalized()
			# D-1543: the upper half rests on hair all round (the scalp's shell is up to 8 mm thick), so it stands
			# further out than the lower edge on the forehead's skin; level with it, the hair broke through the top
			# edge in a black wave
			var row_lift := lift if float(q[0]) <= 0.0 else maxf(lift, 1.25 + float(q[0]) * 30.0)
			row.append([Vector3(dir.x, y, dir.z + c.z) + n * float(q[1]) * row_lift, (n + Vector3(0, float(q[0]) * 40.0, 0)).normalized()])
		rows.append(row)
	for i in n_a:
		for j in prof.size() - 1:
			var a0: Array = rows[i][j]
			var a1: Array = rows[i][j + 1]
			var b0: Array = rows[i + 1][j]
			var b1: Array = rows[i + 1][j + 1]
			for t: Array in [[a0, b0, b1], [a0, b1, a1]]:
				for vtx: Array in t:
					st.set_normal(vtx[1])
					st.add_vertex(vtx[0])
	st.index()
	_band_mesh = st.commit()
	return _band_mesh


static func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 24
	t.ring_segments = 8
	return t


## Adds one body part's triangles, placed at its bone and fully weighted to it.
func _add_part(st: SurfaceTool, part: Array, bone_pos: Vector3) -> void:
	var arrays: Array = (part[1] as PrimitiveMesh).get_mesh_arrays() if part[1] is PrimitiveMesh else (part[1] as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var scale_by: Vector3 = part[4]
	var at: Vector3 = bone_pos + (part[2] as Vector3)
	var bones := PackedInt32Array([_bone[part[0]], 0, 0, 0])
	var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	var turn: Basis = part[6] if part.size() > 6 else Basis.IDENTITY   # optional turn (glasses' rims face forward)
	var tints: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var shaded := (part[1] as Mesh).has_meta("own_colors") and tints.size() == verts.size()   # a beard's own colours (D-1250)
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if (part[1] as Mesh).has_meta("own_uv") and arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	for i in indices:
		st.set_color(Color(tints[i], (part[3] as Color).a) if shaded else part[3])
		st.set_uv(uvs[i] if uvs.size() == verts.size() else Vector2.ZERO)   # the scalp's strands run along its UVs (D-1260)
		st.set_uv2(Vector2.ZERO)   # no creases (D-1266)
		st.set_normal(turn * (normals[i] / scale_by).normalized())
		st.set_bones(bones)
		st.set_weights(weights)
		st.add_vertex(at + turn * (verts[i] * scale_by))


## The cross-body sling (ClothesLook.sling) on the torso bone, in the accent surface.
func _add_sling(st: SurfaceTool, w: float, tris := []) -> void:
	var bones := PackedInt32Array([_bone.torso, 0, 0, 0])
	var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	for v: Array in (ClothesLook.sling(w) if tris.is_empty() else tris):
		st.set_color(v[2])
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2.ZERO)
		st.set_normal(v[1])
		st.set_bones(bones)
		st.set_weights(weights)
		st.add_vertex(v[0])


## Team colour on the strap (like the visor on the capsule).
func set_accent(c: Color) -> void:
	accent = c
	if _accent_mat:
		_accent_mat.albedo_color = c
		_accent_mat.emission = c


## Render layers (the owner's own body is hidden from the first-person camera).
func set_layers(mask: int) -> void:
	_mesh.layers = mask
	if _face:
		_face.layers = mask
	if _hair:
		_hair.layers = mask
	for m in _person:
		m.layers = mask
	_gun_layers = mask
	_style_gun()


## Hidden beyond `d` metres from the camera (a simpler stand-in takes over there).
func set_far_range(d: float) -> void:
	_mesh.visibility_range_end = d
	_mesh.visibility_range_end_margin = 2.0
	if _face:
		_face.visibility_range_end = minf(d, FACE_RANGE_M)
	if _hair:
		_hair.visibility_range_end = minf(d, HairCards.NEAR_M)
	_gun_far = d
	_style_gun()


func set_shadows(on: bool) -> void:
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m in _person:
		if m.has_meta("casts"):
			m.cast_shadow = _mesh.cast_shadow
	_gun_shadows = on
	_style_gun()


var _gun_layers := 1
var _gun_far := 0.0
var _gun_shadows := true


## The held gun and its attachments follow the body's layers (hidden from your own first-person camera), far
## range and shadow setting.
func _style_gun() -> void:
	var roots: Array[Node] = []
	if _gun:
		roots.append(_gun)
	for mount in _gear_mounts:
		roots.append(mount)
	for mount in _shoe_mounts:
		roots.append(mount)
	var meshes := []
	for r in roots:
		meshes.append_array(r.find_children("*", "MeshInstance3D", true, false))
	for m in meshes:
		var mi := m as MeshInstance3D
		mi.layers = _gun_layers
		if _gun_far > 0.0 and (mi.visibility_range_end == 0.0 or mi.visibility_range_end > _gun_far):
			mi.visibility_range_end = _gun_far
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _gun_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for mount in _shoe_mounts:                     # shoe detail is too small to be worth a shadow
		for m in mount.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func mesh_instance() -> MeshInstance3D:
	return _mesh


## For tests and debugging: current hips height (m) and forward tilt (rad), and whether the gun shows.
func hips_height() -> float:
	return _skel.get_bone_pose_position(_bone.hips).y


func hips_pitch() -> float:
	return _skel.get_bone_pose_rotation(_bone.hips).get_euler().x


func gun_shown() -> bool:
	return _gun_shown


func current_speed() -> float:
	return _speed


## The realistic person or the light shape: the whole body changes over at once (visibility ranges measure every part
## from its own middle, so at the edge you saw half a person). A little slack keeps it from flickering at the line.
func _switch_person() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var d := 0.0 if cam == null else cam.global_position.distance_to(global_position) * cam.fov / 70.0   # zoomed in counts as nearer
	var near := d < MatchPerson.NEAR_M + (1.5 if not _mesh.visible else 0.0)
	var gone := _gun_far > 0.0 and cam != null and cam.global_position.distance_to(global_position) > _gun_far
	if _mesh.visible == near:
		_mesh.visible = not near
	for m in _person:
		if m.visible != (near and not gone):
			m.visible = near and not gone


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	if not _person.is_empty():
		_switch_person()
	var measured := speed
	if walking:
		position += -global_transform.basis.z * speed * delta
	elif driven:
		var p := global_position
		measured = 0.0 if _last_pos == Vector3.INF else Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length() / delta
		_turn.velocity = Vector3.ZERO if _last_pos == Vector3.INF else (p - _last_pos) / delta
		_last_pos = p
	else:
		measured = 0.0
	_speed = lerpf(_speed, minf(measured, 9.0), 1.0 - exp(-10.0 * delta))
	if not animate:
		return
	var upright := driven and pose in [Pose.STAND, Pose.CROUCH] and restraint != "stunned" and not fight in ["down", "ko"]
	_turn.update(delta, global_rotation.y, _speed, upright)
	_phase = fposmod(_phase + _turn.way * _speed * delta / (STRIDE * (1.25 if sprinting else 1.0)), 1.0)
	_idle += delta
	_moves.update(delta, _turn.velocity.y if driven else 0.0, pose, sprinting and _speed > 4.0, emote, _speed)
	_pose(delta)
	_face_tick(delta)


## The feet (D-1264): how each foot is pitched against the ground (+ toes up), turned into an ankle angle against
## the leg above it. Walking, a foot lands on its heel with the toes up, rolls flat and stays flat while the body
## passes over it, pushes off with the heel up, then swings through with the toes lifted clear. Standing, both feet
## stay flat whatever the knees do; lying face down, they point back.
func foot_pitch(phase: float, left: bool) -> float:
	var sn := sin(phase * TAU) * (1.0 if left else -1.0)
	var cs := cos(phase * TAU) * (1.0 if left else -1.0)
	if cs < 0.0:   # stance: from heel strike (leg forward) to toe-off (leg back)
		var u := (1.0 - sn) * 0.5
		return 0.25 * (1.0 - smoothstep(0.0, 0.15, u)) - 0.45 * smoothstep(0.7, 1.0, u)
	var v := (sn + 1.0) * 0.5   # swing: from toe-off back round to the next heel strike
	return lerpf(-0.45, 0.25, smoothstep(0.0, 0.6, v))


## The knee through a step (D-1267), negative = bent. Just after the heel lands the knee gives a little to take the
## weight, then straightens as the body passes over it; it starts to bend before the toes leave the ground, bends
## most early in the swing (more the faster the step) and straightens again to reach for the next heel strike.
## Same timing as foot_pitch: the left heel lands at phase 0.25, its toes leave at 0.75.
func knee_bend(phase: float, left: bool, move: float) -> float:
	var sn := sin(phase * TAU) * (1.0 if left else -1.0)
	var cs := cos(phase * TAU) * (1.0 if left else -1.0)
	var swing := -maxf(0.0, -sin(phase * TAU + (0.0 if left else PI) - 1.257)) * (0.5 + 0.9 * move)
	var load := 0.0
	if cs < 0.0:
		var u := (1.0 - sn) * 0.5   # 0 heel strike … 1 toe-off
		load = -0.2 * sin(PI * clampf(u / 0.4, 0.0, 1.0)) * (0.6 + 0.4 * move)
	return swing + load


func _feet(t: Dictionary) -> void:
	for side in ["l", "r"]:
		var leg: float = float(t.get("hips_x", 0.0)) + float(t["hip_" + side]) + float(t["knee_" + side])
		var pitch := 0.0
		match pose:
			Pose.PRONE, Pose.DOWNED:
				pitch = leg - 0.6        # toes pointing back (kneeling, the tops of the feet on the ground)
			Pose.SWIM:
				pitch = leg - 0.5
			Pose.SIT:
				pitch = leg * 0.3
			_:
				if _speed > 0.25:
					pitch = foot_pitch(_phase, side == "l") * clampf(_speed / 2.0, 0.4, 1.0)
		pitch = lerpf(pitch, leg - 0.35, maxf(_moves.lying(), _moves.air * 0.8))   # off the ground the toes hang
		t["ankle_" + side] = pitch - leg


## Standing still, a person is never frozen (D-1263): they breathe (the chest rises and the shoulders with it, about
## every 4 s), shift their weight from one leg to the other every so often (the free knee bends, the hip drops on
## that side and the shoulders tilt back against it), and their arms hang a little apart and unevenly. Each person
## on their own timing, so a crowd never moves in step. Looks only: the body's position and hitboxes don't move.
func _idle_life(t: Dictionary, arm_aim: bool) -> void:
	var breath := sin((_moves.breath + _life * 3.0) * TAU) * (1.0 + 2.2 * _moves.tired)
	var w := smoothstep(-0.45, 0.45, sin((_idle + _life * 37.0) * 0.5))   # 0: on the right leg … 1: on the left
	t.knee_r = -0.17 * w
	t.knee_l = -0.17 * (1.0 - w)
	t.hip_r = 0.06 * w
	t.hip_l = 0.06 * (1.0 - w)
	t.hips_y -= 0.006
	if not arm_aim:   # holding a gun, the upper body stays steady (the aim and the first-person view don't drift)
		t.torso_x += 0.014 * breath
		t.hips_roll = 0.05 * (w - 0.5)
		t.torso_roll = -0.035 * (w - 0.5)
		t.shoulder_l += 0.02 * breath + 0.02
		t.shoulder_r += 0.02 * breath - 0.01
		t.elbow_l += 0.08
		t.elbow_r += 0.03
		t.arm_out_l -= 0.06
		t.arm_out_r += 0.05


## Moves every joint towards the pose for this moment (smoothly, so stance changes blend).
func _pose(delta: float) -> void:
	var t := {}   # target values
	var s := sin(_phase * TAU)
	var c := cos(_phase * TAU)
	var move := clampf(_speed / 4.0, 0.0, 1.0)   # 0 standing … 1 running
	var arm_aim := armed and pose != Pose.DOWNED and restraint == ""
	t.hips_y = 0.95
	t.hips_x = 0.0
	t.arm_out_l = 0.0                          # arms out to the side (DATE-007); − is outward for the left arm
	t.arm_out_r = 0.0
	t.arm_yaw_l = 0.0                          # arms swung in across the body (holding a gun's fore-end)
	t.arm_yaw_r = 0.0
	t.gun_y = 0.0                              # the gun turned back against a bladed torso
	t["hips_z"] = 0.0                          # in a vehicle (D-1606): hips on the seat, knees apart, wrists turned to the bar
	t["leg_yaw_l"] = 0.0
	t["leg_yaw_r"] = 0.0
	t["roll_l"] = 0.0
	t["roll_r"] = 0.0
	# How closed each hand is (D-1606): loose at the side, fists in a fight, round a wheel, a bar or a gun.
	t["grip_l"] = 0.9 if fight != "" else 0.0
	t["grip_r"] = t.grip_l
	if arm_aim:
		t["grip_r"] = 0.85                    # with the first finger along the frame (see _close_hands)
		t["grip_l"] = 0.6                     # the fore-end is thicker than a grip
	t.torso_roll = 0.0
	t.hips_roll = 0.0
	t.hips_yaw = s * 0.08 * move
	t.torso_x = -0.08 * move
	t.torso_yaw = -s * 0.12 * move
	# The head holds its gaze while the shoulders turn under it (D-1267): it undoes the torso's net turn.
	t.head_yaw = s * 0.04 * move if move > 0.1 else sin(_idle * 0.9) * 0.2
	var swing := lerpf(0.15, 0.6, move) if _speed > 0.25 else 0.0
	var run := smoothstep(0.55, 0.85, move)
	t.hip_l = s * swing + run * 0.3 * maxf(0.0, s)    # running, the knee drives up in front more than the leg
	t.hip_r = -s * swing + run * 0.3 * maxf(0.0, -s)  # reaches back
	t.torso_x -= 0.1 * run                             # and the body leans into it
	t.hips_x -= 0.09 * run                             # D-1344: from the hips down too: a runner leans as a whole
	t.knee_l = knee_bend(_phase, true, move) if _speed > 0.25 else 0.0
	t.knee_r = knee_bend(_phase, false, move) if _speed > 0.25 else 0.0
	t.shoulder_l = -s * swing * 0.7
	t.shoulder_r = s * swing * 0.7
	t.elbow_l = 0.2 + maxf(0.0, -s) * 0.4 * move + run * 1.0   # runners carry their arms bent near a right angle
	t.elbow_r = 0.2 + maxf(0.0, s) * 0.4 * move + run * 1.0
	if _speed > 0.25:
		# Walking, the body vaults over the straight stance leg (highest as the legs pass); running, it is lowest
		# then (the leg takes the landing) and highest in the flight between steps (D-1267).
		t.hips_y += lerpf(absf(c) * 0.035 * (0.5 + move), (1.0 - absf(c)) * 0.05, run)
		# The pelvis dips on the swinging leg's side and the shoulders tilt back against it.
		var walk := clampf(_speed, 0.0, 1.0) * (1.0 - run * 0.6)
		t.hips_roll = -c * 0.07 * walk
		t.torso_roll = c * 0.04 * walk

	match pose:
		Pose.CROUCH:
			t.hips_y = 0.62 + (absf(c) * 0.02 if _speed > 0.25 else 0.0)
			t.torso_x = -0.35
			t.hip_l = 1.05 + s * swing * 0.6
			t.hip_r = 1.05 - s * swing * 0.6
			t.knee_l = -1.75 + maxf(0.0, s) * 0.3
			t.knee_r = -1.75 + maxf(0.0, -s) * 0.3
		Pose.PRONE:
			t.hips_y = 0.16
			t.hips_x = -PI * 0.5 + 0.06        # lying face down, head forward
			t.torso_x = 0.0
			t.hip_l = 0.15 + s * 0.25 * clampf(_speed, 0.0, 1.0)
			t.hip_r = 0.15 - s * 0.25 * clampf(_speed, 0.0, 1.0)
			t.knee_l = -0.25 - maxf(0.0, s) * 0.6 * clampf(_speed, 0.0, 1.0)
			t.knee_r = -0.25 - maxf(0.0, -s) * 0.6 * clampf(_speed, 0.0, 1.0)
			t.head_yaw = 0.0
		Pose.DOWNED:
			# D-1541: knocked down: on the knees with the shins flat on the ground behind, leaning forward on the left
			# hand, the right arm held in against the side; shuffling forward on the knees when moving. (The old pose
			# pitched the hips forward and bent the hips by about as much, so both thighs pointed straight down from a
			# 0.2 m hip height and the legs vanished into the ground.)
			var mv := clampf(_speed, 0.0, 1.0)
			t.hips_y = 0.5
			t.hips_x = -0.45
			t.torso_x = -0.62
			t.hip_l = 0.75 + s * 0.18 * mv          # thighs 0.3 / 0.1 rad forward of straight down
			t.hip_r = 0.55 - s * 0.18 * mv
			t.knee_l = -PI * 0.5 - 0.3 - s * 0.18 * mv   # so the shins lie back along the ground
			t.knee_r = -PI * 0.5 - 0.1 + s * 0.18 * mv
			t.shoulder_l = 1.12 + s * 0.3 * mv       # straight down to the ground under the shoulder
			t.elbow_l = 0.05
			t.arm_out_l = -0.08
			t.shoulder_r = 0.12
			t.elbow_r = 1.65                         # the forearm across the ribs
			t.arm_out_r = -0.12
		Pose.SWIM:                             # breaststroke when moving, treading water when still (SYS-D3)
			var k := sin(_idle * (5.0 if move > 0.1 else 2.6))
			var kc := cos(_idle * (5.0 if move > 0.1 else 2.6))
			t.hips_x = -0.95 * move            # leaning into the stroke
			t.torso_x = -0.1 * move
			t.head_yaw = 0.0
			t.shoulder_l = 1.4 + k * 0.7
			t.shoulder_r = 1.4 + k * 0.7
			t.arm_out_l = -0.35 - maxf(0.0, kc) * 0.5
			t.arm_out_r = 0.35 + maxf(0.0, kc) * 0.5
			t.elbow_l = 0.5 + maxf(0.0, -k) * 0.9
			t.elbow_r = 0.5 + maxf(0.0, -k) * 0.9
			t.hip_l = 0.25 + kc * 0.3
			t.hip_r = 0.25 + kc * 0.3
			t.knee_l = -0.4 - maxf(0.0, k) * 0.9
			t.knee_r = -0.4 - maxf(0.0, k) * 0.9
		Pose.SIT:
			t.hips_y = 0.5                     # on a bench or ledge about 0.48 m high
			t.torso_x = 0.08
			t.hip_l = 1.45
			t.hip_r = 1.45
			t.knee_l = -1.45
			t.knee_r = -1.4
			t.shoulder_l = 0.35
			t.shoulder_r = 0.35
			t.elbow_l = 0.9
			t.elbow_r = 0.9
	if pose == Pose.STAND and _speed < 0.25 and emote == "" and fight == "" and restraint == "":
		_idle_life(t, arm_aim)
	match emote:
		"wave":
			t.shoulder_r = 2.7
			t.elbow_r = 0.5 + sin(_idle * 9.0) * 0.35
		"laugh":
			t.torso_x += 0.12 + sin(_idle * 14.0) * 0.06
			t.shoulder_l = 0.25
			t.shoulder_r = 0.25
			t.elbow_l = 1.6
			t.elbow_r = 1.6
		"shrug":
			t.shoulder_l = 0.35
			t.shoulder_r = 0.35
			t.elbow_l = 1.5
			t.elbow_r = 1.5
		"peace":                               # photo pose (DATE-008): hand up by the face
			t.shoulder_r = 1.25
			t.elbow_r = 2.1
		# Hub and Afterparty emotes (HUB-003): readable from across the market. Arms in: left +, right −.
		"clap":                                # hands meet in front of the chest
			var clap_k := sin(_idle * 16.0) * 0.12
			t.shoulder_l = 1.25
			t.shoulder_r = 1.25
			t.elbow_l = 1.25
			t.elbow_r = 1.25
			t.arm_out_l = 0.28 - clap_k
			t.arm_out_r = -0.28 + clap_k
		"fire":                                # both arms up, pumping
			var f := sin(_idle * 10.0) * 0.18
			t.shoulder_l = 2.75 + f
			t.shoulder_r = 2.75 - f
			t.elbow_l = 0.35
			t.elbow_r = 0.35
		"salute":                              # hand to the brow
			t.shoulder_r = 2.15
			t.elbow_r = 2.45
			t.arm_out_r = 0.25
		"toast":                               # glass raised
			t.shoulder_r = 1.9
			t.elbow_r = 1.35
		"thanks":                              # palms together, a small bow
			t.torso_x += 0.18
			t.shoulder_l = 0.95
			t.shoulder_r = 0.95
			t.elbow_l = 2.0
			t.elbow_r = 2.0
			t.arm_out_l = 0.3
			t.arm_out_r = -0.3
		# Gentle paired emotes (DATE-007, D-1065): only ever shown when both people switched them on.
		"hold_hands":                          # the arm on my partner's side reaches out and a little forward
			if reach_side > 0.0:
				t.arm_out_r = 0.5
				t.shoulder_r = 0.18
				t.elbow_r = 0.1
			else:
				t.arm_out_l = -0.5
				t.shoulder_l = 0.18
				t.elbow_l = 0.1
		"lean":                                # lean towards my partner (sitting side by side)
			t.torso_roll = -0.2 * reach_side
			t.torso_x += 0.05
		"high_five":                           # hand up towards my partner
			if reach_side > 0.0:
				t.shoulder_r = 2.5
				t.arm_out_r = 0.35
				t.elbow_r = 0.25
			else:
				t.shoulder_l = 2.5
				t.arm_out_l = -0.35
				t.elbow_l = 0.25
	if fight != "":
		_fight_pose(t)
	match restraint:                           # DR-058: what everyone must read at a glance
		"hands_up":                            # palms open, beside the head
			t.shoulder_l = 2.55
			t.shoulder_r = 2.55
			t.elbow_l = 0.95
			t.elbow_r = 0.95
			t.arm_out_l = -0.4
			t.arm_out_r = 0.4
		"cuffed":                              # wrists together behind the back, head a little down
			t.shoulder_l = -0.55
			t.shoulder_r = -0.55
			t.elbow_l = 0.75
			t.elbow_r = 0.75
			t.arm_out_l = 0.18
			t.arm_out_r = -0.18
			t.torso_x = 0.12
		"stunned":                             # dropped to the ground, muscles locked, a small twitch
			var tw := sin(_idle * 38.0) * 0.06
			t.hips_y = 0.16
			t.hips_x = -1.45
			t.torso_x = 0.0
			t.shoulder_l = 0.4 + tw
			t.shoulder_r = 0.4 - tw
			t.elbow_l = 1.3
			t.elbow_r = 1.3
			t.hip_l = 0.25
			t.hip_r = 0.45
			t.knee_l = -0.5
			t.knee_r = -0.9
	# AVA-009: an emote overrides the joints it moves; walking off, crouching, aiming or going down stops it.
	if emote != "":
		_emote_t += delta
		var length: float = Emotes.LENGTH.get(emote, 2.0)
		if _speed > 0.6 or pose != Pose.STAND or arm_aim or (length > 0.0 and _emote_t > length):
			emote = ""
		else:
			var e := Emotes.pose(emote, _emote_t)
			for key in e:
				t[key] = e[key]
	_moves.apply(t, arm_aim)
	var glance := 0.0
	if arm_aim:
		# Hands on the gun (D-1210): the right palm on the grip, the left on the fore-end or pump, whatever the gun
		# and the aim. Each arm is solved as shoulder (pitch + swing) and elbow; elbows hang down as people hold guns.
		var lean: float = t.hips_x + t.torso_x
		var gx := clampf(aim_pitch, -1.2, 1.2) - lean   # keep the gun on the aim whatever the body does
		var hold := GunLook.hold(gun_id if gun_id != "" else "kestrel_ar")
		# Side-on stance: the upper body turns (left shoulder forward), the gun and the head turn back to the aim.
		var blade: float = hold.blade
		t.torso_yaw = -blade
		t.head_yaw = blade * 0.85
		t.gun_y = blade
		var rb := Basis.from_euler(Vector3(gx, blade, 0))
		var rest: Vector3 = BONES[BONES.size() - 1][2]
		_reach(t, "r", rest + rb * (hold.grip as Vector3))
		var fore: Vector3 = hold.fore
		if reload_u > 0.0:                      # D-1609: the left hand works the magazine, down to the belt and back
			var step := ViewModel.reload_step(reload_u, gun_id == "breaker")
			var m: Array = GunLook.MAG_AT.get(gun_id, [0.1, -0.12])
			fore = fore.lerp((hold.at as Vector3) + GunLook.P(m[0], m[1]) + (step.off as Vector3), step.hand)
			glance = 0.18 * float(step.hand)     # down at it
		_reach(t, "l", rest + rb * fore)
	if throw_u > 0.0:                           # D-1612: over the shoulder, out ahead, down across the body
		var over := smoothstep(0.0, 0.3, throw_u)
		var away := smoothstep(0.3, 1.0, throw_u)
		var bend: float = t.hips_x + t.torso_x
		t.torso_yaw = lerpf(t.torso_yaw, lerpf(0.3, -0.35, over), 1.0 - away) if not arm_aim else t.torso_yaw
		_reach(t, "l", Basis(Vector3.RIGHT, -bend) * (Vector3(-0.26, 0.82, 0.12).lerp(Vector3(-0.08, 0.72, -0.5), over).lerp(Vector3(0.02, 0.2, -0.35), away)))
		t["grip_l"] = 0.5 - 0.4 * over
	var tend := _first_aid(t) if not arm_aim else 0.0
	# Head keeps looking forward (and follows the aim a little) whatever the body is doing.
	var aim_look := clampf(aim_pitch, -0.8, 0.8) * 0.5 if arm_aim else 0.0
	t.head_x = clampf(aim_look - (t.hips_x + t.torso_x), -0.7, 1.4)
	t.head_x -= tend
	# Cheek on the stock (D-1310): aiming, the head leans over toward the gun and dips to bring the eye down to the
	# sights, the way a shooter's cheek rests on the stock.
	# The neck leans forward along the aim and the head comes back up so the eyes stay level, over the sights.
	t["head_roll"] = 0.24 if arm_aim else 0.0
	t["neck_x"] = -0.45 if arm_aim else 0.0
	t["neck_yaw"] = t.head_yaw if arm_aim else 0.0
	if arm_aim:
		t.head_x += 0.2 - glance
	if _moves.lying() > 0.0:                   # the head rests on the ground
		t.head_x = lerpf(t.head_x, 0.1, _moves.lying())
		t.head_yaw = lerpf(t.head_yaw, 0.35, _moves.lying())
	if _flinch > 0.0:                          # the head snaps back and the torso twists away from the blow
		t.head_x -= 0.55 * _flinch
		t.torso_x -= 0.25 * _flinch
		t.torso_roll += 0.25 * _flinch * _flinch_side
		t.head_yaw += 0.35 * _flinch * _flinch_side
		_flinch = maxf(0.0, _flinch - delta * 5.0)
	_show_gun(arm_aim)
	t.gun_x = clampf(aim_pitch, -1.2, 1.2) - t.hips_x - t.torso_x if arm_aim else 0.0

	if pose == Pose.STAND and emote == "" and fight == "" and restraint == "":
		t.torso_x += _turn.lean.y                  # leaning into a start, back against a stop, into a change of side
		if not arm_aim:
			t.torso_roll += _turn.lean.x
	for side: String in ["l", "r"]:               # stepping round on the spot, the moving foot lifts clear
		var lift := _turn.lift(side)
		t["hip_" + side] += 0.32 * lift
		t["knee_" + side] -= 0.62 * lift
	_feet(t)
	if pose == Pose.SIT and not seating.is_empty():
		_sit_in(t, arm_aim)
	if not climb.is_empty():
		ClimbPose.apply(self, t)
	var k := 1.0 - exp((-14.0 if climb.is_empty() and throw_u <= 0.0 else -28.0) * delta)      # these are over in half a second
	if _cur.is_empty():
		_cur = t.duplicate()
	for key in t:
		_cur[key] = lerpf(_cur.get(key, t[key]), t[key], k)
	_skel.set_bone_pose_position(_bone.hips, Vector3(0, _cur.hips_y, _cur.get("hips_z", 0.0)))
	_skel.set_bone_pose_rotation(_bone.hips, Quaternion.from_euler(Vector3(_cur.hips_x, _cur.hips_yaw + _turn.hips, _cur.get("hips_roll", 0.0))))
	# The chest turns back from the hips about the upright axis, whatever the hips' own tilt: all the way when aiming
	# (the gun stays on the aim), a little less otherwise, and the head makes up the difference.
	var chest := _turn.hips * (1.0 if arm_aim else 0.7)
	var tilt := Quaternion.from_euler(Vector3(_cur.hips_x, 0.0, _cur.get("hips_roll", 0.0)))
	_skel.set_bone_pose_rotation(_bone.torso, tilt.inverse() * Quaternion(Vector3.UP, -chest) * tilt
		* Quaternion.from_euler(Vector3(_cur.torso_x, _cur.torso_yaw, _cur.torso_roll)))
	var ny: float = _cur.get("neck_yaw", 0.0)
	_skel.set_bone_pose_rotation(_bone.neck, Quaternion(Vector3.UP, ny) * Quaternion(Vector3.RIGHT, _cur.get("neck_x", 0.0)) * Quaternion(Vector3.UP, -ny))
	_skel.set_bone_pose_rotation(_bone.head, Quaternion.from_euler(Vector3(_cur.head_x, _cur.head_yaw - (_turn.hips - chest), _cur.get("head_roll", 0.0))))
	for j in LIMB_JOINTS:
		var out: float = _cur.arm_out_l if j == "shoulder_l" else _cur.arm_out_r if j == "shoulder_r" else 0.0
		var yaw: float = _cur.arm_yaw_l if j == "shoulder_l" else _cur.arm_yaw_r if j == "shoulder_r" else _turn.leg("l") + _cur.get("leg_yaw_l", 0.0) if j == "hip_l" else _turn.leg("r") + _cur.get("leg_yaw_r", 0.0) if j == "hip_r" else 0.0
		var q := Quaternion.from_euler(Vector3(_cur[j], yaw, out))
		if j.begins_with("elbow"):
			q *= Quaternion(Vector3.UP, _cur["roll_l" if j == "elbow_l" else "roll_r"])   # the forearm turns about its own length
		_skel.set_bone_pose_rotation(_bone[j], q)
	_close_hands()
	_skel.set_bone_pose_rotation(_bone.gun, Quaternion.from_euler(Vector3(_cur.gun_x, _cur.gun_y, 0)))


const UPPER_ARM := 0.29
const FOREARM := 0.32                     ## elbow to the middle of the palm


## Two-bone reach: puts the palm of arm `side` ("l"/"r") on `target` (torso space). The shoulder swings toward the
## target and pitches; the elbow bends in that plane, below the line (elbows down).
func _reach(t: Dictionary, side: String, target: Vector3) -> void:
	var sh := Vector3(0.2 if side == "r" else -0.2, 0.52, 0.0)
	var d3 := target - sh
	var h := Vector2(d3.x, d3.z).length()
	var swing := atan2(-d3.x, -d3.z)
	var d := clampf(d3.length(), 0.08, UPPER_ARM + FOREARM - 0.004)
	var phi := atan2(h, -d3.y)
	var alpha := acos(clampf((UPPER_ARM * UPPER_ARM + d * d - FOREARM * FOREARM) / (2.0 * UPPER_ARM * d), -1.0, 1.0))
	var beta := acos(clampf((UPPER_ARM * UPPER_ARM + FOREARM * FOREARM - d * d) / (2.0 * UPPER_ARM * FOREARM), -1.0, 1.0))
	t["shoulder_" + side] = phi - alpha
	t["elbow_" + side] = PI - beta
	t["arm_yaw_" + side] = swing
	t["arm_out_" + side] = 0.0


const THIGH := 0.43
const SHIN := 0.39

## Two-bone reach for a leg: the ankle on `target` (hip space, hips level), the knee up and forward.
func _step_to(t: Dictionary, side: String, target: Vector3) -> void:
	var d3 := target - Vector3(0.095 if side == "r" else -0.095, -0.05, 0.0)
	var d := clampf(d3.length(), 0.2, THIGH + SHIN - 0.004)
	var phi := atan2(Vector2(d3.x, d3.z).length(), -d3.y)
	var alpha := acos(clampf((THIGH * THIGH + d * d - SHIN * SHIN) / (2.0 * THIGH * d), -1.0, 1.0))
	var beta := acos(clampf((THIGH * THIGH + SHIN * SHIN - d * d) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	t["hip_" + side] = phi + alpha
	t["knee_" + side] = beta - PI
	t["leg_yaw_" + side] = clampf(atan2(-d3.x, -d3.z), -0.6, 0.6)


## First aid (D-1610). Using a med: the left forearm comes up across the chest and the right hand winds the bandage round
## it (or presses the pen to it), eyes on the work. Getting a teammate up: down on one knee with both hands on them.
## Returns how far the head bows.
func _first_aid(t: Dictionary) -> float:
	if tending and pose in [Pose.STAND, Pose.CROUCH]:
		t.hips_y = 0.52
		t.hips_yaw = 0.0
		t.torso_x = -0.62
		t.torso_yaw = 0.0
		t.hip_l = 1.5
		t.knee_l = -1.5
		t.hip_r = 0.12
		t.knee_r = -1.75
		var push := sin(_idle * 7.0) * 0.03
		_hold(t, "l", Vector3(-0.07, 0.12 + push, -0.42), Vector3(0.7, 0, -0.7), 0.15)
		_hold(t, "r", Vector3(0.07, 0.12 + push, -0.4), Vector3(-0.7, 0, -0.7), 0.15)
		return 0.25
	if care == "" or not pose in [Pose.STAND, Pose.CROUCH]:
		return 0.0
	var up := smoothstep(0.0, 0.1, care_u) - smoothstep(0.92, 1.0, care_u)
	_hold(t, "l", Vector3(0.06, 0.3, -0.3), Vector3(0, 1, 0.2), 0.8)
	var a := care_u * TAU * CareHands.TURNS
	var round := Vector3(0, sin(a), cos(a)) * 0.085 if care != "adrenaline" else Vector3(0, 0.1, 0)
	_hold(t, "r", Vector3(-0.02, 0.29, -0.25) + round, Vector3(-0.3, 0.9, 0), 0.7)
	return 0.4 * up


## Seated in a vehicle (D-1606): the hips on the seat, the back at the seat's angle, feet on the floor or pegs, hands on
## the wheel, the bars or the thighs. Nothing here comes from walking: the seat may move at 100 km/h under a still body.
func _sit_in(t: Dictionary, arm_aim: bool) -> void:
	var hips: Vector3 = seating.hips
	t.hips_y = hips.y
	t["hips_z"] = hips.z
	for key: String in ["hips_x", "hips_yaw", "hips_roll", "torso_roll"]:
		t[key] = 0.0
	for i in 2:
		_step_to(t, "l" if i == 0 else "r", (seating.feet[i] as Vector3) - hips)
	for side: String in ["l", "r"]:
		t["ankle_" + side] = -(float(t["hip_" + side]) + float(t["knee_" + side]))      # soles level
	if arm_aim:                                  # a passenger leaning out to shoot keeps the gun hold
		return
	t.torso_x = float(seating.recline)
	t.torso_yaw = 0.0
	t.head_x = -float(seating.recline) * 0.9
	t.head_yaw = float(seating.get("look", 0.0))
	var into := Basis(Vector3.RIGHT, float(seating.recline)).inverse()
	for i in 2:
		_hold(t, "l" if i == 0 else "r", into * ((seating.hands[i] as Vector3) - hips), into * (seating.bars[i] as Vector3), float(seating.grip))


## Arm `side` takes hold of a bar (torso space): the middle of the closed fist on `at`, the thumb pointing along `bar`.
## With grip 0 the palm rests there instead.
func _hold(t: Dictionary, side: String, at: Vector3, bar: Vector3, grip: float) -> void:
	var inside := Vector3(-0.039 if side == "r" else 0.039, 0.005, 0.0) * grip      # from the palm's middle to the fist's
	var off := Vector3.ZERO
	for i in 3:
		_reach(t, side, at - off)
		var fore := Basis.from_euler(Vector3(t["shoulder_" + side], t["arm_yaw_" + side], 0.0)) * Basis(Vector3.RIGHT, t["elbow_" + side])
		var b := fore.inverse() * bar
		t["roll_" + side] = clampf(atan2(-b.x, -b.z), -1.9, 1.9)
		off = fore * (Basis(Vector3.UP, t["roll_" + side]) * inside)
	t["grip_" + side] = grip


var _hands := Vector2(-1.0, -1.0)            ## the last hand shapes shown (left, right)
var _hands_gun := false

## The realistic body's hands (their "grip_l" and "grip_r" shapes), only when they change.
func _close_hands() -> void:
	var now := Vector2(_cur.grip_l, _cur.grip_r)
	if _person.is_empty() or (now.distance_to(_hands) < 0.01 and _hands_gun == _gun_shown):
		return
	_hands = now
	_hands_gun = _gun_shown
	for m in _person:
		if m.has_meta("hands"):
			m.set_blend_shape_value(m.get_meta("hands").x, now.x)
			m.set_blend_shape_value(m.get_meta("hands").y, 0.0 if _gun_shown else now.y)
			m.set_blend_shape_value(m.get_meta("hands").z, now.y if _gun_shown else 0.0)


## Where arm `side`'s palm is now (torso space), from its joint angles (tests).
func palm(side: String) -> Vector3:
	var sh := Vector3(0.2 if side == "r" else -0.2, 0.52, 0.0)
	var b := Basis.from_euler(Vector3(_cur["shoulder_" + side], _cur["arm_yaw_" + side], _cur["arm_out_" + side]))
	var elbow := sh + b * Vector3(0, -UPPER_ARM, 0)
	var b2 := b * Basis.from_euler(Vector3(_cur["elbow_" + side], 0, 0))
	return elbow + b2 * Vector3(0, -FOREARM, 0)


## A blow lands on this person: `strength` 0..1, `side` +1 from the right, −1 from the left.
func flinch(strength: float, side := 1.0) -> void:
	_flinch = clampf(maxf(_flinch, strength), 0.0, 1.0)
	_flinch_side = signf(side) if side != 0.0 else 1.0


## Hand-to-hand poses (DR-019): a fighter's guard, the jab with the lead (left) hand, the loaded and thrown cross with
## the right, the clinch reach, the covered-up block, the slip back, the stagger, a throw to the floor and a knockout.
## Arms in towards the body: left +, right −.
func _fight_pose(t: Dictionary) -> void:
	var bob := sin(_idle * 6.0) * 0.015
	# The guard is the base for every move: knees soft, chin down, hands by the jaw.
	t.hips_y = 0.9 + bob
	t.torso_x = 0.14
	t.hips_yaw = 0.22                          # bladed stance: left side forward
	t.torso_yaw = -0.12
	if _speed < 0.25:
		t.hip_l = 0.32
		t.hip_r = 0.18
		t.knee_l = -0.5
		t.knee_r = -0.42
	t.shoulder_l = 0.95                        # fists by the jaw, not over the eyes (D-1614)
	t.shoulder_r = 0.78
	t.elbow_l = 2.05
	t.elbow_r = 2.3
	t.arm_out_l = 0.3
	t.arm_out_r = -0.32
	match fight:
		"jab":                                 # loading: lead hand drawn back a touch
			t.elbow_l = 2.3
			t.torso_yaw = -0.18
		"jab_hit":                             # lead arm straight out, shoulder turned in
			t.shoulder_l = 1.58
			t.elbow_l = 0.08
			t.arm_out_l = 0.12
			t.torso_yaw = 0.18
		"heavy_load":                          # rear hand cocked, weight back
			t.torso_yaw = -0.5
			t.hips_yaw = 0.35
			t.shoulder_r = 0.95
			t.elbow_r = 2.1
			t.hips_y = 0.86
		"heavy_hit":                           # the cross: hips and shoulders turn through, rear arm long
			t.torso_yaw = 0.55
			t.hips_yaw = -0.15
			t.shoulder_r = 1.6
			t.elbow_r = 0.12
			t.arm_out_r = -0.05
			t.torso_x = 0.24
			t.knee_r = -0.25
		"grab":                                # level change and both arms reach for the clinch
			t.hips_y = 0.8
			t.torso_x = 0.5
			t.shoulder_l = 1.45
			t.shoulder_r = 1.45
			t.elbow_l = 0.45
			t.elbow_r = 0.45
			t.arm_out_l = 0.15
			t.arm_out_r = -0.15
			t.knee_l = -0.8
			t.knee_r = -0.7
		"block":                               # forearms high in front of the face, chin tucked
			t.shoulder_l = 1.85
			t.shoulder_r = 1.85
			t.elbow_l = 2.45
			t.elbow_r = 2.45
			t.arm_out_l = 0.42
			t.arm_out_r = -0.42
			t.torso_x = 0.26
			t.hips_yaw = 0.05
		"dodge":                               # slip: weight back and to the side
			t.torso_x = -0.22
			t.torso_roll = 0.3
			t.hips_y = 0.84
		"stagger":                             # rocked: hands drop, head back, feet unsure
			t.torso_x = -0.25
			t.shoulder_l = 0.5
			t.shoulder_r = 0.35
			t.elbow_l = 0.9
			t.elbow_r = 1.1
			t.arm_out_l = -0.2
			t.arm_out_r = 0.25
			t.hip_l = 0.1
			t.knee_r = -0.3
		"down":                                # thrown: on one hip, propped on an elbow
			t.hips_y = 0.2
			t.hips_x = -1.15
			t.torso_x = 0.45
			t.hips_yaw = 0.0
			t.torso_yaw = 0.0
			t.hip_l = 1.1
			t.hip_r = 0.8
			t.knee_l = -0.9
			t.knee_r = -0.5
			t.shoulder_l = 0.6
			t.shoulder_r = 0.2
			t.elbow_l = 1.4
			t.elbow_r = 0.4
			t.arm_out_l = -0.3
			t.arm_out_r = 0.3
		"ko":                                  # out cold on the back, arms loose (no injury shown, D-1115)
			t.hips_y = 0.13
			t.hips_x = PI * 0.5 - 0.05
			t.torso_x = 0.0
			t.hips_yaw = 0.0
			t.torso_yaw = 0.15
			t.torso_roll = 0.0
			t.hip_l = 0.05
			t.hip_r = 0.3
			t.knee_l = -0.1
			t.knee_r = -0.6
			t.shoulder_l = 0.3
			t.shoulder_r = 0.6
			t.elbow_l = 0.4
			t.elbow_r = 0.2
			t.arm_out_l = -0.8
			t.arm_out_r = 0.7


const FACE_RANGE_M := 18.0                ## faces aren't readable further away: the face mesh isn't drawn there


## What the face shows now: neutral in combat or when downed (never mocking anyone), else the forced expression,
## else the one that goes with the emote; Low tier keeps only smile and laugh (AC3).
func face_expression() -> String:
	if armed or pose == Pose.DOWNED:
		return ""
	var e := expression if expression != "" else StandInFace.expression_for(emote, _low_tier)
	if _low_tier and e != "" and not StandInFace.LOW_TIER.has(e):
		return "smile" if e == "wink" else ""
	return e


func face_weight(shape: String) -> float:
	return float(_face_w.get(shape, 0.0))


func _face_tick(delta: float) -> void:
	if _face == null and _person.is_empty():
		return
	var want := face_expression()
	var k := 1.0 - exp(-10.0 * delta)
	_blink_in -= delta
	var blink := 0.0
	if _blink_in < 0.0:
		blink = 1.0
		if _blink_in < -0.12:
			_blink_in = 2.5 + fposmod(_idle * 7.31, 2.5)   # every 2.5–5 s, never in step with others
	blink = maxf(blink, _moves.lying())           # asleep, the eyes stay shut
	var live := not live_face.is_empty()
	for sname in StandInFace.SHAPES:
		var target := 1.0 if sname == want else 0.0
		if live:
			target = clampf(float(live_face.get(sname, 0.0)), 0.0, 1.0)
		if sname == "blink":
			target = maxf(blink, target) if want != "wink" or live else 0.0
		var w: float = lerpf(float(_face_w[sname]), target, 1.0 if sname == "blink" else (1.0 - exp(-18.0 * delta) if live else k))
		_face_w[sname] = w
		if _face:
			_face.set_blend_shape_value(StandInFace.SHAPES.find(sname), w)
		for m in _person:
			if m.has_meta("face"):
				m.set_blend_shape_value(StandInFace.SHAPES.find(sname), w)
## AVA-009: starts an emote (unknown ones are ignored). Returns true if it started.
func play_emote(id: String, downed_player_near := false) -> bool:
	if not Emotes.allowed(id, downed_player_near) or pose != Pose.STAND:
		return false
	emote = id
	_emote_t = 0.0
	return true


## The held gun's attachments (slot → id, as `WeaponState.attachments`), shown as real parts.
func set_gun_attachments(slots: Dictionary) -> void:
	gun_attachments = slots.duplicate()
	if _gun:
		_gun.set_attachments(gun_attachments)
		_style_gun()


func set_gun_id(id: String) -> void:
	if id == gun_id and _gun:
		return
	gun_id = id
	if _skel:
		_mount_gun()


## The held gun, built part by part (GunLook), riding the hands' bone. Hidden with the bone when not aiming.
func _mount_gun() -> void:
	if _gun_mount == null:
		_gun_mount = BoneAttachment3D.new()
		_gun_mount.name = "GunMount"
		_gun_mount.bone_name = "gun"
		_skel.add_child(_gun_mount)
		_gun_mount.visible = _gun_shown
	if _gun:
		_gun.queue_free()
	_gun = GunLook.build(gun_id if gun_id != "" else "kestrel_ar")
	_gun.position = GunLook.hold(_gun.weapon_id).at
	_gun_mount.add_child(_gun)
	_gun.set_attachments(gun_attachments)
	_style_gun()
	if gun_color != Color("1a1b1e"):
		_gun.tint(gun_color)


var gear_vest := 0                        ## worn armour levels (D-1216): 0 = none
var gear_helmet := 0
var _gear_mounts: Array[BoneAttachment3D] = []
var _shoe_mounts: Array[BoneAttachment3D] = []


## Worn vest and helmet (looks only; protection is the inventory's). Rebuilt only when a level changes.
func set_gear(vest_level: int, helmet_level: int) -> void:
	if vest_level == gear_vest and helmet_level == gear_helmet:
		return
	gear_vest = vest_level
	gear_helmet = helmet_level
	if _skel:
		_mount_gear()


## Part-built shoes over the lofted ones (D-1223), one on each ankle bone (D-1264), on screens with the realistic look only.
## One mesh per style and colours, shared by both feet and everyone wearing the same.
func _mount_shoes(global_rest: Dictionary) -> void:
	if not Greybox.use_realism():
		return
	var style := shoes if shoes in BodyLoft.SHOE_STYLES else "trainer"
	var upper: Color = {"boot": Color("3b2718"), "loafer": Color("4a2716")}.get(style, Color("0d0d0f"))
	var key := "shoe:%s:%s:%s" % [style, upper.to_html(false), sole.to_html(false)]
	for side in ["l", "r"]:
		var mount := BoneAttachment3D.new()
		mount.name = "Shoe_" + side
		mount.bone_name = "ankle_" + side
		_skel.add_child(mount)
		_shoe_mounts.append(mount)
		var k := PartKit.new(false)
		if not PartKit.cached(key):
			ShoeLook.build(k, style, upper, sole)
		var ankle: Vector3 = global_rest["ankle_" + side]
		for mi in k.commit(mount, "Body", ShoeLook.NEAR_M, key):
			if mi:
				(mi as MeshInstance3D).position = Vector3(0, -ankle.y, 0)


## Clothing details (D-1224): the top's on the torso bone, the trousers' on the hips bone (hidden under a kurta).
func _mount_clothes(global_rest: Dictionary) -> void:
	if not Greybox.use_realism():
		return
	var w: float = {"slim": 0.88, "regular": 1.0, "broad": 1.14}.get(build, 1.0)
	var cut := top_cut if top_cut in BodyLoft.CUTS else "jacket"
	var parts := [["ClothesTop", "torso", "top:%s:%s:%s" % [cut, build, jacket.to_html(false)]]]
	if cut != "kurta":
		parts.append(["ClothesBottom", "hips", "bottom:%s:%s" % [build, trousers.to_html(false)]])
	for spec: Array in parts:
		var mount := BoneAttachment3D.new()
		mount.name = spec[0]
		mount.bone_name = spec[1]
		_skel.add_child(mount)
		_shoe_mounts.append(mount)                    # styled like the shoes: no shadow, the body's layers
		var k := PartKit.new(false)
		var key := "clothes:" + str(spec[2])
		if not PartKit.cached(key):
			if spec[0] == "ClothesTop":
				ClothesLook.top(k, cut, w, jacket)
			else:
				ClothesLook.trousers(k, w, trousers)
		var bone_y: float = (global_rest[spec[1]] as Vector3).y
		for mi in k.commit(mount, "Body", ClothesLook.NEAR_M, key):
			if mi:
				(mi as MeshInstance3D).position = Vector3(0, -bone_y, 0)


## The vest on the torso bone and the helmet on the head bone, each a part-built mesh shared by everyone wearing it.
func _mount_gear() -> void:
	for m in _gear_mounts:
		m.get_parent().remove_child(m)
		m.queue_free()
	_gear_mounts.clear()
	var w: float = {"slim": 0.88, "regular": 1.0, "broad": 1.14}.get(build, 1.0)
	for spec: Array in [["Vest", "torso", gear_vest], ["Helmet", "head", gear_helmet]]:
		var level: int = spec[2]
		if level <= 0:
			continue
		var mount := BoneAttachment3D.new()
		mount.name = str(spec[0]) + "Mount"
		mount.bone_name = spec[1]
		_skel.add_child(mount)
		_gear_mounts.append(mount)
		var k := PartKit.new(Greybox.use_realism() or OS.get_name() != "Android")
		var key := "gear:%s:%d:%s" % [spec[0], level, build if spec[0] == "Vest" else ""]
		if not PartKit.cached(key):
			if spec[0] == "Vest":
				GearLook.vest(k, level, w)
			else:
				GearLook.helmet(k, level)
		k.commit(mount, "Body", 80.0, key)
	if _hair:
		_hair.visible = gear_helmet <= 0          # hair cards would poke through the shell
	_style_gun()


func held_gun() -> GunLook:
	return _gun


func _show_gun(on: bool) -> void:
	if on != _gun_shown or _cur.is_empty():
		_gun_shown = on
		_skel.set_bone_pose_scale(_bone.gun, Vector3.ONE if on else Vector3.ONE * 0.001)
		if _gun_mount:
			_gun_mount.visible = on        # a put-away gun costs no draw calls


static var _nail := _coarse_sphere()


static func _coarse_sphere() -> SphereMesh:   # a fingernail is tiny: 8 × 4 is plenty
	var s := SphereMesh.new()
	s.radial_segments = 8
	s.rings = 4
	return s


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 8
	return s


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b
