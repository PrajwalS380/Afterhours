extends Node
## C-10: can you see a player in the darkest clothes 25 m away, in every sector of the Harbour, without turning the
## brightness up? Draws each view with and without them and measures how much they differ from what is behind.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/seen_render.tscn -- --out /tmp/seen [--tier medium] [--far 25] [--only market] [--around]
## A line per view: how bright the person and the wall or road behind them are (0 to 255), and the whole picture's middle.
## --around instead looks north, east, south and west from each spot: a moon that moved is not judged by one side.

const Cmdline := preload("res://game/core/cmdline.gd")
const Renders := preload("res://tests/tools/sector_renders.gd")
const Look := preload("res://game/actors/player.tscn")
const DARKEST := {"jacket": Color("1d2230"), "trousers": Color("14161c")}
const SIDES := {"north": Vector3(0, 0, -1), "east": Vector3(1, 0, 0), "south": Vector3(0, 0, 1), "west": Vector3(-1, 0, 0)}
const TURNS := [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2, 3.1]


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://seen"))
	DirAccess.make_dir_recursive_absolute(out)
	Settings.set_value("graphics", "quality_tier", str(args.get("tier", "medium")))
	Graphics.refresh()
	Graphics.set_process(false)
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	map.palette.night_environment()
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 900.0
	add_child(cam)
	cam.make_current()
	Graphics.apply(self)
	var who: PlayerBody = Look.instantiate()
	who.outfit = DARKEST
	add_child(who)
	who.set_physics_process(false)
	for f in 4:
		await get_tree().physics_frame
	var far := float(args.get("far", 25.0))
	for id: String in Renders.VIEWS:
		if args.has("only") and id != str(args.only):
			continue
		var c := HarbourMap.sector_center(id)
		var eye: Vector3 = c + Renders.VIEWS[id][0]
		var way: Vector3 = Renders.VIEWS[id][1] - Renders.VIEWS[id][0]
		way = Vector3(way.x, 0, way.z).normalized()
		if args.has("around"):
			var sum := 0.0
			var line := ""
			for side: String in SIDES:
				cam.look_at_from_position(eye, eye + SIDES[side] + Vector3(0, 0.05, 0))
				_feed_roads(map)
				var pic := await _picture()
				pic.save_png(out.path_join("%s_%s.png" % [id, side]))
				line += " %s %.1f" % [side, _middle(pic)]
				sum += _middle(pic)
			print("AROUND %s:%s, all %.1f" % [id, line, sum / SIDES.size()])
			continue
		var spot := _open_spot(cam, eye, way, far)
		if spot == Vector3.INF:
			print("SEEN %s: no open spot" % id)
			continue
		who.global_position = spot
		cam.look_at_from_position(eye, spot + Vector3(0, 1.2, 0))
		_feed_roads(map)
		who.visible = true
		var with := await _picture()
		with.save_png(out.path_join(id + ".png"))
		who.visible = false
		var without := await _picture()
		_measure(id, with, without, cam.unproject_position(spot + Vector3(0, 0.95, 0)), 30.0 * 25.0 / far)
	OS.kill(OS.get_process_id())


## The first way to turn from `way` that is open for `far` metres, and the ground there.
func _open_spot(cam: Camera3D, eye: Vector3, way: Vector3, far: float) -> Vector3:
	var space := cam.get_world_3d().direct_space_state
	for t: float in TURNS:
		var to := eye + way.rotated(Vector3.UP, t) * far
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(to + Vector3(0, 0.5, 0), to + Vector3(0, -3, 0), 1))
		if down.is_empty():
			continue
		var g: Vector3 = down.position
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, g + Vector3(0, 1.4, 0), 1)).is_empty() \
				and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, g + Vector3(0, 0.3, 0), 1)).is_empty():
			return g
	return Vector3.INF


func _picture() -> Image:
	for f in 10:
		await get_tree().process_frame
	return get_viewport().get_texture().get_image()


func _measure(id: String, with: Image, without: Image, mid: Vector2, r: float) -> void:
	var on := 0.0
	var behind := 0.0
	var apart := 0.0
	var n := 0
	for y in range(int(mid.y - r), int(mid.y + r)):
		for x in range(int(mid.x - r), int(mid.x + r)):
			var a := with.get_pixel(x, y)
			var b := without.get_pixel(x, y)
			var d := absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
			if d < 0.012:
				continue
			on += a.get_luminance()
			behind += b.get_luminance()
			apart += absf(a.get_luminance() - b.get_luminance())
			n += 1
	n = maxi(n, 1)
	print("SEEN %s: %d dots, person %.1f, behind %.1f, apart %.1f, picture's middle %.1f" % [id, n, on / n * 255.0, behind / n * 255.0, apart / n * 255.0, _middle(without)])


## How bright the middle dot is when all are sorted (0 to 255).
func _middle(pic: Image) -> float:
	var all: Array[float] = []
	for y in range(0, pic.get_height(), 6):
		for x in range(0, pic.get_width(), 6):
			all.append(pic.get_pixel(x, y).get_luminance())
	all.sort()
	return all[all.size() / 2] * 255.0


## Hands the wet road this view's lamps (it normally asks for them a few times a second).
func _feed_roads(map: Node) -> void:
	for r: Node in map.find_children("*", "Node", true, false):
		if r is RoadLights:
			(r as RoadLights)._t = 0.0
			(r as RoadLights)._process(0.0)
