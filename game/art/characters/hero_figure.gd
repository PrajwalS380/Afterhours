class_name HeroFigure
extends Node3D
## A realistic person for the title and the lobby (D-1556): body, face, skin, hair and clothes mixed from MakeHuman's
## CC0 data by tools/assets/hero_build.py, posed and brought to life here (breathing, weight shifts, glances, blinks).
## Feet at the origin, facing +z. Only ever a few on screen: matches keep the light StandInHuman.

const DIR := "res://game/art/characters/heroes/"
const SkinShader := preload("res://game/art/shaders/hero_skin.gdshader")

@export var who := "male"
@export var skin_tone := Color.WHITE
@export var suit_tint := Color.WHITE
@export var hair_tint := Color(0.75, 0.7, 0.68)

## The photo skin's own colour in linear light: a player's skin tone is put on as a ratio to it.
const SKIN_BASE := {"male": Vector3(0.301, 0.162, 0.102), "female": Vector3(0.352, 0.165, 0.105)}
const EMOTE_S := {"wave": 2.6, "laugh": 2.8, "salute": 2.4, "sit": 1.0e9}

var skin := -1                        ## the look's skin colour (AvatarRecipe.SKIN index), −1 = the hero's own
var emote := ""
var _emote_t := 0.0
var _was_acting := false
var _mix := 0.0                       ## 0 standing … 1 fully in the emote
var _acting := ""                     ## the emote being blended (stays while it fades out)
var skeleton: Skeleton3D
var _bone := {}
var _rest := {}                       ## bone → rest position in the skeleton
var _pose := {}                       ## bone → rotation about the body's own axes
var _shapes: Array[MeshInstance3D] = []
var _t := 0.0
var _blink_in := 2.0
var _blink := 0.0
var _look := Vector2.ZERO
var _look_to := Vector2.ZERO
var _look_in := 3.0


func _ready() -> void:
	var scene: Node = (load(DIR + who + ".glb") as PackedScene).instantiate()
	add_child(scene)
	skeleton = scene.find_children("*", "Skeleton3D", true, false)[0]
	for i in skeleton.get_bone_count():
		_bone[skeleton.get_bone_name(i)] = i
		_rest[skeleton.get_bone_name(i)] = skeleton.get_bone_global_rest(i).origin
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _material(String(m.name))
		if m.mesh.get_blend_shape_count() > 0:
			_shapes.append(m)
	_stand()
	_t = float(get_instance_id() % 100) * 0.37
	_process(0.0)


## Puts on what the hero can show of a player's look: skin tone and hair colour. The rest of the look (clothes, hats,
## hair style) shows in matches. Call before adding to the tree.
func wear(code: String) -> void:
	if not code.begins_with("v"):
		return
	var r := AvatarRecipe.from_code(code)
	skin = r.skin
	var c: Color = AvatarRecipe.SKIN[r.skin].srgb_to_linear()
	var base: Vector3 = SKIN_BASE.get(who, SKIN_BASE["male"])
	skin_tone = Color(pow(c.r / base.x, 0.7), pow(c.g / base.y, 0.7), pow(c.b / base.z, 0.7)).linear_to_srgb()   # softened: photo skin already has its own light and dark
	if r.hair_color > 0:
		hair_tint = AvatarRecipe.HAIR_COLORS[r.hair_color].lightened(0.25)


func play_emote(id: String) -> bool:
	if not EMOTE_S.has(id):
		return false
	emote = id
	_acting = id
	_emote_t = 0.0
	return true


