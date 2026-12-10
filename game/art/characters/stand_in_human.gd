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

enum Pose { STAND, CROUCH, PRONE, DOWNED, SIT }

const BODY_SHADER := preload("res://game/art/shaders/avatar_body.gdshader")
const FACE_SHADER := preload("res://game/art/shaders/avatar_face.gdshader")
const HEAD_DROP := 0.035       ## the sculpted head sits this much lower on its bone (real 1.78 m proportions)
const STRIDE := 1.5            ## m per full walk cycle (two steps)

## Skeleton: [bone, parent, position relative to the parent at rest]. Feet at the origin.
const BONES := [
	["hips", "", Vector3(0, 0.95, 0)], ["torso", "hips", Vector3.ZERO], ["neck", "torso", Vector3(0, 0.6, 0)],
	["head", "neck", Vector3(0, 0.1, 0)],
	["shoulder_l", "torso", Vector3(-0.2, 0.52, 0)], ["elbow_l", "shoulder_l", Vector3(0, -0.29, 0)],
	["shoulder_r", "torso", Vector3(0.2, 0.52, 0)], ["elbow_r", "shoulder_r", Vector3(0, -0.29, 0)],
	["hip_l", "hips", Vector3(-0.095, -0.05, 0)], ["knee_l", "hip_l", Vector3(0, -0.43, 0)],
	["hip_r", "hips", Vector3(0.095, -0.05, 0)], ["knee_r", "hip_r", Vector3(0, -0.43, 0)],
	["gun", "torso", Vector3(0.1, 0.4, -0.18)],
]
const LIMB_JOINTS := ["hip_l", "hip_r", "knee_l", "knee_r", "shoulder_l", "shoulder_r", "elbow_l", "elbow_r"]

@export var walking := false
@export var speed := 1.35                 ## m/s when walking by itself
@export var jacket := Color("1d2230")
@export var trousers := Color("23252b")
@export var skin := Color("a8785a")
@export var hair := Color("16110e")
@export var accent := Color("ff3d7f")    ## scarf/strap colour (team colour in matches)
@export var hair_style := "short"        ## AvatarRecipe.HAIR_STYLES
@export var facial_hair := "none"        ## AvatarRecipe.FACIAL
@export var build := "regular"           ## slim | regular | broad (looks only: hitboxes never change)
@export var figure := "one"              ## BodySculpt.FIGURES: "one" straighter, "two" waist and hips (looks only)
@export var sculpted := true             ## SYS-W15 realistic body; false = the old capsule stand-in
@export var eye_color := Color("2b1a10")   ## AVA-003
@export var skin_detail := 0              ## AVA-004: bits of AvatarRecipe.SKIN_DETAILS (freckles, moles, scar, age)
@export var top_style := "jacket"         ## AVA-007: AvatarRecipe.TOP_STYLES
@export var bottom_style := "jeans"       ## AVA-007 slots (looks only): AvatarRecipe.BOTTOM_STYLES,
@export var shoe_style := "sneaker"       ## SHOE_STYLES, OUTERS with OUTER_COLORS, GLASSES ("" = none),
@export var outer := "none"               ## ACCESSORIES ("" = none); headwear below
@export var outer_color := Color("2b2f3a")
@export var glasses := ""
@export var accessory := ""
@export var height_scale := 1.0           ## AVA-006: the whole person scaled (looks only), clamped to 0.9 … 1.1
var face := {}                            ## AVA-003: slider → −1 … 1 (AvatarRecipe.face_value); {} = default face
@export var mask_style := ""             ## AVA-013: AvatarRecipe.MASKS, or "" = face shown
@export var headwear := ""               ## "", "cap" or "glasses" (store previews, ECO-005; looks only)
@export var gun_color := Color("1a1b1e")  ## weapon finish (store previews)

