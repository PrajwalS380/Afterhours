extends Node3D
## The White Bear walks past (K-45), in grey daylight, to look at its body and its walk:
##   … --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_bear_film.tscn
##   --night 1: over a snow field at night, by the light of a lantern on the ground and a pale sky
##   or pictures: -- --out <dir> [--from side|front|back|top]
## What stands beside it is a post of 1 m with a mark each 25 cm.

const FROM := {"side": Vector3(5.2, 1.3, 0.2), "front": Vector3(2.2, 1.2, -4.4), "back": Vector3(-2.6, 1.7, 4.2), "head": Vector3(1.7, 1.25, -2.6), "top": Vector3(3.0, 4.2, 1.0)}
const V := 1.15

var _bear: KvBear
var _cam := Camera3D.new()
var _s := 0.0
var _dark := false
var _out := ""
var _pics: Array = []


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.set_process(false)
	_out = str(a.get("out", ""))
	if a.has("tier"):
		Graphics.force_tier(int(a.tier))
	_bear = KvBear.new()
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 60, 0)
	l.light_energy = 0.9
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 30
	add_child(l)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.40, 0.45, 0.50)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.62, 0.70, 0.80)
	e.environment.ambient_light_energy = 0.55
	add_child(e)
	var g := MeshInstance3D.new()
	g.mesh = PlaneMesh.new()
	g.mesh.size = Vector2(80, 80)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.27, 0.28, 0.30)
	g.material_override = m
	add_child(g)
	for i in 16:                             # lines on the ground, each metre: one sees that no paw slides
		var line := MeshInstance3D.new()
		line.mesh = BoxMesh.new()
		line.mesh.size = Vector3(3.0, 0.004, 0.02)
		line.position = Vector3(0, 0.002, 4.0 - i)
		add_child(line)
	if a.has("night"):
		_night(l, e.environment, g)
	add_child(_bear)
	_bear.put(Vector3(0, 0, 4.0), 0.0)
	print("tier %d, %d faces in one draw, and %d for its shadow" % [Graphics.tier, _bear.skin.mesh.surface_get_array_index_len(0) / 3, _bear.shade.mesh.surface_get_array_index_len(0) / 3])
	_cam.fov = 38
	add_child(_cam)
	if _out != "":
		_pictures(str(a.get("from", "side,front,back,head")).split(","))


func _process(dt: float) -> void:
	if _out != "":
		return
	_s += dt
	var z := 4.0 - V * maxf(_s - 0.6, 0.0)
	if _s < 17.0:
		_bear.go(dt, Vector3(0, 0, maxf(z, -12.0)), 0.0)
	else:
		get_tree().quit()
	if _dark:
		_by_the_lantern()
		return
	var n := ["side", "front", "back"][mini(int(_s / 6.0), 2)] as String
	_view(n)


## One stands still at the edge of the lantern's light, and it walks by, 2.5 m away.
func _by_the_lantern() -> void:
	var at := _bear.global_position
	var eye := Vector3(2.7, hill(2.7, -4.6) + 1.35, -4.6)
	var to := at + Vector3(0, 0.95, lerpf(-1.0, 0.0, smoothstep(-2.0, -5.0, at.z)))
	_cam.fov = 46
	_cam.look_at_from_position(eye + Vector3(sin(_s * 0.9) * 0.012, sin(_s * 1.3) * 0.010, 0), to)
	_bear.look_at_ = eye if _s > 5.5 and _s < 9.0 else Vector3.INF


func _view(n: String) -> void:
	var at := _bear.global_position
	_cam.look_at_from_position(at + FROM[n], at + Vector3(0, 0.75 if n != "head" else 0.95, -0.15 if n != "head" else -1.2))


func _pictures(from: PackedStringArray) -> void:
	set_process(false)
	for n in from:
		_bear.put(Vector3(0, 0, 4.0), 0.0)
		var z := 4.0
		for i in 100:
			z -= V / 30.0
			_bear.go(1.0 / 30.0, Vector3(0, 0, z), 0.0)
		for k in 6:
			for i in 8:
				z -= V / 30.0
				_bear.go(1.0 / 30.0, Vector3(0, 0, z), 0.0)
			_view(n)
			for i in 2:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out.path_join("%s%d.png" % [n, k]))
	get_tree().quit()


static func hill(x: float, z: float) -> float:
	return 0.16 * sin(x * 0.7 + z * 0.35) + 0.12 * sin(z * 0.9 - x * 0.3) + 0.02 * sin(x * 4.1) * sin(z * 3.7)


func _night(l: DirectionalLight3D, e: Environment, g: MeshInstance3D) -> void:
	_dark = true
	for c in get_children():
		if c is MeshInstance3D and c != g:
			c.hide()
	_bear.ground = hill
	l.light_color = Color(0.62, 0.74, 1.0)
	l.light_energy = 0.20
	e.background_color = Color(0.020, 0.028, 0.045)
	e.ambient_light_color = Color(0.40, 0.52, 0.80)
	e.ambient_light_energy = 0.12
	e.fog_enabled = true
	e.fog_light_color = Color(0.035, 0.050, 0.080)
	e.fog_density = 0.035
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 160
	for i in n + 1:
		for k in n + 1:
			var x := (i - n / 2) * 0.35
			var z := (k - n / 2) * 0.35
			st.set_normal(Vector3(hill(x - 0.1, z) - hill(x + 0.1, z), 0.2, hill(x, z - 0.1) - hill(x, z + 0.1)).normalized())
			st.add_vertex(Vector3(x, hill(x, z), z))
	for i in n:
		for k in n:
			var q := i * (n + 1) + k
			for w in [q, q + n + 1, q + 1, q + 1, q + n + 1, q + n + 2]:
				st.add_index(w)
	g.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.80, 0.84, 0.90)
	m.roughness = 0.9
	g.material_override = m
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(2.6, 1.1, -3.6)
	lamp.light_color = Color(1.0, 0.62, 0.30)
	lamp.light_energy = 1.1
	lamp.omni_range = 9.0
	lamp.shadow_enabled = true
	add_child(lamp)
	var snow := CPUParticles3D.new()
	snow.amount = 700
	snow.lifetime = 5.0
	snow.preprocess = 5.0
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(9, 0.5, 14)
	snow.position = Vector3(0, 5, -4)
	snow.direction = Vector3(-0.5, -1, 0.2)
	snow.spread = 12
	snow.gravity = Vector3(-0.3, -0.2, 0)
	snow.initial_velocity_min = 0.9
	snow.initial_velocity_max = 1.6
	var flake := SphereMesh.new()
	flake.radius = 0.010
	flake.height = 0.020
	flake.radial_segments = 4
	flake.rings = 2
	snow.mesh = flake
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.9, 0.93, 1.0)
	snow.material_override = fm
	add_child(snow)
