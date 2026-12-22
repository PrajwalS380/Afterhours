class_name MatchPerson
extends RefCounted
## The realistic people of matches (L-517): bodies, faces, hair and clothes from MakeHuman's CC0 data, fitted to
## StandInHuman's skeleton by tools/assets/match_people_build.py, in the player's own colours. StandInHuman keeps doing
## all the moving; this only gives it a real body up close. Not on the Low tier and not without a screen.

const DIR := "res://game/art/characters/people/"
const HEROES := "res://game/art/characters/heroes/"
const NEAR_M := 18.0            ## further away the light shape takes over (a person is ~40 pixels tall there)
const EYES_M := 9.0
const MASK_SHIFT := Vector3(0, -0.015, -0.035)
const FACE_SHIFT := Vector3(0, -0.02, -0.022)       ## from the light shape's eyes to this face's
const SkinShader := preload("res://game/art/shaders/person_skin.gdshader")
const ClothShader := preload("res://game/art/shaders/person_cloth.gdshader")
const HAIR := {"short": "short", "buzz": "", "bald": "", "long": "long", "bun": "bun", "curly": "curly", "side_part": "side_part",
	"wavy": "wavy", "ponytail": "ponytail", "undercut": "undercut", "braid": "braid"}

const SHOE_TINT := {"trainer": Color(0.42, 0.42, 0.45), "boot": Color(0.62, 0.55, 0.5), "loafer": Color.WHITE}

static var force := false       ## tests: build it without a screen
static var _meshes := {}        ## body → {part name → Mesh}
static var _skins := {}
static var _mats := {}
static var _slings := {}

const ROWS := 20
const ROW_M := 0.033
const COLS := 32


static func usable() -> bool:
	return force or (DisplayServer.get_name() != "headless" and Greybox.use_realism())


static func _load(who: String) -> void:
	if _meshes.has(who):
		return
	var scene: Node = (load(DIR + who + ".glb") as PackedScene).instantiate()
	var parts := {}
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		parts[String(m.name)] = m.mesh
		if not _skins.has(who):     # bound by bone name: the importer keeps its bones in another order
			var from: Skeleton3D = m.get_node(m.skeleton)
			var skin := Skin.new()
			for b in m.skin.get_bind_count():
				var bone := String(m.skin.get_bind_name(b))
				skin.add_named_bind(bone if bone != "" else from.get_bone_name(m.skin.get_bind_bone(b)), m.skin.get_bind_pose(b))
			_skins[who] = skin
	_meshes[who] = parts
	scene.free()


static func mount(h: StandInHuman, skel: Skeleton3D, worn: ArrayMesh) -> Array[MeshInstance3D]:
	var who := h.body if h.body in ["male", "female"] else "male"
	_load(who)
	var cut := h.top_cut if h.top_cut in BodyLoft.CUTS else "jacket"
	var shoe := h.shoes if h.shoes in BodyLoft.SHOE_STYLES else "trainer"
	var skin := _skin(who, h)
	var strands := h.hair.lightened(0.12)
	var out: Array[MeshInstance3D] = []
	var add := func(part: String, mat: Material, far: float, casts := false, face := false) -> void:
		var m := MeshInstance3D.new()
		m.name = "Person_" + part
		m.mesh = _meshes[who][part]
		m.material_override = mat
		if far < NEAR_M:
			m.visibility_range_end = far               # small face parts; the whole person is switched by StandInHuman
		if casts:
			m.set_meta("casts", true)
		if face:
			m.set_meta("face", true)
		if part.begins_with("skin_") and m.find_blend_shape_by_name("grip_l") >= 0:    # hands that close (D-1606)
			m.set_meta("hands", Vector3i(m.find_blend_shape_by_name("grip_l"), m.find_blend_shape_by_name("grip_r"),
				m.find_blend_shape_by_name("trigger_r")))
		out.append(m)
	add.call("face", skin, NEAR_M, true, true)
	add.call("eyes", _plain("eyes", HEROES + "eyes.jpg", Color.WHITE, 0.08), EYES_M)
	add.call("brows", _strands("brows", HEROES + who + "_brows.png", strands), EYES_M, false, true)
	add.call("lashes", _strands("lashes", HEROES + who + "_lashes.png", Color(0.1, 0.08, 0.07)), EYES_M * 0.5, false, true)
	add.call("skin_" + cut, skin, NEAR_M)
	add.call("cloth_" + cut, _cloth(cut + ("_f" if cut == "tee" and who == "female" else ""), h.jacket, h.trousers), NEAR_M, true)
	add.call("shoes_" + shoe, _plain("shoes_" + shoe, DIR + "shoes_%s.jpg" % shoe, SHOE_TINT[shoe], 0.45), NEAR_M)
	var style: String = HAIR.get(h.hair_style, "short")
	if h.headwear in ["cap", "beanie"] and not style in ["long", "ponytail", "braid"]:
		style = ""                                   # under the hat only the close-cut hair at the sides shows
	if style != "":
		add.call("hair_" + style, _strands("hair_" + style, DIR + "hair_%s.png" % style, strands), NEAR_M, true)
	var extra := MeshInstance3D.new()
	extra.name = "Person_worn"
	extra.mesh = worn
	out.append(extra)
	for m in out:
		skel.add_child(m)
		m.skeleton = NodePath("..")
		m.skin = _skins[who] if m != extra else skel.create_skin_from_rest_transforms()
		m.extra_cull_margin = 1.0
		m.lod_bias = 0.7
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if m.has_meta("casts") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


