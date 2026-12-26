extends Node3D
## Pictures of a Living gun (K-51):
##   xvfb-run -a godot --path . --resolution 960x540 res://tests/tools/kv_living_render.tscn -- --who cloudburst --out DIR [--level near] [--grey 1]
##     [--design 0] [--views "turn,tilt,size[,x,y,z];…"] [--life "seconds,heart,open,fire"] [--full 0.8] [--lamp 1] [--snow 0] [--grown 0 … 5]
## turn 180 looks at its left side, 0 at its right one, 90 from the shoulder. x, y, z in the hand's frame: right, to the muzzle, up.


func _ready() -> void:
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	await get_tree().process_frame
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var out := _arg("--out", "/tmp")
	var lamp := float(_arg("--lamp", "1"))
	_room(lamp)
	var gun := KvGunShape.make(KvLiving.KINDS[_arg("--who", "cloudburst")].gun, _arg("--level", "near"))
	gun.basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))      # y to the muzzle becomes -z, z becomes up
	add_child(gun)
	gun.load_with(30 if _arg("--who", "cloudburst") == "cloudburst" else 6, true)
	var look := KvLiving.on(gun, _arg("--who", "cloudburst"), KvLiving.POWERS, int(_arg("--design", "0")))
	look.set_level(_arg("--level", "near"))
	if _arg("--grey", "") != "":
		look.clay(true)
		gun.shape.visible = false
	var l := _arg("--life", "2.0,0.4,0,0").split_floats(",")
	look.pose(l[0], l[1], l[2], l[3], float(_arg("--full", "0.8")))
	var r := _arg("--runs", "0,0.6").split_floats(",")                      # Tin Tiger: the pump, the key
	look._runs = Vector2(r[0], r[1])
	look._tell()
	look.weather(float(_arg("--snow", "0")))
	look.grown(int(_arg("--grown", "0")))
	var cam := Camera3D.new()
	cam.fov = 26
	cam.near = 0.005
	add_child(cam)
	cam.make_current()
	var i := 0
	for v in _arg("--views", "180,8,1;0,8,1").split(";"):
		var q := v.split_floats(",")
		var from := Vector3(cos(deg_to_rad(q[0])) * cos(deg_to_rad(q[1])), sin(deg_to_rad(q[1])), sin(deg_to_rad(q[0])) * cos(deg_to_rad(q[1])))
		var mid := gun.basis * (Vector3(0, 0.10, -0.02) if q.size() < 6 else Vector3(q[3], q[4], q[5]))
		cam.position = mid + from * q[2] * (1.12 if absf(cos(deg_to_rad(q[0]))) > 0.3 else 0.8)
		cam.look_at(mid)
		_key.position = from * 0.9 + from.cross(Vector3.UP) * 0.7 + Vector3.UP * 0.9
		_cool.position = from * -0.5 - from.cross(Vector3.UP) * 0.9 + Vector3.UP * 0.5
		for k in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/v%d%s.png" % [out, i, _arg("--tag", "")])
		i += 1
	print("LIVING DONE %d" % i)
	get_tree().quit()


func _arg(key: String, other: String) -> String:
	var a := OS.get_cmdline_user_args()
	return a[a.find(key) + 1] if key in a else other


var _key := OmniLight3D.new()
var _cool := OmniLight3D.new()


func _room(lamp: float) -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.010, 0.012, 0.016)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.55, 0.70)
	e.ambient_light_energy = 0.25 * lamp
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	_key.light_color = Color(1.0, 0.83, 0.62)
	_cool.light_color = Color(0.55, 0.68, 1.0)
	_key.light_energy = 1.4 * lamp
	_cool.light_energy = 1.2 * lamp
	for l: OmniLight3D in [_key, _cool]:
		l.omni_range = 4.0
		l.omni_attenuation = 0.8
		add_child(l)
	_key.shadow_enabled = true
	_key.shadow_bias = 0.02
	_key.shadow_normal_bias = 1.0