var driven := false
var emote := ""                           ## AVA-009 emotes, plus "wave", "laugh", "shrug", "peace" (DATE-002/008, Afterparty); "" = none
var _emote_t := 0.0
var pose: Pose = Pose.STAND
var armed := false
var aim_pitch := 0.0
var expression := ""                      ## AVA-012: force a face ("smile", "laugh", "surprise", "sad", "wink"); "" = from the emote
var reach_side := 1.0                     ## where my partner is for paired emotes (DATE-007): 1 = my right, −1 = left
var sprinting := false
## SYS-W15 AC5: what the body is doing beyond its stance — "" (on its feet), "air" (jumping or falling), "slide",
## "ladder" or "mantle" (climbing over something). Set by PlayerBody from its movement state; looks only.
var motion := ""
var _climb_phase := 0.0
var _last_y := INF
var restraint := ""                       ## DR-058: "hands_up", "cuffed", "stunned"; "" = free
var fight := ""                           ## DR-019 fists: "guard", "jab", "jab_hit", "heavy_load", "heavy_hit", "grab", "block",
										##   "dodge", "stagger", "down", "ko"; "" = not fighting
var animate := true                       ## false = frozen (far away, not worth animating)

var _phase := 0.0
var _idle := 0.0
var _speed := 0.0
var _last_pos := Vector3.INF
var _skel: Skeleton3D
var _mesh: MeshInstance3D
var _bone := {}                           ## bone name → index
var _cur := {}                            ## current value of every animated channel
var _gun_shown := false
var _accent_mat: StandardMaterial3D
var _far: MeshInstance3D                  ## AVA-011: the lighter version drawn beyond LOD_M (sculpted people)
var _face: MeshInstance3D                 ## AVA-012: eyes, lids, brows and mouth with blend shapes
var _face_w := {}                         ## blend shape → current weight
var _blink_in := 3.0
var _low_tier := false
var _flinch := 0.0                       ## a hit's jolt (DR-019 realism: procedural reaction on the hit bone), decays fast
var _flinch_side := 1.0


