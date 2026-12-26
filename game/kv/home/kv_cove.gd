class_name KvCove
extends Node3D
## The shore where home is (D-1852): after the storm, a wreck in the last light, a fort on the cliff, a fire of driftwood.
## The rocks, the fort and the skies are free scans of real ones (CC0, game/ui/home/cove/LICENSE.txt), put together and lit by
## us with a film renderer: tools/kv/cove. Here the pictures lie on their own shape and come to life, and the fire, the light
## on the person and the shadow are real.

const DIR := "res://game/ui/home/cove/"
const REACH := 400.0
const SMALL := [1.0, 0.55]

var plan: Dictionary
var fire := OmniLight3D.new()
var env := ShaderMaterial.new()
var _land := ShaderMaterial.new()
var _sky := ShaderMaterial.new()
var _flames := ShaderMaterial.new()
var _torch := ShaderMaterial.new()
var _t := 0.0
var _flash := 0.0
var _next := 4.0
var _stormy := false
var _low := 0.0
var bright := 1.0                        ## 0…1, all lights here together
var _burns: MeshInstance3D

signal struck(after: float)


func _ready() -> void:
	name = "Cove"
	plan = JSON.parse_string(FileAccess.get_file_as_string(DIR + "cove.json"))
	var made := FastNoiseLite.new()
	made.seed = 317
	made.frequency = 0.012
	made.fractal_octaves = 4
	var img := made.get_seamless_image(256, 256)
	img.generate_mipmaps()
	var noise := ImageTexture.create_from_image(img)
	_land.shader = preload("res://game/kv/home/kv_cove_land.gdshader")
	_sky.shader = preload("res://game/kv/home/kv_cove_sky.gdshader")
	env.shader = preload("res://game/kv/home/kv_cove_env.gdshader")
	for m: ShaderMaterial in [_land, _sky]:
		m.set_shader_parameter("noise", noise)
	_land.set_shader_parameter("map", load(DIR + "map.webp"))
	var up := tan(deg_to_rad(float(plan.fov)) * 0.5)
	_land.set_shader_parameter("eye", eye())
	_land.set_shader_parameter("lay", Basis(Vector3.RIGHT, deg_to_rad(float(plan.pitch))))
	_land.set_shader_parameter("half_wide", Vector2(up * float(plan.aspect), up))
	_land.render_priority = -20
	_sky.render_priority = -30
	_put(_sheet(false), _sky)
	_put(_sheet(true), _land)
	_put(_ground(), _shade_only())
	_fire()
	_torches()


## Blender's place in ours.
static func at(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, z, -y)


func eye() -> Vector3:
	return at(plan.eye[0], plan.eye[1], plan.eye[2])


func _put(mesh: Mesh, m: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3.ONE * -900.0, Vector3.ONE * 1800.0)
	add_child(i)
	return i


## The picture, each corner as far away as what it shows.
func _sheet(shaped: bool) -> ArrayMesh:
	var gx := int(plan.gx) if shaped else 1
	var gy := int(plan.gy) if shaped else 1
	var up := tan(deg_to_rad(float(plan.fov)) * 0.5)
	var turn := Basis(Vector3.RIGHT, deg_to_rad(float(plan.pitch)))
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for j in gy + 1:
		for i in gx + 1:
			var q := Vector2(float(i) / gx, float(j) / gy)
			var far: float = float(plan.depth[j * (gx + 1) + i]) if shaped else REACH * 1.5
			v.append(eye() + turn * (Vector3((q.x * 2.0 - 1.0) * up * float(plan.aspect), (1.0 - q.y * 2.0) * up, -1.0) * far))
			uv.append(q)
	for j in gy:
		for i in gx:
			var a := j * (gx + 1) + i
			ix.append_array(PackedInt32Array([a, a + 1, a + gx + 2, a, a + gx + 2, a + gx + 1]))
	return _mesh(v, uv, ix)


func _mesh(v: PackedVector3Array, uv: PackedVector2Array, ix: PackedInt32Array) -> ArrayMesh:
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = v
	if not uv.is_empty():
		all[Mesh.ARRAY_TEX_UV] = uv
	all[Mesh.ARRAY_INDEX] = ix
	var no := PackedVector3Array()
	no.resize(v.size())
	no.fill(Vector3.UP)
	all[Mesh.ARRAY_NORMAL] = no
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return m


## How high the stones are here. Smoothed: a sole lies on several.
func ground(x: float, z: float) -> float:
	var n := int(plan.n)
	var fx := clampf((x - float(plan.x0)) / float(plan.step), 1.0, n - 2.01)
	var fy := clampf((-z - float(plan.y0)) / float(plan.step), 1.0, n - 2.01)
	var sum := 0.0
	for j: int in [-1, 0, 1]:
		for i: int in [-1, 0, 1]:
			sum += float(plan.h[roundi(fy) + j][roundi(fx) + i])
	return sum / 9.0


