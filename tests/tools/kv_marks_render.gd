extends Node3D
## Pictures of the marks of a house as coloured shapes (K-03): KvMarksShow over Rukmini's house in glassy grey.
##   xvfb-run -a godot --path . --resolution 1280x720 res://tests/tools/kv_marks_render.tscn -- --out <dir> [--only spot,way] [--marks file.json]

const House := preload("res://tests/kv/marks_house.gd")
const SHOTS := {"front": [Vector3(8.5, 6.5, 8.5), Vector3(3, 2.4, -3)], "back": [Vector3(11.5, 7, -14), Vector3(3, 2.4, -5)], "above": [Vector3(3, 17, -3.4), Vector3(3, 0, -4.4)]}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var arg := func(n: String, d: String) -> String:
		var i := args.find(n)
		return args[i + 1] if i >= 0 and i + 1 < args.size() else d
	var dir: String = arg.call("--out", "user://marks")
	DirAccess.make_dir_recursive_absolute(dir)
	var list: Array = House.marks()
	if arg.call("--marks", "") != "":
		list = JSON.parse_string(FileAccess.get_file_as_string(arg.call("--marks", "")))
	var marks := KvMarks.from_json(list)
	for p in marks.problems:
		print("PROBLEM ", p)
	var only: String = arg.call("--only", "")
	add_child(KvMarksShow.make(marks, Array(only.split(",")) if only != "" else []))
	_house()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.07, 0.1, 0.12)
	add_child(env)
	_legend()
	var cam := Camera3D.new()
	cam.fov = 48
	add_child(cam)
	for s: String in SHOTS:
		cam.look_at_from_position(SHOTS[s][0], SHOTS[s][1], Vector3.UP if s != "above" else Vector3.FORWARD)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("marks_%s.png" % s))
	print("MARKS %d shown, %d refused" % [marks.all.size(), marks.problems.size()])
	get_tree().quit()


func _house() -> void:
	for b: Array in [[3, -0.05, -4.5, 6, 0.1, 9], [3, 2.95, -4.5, 6, 0.1, 9], [3, 6.0, -4.5, 6.2, 0.06, 9.2], [0, 3, -4.5, 0.06, 6, 9], [6, 3, -4.5, 0.06, 6, 9],
			[3, -0.5, 1.8, 14, 0.1, 3.2], [2.5, 2.95, 0.45, 3.4, 0.1, 0.9]]:
		var i := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(b[3], b[4], b[5])
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.6, 0.7, 0.75, 0.13)
		mat.render_priority = -1
		i.mesh = m
		i.material_override = mat
		i.position = Vector3(b[0], b[1], b[2])
		add_child(i)


func _legend() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var y := 16.0
	for k: String in KvMarksShow.COLOURS:
		var l := Label.new()
		l.text = "■ " + k
		l.position = Vector2(20, y)
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_color_override("font_color", KvMarksShow.COLOURS[k].lightened(0.15))
		layer.add_child(l)
		y += 34.0