## The emote's own limb directions (body axes); everything it leaves out stays as it stands.
func _act(id: String) -> void:
	match id:
		"wave":
			_aim("upperarm01_R", "lowerarm01_R", Vector3(-0.85, 0.15, 0.25))
			_aim("lowerarm01_R", "wrist_R", Vector3(-0.15 + 0.4 * sin(_emote_t * 8.0), 1.0, 0.25))
			for f in range(2, 6):
				for j in range(1, 4):
					_pose["finger%d-%d_R" % [f, j]] = Quaternion.IDENTITY
		"salute":
			_aim("upperarm01_R", "lowerarm01_R", Vector3(-0.9, -0.05, 0.35))
			_aim("lowerarm01_R", "wrist_R", Vector3(0.75, 0.85, 0.25))
			for f in range(2, 6):
				for j in range(1, 4):
					_pose["finger%d-%d_R" % [f, j]] = Quaternion.IDENTITY
		"laugh":
			for s: float in [1.0, -1.0]:
				var e := "_L" if s > 0.0 else "_R"
				_aim("upperarm01" + e, "lowerarm01" + e, Vector3(s * 0.5, -0.9, 0.1))
				_aim("lowerarm01" + e, "wrist" + e, Vector3(s * -0.75, -0.35, 0.7))
		"sit":                                         # on the marble, knees up, arms over them
			for s: float in [1.0, -1.0]:
				var e := "_L" if s > 0.0 else "_R"
				_aim("upperleg01" + e, "lowerleg01" + e, Vector3(s * 0.28, 0.62, 1.0))
				_aim("lowerleg01" + e, "foot" + e, Vector3(s * 0.05, -1.0, 0.42))
				_aim("foot" + e, "foot" + e, Vector3.ZERO)
				_aim("upperarm01" + e, "lowerarm01" + e, Vector3(s * 0.3, -0.55, 0.85))
				_aim("lowerarm01" + e, "wrist" + e, Vector3(s * -0.35, -0.1, 1.0))


func _tex(file: String) -> Texture2D:
	return load(DIR + file) as Texture2D


func _material(part: String) -> Material:
	if part.begins_with("body"):
		var s := ShaderMaterial.new()
		s.shader = SkinShader
		s.set_shader_parameter("albedo_tex", _tex(who + "_skin.jpg"))
		s.set_shader_parameter("tone", skin_tone)
		return s
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if part.begins_with("eyes"):
		m.albedo_texture = _tex("eyes.jpg")
		m.roughness = 0.08
		m.metallic_specular = 0.6
	elif part.begins_with("suit") or part.begins_with("shoes"):
		var base := who + ("_suit" if part.begins_with("suit") else "_shoes")
		m.albedo_texture = _tex(base + ".jpg")
		m.roughness = 0.78 if part.begins_with("suit") else 0.28
		if part.begins_with("suit"):
			m.albedo_color = suit_tint
			if ResourceLoader.exists(DIR + base + "_nor.jpg"):
				m.normal_enabled = true
				m.normal_texture = _tex(base + "_nor.jpg")
			var orm := _tex(base + "_orm.jpg")
			m.roughness = 1.0
			m.roughness_texture = orm
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.metallic = 1.0
			m.metallic_texture = orm
			m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
			m.rim_enabled = true          # the soft edge light of wool
			m.rim = 0.25
			m.rim_tint = 0.6
	else:   # hair, brows, lashes: strands on see-through cards
		var file := who + ("_hair.png" if part.begins_with("hair") else ("_brows.png" if part.begins_with("brows") else "_lashes.png"))
		m.albedo_texture = _tex(file)
		m.albedo_color = hair_tint
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if part.begins_with("hair") else BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.62
		m.metallic_specular = 0.35
	return m


## Turns the limb from `bone` to `tip` to point along `dir` (body axes; +x is the person's left).
func _aim(bone: String, tip: String, dir: Vector3) -> void:
	if bone == tip:                    # keep this joint square to the body
		_pose[bone] = Quaternion.IDENTITY
		return
	var from: Vector3 = (_rest[tip] - _rest[bone]).normalized()
	_pose[bone] = Quaternion(from, dir.normalized())


func _stand() -> void:
	_pose.clear()
	for s: float in [1.0, -1.0]:
		var e := "_L" if s > 0.0 else "_R"
		_aim("upperarm01" + e, "lowerarm01" + e, Vector3(s * 0.16, -1.0, -0.06))
		_aim("lowerarm01" + e, "wrist" + e, Vector3(s * 0.1, -1.0, 0.24))
		for f in range(2, 6):          # fingers loosely curled
			for j in range(1, 4):
				_pose["finger%d-%d%s" % [f, j, e]] = Quaternion(Vector3.BACK, -s * (0.16 + 0.05 * f))
	_aim("upperleg01_L", "foot_L", Vector3(0.05, -1.0, 0.05))
	_aim("upperleg01_R", "foot_R", Vector3(-0.03, -1.0, -0.02))


