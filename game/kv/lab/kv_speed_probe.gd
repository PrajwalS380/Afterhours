class_name KvSpeedProbe
extends Node
## Question 5 of chapter 52: what does this renderer really draw on this phone? Each thing is switched off and on in a small
## picture of its own, and the two pictures are compared. "yes" means the picture changed.

const SIZE := 160
const ASK := ["mirror", "corners", "skin", "air", "lamps"]
const WORDS := {"mirror": "Mirrors from the screen", "corners": "Dark corners from the screen", "skin": "Skin with depth",
	"air": "Thick air with light", "lamps": "Lamps on one surface"}

var answers := {}                      ## name → {"works": bool, "change": 0–255} and for lamps {"count": n}
var _view: SubViewport
var _env: Environment
var _stage: Node3D


func run() -> Dictionary:
	_view = SubViewport.new()
	_view.size = Vector2i(SIZE, SIZE)
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	for what: String in ASK:
		_scene(what)
		if what == "lamps":
			answers[what] = await _count_lamps()
			continue
		var off := await _picture()
		_switch(what)
		var on := await _picture()
		var change := difference(off, on)
		answers[what] = {"works": change > 1.0, "change": change}
	_view.queue_free()
	return answers


func _picture() -> Image:
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var t := _view.get_texture().get_image()
	return t if t else Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)


## Mean difference of the 2% most changed points, 0–255: a mirror covers only a part of the picture.
static func difference(a: Image, b: Image) -> float:
	var all := PackedFloat32Array()
	for y in range(0, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			all.append((absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)) * 85.0)
	all.sort()
	var top := all.slice(all.size() - maxi(all.size() / 50, 1))
	var sum := 0.0
	for v in top:
		sum += v
	return sum / top.size()


func _switch(what: String) -> void:
	match what:
		"mirror":
			_env.ssr_enabled = true
			_env.ssr_max_steps = 64
		"corners":
			_env.ssao_enabled = true
			_env.ssao_radius = 1.5
			_env.ssao_intensity = 6.0
			_env.ssao_light_affect = 1.0
		"skin":
			var m := (_stage.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D
			m.subsurf_scatter_enabled = true
			m.subsurf_scatter_strength = 1.0
			m.subsurf_scatter_skin_mode = true
		"air":
			_env.volumetric_fog_enabled = true
			_env.volumetric_fog_density = 0.3


func _scene(what: String) -> void:
	if _stage:
		_stage.free()
	_stage = Node3D.new()
	_view.add_child(_stage)
	var ball := _mesh(SphereMesh.new(), Color(0.9, 0.55, 0.4), Vector3(0, 0.5, 0))
	if what != "lamps":
		_mesh(BoxMesh.new(), Color(1, 0.3, 0.1), Vector3(0.9, 0.5, -0.6)).scale = Vector3(0.6, 1.0, 0.6)
	else:
		ball.visible = false
	var plane := PlaneMesh.new()
	plane.size = Vector2(16, 8)
	var floor_ := _mesh(plane, Color(0.6, 0.6, 0.6), Vector3.ZERO)
	(floor_.material_override as StandardMaterial3D).roughness = 0.05 if what == "mirror" else 0.9
	var cam := Camera3D.new()
	_stage.add_child(cam)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color.BLACK
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color.WHITE
	_env.ambient_light_energy = 0.0 if what == "lamps" else 0.5
	cam.environment = _env
	if what == "lamps":
		cam.look_at_from_position(Vector3(0, 10, 0), Vector3.ZERO, Vector3.FORWARD)
		cam.fov = 75
		for i in 12:                                    # 12 lamps that don't touch each other, over one surface
			var l := OmniLight3D.new()
			l.omni_range = 0.9
			l.light_energy = 8.0
			l.position = lamp_at(i)
			_stage.add_child(l)
	else:
		cam.look_at_from_position(Vector3(0.3, 1.3, 2.4), Vector3(0.2, 0.4, 0))
		var s := SpotLight3D.new()
		s.spot_range = 8
		s.spot_angle = 50
		s.light_energy = 4
		_stage.add_child(s)
		s.look_at_from_position(Vector3(-2.5, 2.5, 1.0), Vector3(0, 0.4, 0))
	cam.current = true


static func lamp_at(i: int) -> Vector3:
	return Vector3((i % 4 - 1.5) * 2.0, 0.5, (floorf(i / 4.0) - 1.0) * 2.0)


func _count_lamps() -> Dictionary:
	var img := await _picture()
	var cam := _view.get_camera_3d()
	var n := 0
	for i in 12:
		var p := cam.unproject_position(lamp_at(i) * Vector3(1, 0, 1))
		if img.get_pixelv(Vector2i(p).clampi(0, SIZE - 1)).get_luminance() > 0.1:
			n += 1
	return {"count": n, "works": n > 8}


func _mesh(m: Mesh, c: Color, at: Vector3) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	i.material_override = mat
	i.position = at
	_stage.add_child(i)
	return i