## One body part's mesh, or null (the first-person arms are cut from these, D-1607).
static func part(who: String, name: String) -> Mesh:
	_load(who)
	return _meshes[who].get(name)


## Which skin binds are these bones.
static func binds(who: String, bones: Array) -> PackedInt32Array:
	_load(who)
	var out := PackedInt32Array()
	var skin: Skin = _skins[who]
	for i in skin.get_bind_count():
		if String(skin.get_bind_name(i)) in bones:
			out.append(i)
	return out


## The skin or the clothes `h` wears ("skin_" or "cloth_").
static func material(kind: String, h: StandInHuman) -> Material:
	var who := h.body if h.body in ["male", "female"] else "male"
	if kind == "skin_":
		return _skin(who, h)
	var cut := h.top_cut if h.top_cut in BodyLoft.CUTS else "jacket"
	return _cloth(cut + ("_f" if cut == "tee" and who == "female" else ""), h.jacket, h.trousers)


## A player's skin tone as a tint over the photo skin.
static func tone(c: Color, who: String) -> Color:
	var l := c.srgb_to_linear()
	var base: Vector3 = HeroFigure.SKIN_BASE[who]
	var t := Vector3(pow(l.r / base.x, 0.62), pow(l.g / base.y, 0.62), pow(l.b / base.z, 0.62))
	t *= minf(1.0, 1.75 / maxf(t.x, maxf(t.y * 0.8, t.z * 0.7)))      # the palest tones keep the photo's detail
	return Color(t.x, t.y, t.z).linear_to_srgb()


static func _skin(who: String, h: StandInHuman) -> Material:
	var crop := 0.0 if h.hair_style == "bald" else (0.8 if h.hair_style == "buzz" else 0.6)
	var key := "skin:%s:%s:%s:%s:%s" % [who, h.skin.to_html(false), h.hair.to_html(false), h.facial_hair, crop]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = SkinShader
		m.set_shader_parameter("albedo_tex", load(HEROES + who + "_skin.jpg"))
		m.set_shader_parameter("tone", tone(h.skin, who))
		m.set_shader_parameter("hair", h.hair)
		m.set_shader_parameter("beard", {"stubble": 0.42, "beard": 0.92}.get(h.facial_hair, 0.0))
		m.set_shader_parameter("moustache", {"stubble": 0.42, "beard": 0.92, "moustache": 0.92}.get(h.facial_hair, 0.0))
		m.set_shader_parameter("crop", crop)
		_mats[key] = m
	return _mats[key]


static func _cloth(file: String, top: Color, bottom: Color) -> Material:
	var key := "cloth:%s:%s:%s" % [file, top.to_html(false), bottom.to_html(false)]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = ClothShader
		m.set_shader_parameter("folds", load(DIR + "cloth_%s.jpg" % file))
		m.set_shader_parameter("bumps", load(DIR + "cloth_%s_nor.jpg" % file))
		m.set_shader_parameter("top", top)
		m.set_shader_parameter("bottom", bottom)
		_mats[key] = m
	return _mats[key]


