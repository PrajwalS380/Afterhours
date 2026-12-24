class_name KvPasserFigures
extends Node3D
## Draws every stranger of the lane and everything they carry with one call, and the dark below their feet with a second
## (K-26). Nobody has a skeleton here: tests/tools/kv_passers_make.tscn wrote body, clothes and poses into pictures.
##   figures.begin()
##   figures.person(kind, Transform3D, line(kind, metres), STAND, 0.0)     # 0 walking … 1 standing
##   figures.end()

const DIR := "res://game/kv/people/passers/"
const FigureShader := preload("res://game/kv/people/kv_passer.gdshader")
const DarkShader := preload("res://game/kv/people/kv_passer_dark.gdshader")
const MOST := 20                         ## people, and the cart
const STAND := 17
const LOOK_UP := 18
const SIT := 19

static var _told := {}
static var _poses: Image

var people := MultiMeshInstance3D.new()
var dark := MultiMeshInstance3D.new()
var skin := ShaderMaterial.new()
var count := 0
var _n := 0


static func told() -> Dictionary:
	if _told.is_empty():
		_told = JSON.parse_string(FileAccess.get_file_as_string(DIR + "passers.json"))
		_poses = (load(DIR + "poses.res") as Texture2D).get_image()
	return _told


func _init() -> void:
	add_child(people)
	add_child(dark)


func _ready() -> void:
	var t := told()
	var kinds := []
	var most := 0
	for k: Array in t.table:
		kinds.append(Vector3i(int(k[0]), int(k[1]), int(k[2])))
		most = maxi(most, int(k[1]))
	skin.shader = FigureShader
	for q in ["poses", "corners", "looks", "order"]:
		skin.set_shader_parameter(q, load(DIR + q + ".res"))
	kinds.resize(40)
	for i in range(t.table.size(), 40):
		kinds[i] = Vector3i.ZERO
	skin.set_shader_parameter("kinds", kinds)
	skin.set_shader_parameter("people", KvPasserLook.ALL.size())
	skin.set_shader_parameter("rows", int(t.rows))
	KvFog.join(skin)
	var none := PackedVector3Array()
	none.resize(most)
	_draw_as(people, none, null, skin)
	var under := ShaderMaterial.new()
	under.shader = DarkShader
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	_draw_as(dark, none, flat, under)


func _draw_as(node: MultiMeshInstance3D, none: PackedVector3Array, mesh: Mesh, m: Material) -> void:
	if mesh == null:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = none
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-30, -5, -60), Vector3(190, 40, 120))
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF        # a number is another person in the next picture
	node.multimesh = mm
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func begin() -> void:
	_n = 0
	count = 0


## Which line of the poses this many metres are. The left foot comes down at 0.
static func line(kind: int, walked: float) -> float:
	return fposmod(walked / float(told().strides[kind]), 1.0) * int(told().steps)


## `a` and `b`: two lines of the poses, `much`: how far from the first to the second. `shown`: 0…1, dot by dot.
func person(kind: int, at: Transform3D, a: float, b: int, much: float, shown := 1.0) -> void:
	if _n >= MOST or shown <= 0.0:
		return
	_put(people.multimesh, _n, at, Color(kind, a, b, much), shown)
	_n += 1
	var cart: bool = KvPasserLook.ALL[kind].load == "cart"
	if cart and _n < MOST:
		_put(people.multimesh, _n, at * held(kind, 1, a, b, much), Color(KvPasserLook.ALL.size(), 0, 0, 0), shown)
		_n += 1
	var wide := 1.0 if cart else 0.62
	_put(dark.multimesh, count, at * Transform3D(Basis.from_scale(Vector3(wide, 1.0, wide + 0.25)), Vector3(0, 0.02, 0)), Color.WHITE, shown)
	count += 1


## Where a load is in the body's space, read from the same picture as the bones.
static func held(kind: int, which: int, walk: float, rest: int, much: float) -> Transform3D:
	var t := told()
	var a := _read(kind, int(t.bones) + which, walk)
	return a if much <= 0.0 else _between(a, _read(kind, int(t.bones) + which, rest), much)


static func _read(kind: int, bone: int, walk: float) -> Transform3D:
	var base: int = kind * int(told().rows)
	var j := int(walk)
	var a := _row(bone, base + j)
	return a if walk == j else _between(a, _row(bone, base + j + 1), walk - j)


static func _row(bone: int, y: int) -> Transform3D:
	var m := Transform3D()
	for r in 3:
		var c := _poses.get_pixel(bone * 3 + r, y)
		m.basis.x[r] = c.r
		m.basis.y[r] = c.g
		m.basis.z[r] = c.b
		m.origin[r] = c.a
	return m


static func _between(a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	return Transform3D(Basis(a.basis.x.lerp(b.basis.x, k), a.basis.y.lerp(b.basis.y, k), a.basis.z.lerp(b.basis.z, k)).orthonormalized(), a.origin.lerp(b.origin, k))


func _put(mm: MultiMesh, i: int, at: Transform3D, custom: Color, shown: float) -> void:
	mm.set_instance_transform(i, at)
	mm.set_instance_custom_data(i, custom)
	mm.set_instance_color(i, Color(shown, 0, 0, 1))


func end() -> void:
	people.multimesh.visible_instance_count = _n
	dark.multimesh.visible_instance_count = count
	people.visible = _n > 0
	dark.visible = count > 0


## The lamps as they burn now (KvLamps.lamps), the clouds' light and the moon.
func light(lamps: Array, air: Environment, moon: DirectionalLight3D) -> void:
	var at := PackedVector4Array()
	var much := PackedVector3Array()
	for l: Dictionary in lamps:
		if l.real_one and l.light != Color.BLACK and at.size() < 24:
			var c: Color = l.light.srgb_to_linear()
			at.append(Vector4(l.at.x, l.at.y, l.at.z, l.reach))
			much.append(Vector3(c.r, c.g, c.b) * 2.6)
	skin.set_shader_parameter("lamps", at.size())
	at.resize(24)
	much.resize(24)
	skin.set_shader_parameter("lamp_at", at)
	skin.set_shader_parameter("lamp_light", much)
	if air:
		var c := air.ambient_light_color.srgb_to_linear() * air.ambient_light_energy
		skin.set_shader_parameter("around", Vector3(c.r, c.g, c.b))
	if moon:
		var c := moon.light_color.srgb_to_linear() * (moon.light_energy if moon.visible else 0.0)
		skin.set_shader_parameter("moon", Vector3(c.r, c.g, c.b))
		skin.set_shader_parameter("moon_way", moon.global_basis.z)