## Builds the whole person as ONE skinned mesh on a small skeleton: 2 draw calls (body + glowing strap)
## instead of one per body part — matters on phones when several people are close.
func _ready() -> void:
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
	_skel.scale = Vector3.ONE * clampf(height_scale, 0.9, 1.1)

	var shoe := Color("0d0d0f")
	var gun := gun_color
	# [bone, mesh, offset from the bone, colour, scale, surface (0 body, 1 strap)]
	var w: float = {"slim": 0.88, "regular": 1.0, "broad": 1.14}.get(build, 1.0)   # body width (AVA-006 visuals)
	var wide := Vector3(w, 1.0, w)
	# [bone, mesh, offset from the bone, colour, scale, surface (0 body, 1 strap)]
	var parts := [
		["gun", _box(Vector3(0.06, 0.11, 0.72)), Vector3(0, 0, -0.28), gun, Vector3.ONE, 0, BodySculpt.MAT_HARD],
		["gun", _box(Vector3(0.05, 0.16, 0.06)), Vector3(0, -0.11, -0.12), gun, Vector3.ONE, 0, BodySculpt.MAT_HARD],
	]
	if not sculpted:
		parts.append_array([
		["torso", _capsule(0.17, 0.62), Vector3(0, 0.3, 0), jacket, Vector3(1.0, 1.0, 0.62) * wide, 0],
		["hips", _capsule(0.16, 0.34), Vector3.ZERO, trousers, Vector3(1.05, 1.0, 0.7) * wide, 0],
		["torso", _box(Vector3(0.05, 0.42, 0.02)), Vector3(0.07, 0.36, -0.105 * w), Color.WHITE, Vector3.ONE, 1],
		["neck", _capsule(0.05, 0.14), Vector3(0, 0.04, 0), skin, Vector3.ONE, 0],
		["head", _sphere(0.105), Vector3(0, 0.1, -0.005), skin, Vector3(0.88, 1.08, 1.0), 0],
		])
		_add_hair(parts)
	_add_mask(parts)
	if not sculpted:
		_add_headwear(parts)   # the sculpt builds its own (AVA-007)
	for s in ["l", "r"]:
		if sculpted:
			break
		parts.append(["shoulder_" + s, _capsule(0.055, 0.32), Vector3(0, -0.15, 0), jacket, wide, 0])
		parts.append(["elbow_" + s, _capsule(0.045, 0.28), Vector3(0, -0.13, 0), jacket, wide, 0])
		parts.append(["elbow_" + s, _sphere(0.045), Vector3(0, -0.29, 0), skin, Vector3(0.8, 1.1, 0.6), 0])
		parts.append(["hip_" + s, _capsule(0.075, 0.46), Vector3(0, -0.21, 0), trousers, wide, 0])
		parts.append(["knee_" + s, _capsule(0.06, 0.44), Vector3(0, -0.2, 0), trousers, wide, 0])
		parts.append(["knee_" + s, _box(Vector3(0.1, 0.08, 0.26)), Vector3(0, -0.43, -0.04), shoe, Vector3.ONE, 0])

	var key := var_to_str([sculpted, figure, build, skin, jacket, trousers, hair, hair_style, facial_hair, mask_style,
		headwear, gun_color, face, top_style, skin_detail, bottom_style, shoe_style, outer, outer_color, glasses,
		accessory])
	var mesh := _cached_mesh(key, parts, global_rest, 0)
	_accent_mat = StandardMaterial3D.new()
	_accent_mat.albedo_color = accent
	_accent_mat.roughness = 0.5
	_accent_mat.emission_enabled = true
	_accent_mat.emission = accent
	_accent_mat.emission_energy_multiplier = 0.6
	_mesh = MeshInstance3D.new()
	_mesh.mesh = mesh
	_mesh.set_surface_override_material(0, _body_material())
	_mesh.set_surface_override_material(1, _accent_mat)
	_skel.add_child(_mesh)
	_mesh.skeleton = NodePath("..")
	_mesh.skin = _skel.create_skin_from_rest_transforms()
	_mesh.extra_cull_margin = 1.0   # poses (prone, aiming) reach outside the rest-pose bounds
	if sculpted:
		# AVA-011: past LOD_M the same person is drawn from a lighter mesh (same skeleton, skin and materials).
		_far = MeshInstance3D.new()
		_far.name = "Far"
		_far.mesh = _cached_mesh(key, parts, global_rest, 1)
		_far.set_surface_override_material(0, _body_material())
		_far.set_surface_override_material(1, _accent_mat)
		_skel.add_child(_far)
		_far.skeleton = NodePath("..")
		_far.skin = _mesh.skin
		_far.extra_cull_margin = 1.0
		_far.visibility_range_begin = lod_distance()
		_far.visibility_range_begin_margin = 1.0
		_mesh.visibility_range_end = lod_distance()
		_mesh.visibility_range_end_margin = 1.0
	_show_gun(false)
	_low_tier = Graphics.tier == Graphics.Tier.LOW
	_face = MeshInstance3D.new()
	_face.name = "Face"
	var face_key := var_to_str([sculpted, skin, hair, face, eye_color])
	if not _face_cache.has(face_key):
		if _face_cache.size() > 64:
			_face_cache.clear()
		_face_cache[face_key] = StandInFace.build(global_rest.head - Vector3(0, HEAD_DROP if sculpted else 0.0, 0),
			_bone.head, skin, hair, face, eye_color)
	_face.mesh = _face_cache[face_key]
	if sculpted:
		_face.set_surface_override_material(0, _body_material(true))   # lids and lips shaded like the skin round them
	_skel.add_child(_face)
	_face.skeleton = NodePath("..")
	_face.skin = _mesh.skin
	_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_face.extra_cull_margin = 1.0
	_face.visibility_range_end = FACE_RANGE_M
	for sname in StandInFace.SHAPES:
		_face_w[sname] = 0.0


## Built meshes by look: people who look the same share one mesh (bots, crowds, a re-opened lobby), so building
## people is cheap after the first of each look. The materials stay per person (team colours).
static var _mesh_cache := {}
static var _face_cache := {}
static var _body_mats := {}


## AVA-011: where the far version takes over (nearer on the Low tier).
static func lod_distance() -> float:
	return LOD_M_LOW if Graphics.tier == Graphics.Tier.LOW else LOD_M


func _cached_mesh(key: String, parts: Array, global_rest: Dictionary, lod: int) -> ArrayMesh:
	var k := key + "|lod%d" % lod
	var mesh: ArrayMesh = _mesh_cache.get(k)
	if mesh == null:
		mesh = _build_mesh(parts, global_rest, lod)
		if _mesh_cache.size() > 128:
			_mesh_cache.clear()
		_mesh_cache[k] = mesh
	return mesh


