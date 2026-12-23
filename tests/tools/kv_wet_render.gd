extends Node3D
## Wet ground in the first lane (K-15): the same place after 0, 3 and 10 minutes of heavy rain.
##   … kv_wet_render.tscn -- --out <dir> [--views street,low,drain,court] [--minutes 0,3,10] [--level 0|1|2] [--people]

const VIEWS := {
	"street": [Vector3(27.0, 4.75, 0.2), Vector3(37.0, 3.6, -0.1), 62.0],
	"low": [Vector3(29.5, 3.55, 0.3), Vector3(36.0, 3.15, -0.1), 60.0],
	"down": [Vector3(66.0, 5.7, 0.4), Vector3(52.0, 3.6, 0.0), 62.0],
	"drain": [Vector3(29.6, 3.75, 0.7), Vector3(28.3, 2.75, 1.42), 50.0],
	"court": [Vector3(41.0, 5.1, -2.0), Vector3(48.0, 3.4, -7.5), 68.0],
	"above": [Vector3(30.0, 11.5, 0.2), Vector3(34.0, 3.2, -0.1), 60.0],
}
const SKINS := ["brick", "lime_wash", "brick", "damp_stained", "painted_brick"]

var rain := KvRain.new()
var wet := KvWet.new()
var cam := Camera3D.new()
var lane := KvLane.new()


func _ready() -> void:
	Graphics.set_process(false)
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	var arg := func(n: String, d: String) -> String:
		var i := args.find(n)
		return args[i + 1] if i >= 0 and i + 1 < args.size() else d
	var dir: String = arg.call("--out", "user://wet")
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().msaa_3d = Viewport.MSAA_2X
	get_viewport().use_debanding = false
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.current = true
	_sky()
	lane.solid = false
	add_child(lane)
	rain.level = int(arg.call("--level", "1")) as KvRain.Level
	rain.setup(lane.plan)
	wet.setup(lane.plan, rain.lamps, rain.level)
	_skins()
	add_child(rain)
	add_child(wet)
	rain.set_process(false)
	wet.set_process(false)
	var feet := []
	if "--people" in args:
		feet = [Vector3(34.4, lane.plan.street(34.4), -0.55), Vector3(38.6, lane.plan.street(38.6), 0.35)]
		for f: Vector3 in feet:
			_person(f)
	wet.people(feet)
	var now := 0.0
	for minutes: String in arg.call("--minutes", "0,3,10").split(","):
		var storm := {"rain": 0.0 if float(minutes) == 0.0 else 0.95, "wind": 3.0, "wind_dir": 75.0, "fog": 110.0}
		rain.weather(storm)
		wet.weather({"rain": 1.0})
		while now < float(minutes) * 60.0:
			wet.step(1.0)
			now += 1.0
		for w: ShaderMaterial in lane.find_children("*", "MeshInstance3D", true, false).map(func(i: MeshInstance3D) -> Material: return i.material_override).filter(func(m: Material) -> bool: return m is ShaderMaterial and m.shader.resource_path == KvSurfaces.SHADER):
			w.set_shader_parameter("wet", minf(wet.film, 0.8))
		for v: String in arg.call("--views", "street,drain,court").split(","):
			cam.position = VIEWS[v][0]
			cam.look_at(VIEWS[v][1])
			cam.fov = VIEWS[v][2]
			rain._process(0.21)
			wet._process(0.21)
			for i in 3:
				await get_tree().process_frame
			RenderingServer.force_draw()
			get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [v, minutes]))
			print("WET %s %s min: filled %.2f, film %.2f, draws %d" % [v, minutes, wet.filled, wet.film, 1 if wet._drain.visible else 0])
	get_tree().quit()


func _skins() -> void:
	var n := 0
	for i in lane.find_children("*", "MeshInstance3D", true, false):
		if i.get_meta("group", "") == "ground":
			i.material_override = KvSurfaces.material("slab", true) if "--plain" in OS.get_cmdline_user_args() else wet.ground("slab")
		elif i.mesh is ArrayMesh:
			i.material_override = KvSurfaces.material(SKINS[n % SKINS.size()], true)
			n += 1


func _person(at: Vector3) -> void:
	var i := MeshInstance3D.new()
	i.mesh = CapsuleMesh.new()
	i.mesh.radius = 0.21
	i.mesh.height = 1.7
	i.position = at + Vector3(0, 0.85, 0)
	i.material_override = StandardMaterial3D.new()
	i.material_override.albedo_color = Color(0.12, 0.1, 0.1)
	add_child(i)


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
