extends Node3D
## Wolves and the snow leopard (K-46) as pictures, in grey daylight on a plain floor:
##   … res://tests/tools/kv_beast_film.tscn -- --out <dir> --kind wolf --moves "walk:0,0.3;howl:1.5;bite:0.2,0.3" [--from side|front|back|head|top]
## Seconds after the move began. A line on the ground each metre, a post of 1 m with a mark each 25 cm.

const FROM := {"side": Vector3(3.4, 0.75, 0.0), "front": Vector3(1.6, 0.8, -2.8), "back": Vector3(-1.7, 1.0, 2.7), "head": Vector3(0.75, 0.95, -1.75), "top": Vector3(1.6, 2.8, 0.6)}
const GO := {"walk": 1.0, "trot": 2.8, "run": 9.0, "flee": 9.0, "creep": 0.6}

var _b: KvBeast
var _cam := Camera3D.new()


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.set_process(false)
	if a.has("tier"):
		Graphics.force_tier(int(a.tier))
	_b = KvBeast.make(str(a.get("kind", "wolf")), int(a.get("which", 0)))
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 60, 0)
	l.light_energy = 0.9
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 20
	add_child(l)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.40, 0.45, 0.50)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.62, 0.70, 0.80)
	e.environment.ambient_light_energy = 0.55
	add_child(e)
	_box(Vector3(60, 0.02, 60), Vector3(0, -0.01, 0), Color(0.27, 0.28, 0.30))
	for i in 40:
		_box(Vector3(2.0, 0.004, 0.015), Vector3(0, 0.002, 10.0 - i), Color(0.8, 0.8, 0.8))
	add_child(_b)
	_cam.fov = 34
	add_child(_cam)
	print("%d faces, %d in its shadow" % [_b.skin.mesh.surface_get_array_index_len(0) / 3, _b.shade.mesh.surface_get_array_index_len(0) / 3])
	_moves(str(a.moves), str(a.get("from", "side")).split(","), str(a.out))


func _box(size: Vector3, at: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = size
	m.mesh.material = StandardMaterial3D.new()
	m.mesh.material.albedo_color = c
	m.position = at
	add_child(m)


func _moves(what: String, from: PackedStringArray, out: String) -> void:
	set_process(false)
	var k := 0
	for one in what.split(";"):
		var n := one.get_slice(":", 0)
		var v: float = GO.get(n, 0.0)
		_b.act("none")
		_b.stalks = 1.0 if n in ["creep", "low"] else 0.0
		_b.put(Vector3.ZERO, 0.0)
		var z := 0.0
		for i in 90:
			z -= v / 30.0
			if z < -24.0:
				z += 24.0
				_b.put(Vector3(0, 0, z), 0.0)
				_b.speed = v
			_b.go(1.0 / 30.0, Vector3(0, 0, z), 0.0)
		var start := Vector3(0, 0, z)
		if KvBeast.ACTS.has(n):
			_b.act(n)
		var t := 0.0
		for s in one.get_slice(":", 1).split(","):
			while t < float(s) - 0.001:
				t += 1.0 / 60.0
				z -= v / 60.0
				var p := Vector3(0, 0, z)
				if n == "leap":
					p = KvBeast.flight(start, start + Vector3(0, 0, -3.0), _b.did + 1.0 / 60.0)
				_b.go(1.0 / 60.0, p, 0.0)
			for f in from:
				var at := _b.global_position
				var tall: float = _b._rest.hips.y
				_cam.look_at_from_position(at + FROM[f], at + (Vector3(0, tall * 0.85, -0.05) if f != "head" else Vector3(0, tall * 1.25, -0.75)))
				for i in 2:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out.path_join("%s.png" % char(97 + k)))
				k += 1
	get_tree().quit()