func _build_mesh(parts: Array, global_rest: Dictionary, lod := 0) -> ArrayMesh:
	var sculpt: BodySculpt = null
	if sculpted:
		sculpt = BodySculpt.new()
		sculpt.lod = lod
		sculpt.bone = _bone
		sculpt.rest = global_rest
		sculpt.figure = figure if BodySculpt.FIGURES.has(figure) else "one"
		sculpt.width = {"slim": 0.9, "regular": 1.0, "broad": 1.12}.get(build, 1.0)
		sculpt.skin = skin
		sculpt.top = jacket
		sculpt.bottom = trousers
		sculpt.hair = hair
		sculpt.hair_style = hair_style
		sculpt.facial_hair = facial_hair
		sculpt.hood = mask_style != "" or headwear in ["cap", "beanie"]
		sculpt.headwear = headwear if headwear in ["cap", "beanie"] else ""
		sculpt.hat_color = outer_color   # part of the look (the cached mesh), not the team colour
		# Store previews still say headwear "glasses" (ECO-005): round frames.
		sculpt.glasses = glasses if glasses != "" else ("round" if headwear == "glasses" else "")
		sculpt.accessory = accessory
		sculpt.face = face
		sculpt.style = top_style if AvatarRecipe.TOP_STYLES.has(top_style) else "jacket"
		sculpt.bottom_style = bottom_style if AvatarRecipe.BOTTOM_STYLES.has(bottom_style) else "jeans"
		sculpt.shoe_style = shoe_style if AvatarRecipe.SHOE_STYLES.has(shoe_style) else "sneaker"
		sculpt.outer = outer if AvatarRecipe.OUTERS.has(outer) else "none"
		sculpt.outer_color = outer_color
	var mesh := ArrayMesh.new()
	for surface in 2:
		var out := BodySculpt.Out.new()
		out.detail = float(skin_detail)
		if sculpt:
			sculpt.out = out
			if surface == 0:
				sculpt.build_all()
			else:
				sculpt.sash()
		for part in parts:
			if part[5] == surface:
				_add_part(out, part, global_rest[part[0]])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out.arrays())
	return mesh


## One body material per tier (Low skips the fine detail); `face` is the face features' variant.
static func _body_material(face := false) -> ShaderMaterial:
	var key := [Graphics.tier == Graphics.Tier.LOW, face]
	if not _body_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = FACE_SHADER if face else BODY_SHADER
		m.set_shader_parameter("detail", 0.0 if key[0] else 1.0)
		_body_mats[key] = m
	return _body_mats[key]


## Hair style and facial hair (AVA-005 basics) as simple shapes on the head bone.
func _add_hair(parts: Array) -> void:
	# The simple shapes only know the first styles; newer ones use the closest of them.
	var hs: String = {"side_part": "short", "pixie": "short", "undercut": "buzz", "mohawk": "buzz", "afro": "curly",
		"bob": "long", "wavy": "long", "ponytail": "bun", "braid": "bun"}.get(hair_style, hair_style)
	var fh: String = {"full_beard": "beard", "goatee": "beard", "chin_strap": "stubble"}.get(facial_hair, facial_hair)
	match hs:
		"short": parts.append(["head", _sphere(0.108), Vector3(0, 0.15, 0.02), hair, Vector3(0.92, 0.75, 1.0), 0])
		"buzz": parts.append(["head", _sphere(0.107), Vector3(0, 0.135, 0.015), hair, Vector3(0.9, 0.62, 0.96), 0])
		"long":
			parts.append(["head", _sphere(0.11), Vector3(0, 0.15, 0.02), hair, Vector3(0.94, 0.78, 1.02), 0])
			parts.append(["head", _box(Vector3(0.19, 0.28, 0.06)), Vector3(0, -0.01, 0.085), hair, Vector3.ONE, 0])
		"bun":
			parts.append(["head", _sphere(0.108), Vector3(0, 0.15, 0.02), hair, Vector3(0.92, 0.75, 1.0), 0])
			parts.append(["head", _sphere(0.05), Vector3(0, 0.215, 0.09), hair, Vector3.ONE, 0])
		"curly": parts.append(["head", _sphere(0.125), Vector3(0, 0.155, 0.02), hair, Vector3(1.0, 0.85, 1.05), 0])
		_: pass   # bald
	match fh:
		"stubble": parts.append(["head", _sphere(0.085), Vector3(0, 0.035, -0.045), skin.lerp(hair, 0.4), Vector3(1.0, 0.62, 0.78), 0])
		"beard": parts.append(["head", _sphere(0.088), Vector3(0, 0.03, -0.05), hair, Vector3(1.0, 0.75, 0.82), 0])
		"moustache": parts.append(["head", _box(Vector3(0.07, 0.016, 0.02)), Vector3(0, 0.06, -0.108), hair, Vector3.ONE, 0])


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
## Cap or glasses (cosmetic accessories, ECO-005 previews) on the head bone.
func _add_headwear(parts: Array) -> void:
	match headwear:
		"cap":
			parts.append(["head", _sphere(0.115), Vector3(0, 0.17, 0.015), accent.darkened(0.3), Vector3(0.95, 0.6, 1.0), 0])
			parts.append(["head", _box(Vector3(0.17, 0.015, 0.1)), Vector3(0, 0.15, -0.12), accent.darkened(0.45), Vector3.ONE, 0])
		"glasses":
			var frame := Color("1a1a1e")
			for x in [-0.04, 0.04]:
				parts.append(["head", _box(Vector3(0.055, 0.04, 0.012)), Vector3(x, 0.11, -0.1), frame, Vector3.ONE, 0])
			parts.append(["head", _box(Vector3(0.2, 0.012, 0.012)), Vector3(0, 0.12, -0.095), frame, Vector3.ONE, 0])