func _process(delta: float) -> void:
	_t += delta
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink_in = randf_range(2.2, 5.5)
		_blink = 1.0
	_blink = move_toward(_blink, 0.0, delta * 7.0)
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = randf_range(2.5, 6.0)
		_look_to = Vector2(randf_range(-0.28, 0.28), randf_range(-0.05, 0.08)) if randf() < 0.6 else Vector2.ZERO
	_look = _look.lerp(_look_to, 1.0 - exp(-delta * 2.2))
	for m in _shapes:
		_shape(m, "blink", maxf(0.14, sin(clampf(_blink, 0.0, 1.0) * PI)))   # relaxed lids, never a stare
		_shape(m, "brow_up", 0.12 + 0.12 * maxf(0.0, sin(_t * 0.23)))
		_shape(m, "smile", 0.38 + 0.08 * sin(_t * 0.31) + (0.9 * _mix if _acting in ["laugh", "wave"] else 0.0))
		_shape(m, "mouth_open", (0.35 + 0.3 * sin(_t * 13.0)) * _mix if _acting == "laugh" else 0.0)
	_emote_t += delta
	if emote != "" and _emote_t > float(EMOTE_S[emote]):
		emote = ""
	_mix = move_toward(_mix, 1.0 if emote != "" else 0.0, delta * 2.8)
	if _mix <= 0.0 and emote == "":
		_acting = ""
	var ease_in := _mix * _mix * (3.0 - 2.0 * _mix)
	if _acting != "" or _was_acting:
		_stand()
		if _acting != "":
			var standing := _pose.duplicate()
			_act(_acting)
			for b: String in _pose:
				_pose[b] = (standing.get(b, Quaternion.IDENTITY) as Quaternion).slerp(_pose[b], ease_in)
		_was_acting = _acting != ""
	var hip: float = (_rest["upperleg01_L"] as Vector3).y
	skeleton.position.y = -(hip - 0.13) * (ease_in if _acting == "sit" else 0.0)
	var breath := sin(_t * 1.5)
	var sway := sin(_t * 0.43)
	var extra := {
		"spine05": Quaternion(Vector3.BACK, 0.012 * sway), "spine02": Quaternion(Vector3.RIGHT, -0.012 * breath),
		"spine01": Quaternion(Vector3.RIGHT, -0.01 * breath),
		"neck02": Quaternion(Vector3.UP, _look.x * 0.4), "head": Quaternion(Vector3.UP, _look.x * 0.6) * Quaternion(Vector3.RIGHT, _look.y + 0.01 * breath),
		"clavicle_L": Quaternion(Vector3.BACK, 0.012 * breath), "clavicle_R": Quaternion(Vector3.BACK, -0.012 * breath),
	}
	for i in skeleton.get_bone_count():           # parents come before children in the file
		var n := skeleton.get_bone_name(i)
		if _pose.has(n) or extra.has(n):
			skeleton.set_bone_pose_rotation(i, _local(n) * (extra.get(n, Quaternion.IDENTITY) as Quaternion))


## `_pose` is written in the body's axes; a bone's own rotation is what is left after its posed parents'.
func _local(n: String) -> Quaternion:
	if not _pose.has(n):
		return Quaternion.IDENTITY
	if n.begins_with("finger"):
		return _pose[n]
	var up := Quaternion.IDENTITY
	var p := skeleton.get_bone_parent(_bone[n])
	while p >= 0:
		var pn := skeleton.get_bone_name(p)
		if _pose.has(pn):
			up = _pose[pn]
			break
		p = skeleton.get_bone_parent(p)
	return up.inverse() * (_pose[n] as Quaternion)


func _shape(m: MeshInstance3D, shape: String, w: float) -> void:
	var i := m.find_blend_shape_by_name(shape)
	if i >= 0:
		m.set_blend_shape_value(i, w)
