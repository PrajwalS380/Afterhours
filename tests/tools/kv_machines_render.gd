extends Node3D
## Pictures of the machines (K-23), each alone under one warm lamp:
##   xvfb-run -a godot --path . --resolution 960x540 res://tests/tools/kv_machines_render.tscn -- --out <dir> --only vesper_9 [--level near] [--wet 1]
##     [--views "turn,tilt,size[,x,y,z];…"] [--pose "slide=1,hammer=0.5"] [--rounds 15] [--black 1]
## turn 0 looks at its right side (guns), 180 at its left; size 1 fits it into the picture, 0.4 goes near the point x,y,z.

var _out := ""


func _ready() -> void:
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_out = _arg("--out", "/tmp")
	_room()
	var cam := Camera3D.new()
	cam.fov = 26
	cam.near = 0.005
	add_child(cam)
	cam.make_current()
	var done := 0
	for n in _arg("--only", "vesper_9").split(","):
		if n == "tram":
			done += await _tram(cam)
			continue
		var m := KvMachine.make(n, _arg("--level", "near"))
		if _arg("--open", "") != "" or _arg("--draw", "") != "":       # as the game moves it: how far open, how far drawn
			m.free()
			var held := KvGunShape.make(KvGunShape.IS.find_key(n), _arg("--level", "near"))
			held.move_parts(float(_arg("--open", "0")), 0.0, 0.0, 0.0)
			held.draw(float(_arg("--draw", "0")))
			held.magazine(_arg("--magazine", ""))
			m = held.shape
			held.remove_child(m)
			m.transform = Transform3D.IDENTITY
			held.free()
		add_child(m)
		m.wet(float(_arg("--wet", "0")))
		m.weather(float(_arg("--snow", "0")), float(_arg("--soot", "0")), float(_arg("--worn", "0.5")))
		for q in _arg("--pose", "").split(",", false):
			m.move(q.get_slice("=", 0), float(q.get_slice("=", 1)))
		for q in _arg("--hide", "").split(",", false):
			m.show_part(q, false)
		for q in _arg("--show", "").split(",", false):
			m.show_part(q, true)
		if m.told.kind == "gun":
			m.load_with(int(_arg("--rounds", "99")), _arg("--chamber", "1") == "1")
		var box := m.look.mesh.get_aabb()
		var gun: bool = m.told.kind == "gun"
		if gun:
			m.position.y = -box.position.y + 0.12                    # guns hang in the air, all others stand
		if _arg("--black", "") != "":                              # a black shape on pale paper: what is it?
			(find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment.background_color = Color(0.75, 0.72, 0.66)
			_ground.visible = false
			var flat := StandardMaterial3D.new()
			flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			flat.albedo_color = Color.BLACK
			m.look.material_override = flat
			m.look.set_surface_override_material(0, null)
		var i := 0
		var views: Array = Array(_arg("--views", "20,12,1;200,12,1").split(";"))
		for look in _arg("--looks", "").split(",", false):          # every view once in each look: <gun>_<look>.png
			views.append_array(views.slice(0, _arg("--views", "").count(";") + 1).map(func(v: String) -> String: return v + "|" + look))
		if _arg("--looks", "") != "":
			views = views.filter(func(v: String) -> bool: return "|" in v)
		for w: String in views:
			var v := w.get_slice("|", 0)
			var look := w.get_slice("|", 1) if "|" in w else ""
			if look != "":
				KvGunLook.put_on(m, look.get_slice(":", 0))
				for c in m.get_children():
					if c is KvMachine:
						c.free()
				if KvGunLook.TRADES.has(look):
					m.add_child(KvMachine.make(look, _arg("--level", "near")))
				m.look.set_instance_shader_parameter("deed", float(look.get_slice(":", 1)) if ":" in look else 0.0)
			var q := v.split_floats(",")
			var mid := m.position + (box.get_center() if q.size() < 6 else Vector3(q[3], q[4], q[5]))
			var from := Vector3(cos(deg_to_rad(q[0])) * cos(deg_to_rad(q[1])), sin(deg_to_rad(q[1])), sin(deg_to_rad(q[0])) * cos(deg_to_rad(q[1])))
			var r := box.size.length() * 0.5
			cam.position = mid + from * r * q[2] / sin(deg_to_rad(13)) * 0.78
			cam.look_at(mid)
			_lights(m.position + box.get_center(), r, from)
			for k in int(_arg("--shots", "0")):
				m.shot()
			for k in 90 if _arg("--shots", "") != "" else 2:
				await get_tree().process_frame
			RenderingServer.force_draw()
			get_viewport().get_texture().get_image().save_png("%s/%s_%d%s.png" % [_out, n, i, _arg("--tag", "")] if look == "" else "%s/%s_%s_%d.png" % [_out, n, look.replace(":", "-"), (i % (_arg("--views", "").count(";") + 1))])
			i += 1
			done += 1
		m.free()
	print("MACHINES DONE %d" % done)
	get_tree().quit()


## The tram in one piece. Poses: left, right (doors), lights, lean, pole.
func _tram(cam: Camera3D) -> int:
	var t := KvTram.make(_arg("--level", "near"))
	add_child(t)
	t.wet(float(_arg("--wet", "0")))
	var pose := {}
	for q in _arg("--pose", "").split(",", false):
		pose[q.get_slice("=", 0)] = float(q.get_slice("=", 1))
	t.doors("left", pose.get("left", 0.0))
	t.doors("right", pose.get("right", 0.0))
	t.lights(pose.get("lights", 1.0))
	t.lean(pose.get("lean", 0.0))
	var i := 0
	for v in _arg("--views", "20,12,1").split(";"):
		var q := v.split_floats(",")
		var from := Vector3(cos(deg_to_rad(q[0])) * cos(deg_to_rad(q[1])), sin(deg_to_rad(q[1])), sin(deg_to_rad(q[0])) * cos(deg_to_rad(q[1])))
		var mid := Vector3(0, 1.9, 0) if q.size() < 6 else Vector3(q[3], q[4], q[5])
		cam.fov = 26 if q.size() < 7 else q[6]
		cam.position = mid + from * (q[2] if q.size() >= 6 else 30.0 * q[2])
		cam.look_at(mid)
		_lights(Vector3(0, 1.5, 0), 3.4, from)
		_key.shadow_bias = 0.08
		_key.shadow_normal_bias = 2.0
		_key.light_energy = float(_arg("--key", "4.5"))
		_cool.light_energy = float(_arg("--key", "4.5")) * 0.8
		await get_tree().process_frame
		await get_tree().process_frame
		RenderingServer.force_draw()
		get_viewport().get_texture().get_image().save_png("%s/tram_%d%s.png" % [_out, i, _arg("--tag", "")])
		i += 1
	t.free()
	return i


func _arg(key: String, other: String) -> String:
	var a := OS.get_cmdline_user_args()
	return a[a.find(key) + 1] if key in a else other


var _ground: MeshInstance3D
var _key: OmniLight3D
var _cool: OmniLight3D


func _room() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.014, 0.018)
	var sky := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	pm.sky_top_color = Color(0.5, 0.42, 0.33)
	pm.sky_horizon_color = Color(0.1, 0.11, 0.13)
	pm.ground_bottom_color = Color(0.05, 0.04, 0.035)
	pm.ground_horizon_color = Color(0.1, 0.09, 0.08)
	pm.sun_angle_max = 0.0
	sky.sky_material = pm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var floor_ := MeshInstance3D.new()
	_ground = floor_
	var q := PlaneMesh.new()
	q.size = Vector2(40, 40)
	floor_.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.13, 0.115, 0.1)
	m.roughness = 0.75
	floor_.material_override = m
	add_child(floor_)
	for warm: bool in [true, false]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.83, 0.62) if warm else Color(0.55, 0.68, 1.0)
		l.shadow_enabled = warm
		l.shadow_bias = 0.01
		l.shadow_normal_bias = 0.4
		add_child(l)
		if warm:
			_key = l
		else:
			_cool = l


func _lights(mid: Vector3, r: float, from: Vector3) -> void:
	var side := from.cross(Vector3.UP).normalized()
	_key.position = mid + (from * 1.3 - side * 1.1 + Vector3.UP * 1.7) * maxf(r, 0.05) * 2.0
	_key.omni_range = maxf(r, 0.05) * 14.0
	_key.light_energy = 1.5 if r < 0.4 else 4.5
	_key.omni_attenuation = 0.8
	_key.light_size = r * 0.12
	_cool.position = mid + (from * -0.4 + side * 2.0 + Vector3.UP * 0.9) * maxf(r, 0.05) * 2.0
	_cool.omni_range = maxf(r, 0.05) * 12.0
	_cool.light_energy = 1.3 if r < 0.4 else 4.0