## Adds one body part's triangles, placed at its bone and fully weighted to it.
func _add_part(out: BodySculpt.Out, part: Array, bone_pos: Vector3) -> void:
	var at: Vector3 = bone_pos + (part[2] as Vector3)
	if sculpted and part[0] == "head":
		at.y -= HEAD_DROP
	var mat: float = part[6] if part.size() > 6 else (BodySculpt.MAT_HAIR if part[3] == hair else BodySculpt.MAT_CLOTH)
	if part[3] == skin:
		mat = BodySculpt.MAT_SKIN
	var weights := [PackedInt32Array([_bone[part[0]], 0, 0, 0]), PackedFloat32Array([1.0, 0.0, 0.0, 0.0])]
	out.primitive((part[1] as PrimitiveMesh).get_mesh_arrays(), at, part[4], part[3], mat, weights)


## Team colour on the strap (like the visor on the capsule).
func set_accent(c: Color) -> void:
	accent = c
	if _accent_mat:
		_accent_mat.albedo_color = c
		_accent_mat.emission = c


## Render layers (the owner's own body is hidden from the first-person camera).
func set_layers(mask: int) -> void:
	_mesh.layers = mask
	if _far:
		_far.layers = mask
	if _face:
		_face.layers = mask


## Hidden beyond `d` metres from the camera (a simpler stand-in takes over there).
func set_far_range(d: float) -> void:
	_mesh.visibility_range_end = minf(d, lod_distance()) if _far else d
	if _far:
		_far.visibility_range_end = d
		_far.visibility_range_end_margin = 2.0
	else:
		_mesh.visibility_range_end_margin = 2.0
	if _face:
		_face.visibility_range_end = minf(d, FACE_RANGE_M)


func set_shadows(on: bool) -> void:
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _far:
		_far.cast_shadow = _mesh.cast_shadow


func mesh_instance() -> MeshInstance3D:
	return _mesh


## AVA-011: the far version (null for the old capsule stand-in).
func far_instance() -> MeshInstance3D:
	return _far


## For tests and debugging: current hips height (m) and forward tilt (rad), and whether the gun shows.
func hips_height() -> float:
	return _skel.get_bone_pose_position(_bone.hips).y


func hips_pitch() -> float:
	return _skel.get_bone_pose_rotation(_bone.hips).get_euler().x


func gun_shown() -> bool:
	return _gun_shown


func current_speed() -> float:
	return _speed


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var measured := speed
	if walking:
		position += -global_transform.basis.z * speed * delta
	elif driven:
		var p := global_position
		measured = 0.0 if _last_pos == Vector3.INF else Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length() / delta
		_last_pos = p
	else:
		measured = 0.0
	_speed = lerpf(_speed, minf(measured, 9.0), 1.0 - exp(-10.0 * delta))
	if not animate:
		return
	_phase = fposmod(_phase + _speed * delta / (STRIDE * (1.25 if sprinting else 1.0)), 1.0)
	_idle += delta
	_pose(delta)
	_face_tick(delta)


