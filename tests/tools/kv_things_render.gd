extends Node3D
## Pictures of the 120 things (K-10), each alone under one warm lamp, as large as it fits:
##   xvfb-run -a godot --path . --resolution 480x480 res://tests/tools/kv_things_render.tscn -- --out <dir> [--only kettle,spoon|--group tea] [--wet 1] [--turn 40]

var _out := ""


func _ready() -> void:
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().mesh_lod_threshold = float(_arg("--lod", "1"))
	_out = _arg("--out", "/tmp")
	var wet := float(_arg("--wet", "0"))
	var turn := deg_to_rad(float(_arg("--turn", "32")))
	var names: PackedStringArray = KvThings.names(_arg("--group", ""))
	if _arg("--only", "") != "":
		names = _arg("--only", "").split(",")
	_room()
	var cam := Camera3D.new()
	cam.fov = 26
	cam.near = 0.005
	add_child(cam)
	cam.make_current()
	for n in names:
		var t := KvThings.make(n)
		add_child(t)
		KvThings.wet(t, wet)
		var box := t.mesh.get_aabb()
		var wall: bool = KvThings.table()[n].wall
		var from := Vector3(sin(turn) * 0.8, 0.5, cos(turn)) if not wall else Vector3(0.35, 0.12, 1)
		if n in ["bandage", "comb", "chalk", "tape", "keys", "coins", "ticket", "note", "receipt", "photograph", "letter", "telegram", "map_corner", "phone_slip", "newspaper", "button", "tray", "brass_wheels", "pin_box", "medal", "glasses", "scissors", "shears", "spoon", "knife", "plate", "hook", "padlock", "aerial_wire", "tuning_dial", "tape_reel", "tool_roll", "whistle", "screw_box", "pill_box", "rope_coil", "bell_string", "pocket_watch", "wallet", "cigarette_case", "solder_iron", "matchbox", "order_book", "notebook", "ledger"]:
			from.y = 1.5
		var mid := box.get_center()
		var r := box.size.length() * 0.5
		cam.position = mid + from.normalized() * r / sin(deg_to_rad(cam.fov * 0.5)) * 0.94
		cam.look_at(mid)
		_lights(mid, r)
		await get_tree().process_frame                          # places reach the drawing only then
		RenderingServer.force_draw()
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, n])
		t.free()
	print("THINGS DONE %d" % names.size())
	get_tree().quit()


func _arg(key: String, other: String) -> String:
	var a := OS.get_cmdline_user_args()
	return a[a.find(key) + 1] if key in a else other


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
	var q := PlaneMesh.new()
	q.size = Vector2(12, 12)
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


func _lights(mid: Vector3, r: float) -> void:
	_key.position = mid + Vector3(-1.1, 2.0, 1.3) * maxf(r, 0.05) * 2.0
	_key.omni_range = maxf(r, 0.05) * 14.0
	_key.light_energy = 1.15
	_key.omni_attenuation = 0.8
	_key.light_size = r * 0.12
	_cool.position = mid + Vector3(2.0, 0.9, -0.9) * maxf(r, 0.05) * 2.0
	_cool.omni_range = maxf(r, 0.05) * 12.0
	_cool.light_energy = 1.0
