class_name KvGroundLook
extends Node3D
## How the big island's ground looks. Three flat sheets, used by all pieces; the drawing program lifts them (kv_ground.gdshader),
## so nothing is built while loading. Near pieces of 64 m have a corner each 2 m, then 4 m; far ones of 128 m each 8 m.

const PIECE := 64.0
const FINE := [40.0, 62.0, 84.0]          ## m from the eye to a piece, for each picture setting: up to there each 2 m …
const MIDDLE := [110.0, 160.0, 220.0]     ## … and up to there each 4 m
const SKIRT := 1.6

var plan := KvGroundPlan.the()
var skin := ShaderMaterial.new()
var _near := []                          ## [Rect2, MeshInstance3D]
var _far := []                           ## [Rect2, MeshInstance3D, its four near pieces]
var _seen := Vector3.INF
var _spot := -2                         ## where in KvSeen's table
static var _sheets: Array[ArrayMesh] = []
static var _noise: ImageTexture


func _init() -> void:
	name = "WideGround"
	if _sheets.is_empty():
		_sheets = [_sheet(PIECE, 2.0), _sheet(PIECE, 4.0), _sheet(PIECE * 2.0, 8.0)]
	var n := KvGroundPlan.N
	skin.shader = load("res://game/kv/world/island/kv_ground.gdshader")
	skin.set_shader_parameter("heights", ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, plan.high.to_byte_array())))
	skin.set_shader_parameter("leans", ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RG8, plan.lean)))
	skin.set_shader_parameter("first", ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, plan.first)))
	skin.set_shader_parameter("second", ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, plan.second)))
	skin.set_shader_parameter("colours", load("res://game/kv/world/scans/ground_colour.webp"))
	skin.set_shader_parameter("forms", load("res://game/kv/world/scans/ground_form.webp"))
	skin.set_shader_parameter("noise", noise())
	skin.set_shader_parameter("grains", Graphics.tier > 0)
	Graphics.tier_changed.connect(_grains)
	KvFog.join(skin)
	for i in 5:
		for j in 5:
			var r := Rect2(KvGroundPlan.X0 + i * PIECE * 2, KvGroundPlan.Z0 + j * PIECE * 2, PIECE * 2, PIECE * 2)
			var big := _piece(r, 2)
			if big == null:
				continue
			var four := []
			for k in 4:
				var s := Rect2(r.position + Vector2(k % 2, k / 2) * PIECE, Vector2.ONE * PIECE)
				var small := _piece(s, 0)
				if small:
					four.append([s, small])
			_far.append([r, big, four])
	see(Vector3.ZERO)


func _grains(tier: int) -> void:
	skin.set_shader_parameter("grains", tier > 0)


static func noise() -> ImageTexture:
	if _noise == null:
		var f := FastNoiseLite.new()
		f.seed = 70
		f.frequency = 0.016
		f.fractal_octaves = 4
		var img := f.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise


func weather(wet: float) -> void:
	skin.set_shader_parameter("wet", wet)


## Each picture: which pieces are fine now.
func see(eye: Vector3) -> void:
	var spot := KvSeen.from(eye, KvSeen.level)
	if eye.distance_squared_to(_seen) < 9.0 and spot == _spot:
		return
	_seen = eye
	_spot = spot
	var t := clampi(Graphics.tier, 0, 2)
	var e := Vector2(eye.x, eye.z)
	for f: Array in _far:
		var near: bool = _to(f[0], e) < MIDDLE[t]
		var any := false
		for q: Array in f[2]:
			var m: MeshInstance3D = q[1]
			var there := KvSeen.has(spot, name_of(q[0]))
			any = any or there
			m.visible = near and there
			if m.visible:
				var s := _sheets[0 if _to(q[0], e) < FINE[t] else 1]
				if m.mesh != s:
					m.mesh = s
		(f[1] as Node3D).visible = not near and any


## A piece's name in KvSeen's table.
static func name_of(r: Rect2) -> String:
	return "ground %d %d" % [int(r.position.x), int(r.position.y)]


static func _to(r: Rect2, p: Vector2) -> float:
	return p.distance_to(p.clamp(r.position, r.end))


## Nothing where only the sea is.
func _piece(r: Rect2, sheet: int) -> MeshInstance3D:
	var low := INF
	var high := -INF
	var i0 := roundi((r.position.x - KvGroundPlan.X0) / KvGroundPlan.STEP)
	var j0 := roundi((r.position.y - KvGroundPlan.Z0) / KvGroundPlan.STEP)
	var many := roundi(r.size.x / KvGroundPlan.STEP)
	for j in range(j0, j0 + many + 1):
		var row := plan.high.slice(j * KvGroundPlan.N + i0, j * KvGroundPlan.N + i0 + many + 1)
		row.sort()
		low = minf(low, row[0])
		high = maxf(high, row[-1])
	if high < 0.2:
		return null
	var m := MeshInstance3D.new()
	m.mesh = _sheets[sheet]
	m.material_override = skin
	m.position = Vector3(r.position.x, 0, r.position.y)
	m.custom_aabb = AABB(Vector3(0, low - SKIRT, 0), Vector3(r.size.x, high - low + SKIRT, r.size.y))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = KvLane.OUTSIDE
	add_child(m)
	return m


## A flat square. Its rim hangs down a little (UV.x = how far), or one would see through where fine and coarse pieces meet.
static func _sheet(size: float, cell: float) -> ArrayMesh:
	var n := roundi(size / cell)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			v.append(Vector3(i * cell, 0, j * cell))
			uv.append(Vector2.ZERO)
	for j in n:
		for i in n:
			var k := j * (n + 1) + i
			idx.append_array([k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1])
	var rim := PackedInt32Array()
	for i in n:
		rim.append(i)
	for j in n:
		rim.append(j * (n + 1) + n)
	for i in n:
		rim.append(n * (n + 1) + n - i)
	for j in n:
		rim.append((n - j) * (n + 1))
	var start := v.size()
	for k in rim:
		v.append(v[k])
		uv.append(Vector2(SKIRT, 0))
	for i in rim.size():
		var o := (i + 1) % rim.size()
		idx.append_array([rim[i], start + i, rim[o], rim[o], start + i, start + o])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh
