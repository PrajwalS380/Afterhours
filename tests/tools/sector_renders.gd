extends Node
## Hero renders of the Harbour District, one per sector, for the owner's review (LC-002 AC3, D-1055).
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/sector_renders.tscn -- --out /tmp/sectors [--only docks] [--tier low|medium|high]
##     [--shots "road,96,1.7,112,104,3,200;crossing,92,1.7,-92,40,4,-40"]   (any spot; map coordinates)
## Each shot is at eye height on the street, looking into the sector, in the match's rain and night.

const Cmdline := preload("res://game/core/cmdline.gd")
## Where to stand in each sector (offset from its centre) and where to look (offset from its centre).
const VIEWS := {
	"warehouses": [Vector3(-10, 1.7, 0), Vector3(-45, 4, -40)],
	"metro": [Vector3(15, 1.7, 5), Vector3(0, 5, -45)],
	"rooftops": [Vector3(25, 1.7, 30), Vector3(0, 7, -10)],
	"apartments": [Vector3(-20, 1.7, 0), Vector3(-50, 4, -45)],
	"market": [Vector3(15, 1.7, 45), Vector3(0, 2, 0)],
	"nightclub": [Vector3(30, 1.7, 30), Vector3(0, 4, -15)],
	"containers": [Vector3(0, 1.7, 0), Vector3(-30, 3, -30)],
	"fish_market": [Vector3(20, 1.7, 40), Vector3(0, 3, -10)],
	"docks": [Vector3(-10, 1.7, 0), Vector3(-45, 4, -40)],
}


static func out_dir(args: Dictionary) -> String:
	return str(args.get("out", "user://sectors"))