## SYS-W15 AC5: jumping or falling, sliding, climbing a ladder, climbing over — on top of the stance pose.
func _motion_pose(t: Dictionary, _delta: float) -> void:
	var y := global_position.y if is_inside_tree() else 0.0
	var dy := 0.0 if _last_y == INF else absf(y - _last_y)
	_last_y = y
	match motion:
		"air":                                 # knees drawn up, arms out for balance
			t.hip_l = 0.6
			t.hip_r = 0.3
			t.knee_l = -1.05
			t.knee_r = -0.55
			t.shoulder_l = 0.55
			t.shoulder_r = 0.45
			t.elbow_l = 0.45
			t.elbow_r = 0.45
			t.arm_out_l = -0.35
			t.arm_out_r = 0.35
			t.torso_x = 0.1
		"slide":                               # low, leaning back, lead leg out, a hand trailing on the ground
			t.hips_y = 0.42
			t.hips_x = 0.42
			t.torso_x = 0.28
			t.hip_l = 1.35
			t.knee_l = -0.15
			t.hip_r = 0.75
			t.knee_r = -1.7
			t.shoulder_l = 0.6
			t.elbow_l = 0.8
			t.shoulder_r = -0.45
			t.elbow_r = 0.2
			t.arm_out_r = 0.25
		"ladder":                              # hand over hand, knees stepping up, one cycle per 0.6 m climbed
			_climb_phase = fposmod(_climb_phase + dy / 0.6, 1.0)
			var k := sin(_climb_phase * TAU)
			t.shoulder_l = 2.45 + 0.35 * k
			t.shoulder_r = 2.45 - 0.35 * k
			t.elbow_l = 0.65 - 0.3 * k
			t.elbow_r = 0.65 + 0.3 * k
			t.hip_l = 0.55 + 0.45 * k
			t.hip_r = 0.55 - 0.45 * k
			t.knee_l = -(0.9 + 0.6 * k)
			t.knee_r = -(0.9 - 0.6 * k)
			t.torso_x = 0.1
			t.head_yaw = 0.0
		"mantle":                              # hands pushing down on the ledge, one leg up and over
			t.torso_x = 0.45
			t.shoulder_l = 1.5
			t.shoulder_r = 1.5
			t.elbow_l = 0.9
			t.elbow_r = 0.9
			t.hip_l = 1.35
			t.knee_l = -1.6
			t.hip_r = 0.15
			t.knee_r = -0.35


