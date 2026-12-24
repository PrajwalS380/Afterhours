extends Node3D
## The strangers of the lane beside themselves: below the real body, above the light figure in the same step.
##   … res://tests/tools/kv_passers_render.tscn -- --out <dir> [--from 0] [--stand]


func _ready() -> void:
	KvSurfaces.unpack = true
	var args: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(args.get("out", "user://shots"))
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.20, 0.22, 0.25)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.8, 0.95)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = e
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-0.8, 0.5, 0)
	moon.light_energy = 1.0
	add_child(moon)
	var figures := KvPasserFigures.new()
	add_child(figures)
	KvBody.rain = 0.0
	var from := int(args.get("from", 0))
	figures.begin()
	for n in 8:
		var k := from + n
		if k >= KvPasserLook.ALL.size():
			break
		var p: Dictionary = KvPasserLook.ALL[k]
		var at := Vector3(n * 1.5, 0, 0)
		var yaw := 0.6 if n % 2 else -0.6
		var way := Vector3(sin(yaw), 0, cos(yaw))
		var b := KvBody.new()
		b.who = p.body
		b.steps.ground = func(_q: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
		add_child(b)
		KvPasserLook.dress(b, p)
		b.place(at - way * float(p.pace) * 3.0, yaw)
		var pace: float = 0.0 if args.has("stand") else p.pace
		if args.has("stand"):
			b.place(at, yaw)
			b.sit = 1.0 if p.job == "sit" else 0.0
		for i in 180:
			KvPasserLook.hold(b, p)
			b.move(1.0 / 60, at - way * pace * (179 - i) / 60.0, yaw, way * pace)
		for w in KvPasserLook.carried(p):
			var t := KvPasserThing.make(w)
			b.add_child(t)
			t.transform = KvPasserLook.place(b, p, w)
		var walked: float = b.steps.phase * float(KvPasserFigures.told().strides[k])
		figures.person(k, Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, 2.75, 0)), KvPasserFigures.line(k, walked), KvPasserFigures.SIT if p.job == "sit" else KvPasserFigures.STAND, 1.0 if args.has("stand") else 0.0)
	figures.end()
	figures.light([], e, moon)
	figures.skin.set_shader_parameter("wet", 0.0)
	var cam := Camera3D.new()
	cam.position = Vector3(5.2, 2.35, 11.0)
	cam.fov = 29.0
	add_child(cam)
	cam.make_current()
	for i in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out + "/passers_%d.png" % from)
	get_tree().quit()