static func out_path(dir: String, tier: String, id: String) -> String:
	return dir.path_join("%s_%s.png" % [tier, id])


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://sectors"))
	DirAccess.make_dir_recursive_absolute(out)
	var tier := str(args.get("tier", "medium"))
	Settings.set_value("graphics", "quality_tier", tier)
	Graphics.refresh()
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	map.palette.night_environment()
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 900.0
	add_child(cam)
	cam.make_current()
	var env: Environment = null
	for n in map.find_children("*", "WorldEnvironment", true, false):
		env = (n as WorldEnvironment).environment
	var weather := Weather.new()
	weather.camera = cam
	weather.environment = env
	add_child(weather)
	Graphics.apply(self)
	var only := str(args.get("only", ""))
	if only == "shots":   # CBT-017: a rifle firing at a container stack, seen from the side
		var lad: Ladder = map.ladders[0]
		var away := lad.global_transform.basis.z
		var shooter: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
		add_child(shooter)
		shooter.global_position = lad.global_position + away * 14.0 + lad.global_transform.basis.x * 3.0
		shooter.give_weapon(preload("res://game/data/weapons/kestrel_ar.tres"))
		var fx := ShotFx.new()
		add_child(fx)
		fx.watch([shooter])
		fx.flash_time = 30.0     # software rendering is slow: hold the flash and slow the tracer for the picture
		fx.tracer_speed = 20.0
		var yaw := atan2(away.x, away.z)   # face the stack
		cam.global_position = shooter.global_position + lad.global_transform.basis.x * 4.5 + away * 3.0 + Vector3(0, 1.5, 0)
		cam.look_at(shooter.global_position.lerp(lad.global_position, 0.45) + Vector3(0, 1.4, 0))
		var cmd := InputCommand.new()
		cmd.yaw = yaw
		cmd.pitch = -0.02
		cmd.buttons = InputCommand.Flag.FIRE
		for i in 30:
			await get_tree().physics_frame
			cmd.tick = i
			shooter.apply_command(cmd, 1.0 / 30.0)
			if i >= 8 and fx._light_left.any(func(t: float) -> bool: return t > 0.0) \
					and fx._tracer_state.any(func(t: Array) -> bool: return not t.is_empty()):
				break
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out_path(out, tier, "shots"))
		print("saved shots")
		get_tree().quit()
		return
	if args.has("shots"):   # any spot in the district: name,eye x,y,z,look-at x,y,z;…  (fastest: no walk round, no slow exit)
		for shot: String in str(args.shots).split(";", false):
			var p := shot.split(",")
			cam.look_at_from_position(Vector3(float(p[1]), float(p[2]), float(p[3])), Vector3(float(p[4]), float(p[5]), float(p[6])))
			for f in 12:
				await get_tree().process_frame
			print("DRAWS %s %d" % [p[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			get_viewport().get_texture().get_image().save_png(out_path(out, tier, p[0]))
		OS.kill(OS.get_process_id())
		return
	if only in ["street", "building", "stall", "parking", "fish", "train", "boat", "crane"]:
		if map.metro_train:
			map.metro_train.visible = true   # D-1220 / D-1218 / D-1233 / D-1235
		var mc := HarbourMap.sector_center("market")
		var nc := HarbourMap.sector_center("nightclub")
		var fc := HarbourMap.sector_center("fish_market")
		var mt := HarbourMap.sector_center("metro") + Vector3(0, 0, -45)
		var cr := HarbourMap.sector_center("containers") + Vector3(40, 0, -80)
		var bt := Vector3(HarbourMap.sector_center("docks").x + 30, 0, HarbourMap.WATER_Z + 15 + 22)
		var at := {"street": Vector3(92.0, 1.7, 118.0), "building": Vector3(-60.0, 1.7, -75.0),
			"stall": mc + Vector3(30.4, 1.55, 3.6), "parking": nc + Vector3(-45.5, 1.6, 39.0), "fish": fc + Vector3(-15.2, 1.65, -7.2), "train": mt + Vector3(-23.0, 1.7, -7.6), "boat": bt + Vector3(-4.5, 2.6, -8.5), "crane": cr + Vector3(-22.0, 1.7, 26.0)}[only] as Vector3
		var look := {"street": Vector3(100.0, 0.0, 100.0), "building": Vector3(-60.0, 3.0, -62.0),
			"stall": mc + Vector3(32.0, 1.2, 0.0), "parking": nc + Vector3(-36.0, 0.7, 46.0), "fish": fc + Vector3(-17.0, 1.0, -10.0), "train": mt + Vector3(-29.0, 1.6, -13.0), "boat": bt + Vector3(0, -0.4, 0.5), "crane": cr + Vector3(0, 10.0, 0)}[only] as Vector3
		if args.has("at"):
			var v := str(args.at).split_floats(",")
			at = Vector3(v[0], v[1], v[2])
		if args.has("look"):
			var v := str(args.look).split_floats(",")
			look = Vector3(v[0], v[1], v[2])
		cam.global_position = at
		cam.look_at(look)
		if args.has("lamp"):   # inspection only: a fill light at the camera to see detail in dark scenes
			var fill := OmniLight3D.new()
			fill.omni_range = 30.0
			fill.light_energy = 2.0
			add_child(fill)
			fill.global_position = at + Vector3(0, 1.0, 0)
		for f in 30:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out_path(out, tier, only))
		print("saved ", only)
		get_tree().quit()
		return
	if only == "cargo":   # D-1234 / D-1241: one of each model with this prefix, close up
		var picked := {}
		for m: Dictionary in map.models:
			if str(m.id).begins_with(str(args.get("prefix", "cargo"))) and not picked.has(m.id) and m.sector == str(args.get("sector", "warehouses")):
				picked[m.id] = m
		var n := 0
		for id: String in picked:
			var m: Dictionary = picked[id]
			var xf: Transform3D = m.xf
			var off := xf.basis.orthonormalized() * Vector3(float(args.get("dx", 2.6)), 0, float(args.get("dz", 3.2)))
			cam.global_position = xf.origin + off + Vector3(0, float(args.get("dy", 1.7)), 0)
			cam.look_at(xf.origin + Vector3(0, 0.6 if str(args.get("prefix", "cargo")) == "cargo" else 0.0, 0))
			for f in 30:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [tier, id]))
			n += 1
		print("saved cargo ", n)
		get_tree().quit()
		return
	if only == "ladder":   # CBT-001: a container stack with its ladder, close up
		var c := HarbourMap.sector_center("containers")
		var lad: Ladder = map.ladders[0]
		cam.global_position = lad.global_position + lad.global_transform.basis.z * 7.0 + lad.global_transform.basis.x * 3.0 + Vector3(0, 1.7, 0)
		cam.look_at(lad.global_position + Vector3(0, 2.6, 0))
		for i in 40:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_ladder.png" % tier))
		print("saved ladder")
		get_tree().quit()
		return
	if only == "road":   # tuning shot: on the west road looking north along the lamps
		cam.global_position = Vector3(-97, 1.7, 30)
		cam.look_at(Vector3(-100, 1.0, -60))
		for i in 40:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_road.png" % tier))
		print("saved road")
		get_tree().quit()
		return
	for id in VIEWS:
		if only != "" and id != only:
			continue
		var c := HarbourMap.sector_center(id)
		cam.global_position = c + VIEWS[id][0]
		cam.look_at(c + VIEWS[id][1])
		for i in 40:
			await get_tree().process_frame
		var path := out.path_join("%s_%s.png" % [tier, id])
		get_viewport().get_texture().get_image().save_png(path)
		print("saved ", path)
	get_tree().quit()
