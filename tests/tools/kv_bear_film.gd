extends Node3D
## The White Bear walks past (K-45), in grey daylight, to look at its body and its walk:
##   … --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_bear_film.tscn
##   or pictures: -- --out <dir> [--from side|front|back|top]
## What stands beside it is a post of 1 m with a mark each 25 cm.

const FROM := {"side": Vector3(5.2, 1.3, 0.2), "front": Vector3(2.2, 1.2, -4.4), "back": Vector3(-2.6, 1.7, 4.2), "head": Vector3(1.7, 1.25, -2.6), "top": Vector3(3.0, 4.2, 1.0)}
const V := 1.15

var _bear := KvBear.new()
var _cam := Camera3D.new()
var _s := 0.0
var _out := ""
var _pics: Array = []


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.set_process(false)
	_out = str(a.get("out", ""))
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
	add_child(_bear)
	_bear.put(Vector3(0, 0, 4.0), 0.0)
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
	var n := ["side", "front", "back"][mini(int(_s / 6.0), 2)] as String
	_view(n)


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
