extends Node3D
## The Stopped (K-34) one beside the other: the real bodies of KvStoppedLook, and above them the light figures.
##   … res://tests/tools/kv_stopped_render.tscn -- --out <dir> [--from 0] [--k 1.0] [--light]


func _ready() -> void:
	KvSurfaces.unpack = true
	var args: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(args.get("out", "user://shots"))
	var k := float(args.get("k", 1.0))
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.11, 0.13)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.8, 0.95)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = e
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-0.8, 0.5, 0)
	add_child(moon)
	KvBody.rain = 0.0
	var from := int(args.get("from", 0))
	var figures: Node3D
	if args.has("light"):
		figures = load("res://game/kv/world/stopped/kv_stopped_figures.gd").new()
		add_child(figures)
		figures.begin()
	for n in 10:
		var i := from + n
		var at := Vector3((n % 10) * 1.35, 0, 0)
		var yaw := 0.45 if n % 2 else -0.35
		var b := KvBody.new()
		b.who = KvStoppedLook.look_of(i).body
		b.steps.ground = func(_q: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
		add_child(b)
		KvStoppedLook.dress(b, i)
		var pace: float = KvStoppedLook.look_of(i).pace * (1.0 - k)
		var way := Vector3(sin(yaw), 0, cos(yaw))
		b.place(at - way * pace * 3.0, yaw)
		for j in 180:
			KvStoppedLook.pose(b, i, k)
			b.move(1.0 / 60, at - way * pace * (179 - j) / 60.0, yaw, way * pace)
		for w in KvPasserLook.carried(KvStoppedLook.look_of(i)):
			var t := KvPasserThing.make(w)
			b.add_child(t)
			t.transform = KvPasserLook.place(b, KvStoppedLook.look_of(i), w)
		if figures:
			figures.one(i, Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, 2.5, 0)), b.steps.phase, 1.0 - k)
	if figures:
		figures.end()
		figures.light([], e, moon)
	var cam := Camera3D.new()
	cam.position = Vector3(6.1, 2.2 if figures else 1.15, 14.0 if figures else 11.0)
	cam.fov = float(args.get("fov", 17.0 if figures else 9.5))
	cam.position.x += float(args.get("x", 0.0))
	cam.position.y += float(args.get("y", 0.0))
	add_child(cam)
	cam.make_current()
	for i in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out + "/stopped_%d.png" % from)
	get_tree().quit()