## Moves every joint towards the pose for this moment (smoothly, so stance changes blend).
func _pose(delta: float) -> void:
	var t := {}   # target values
	var s := sin(_phase * TAU)
	var c := cos(_phase * TAU)
	var move := clampf(_speed / 4.0, 0.0, 1.0)   # 0 standing … 1 running
	var arm_aim := armed and pose != Pose.DOWNED and restraint == "" and not motion in ["ladder", "mantle", "slide"]
	t.hips_y = 0.95
	t.hips_x = 0.0
	t.arm_out_l = 0.0                          # arms out to the side (DATE-007); − is outward for the left arm
	t.arm_out_r = 0.0
	t.torso_roll = 0.0
	t.hips_yaw = s * 0.08 * move
	t.torso_x = -0.08 * move
	t.torso_yaw = -s * 0.12 * move
	t.head_yaw = 0.0 if move > 0.1 else sin(_idle * 0.9) * 0.2
	var swing := lerpf(0.15, 0.6, move) if _speed > 0.25 else 0.0
	t.hip_l = s * swing
	t.hip_r = -s * swing
	t.knee_l = -maxf(0.0, -sin(_phase * TAU + 0.6)) * (0.4 + 0.9 * move) if _speed > 0.25 else 0.0
	t.knee_r = -maxf(0.0, sin(_phase * TAU + 0.6)) * (0.4 + 0.9 * move) if _speed > 0.25 else 0.0
	t.shoulder_l = -s * swing * 0.7
	t.shoulder_r = s * swing * 0.7
	t.elbow_l = 0.2 + maxf(0.0, -s) * 0.4 * move
	t.elbow_r = 0.2 + maxf(0.0, s) * 0.4 * move
	if _speed > 0.25:
		t.hips_y += absf(c) * 0.035 * (0.5 + move)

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
			t.hips_y = 0.2
			t.hips_x = -1.1                    # half lying, propped up
			t.torso_x = 0.5
			t.hip_l = 1.2 + s * 0.2
			t.hip_r = 1.0 - s * 0.2
			t.knee_l = -0.6
			t.knee_r = -0.9
			t.shoulder_l = 0.7
			t.shoulder_r = 0.4 + s * 0.3
			t.elbow_l = 1.2
			t.elbow_r = 0.6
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
	_motion_pose(t, delta)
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
	if arm_aim:
		var lean: float = t.hips_x + t.torso_x
		var up := clampf(aim_pitch, -1.2, 1.2) - lean   # keep the gun on the aim whatever the body does
		t.shoulder_r = 1.15 + up * 0.85
		t.elbow_r = 0.55
		t.shoulder_l = 1.35 + up * 0.85
		t.elbow_l = 0.35
	# Head keeps looking forward (and follows the aim a little) whatever the body is doing.
	var aim_look := clampf(aim_pitch, -0.8, 0.8) * 0.5 if arm_aim else 0.0
	t.head_x = clampf(aim_look - (t.hips_x + t.torso_x), -0.7, 1.4)
	if _flinch > 0.0:                          # the head snaps back and the torso twists away from the blow
		t.head_x -= 0.55 * _flinch
		t.torso_x -= 0.25 * _flinch
		t.torso_roll += 0.25 * _flinch * _flinch_side
		t.head_yaw += 0.35 * _flinch * _flinch_side
		_flinch = maxf(0.0, _flinch - delta * 5.0)
	_show_gun(arm_aim)
	t.gun_x = clampf(aim_pitch, -1.2, 1.2) - t.hips_x - t.torso_x if arm_aim else 0.0

	var k := 1.0 - exp(-14.0 * delta)
	if _cur.is_empty():
		_cur = t.duplicate()
	for key in t:
		_cur[key] = lerpf(_cur.get(key, t[key]), t[key], k)
	_skel.set_bone_pose_position(_bone.hips, Vector3(0, _cur.hips_y, 0))
	_skel.set_bone_pose_rotation(_bone.hips, Quaternion.from_euler(Vector3(_cur.hips_x, _cur.hips_yaw, 0)))
	_skel.set_bone_pose_rotation(_bone.torso, Quaternion.from_euler(Vector3(_cur.torso_x, _cur.torso_yaw, _cur.torso_roll)))
	_skel.set_bone_pose_rotation(_bone.head, Quaternion.from_euler(Vector3(_cur.head_x, _cur.head_yaw, 0)))
	for j in LIMB_JOINTS:
		var out: float = _cur.arm_out_l if j == "shoulder_l" else _cur.arm_out_r if j == "shoulder_r" else 0.0
		_skel.set_bone_pose_rotation(_bone[j], Quaternion.from_euler(Vector3(_cur[j], 0, out)))
	_skel.set_bone_pose_rotation(_bone.gun, Quaternion.from_euler(Vector3(_cur.gun_x, 0, 0)))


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
	t.shoulder_l = 1.25
	t.shoulder_r = 1.05
	t.elbow_l = 2.05
	t.elbow_r = 2.25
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


const LOD_M := 12.0                       ## AVA-011: beyond this the lighter far mesh is drawn
const LOD_M_LOW := 8.0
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
	if _face == null:
		return
	var want := face_expression()
	var k := 1.0 - exp(-10.0 * delta)
	_blink_in -= delta
	var blink := 0.0
	if _blink_in < 0.0:
		blink = 1.0
		if _blink_in < -0.12:
			_blink_in = 2.5 + fposmod(_idle * 7.31, 2.5)   # every 2.5–5 s, never in step with others
	for sname in StandInFace.SHAPES:
		var target := 1.0 if sname == want else 0.0
		if sname == "blink":
			target = blink if want != "wink" else 0.0
		var w: float = lerpf(float(_face_w[sname]), target, 1.0 if sname == "blink" else k)
		_face_w[sname] = w
		_face.set_blend_shape_value(StandInFace.SHAPES.find(sname), w)
## AVA-009: starts an emote (unknown ones are ignored). Returns true if it started.
func play_emote(id: String, downed_player_near := false) -> bool:
	if not Emotes.allowed(id, downed_player_near) or pose != Pose.STAND:
		return false
	emote = id
	_emote_t = 0.0
	return true


func _show_gun(on: bool) -> void:
	if on != _gun_shown or _cur.is_empty():
		_gun_shown = on
		_skel.set_bone_pose_scale(_bone.gun, Vector3.ONE if on else Vector3.ONE * 0.001)


func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	c.radial_segments = 12
	c.rings = 4
	return c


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
