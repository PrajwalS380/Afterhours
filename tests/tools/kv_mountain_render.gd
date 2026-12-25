extends Node3D
## Pictures of a mountain (K-43) by itself, at grey day or at night by its own sky, and what they cost:
##   … res://tests/tools/kv_mountain_render.tscn -- --name bear --out <dir> [--tier 1] [--day] --shots "x,y,z,look x,look y,look z,name;…"
##   "way:long:120,name" stands on that way after 120 m, eyes 1.6 m high, and looks along it ("way:long:120:back,…" looks back).
## Film, a walk along a way:  --write-movie film.avi … -- --name bear --walk long --from 0 --to 300 --speed 9

var _cam := Camera3D.new()
var _way := []
var _s := 0.0
var _v := 6.0
var _to := 1e9


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	Graphics.set_process(false)
	KvSurfaces.unpack = true
	var n := str(a.get("name", "bear"))
	var day := "--day" in OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	add_child(KvMountain.make(n))
	print("BUILT in %d ms" % (Time.get_ticks_msec() - t0))
	_light(day)
	_goal(KvMountain.plan(n).goal)
	_cam.far = 900.0
	_cam.fov = float(a.get("fov", 62))
	add_child(_cam)
	_cam.make_current()
	if a.has("walk"):
		_way = _line(n, str(a.walk))
		_s = float(a.get("from", 0))
		_to = float(a.get("to", 1e9))
		_v = float(a.get("speed", 6))
		return
	set_process(false)
	var out := str(a.get("out", "user://"))
	DirAccess.make_dir_recursive_absolute(out)
	for q: String in str(a.shots).split(";"):
		var p := q.split(",")
		if p[0].begins_with("way:"):
			var w := p[0].split(":")
			_stand(_line(n, w[1]), float(w[2]), w.size() > 3)
		else:
			_cam.look_at_from_position(Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(p[3]), float(p[4]), float(p[5])))
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(p[-1] + ".png"))
		print("%s draws %d, faces %d" % [p[-1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


func _line(n: String, way: String) -> Array:
	return KvMountain.plan(n).ways[way].map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2]))


func _on(w: Array, s: float) -> Vector3:
	for i in range(1, w.size()):
		var l: float = w[i].distance_to(w[i - 1])
		if s <= l:
			return w[i - 1].lerp(w[i], s / maxf(l, 0.001))
		s -= l
	return w[-1]


func _stand(w: Array, s: float, back := false) -> void:
	var at := _on(w, s) + Vector3.UP * 1.65
	var to := _on(w, s + (-9.0 if back else 9.0)) + Vector3.UP * 1.3
	if at.distance_to(to) < 0.5 or absf((to - at).normalized().y) > 0.93:
		to = at + Vector3(0.3, -0.1, -1)
	_cam.look_at_from_position(at, to)


func _process(dt: float) -> void:
	_s += dt * _v
	var from := _cam.global_basis.get_rotation_quaternion()
	_stand(_way, _s)
	if _s > dt * _v * 2.0:
		_cam.global_basis = Basis(from.slerp(_cam.global_basis.get_rotation_quaternion(), 1.0 - exp(-dt * 2.5)))
	if _s > _to or _on(_way, _s) == _way[-1]:
		get_tree().quit()


## The lamp of the last shelter: a light and a glow one sees from the foot.
func _goal(at: Array) -> void:
	var l := OmniLight3D.new()
	l.position = Vector3(at[0], at[1] + 2.2, at[2])
	l.light_color = Color(1.0, 0.66, 0.34)
	l.light_energy = 3.0
	l.omni_range = 16.0
	l.shadow_enabled = true
	add_child(l)
	var g := MeshInstance3D.new()
	g.mesh = SphereMesh.new()
	(g.mesh as SphereMesh).radius = 0.22
	(g.mesh as SphereMesh).height = 0.44
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.78, 0.45) * 2.0
	g.material_override = m
	g.position = l.position
	add_child(g)
	var h := Sprite3D.new()                    # its glow in the cold air
	var img := GradientTexture2D.new()
	img.fill = GradientTexture2D.FILL_RADIAL
	img.fill_from = Vector2(0.5, 0.5)
	img.fill_to = Vector2(0.5, 0.0)
	img.gradient = Gradient.new()
	img.gradient.colors = PackedColorArray([Color(1.0, 0.70, 0.36, 0.9), Color(1.0, 0.55, 0.22, 0.16), Color(1, 0.5, 0.2, 0)])
	img.gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	h.texture = img
	h.pixel_size = 7.0 / 64.0
	h.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	h.position = l.position
	add_child(h)


func _light(day: bool) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-34, 58, 0)
	l.light_color = Color(1.0, 0.93, 0.84) if day else Color(0.60, 0.72, 1.0)
	l.light_energy = 1.05 if day else 0.42
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 220.0
	add_child(l)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.52, 0.60, 0.68) if day else Color(0.060, 0.078, 0.110)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.62, 0.72, 0.86)
	e.environment.ambient_light_energy = 0.55 if day else 0.62
	e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(e)
	for n: String in KvMountain._skins:
		KvMountain.skin(n).set_shader_parameter("fog_colour", Vector3(0.40, 0.47, 0.54) if day else Vector3(0.022, 0.030, 0.045))
		KvMountain.skin(n).set_shader_parameter("fog_thick", 0.006 if day else 0.010)
		KvMountain.skin(n).set_shader_parameter("rime", 0.0)