static func _plain(key: String, file: String, tint: Color, rough: float) -> Material:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(file)
		m.albedo_color = tint
		m.roughness = rough
		_mats[key] = m
	return _mats[key]


static func _strands(part: String, file: String, tint: Color) -> Material:
	var key := "%s:%s:%s" % [part, file, tint.to_html(false)]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(file)
		var lin := tint.srgb_to_linear()
		var grey := Color.WHITE * lin.get_luminance()
		if part.begins_with("hair"):                  # the picture is mid grey; real dye is never as pure as a swatch
			tint = (lin.lerp(grey, 0.3) * 1.8).linear_to_srgb().clamp()
		m.albedo_color = Color(tint, 1.0)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.38
		m.roughness = 0.6
		m.metallic_specular = 0.35
		_mats[key] = m
	return _mats[key]


## The sling, wrapped round the real clothes: every point keeps its height over the light shape's torso, but over this
## cloth. [vertex, normal, colour] triangles, like ClothesLook.sling.
static func sling(h: StandInHuman, w: float) -> Array:
	var who := h.body if h.body in ["male", "female"] else "male"
	_load(who)
	var cut := h.top_cut if h.top_cut in BodyLoft.CUTS else "jacket"
	var key := "%s:%s:%s" % [who, cut, w]
	if _slings.has(key):
		return _slings[key]
	var rs := ClothesLook.rings(w, "top")
	var pts := PackedVector3Array()
	for v in (_meshes[who]["cloth_" + cut] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		if v.y > 0.94 and v.y < 1.6 and absf(v.x) < 0.2:
			pts.append(v)
	# How far out the cloth is, by height and direction (the farthest point of each patch; gaps take their neighbours').
	var rad := PackedFloat32Array()
	rad.resize(ROWS * COLS)
	for v in pts:
		var c: Vector3 = ClothesLook._ring_at(rs, v.y)[0]
		var i := clampi(int((v.y - 0.94) / ROW_M), 0, ROWS - 1) * COLS + int(fposmod(atan2(v.z - c.z, v.x), TAU) / TAU * COLS) % COLS
		rad[i] = maxf(rad[i], Vector2(v.x, v.z - c.z).length())
	for pass_i in 3:
		var from := rad.duplicate()
		for r in ROWS:
			for a in COLS:
				if from[r * COLS + a] == 0.0:
					rad[r * COLS + a] = maxf(maxf(from[r * COLS + (a + 1) % COLS], from[r * COLS + (a + COLS - 1) % COLS]),
						maxf(from[maxi(r - 1, 0) * COLS + a], from[mini(r + 1, ROWS - 1) * COLS + a]))
	var out := []
	for tri: Array in ClothesLook.sling(w):
		var v: Vector3 = tri[0]
		var ring: Array = ClothesLook._ring_at(rs, v.y)
		var d := Vector2(v.x, v.z - (ring[0] as Vector3).z)
		var dir := d.normalized()
		var body_r := 1.0 / sqrt(pow(dir.x / float(ring[1]), 2.0) + pow(dir.y / float(ring[2]), 2.0))
		var fr := clampf((v.y - 0.94) / ROW_M - 0.5, 0.0, ROWS - 1.001)
		var fa := fposmod(dir.angle(), TAU) / TAU * COLS - 0.5 + COLS
		var cloth_r := 0.0
		for corner in 4:
			var ir := mini(int(fr) + (corner & 1), ROWS - 1)
			var ia := (int(fa) + (corner >> 1)) % COLS
			cloth_r += rad[ir * COLS + ia] * absf(1.0 - (corner & 1) - fposmod(fr, 1.0)) * absf(1.0 - (corner >> 1) - fposmod(fa, 1.0))
		var push := (cloth_r - body_r) * (1.0 - smoothstep(1.43, 1.5, v.y))
		v += Vector3(dir.x, 0, dir.y) * push
		if v.y > 1.43:                              # over the shoulder: on top of the cloth there
			var top := 0.0
			for q in pts:
				if absf(q.x - v.x) < 0.022 and absf(q.z - v.z) < 0.022:
					top = maxf(top, q.y)
			if top > 0.0:
				v.y = maxf(v.y, top + 0.004 + maxf(0.0, (tri[1] as Vector3).y) * 0.003)
		out.append([v, tri[1], tri[2]])
	_slings[key] = out
	return out
