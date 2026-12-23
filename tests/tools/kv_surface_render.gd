extends Node3D
## Pictures of our surfaces (K-05, chapter 48) in lamp light.
##   … kv_surface_render.tscn -- --out <dir> [--only brick,slab] [--shots dry,wet,30cm,3cm,far]
## Three distances: 2 m, 30 cm, 3 cm. Four states: dry, damp, wet, standing. Also a wall of 10 × 6 m, to look for repeats.

const FLOORS := ["slab", "boards", "grindstone", "granite_sett", "mud", "patched_concrete"]
const STATES := {"dry": 0.0, "damp": 0.35, "wet": 0.75, "standing": 1.0}


func _ready() -> void:
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().texture_mipmap_bias = 0.0
	var args := OS.get_cmdline_user_args()
	var arg := func(n: String, d: String) -> String:
		var i := args.find(n)
		return args[i + 1] if i >= 0 and i + 1 < args.size() else d
	var dir: String = arg.call("--out", "user://surfaces")
	DirAccess.make_dir_recursive_absolute(dir)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.065, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.62, 0.8)
	e.ambient_light_energy = 0.18
	e.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	var lamp := SpotLight3D.new()
	lamp.light_color = Color(1.0, 0.8, 0.56)
	lamp.light_energy = 9.0
	lamp.spot_range = 9.0
	lamp.spot_angle = 62
	lamp.light_size = 0.05
	lamp.shadow_enabled = true
	add_child(lamp)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.55, 0.75, 1.0)
	fill.light_energy = 0.35
	fill.omni_range = 9.0
	add_child(fill)
	var cam := Camera3D.new()
	cam.near = 0.005
	cam.fov = 40
	add_child(cam)
	RenderingServer.render_loop_enabled = false
	var wanted: PackedStringArray = arg.call("--shots", "dry,damp,wet,standing,30cm,3cm,30cm_wet,far").split(",")
	var behind := MeshInstance3D.new()                   # something to see through glass
	behind.mesh = BoxMesh.new()
	behind.mesh.size = Vector3(3, 3, 0.2)
	behind.position = Vector3(0, 1.6, -0.5)
	behind.material_override = KvSurfaces.material("brick", true, true)
	add_child(behind)
	var sheet := MeshInstance3D.new()
	add_child(sheet)
	for n: String in KvSurfaces.LIST:
		if n not in arg.call("--only", n).split(","):
			continue
		var is_floor := n in FLOORS
		var q := PlaneMesh.new()
		q.size = Vector2(10, 6)
		q.orientation = PlaneMesh.FACE_Y if is_floor else PlaneMesh.FACE_Z
		sheet.mesh = q
		sheet.position = Vector3.ZERO if is_floor else Vector3(0, 1.6, 0)
		var m := KvSurfaces.material(n, true, true)
		sheet.material_override = m
		var look := Vector3(0.12, 0, 0.1) if is_floor else Vector3(0.12, 1.55, 0)
		var away := Vector3(0.0, 0.62, 0.78) if is_floor else Vector3(0.35, 0.05, 0.93)
		lamp.position = look + (Vector3(-1.6, 1.7, -1.3) if is_floor else Vector3(-1.7, 1.5, 0.9))
		lamp.look_at(look)
		fill.position = look + (Vector3(2, 2, 2) if is_floor else Vector3(2, 0.5, 3))
		var shots := []
		var near := clampf(KvSurfaces.LIST[n].metres * 0.8, 0.3, 2.0)       # a cup isn't looked at from 2 m
		behind.visible = KvSurfaces.LIST[n].has("glass")
		for s: String in STATES:
			shots.append([s, near, STATES[s]])
		shots.append_array([["30cm", 0.3, 0.0], ["3cm", 0.045, 0.0], ["30cm_wet", 0.3, 0.75], ["far", 9.0, 0.0]])
		for s: Array in shots:
			if s[0] not in wanted:
				continue
			m.set_shader_parameter("wet", s[2])
			cam.look_at_from_position(look + away.normalized() * s[1], look)
			lamp.light_energy = 5.5 if s[0] != "far" else 26.0
			lamp.spot_range = 9.0 if s[0] != "far" else 20.0
			if s[0] == "far":
				lamp.position = look + (Vector3(-4, 6, -3) if is_floor else Vector3(-3, 3, 7))
				lamp.look_at(look)
			for i in 3:
				await get_tree().process_frame
			RenderingServer.force_draw()
			get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [n, s[0]]))
	print("SURFACES DONE")
	get_tree().quit()
