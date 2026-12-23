extends Node3D
## Pictures of our own stored light (K-02).
##   … kv_light_render.tscn -- --in <folder of calc.py> --place room|lane14 --out <dir> [--shots corner_dark,corner_one,…] [--no-shine]

const NAMES := {"floor": "boards", "table": "boards", "leg": "boards", "crate": "boards", "ceiling": "lime_wash", "pillar": "brick", "street": "slab", "yard": "slab", "": "lime_wash"}
const EYES := {
	"corner": [Vector3(3.0, 1.45, -0.9), Vector3(0.4, 0.75, -3.1), 62.0],
	"room": [Vector3(3.9, 1.6, -0.35), Vector3(1.2, 0.9, -2.6), 75.0],
	"edge": [Vector3(3.0, 0.75, -2.0), Vector3(3.75, 0.1, -3.0), 55.0],
	"near": [Vector3(31.0, 3.3 + 1.0, 0.9), Vector3(33.0, 3.25, -0.4), 60.0],
	"far": [Vector3(20.0, 2.9 + 1.6, 0.4), Vector3(40.0, 4.3, -0.2), 55.0],
}
var light: KvStoredLight
var real: Array[OmniLight3D] = []


func _ready() -> void:
	Graphics.set_process(false)
	RenderingServer.render_loop_enabled = false
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().scaling_3d_scale = 1.0
	var args := OS.get_cmdline_user_args()
	var arg := func(n: String, d: String) -> String:
		var i := args.find(n)
		return args[i + 1] if i >= 0 and i + 1 < args.size() else d
	var id: String = arg.call("--place", "room")
	var src: String = arg.call("--in", "").path_join(id)
	var place: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + ".json"))
	light = KvStoredLight.read(src)
	var mats: Array[ShaderMaterial] = []
	var meshes := light.mesh_of(place.blocks, NAMES)
	for what: String in meshes:
		var m := KvSurfaces.material(what, true, false, true)
		light.give_to(m)
		mats.append(m)
		var i := MeshInstance3D.new()
		i.mesh = meshes[what]
		i.material_override = m
		add_child(i)
	for l: Dictionary in place.lamps:
		var o := OmniLight3D.new()
		o.position = Vector3(l.at[0], l.at[1], l.at[2])
		KvStoredLight.dress(o, l.lumen, l.kelvin)
		o.omni_range = l.get("reach", sqrt(float(l.lumen) / (TAU * 2.0) / 0.03))
		o.shadow_enabled = id == "room"
		o.set_meta("group", l.group)
		o.visible = not "--no-shine" in args
		add_child(o)
		real.append(o)
		var bulb := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = l.get("size", 0.04)
		ball.height = ball.radius * 2.0
		bulb.mesh = ball
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(1.0, 0.85, 0.6)
		bulb.material_override = glow
		bulb.position = o.position
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bulb)
		bulb.set_meta("group", l.group)
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.near = 0.03
	add_child(cam)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.03, 0.045)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.56, 0.72)
	e.ambient_light_energy = 0.03
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = float(arg.call("--exposure", "1.3"))
	cam.environment = e
	var dir: String = arg.call("--out", "user://light")
	DirAccess.make_dir_recursive_absolute(dir)
	for shot: String in arg.call("--shots", "corner_all").split(","):
		var eye: Array = EYES[shot.get_slice("_", 0)]
		var how := shot.get_slice("_", 1)
		cam.position = eye[0]
		cam.look_at(eye[1])
		cam.fov = eye[2]
		for g: String in light.groups():
			light.set_level(g, {"dark": 0.0, "one": 1.0 if g == "oil" else 0.0, "bulb": 1.0 if g == "bulb" else 0.0}.get(how, 1.0))
		light.step(1.0)
		for o in get_children():
			if o.has_meta("group"):
				var on := light.levels[light._ids[o.get_meta("group")]] > 0.0
				o.visible = on and (o is MeshInstance3D or not "--no-shine" in args)
		for m in mats:
			m.set_shader_parameter("wet", 0.8 if how in ["rain", "wet"] else 0.0)
		for i in 3:
			await get_tree().process_frame
		RenderingServer.force_draw()
		get_viewport().get_texture().get_image().save_png(dir.path_join(shot + ".png"))
		print("LIGHT PICTURE ", shot)
	get_tree().quit()
