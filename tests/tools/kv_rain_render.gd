extends Node3D
## The rain in the first lane (K-14).
##   … kv_rain_render.tscn -- --out <dir> [--views window,street,awning,eaves,still] [--level 0|1|2] [--rain 0.8] [--bare]
##   … kv_rain_render.tscn -- --out <dir> --film window|street --seconds 20 --fps 24      one picture for each frame
##   … kv_rain_render.tscn -- --dry                                                       is a drop drawn below any roof?

const VIEWS := {
	"window": [Vector3(19.55, 14.05, -2.15), Vector3(23.6, 10.9, 1.4), 74.0],
	"street": [Vector3(28.0, 4.75, 0.35), Vector3(42.0, 5.0, -0.5), 65.0],
	"awning": [Vector3(56.5, 5.6, -0.3), Vector3(64.0, 7.6, 1.1), 65.0],
	"eaves": [Vector3(16.6, 4.4, 1.2), Vector3(22.0, 5.4, -1.9), 65.0],
	"ground": [Vector3(30.2, 4.1, 0.6), Vector3(32.4, 3.1, 0.9), 55.0],
	"curtain": [Vector3(88.5, 6.3, 0.9), Vector3(93.6, 7.6, -1.6), 70.0],
	"above": [Vector3(20.0, 17.5, 8.0), Vector3(29.0, 9.0, -4.0), 65.0],
}
const SKINS := ["brick", "lime_wash", "brick"]

var rain := KvRain.new()
var cam := Camera3D.new()
var lane := KvLane.new()


func _ready() -> void:
	Graphics.set_process(false)
	RenderingServer.render_loop_enabled = not "--bare" in OS.get_cmdline_user_args()
	var args := OS.get_cmdline_user_args()
	var arg := func(n: String, d: String) -> String:
		var i := args.find(n)
		return args[i + 1] if i >= 0 and i + 1 < args.size() else d
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if "--dry" in args else Viewport.MSAA_2X
	rain.level = int(arg.call("--level", "1")) as KvRain.Level
	rain.weather({"rain": float(arg.call("--rain", "0.85")), "wind": 4.0, "wind_dir": 75.0, "fog": 90.0})
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # or it slides from place to place
	add_child(cam)
	cam.current = true
	get_viewport().use_debanding = false
	if "--dry" in args:
		rain.setup(KvLanePlan.make())
		add_child(rain)
		get_tree().quit(await _dry())
		return
	var back: String = arg.call("--back", "")              # with it the lane is a finished picture, and only rain is drawn anew
	if back == "":
		_sky()
		add_child(lane)
		_skins()
	else:
		lane.lamps = false
		lane.solid = false
		add_child(lane)
		_flat(back)
	rain.setup(lane.plan)
	add_child(rain)
	var dir: String = arg.call("--out", "user://rain")
	DirAccess.make_dir_recursive_absolute(dir)
	rain.visible = not "--bare" in args
	if arg.call("--film", "") != "":
		await _film(arg.call("--film", ""), dir, float(arg.call("--seconds", "20")), int(arg.call("--fps", "24")))
	else:
		for v: String in arg.call("--views", ",".join(VIEWS.keys())).split(","):
			_look(v.trim_suffix("_still"))
			rain.weather({"quiet_minute": v.ends_with("_still")})
			if "--bare" in args:                       # slow surfaces: draw exactly one picture
				for i in 4:
					await get_tree().process_frame
				RenderingServer.force_draw()
			else:
				for i in 14:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(dir.path_join(v + ".png"))
			print("RAIN %s: %d draws" % [v, rain.draws()])
	get_tree().quit()


func _look(v: String) -> void:
	cam.position = VIEWS[v][0]
	cam.look_at(VIEWS[v][1])
	cam.fov = VIEWS[v][2]


func _film(v: String, dir: String, seconds: float, fps: int) -> void:
	_look(v)
	rain.set_process(false)
	for i in int(seconds * fps):
		rain._process(1.0 / fps)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("f%04d.jpg" % i), 0.93)


## Surfaces of K-05, wet, by place: enough to see rain in front of.
func _skins() -> void:
	KvSurfaces.rain(0.8)
	var n := 0
	for i in lane.find_children("*", "MeshInstance3D", true, false):
		if i.mesh is ArrayMesh:
			var ground: bool = i.get_meta("group", "") == "ground"
			i.material_override = KvSurfaces.material("slab" if ground else SKINS[n % 3], true)
			n += 0 if ground else 1


