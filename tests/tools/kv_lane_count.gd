extends Node3D
## What a phone draws of 14 houses in the grey lane (K-11, chapter 46's table): from every 2 m, in 8 directions.
## The houses of the app, or with --in others that are packed.
##   … kv_lane_count.tscn -- [--in <dir>] [--level weak|middle|strong] [--out <dir for pictures>] [--shots "12,0;40,4"]
## Needs a picture (xvfb), because the engine itself counts. Prints the worst place for houses, and for the things in them.

const ALLOWED := {"weak": [87, 53, 30, 18], "middle": [247, 105, 80, 38], "strong": [630, 172, 225, 85]}      ## houses: thousands of triangles, draws; things: the same

var _houses: Array[KvHouse] = []


func _arg(n: String, d: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(n)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else d


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Graphics.set_process(false)
	KvSurfaces.unpack = true
	RenderingServer.render_loop_enabled = false
	var level := _arg("--level", "weak")
	KvHouse.level = level
	get_viewport().mesh_lod_threshold = {"weak": 4.0, "middle": 2.0, "strong": 1.0}[level] * get_viewport().size.x / 1280.0      # as on a screen of 1280
	var lane := KvLane.new()
	lane.lamps = false
	lane.solid = false
	add_child(lane)
	for h: Dictionary in lane.plan.data.plots:
		for m: MeshInstance3D in lane.find_children("*", "MeshInstance3D", true, false):
			if m.get_meta("group", "") == h.id:
				m.visible = false
		var house := KvHouse.read(_arg("--in", KvLanePlan.HOUSES.trim_suffix("/")) + "/" + h.id)
		if house == null:
			continue
		house.position = Vector3(h.x0, h.floor, -KvLanePlan.HALF) if h.side == "N" else Vector3(h.x1, h.floor, KvLanePlan.HALF)
		house.rotation.y = 0.0 if h.side == "N" else PI
		add_child(house)
		_houses.append(house)
	var cam := Camera3D.new()
	cam.fov = 75.0 / 16.0 * 9.0 * 1.2
	cam.far = 400.0
	add_child(cam)
	cam.make_current()
	var pictures := _arg("--out", "")
	if pictures != "":
		await _pictures(cam, lane, pictures)
		get_tree().quit()
		return
	for m: Node3D in lane.find_children("*", "MeshInstance3D", true, false):
		m.visible = false
	await _settle()
	var worst := {"houses": [0, 0, ""], "things": [0, 0, ""]}
	var draws := {"houses": 0, "things": 0}
	var sum := 0
	var n := 0
	for x in range(-10, 112, 2):
		for turn in 8:
			var eye := Vector3(x, lane.plan.street(x) + 1.65, 0)
			cam.position = eye
			cam.rotation = Vector3(0, turn * TAU / 8, 0)
			_look(eye)
			await get_tree().process_frame
			_things(false)
			RenderingServer.force_draw(false)
			RenderingServer.force_draw(false)
			var a := _count()
			_look(eye)
			RenderingServer.force_draw(false)
			var b := _count()
			sum += a[0]
			n += 1
			for k: Array in [["houses", a[0], a[1]], ["things", b[0] - a[0], b[1] - a[1]]]:
				if k[1] > worst[k[0]][0]:
					worst[k[0]] = [k[1], k[2], "x %d, turned %d" % [x, turn * 45]]
				draws[k[0]] = maxi(draws[k[0]], k[2])
	var to: Array = ALLOWED[level]
	print("LANE %s: houses %d triangles of %d,000, at %s, on average %d; %d draws of %d" % [level, worst.houses[0], to[0], worst.houses[2], sum / n, draws.houses, to[1]])
	print("LANE %s: things %d triangles of %d,000, at %s; %d draws of %d" % [level, worst.things[0], to[2], worst.things[2], draws.things, to[3]])
	get_tree().quit()


func _look(eye: Vector3) -> void:
	for h in _houses:
		h.look_from(h.to_local(eye))


func _things(on: bool) -> void:
	for h in _houses:
		for p: String in h.parts:
			if p.begins_with("furniture") or p.begins_with("small") or p == "outside":
				h.parts[p].visible = h.parts[p].visible and on


func _count() -> Array:
	var v := get_viewport().get_viewport_rid()
	return [RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)]


## "x,turn in eighths[,z[,metres above the street]]" for each picture; with and without the hiding blocks, which must look the same.
func _pictures(cam: Camera3D, lane: KvLane, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	KvLane.daylight(self)
	lane._ramps.call_deferred()
	for shot in _arg("--shots", "4,6;30,2;60,6").split(";"):
		var q := shot.split_floats(",")
		var z: float = q[2] if q.size() > 2 else 0.0
		cam.position = Vector3(q[0], lane.plan.street(q[0]) + (q[3] if q.size() > 3 else 1.65), z)
		cam.rotation = Vector3(0, q[1] * TAU / 8, 0)
		_look(cam.position)
		var before: Image
		for hide: bool in [true, false]:
			get_viewport().use_occlusion_culling = hide
			await get_tree().process_frame
			await _settle()
			var got := get_viewport().get_texture().get_image()
			if hide:
				before = got
			else:
				print("SHOT %s: %d dots differ" % [shot, _differ(before, got)])
			got.save_png("%s/%s_%s.png" % [dir, shot.replace(",", "_"), "hidden" if hide else "all"])
			print("SHOT %s hiding %s: %s" % [shot, hide, _count()])


## The engine gets the hiding blocks ready beside the drawing: without some frames of patience it hides nothing yet.
func _settle() -> void:
	for i in 30:
		RenderingServer.force_draw()
		OS.delay_msec(3)
		await get_tree().process_frame


func _differ(a: Image, b: Image) -> int:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var p := a.get_data()
	var q := b.get_data()
	var n := 0
	for i in range(0, p.size(), 3):
		if absi(p[i] - q[i]) + absi(p[i + 1] - q[i + 1]) + absi(p[i + 2] - q[i + 2]) > 24:
			n += 1
	return n