func _ground() -> ArrayMesh:
	var n := int(plan.n)
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in n:
		for i in n:
			var x := float(plan.x0) + i * float(plan.step)
			var z := -(float(plan.y0) + j * float(plan.step))
			v.append(Vector3(x, ground(x, z) + 0.01, z))
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			ix.append_array(PackedInt32Array([a, a + n, a + n + 1, a, a + n + 1, a + 1]))
	return _mesh(v, PackedVector2Array(), ix)


## Takes the person's shadow, shows nothing else.
func _shade_only() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.BLACK
	m.shadow_to_opacity = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.render_priority = -10
	return m


func _fire() -> void:
	var f := at(plan.fire[0], plan.fire[1], plan.fire[2])
	_flames.shader = preload("res://game/kv/world/court/kv_court_fire.gdshader")
	var i := _put(KvBoatHall._fire_mesh(1.0), _flames)
	i.position = f + Vector3(0, 0.10, 0)
	i.scale = Vector3.ONE * 1.15
	_burns = i
	fire.light_color = Color(1.0, 0.47, 0.17)
	fire.omni_range = 7.0
	fire.shadow_enabled = Graphics.tier > 0
	fire.shadow_blur = 2.0
	fire.position = f + Vector3(0, 0.55, 0)
	add_child(fire)


func _torches() -> void:
	_torch.shader = preload("res://game/kv/home/kv_cove_torch.gdshader")
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var own := PackedVector2Array()
	var all: Array = plan.torches
	for i in all.size():
		var far := float(all[i][1])
		var yours: bool = absf(float(all[i][0]) - float(plan.fire[0])) < 0.05
		var big := 1.9 if yours else 0.20 if far < 8.0 else 5.0 if float(all[i][2]) > 25.0 else 2.6
		var p := at(all[i][0], all[i][1], all[i][2])
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(p)
			uv.append(q)
			own.append(Vector2(big, i / 17.0))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = own
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_put(m, _torch)


## One of KvFireside.SKIES.
func under(s: Dictionary) -> void:
	_sky.set_shader_parameter("sky", load(DIR + s.file + "_sky.webp"))
	_land.set_shader_parameter("land", load(DIR + s.file + "_land.webp"))
	_land.set_shader_parameter("low", load(DIR + s.file + "_low.webp"))
	_land.set_shader_parameter("mist", s.mist)
	_land.set_shader_parameter("mist_k", s.mist_k)
	_land.set_shader_parameter("glint", s.glint)
	_sky.set_shader_parameter("goes", s.goes)
	_sky.set_shader_parameter("from", s.from)
	env.set_shader_parameter("env", load(DIR + s.file + "_env.webp"))
	env.set_shader_parameter("turn", deg_to_rad(s.turn))
	env.set_shader_parameter("k", s.env_k)
	_stormy = s.bolts


static func dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	return t


## One bolt now.
func strike() -> void:
	_next = 9.0
	_flash = 1.0
	_sky.set_shader_parameter("flash_at", Vector2(0.62, 0.20))


func _process(dt: float) -> void:
	_t = fmod(_t + dt, 3500.0)
	for m: ShaderMaterial in [_land, _sky, _torch]:
		m.set_shader_parameter("now", _t)
		m.set_shader_parameter("all_lights", bright)
	_burns.visible = bright > 0.35
	_burns.scale = Vector3.ONE * 1.15 * clampf(bright, 0.05, 1.0)
	_flames.set_shader_parameter("t", fmod(_t, 600.0))
	_low = 0.42 + 0.20 * sin(_t * 7.3) + 0.14 * sin(_t * 12.7 + 1.0) + 0.12 * sin(_t * 21.0 + 2.0)
	_land.set_shader_parameter("sinks", clampf(_low, 0.0, 1.0))
	fire.light_energy = 7.0 * bright * (1.10 - 0.36 * clampf(_low, 0.0, 1.0))
	_next -= dt
	if _stormy and _next < 0.0 and bright > 0.9 and not Settings.reduced_motion():
		_next = randf_range(7.0, 17.0)
		_flash = 1.0
		_sky.set_shader_parameter("flash_at", Vector2(randf_range(0.05, 0.95), randf_range(0.08, 0.32)))
		struck.emit(randf_range(1.6, 3.8))
	_flash = maxf(_flash - dt * 2.4, 0.0)
	_sky.set_shader_parameter("flash", _flash * (0.55 + 0.45 * signf(sin(_flash * 26.0))) * 0.85)