## The lane as a finished picture (made with --bare, same view): it still hides the rain behind walls, but costs nothing.
func _flat(file: String) -> void:
	var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode unshaded, fog_disabled; uniform sampler2D back : source_color, filter_nearest; void fragment() { ALBEDO = texture(back, SCREEN_UV).rgb; }"
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("back", ImageTexture.create_from_image(Image.load_from_file(file)))
	for i in lane.find_children("*", "MeshInstance3D", true, false):
		i.material_override = m
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.075, 0.10, 0.125)
	cam.environment = e


func _sky() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.030, 0.045, 0.062)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.56, 0.72)
	e.ambient_light_energy = 0.34
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.25
	e.fog_enabled = true
	e.fog_light_color = Color(0.075, 0.10, 0.125)
	e.fog_density = 0.018
	we.environment = e
	add_child(we)


## Looks with a flat camera into boxes that lie wholly below something: every pixel must stay black. Then into the open
## lane, where it must not. The world itself isn't drawn, only the rain.
func _dry() -> int:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	cam.environment = e
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	rain.glass = false
	rain.set_process(false)                                # fixed steps: the same picture on a slow machine
	rain.sky_light = Color.WHITE
	rain.weather({"rain": 1.0, "wind": 12.0})
	for n in ["ground", "drips", "runs"]:                 # these belong to edges and floors
		if rain._meshes.has(n):
			rain._meshes[n].scale = Vector3.ONE
			rain._meshes[n].layers = 2
	cam.cull_mask = 1
	var bad := 0
	var boxes := 0
	var plan := KvLanePlan.make()
	for b in plan.blocks:
		if b.name not in ["roof", "awning", "wing roof", "gallery", "iron landing", "plank", "tin cover", "ledge"]:
			continue
		var x := (b.lo.x + b.hi.x) * 0.5
		var z := (b.lo.z + b.hi.z) * 0.5
		var low: float = minf(minf(b.bottom(b.lo.x, b.lo.z), b.bottom(b.hi.x, b.hi.z)), minf(b.bottom(b.lo.x, b.hi.z), b.bottom(b.hi.x, b.lo.z)))
		boxes += 1
		var n := await _drops_in(Vector3(b.lo.x, low - 1.6, b.lo.z), Vector3(b.hi.x, low, b.hi.z))
		if n > 0:
			bad += 1
			print("DRY CHECK: %d dots of rain below %s at %.1f, %.1f" % [n, b.name, x, z])
	var open := await _drops_in(Vector3(30, 4.0, -1.0), Vector3(34, 6.0, 1.0))
	print("DRY CHECK: %d places, %d with rain below. Open lane: %d dots. %s" % [boxes, bad, open, "PASS" if bad == 0 and open > 200 else "FAIL"])
	return 0 if bad == 0 and open > 200 else 1


func _drops_in(lo: Vector3, hi: Vector3) -> int:
	var s := hi - lo
	cam.near = 0.05
	cam.far = 0.05 + s.z
	cam.position = Vector3((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, hi.z + 0.05)
	cam.rotation = Vector3.ZERO
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	await RenderingServer.frame_post_draw
	var view := Vector2(get_viewport().get_texture().get_image().get_size())      # the real picture, not the size of the menus
	cam.size = maxf(s.y, s.x * view.y / view.x)
	var most := 0
	for i in 9:                                            # eight moments of rain
		rain._process(0.137)
		await RenderingServer.frame_post_draw
		if i == 0:
			continue
		var img := get_viewport().get_texture().get_image()
		var whole := img.duplicate()
		img.convert(Image.FORMAT_L8)
		assert(Vector2(img.get_size()) == view, "the picture changed its size")
		var half := Vector2(s.x, s.y) / (cam.size * Vector2(view.x / view.y, 1.0)) * 0.5
		var r := Rect2i(Vector2i((Vector2(0.5, 0.5) - half) * view), Vector2i(half * 2.0 * view)).intersection(Rect2i(Vector2i.ZERO, Vector2i(view)))
		var data := img.get_region(r).get_data()
		most = maxi(most, data.size() - data.count(0))
		if most > 0 and OS.get_cmdline_user_args().has("--save"):
			whole.save_png("user://dry_%d_%d_%d.png" % [roundi(lo.x * 100), roundi(lo.z * 100), i])
			print("  box ", lo, hi, " brightest ", Array(data).max(), " region ", r)
	return most
