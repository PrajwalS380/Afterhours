extends Node
## Draw-call budget per quality tier (GFX-005 AC3). Builds the Harbour on each tier, stands at every sector's
## street view (and each date spot, DATE-006) and counts what the phone would draw; fails if any view goes over `Graphics.PROFILES[tier].draw_calls`.
## Needs a real renderer (not --headless): tools/ci/draw_calls.sh, or by hand
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 320x180 --fixed-fps 30 \
##     res://tests/tools/draw_call_check.tscn [-- --tier low|medium|high] [--places] [--no-occlusion]
## Six frames for each view: what is hidden depends on the frames before, so fewer frames count something else (K-28).
## Prints DRAW CALLS <tier> <sector> <count> per view and DRAW CALL CHECK PASS/FAIL.

const Cmdline := preload("res://game/core/cmdline.gd")
const WheelRide := preload("res://game/scenes/dates/wheel_ride.gd")
const SectorRenders := preload("res://tests/tools/sector_renders.gd")
## Views down the roads between the shop-house rows (D-1280): [eye, look at].
const ROAD_VIEWS := {
	"road_ns_east": [Vector3(96, 1.7, 112), Vector3(104, 3, 200)],
	"road_ns_west": [Vector3(-96, 1.7, -60), Vector3(-104, 3, -200)],
	"road_ew_north": [Vector3(-130, 1.7, -96), Vector3(-260, 3, -104)],
	"road_crossing": [Vector3(92, 1.7, -92), Vector3(40, 4, -40)],
}

## Other modes' places: [name, script, [[eye, look at], …]].
const PLACES := [
	["glass_towers", "res://game/scenes/glass_towers/glass_towers_map.gd", [[Vector3(0, 1.8, 84), Vector3(0, 6, 20)],
		[Vector3(-30, 1.8, 96), Vector3(20, 6, 0)], [Vector3(30, 1.8, -90), Vector3(-20, 6, 0)], [Vector3(-20, 1.8, 17), Vector3(10, 2, -10)]]],
	["last_train", "res://game/modes/last_train/last_train_map.gd", [[Vector3(-30, 2.8, 0), Vector3(30, 2.6, 0)], [Vector3(-30, 5.6, 0), Vector3(30, 5, 0)]]],
	["prison", "res://game/modes/prison/prison_venue.gd", [[Vector3(0, 1.7, 25), Vector3(0, 3, 0)], [Vector3(-11, 1.7, -0.8), Vector3(11, 1.5, -3)]]],
	# D-1594: outside the front door, and in a hall looking through the doors (the layout's number is after the name)
	["heist:0", "res://game/modes/heist/heist_building.gd", [[Vector3(-32, 1.8, -2), Vector3(-10, 3, -4)], [Vector3(-9, 1.8, 9), Vector3(10, 1.5, 2)]]],
	["heist:9", "res://game/modes/heist/heist_building.gd", [[Vector3(32, 1.8, 20), Vector3(5, 3, 5)], [Vector3(-44, 2, 28), Vector3(-10, 4, 5)]]],
	["heist:12", "res://game/modes/heist/heist_building.gd", [[Vector3(-34, 1.8, 12), Vector3(-10, 3, 4)], [Vector3(-19, 1.8, 1), Vector3(-5, 1.5, 8)]]],
	["fight_club", "res://game/modes/fight_club/fight_club_venue.gd", [[Vector3(5, 1.8, 13.5), Vector3(-3, 1.2, -9)]]],
	["fort", "res://game/modes/siege/fort_map.gd", [[Vector3(9, 1.7, -48), Vector3(1, 4.5, -20)], [Vector3(24, 6.8, -29), Vector3(-10, 2, 14)]]],
	["pier_zero", "res://game/modes/territory/territory_map.gd", [[Vector3(-26, 9, 34), Vector3(10, 6, -30)], [Vector3(50, 5, 40), Vector3(0, 4, -10)]]],
]


func _ready() -> void:
	var args := Cmdline.current()
	var own_tier: Variant = Settings.get_value("graphics", "quality_tier")   # put back at the end: settings are saved to disk
	var tiers: Array = [str(args.tier)] if args.has("tier") else ["low", "medium", "high"]
	# The automatic step-down for struggling phones must not run here (D-1597): the software renderer is slow, so halfway
	# through "Medium" it switched to Low and the check then passed scenes it had not really measured.
	Graphics.set_process(false)
	Graphics.ladder.step = 0
	get_viewport().use_occlusion_culling = not args.has("no-occlusion")
	var failed := 0
	for tier: String in tiers:
		Settings.set_value("graphics", "quality_tier", tier)
		Graphics.refresh()
		var budget := int(Graphics.profile().draw_calls)
		if args.has("places"):   # only the match places: a minute instead of ten
			failed += await _places(tier, budget)
			continue
		var level := Node3D.new()
		add_child(level)
		var map := HarbourMap.new()
		level.add_child(map)
		map.build(2026)
		map.palette.night_environment()
		var cam := Camera3D.new()
		cam.fov = 70.0
		cam.far = 900.0
		level.add_child(cam)
		cam.make_current()
		Graphics.apply(level)
		var worst := 0
		for id in SectorRenders.VIEWS:
			var c := HarbourMap.sector_center(id)
			cam.global_position = c + SectorRenders.VIEWS[id][0]
			cam.look_at(c + SectorRenders.VIEWS[id][1])
			for i in 6:
				await get_tree().process_frame
			var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			worst = maxi(worst, calls)
			print("DRAW CALLS %s %s %d" % [tier, id, calls])
			if calls > budget:
				printerr("over budget: %s %s %d > %d" % [tier, id, calls, budget])
				failed += 1
		for id in ROAD_VIEWS:
			cam.global_position = ROAD_VIEWS[id][0]
			cam.look_at(ROAD_VIEWS[id][1])
			for i in 6:
				await get_tree().process_frame
			var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			worst = maxi(worst, calls)
			print("DRAW CALLS %s %s %d" % [tier, id, calls])
			if calls > budget:
				printerr("over budget: %s %s %d > %d" % [tier, id, calls, budget])
				failed += 1
		print("DRAW CALLS %s worst %d (budget %d)" % [tier, worst, budget])
		remove_child(level)
		level.free()
		await get_tree().process_frame
		# Date spots (DATE-006 AC4): from where you arrive, looking all four ways.
		for spot in DateSpots.INFO:
			var place := Node3D.new()
			add_child(place)
			DateSpots.build(place, spot)
			for ride in place.find_children("*", "Node3D", true, false):
				if ride.get_script() == WheelRide:   # it turns by the time of day: every check would see another place
					ride.clock = func() -> float: return 100.0
			var eye := Camera3D.new()
			eye.fov = 70.0
			eye.far = 900.0
			place.add_child(eye)
			eye.make_current()
			Graphics.apply(place)
			for yaw in [0.0, PI / 2, PI, -PI / 2]:
				eye.global_position = DateSpots.spawn(spot, 0) + Vector3(0, 1.6, 0)
				eye.rotation = Vector3(-0.08, yaw, 0)
				for i in 6:
					await get_tree().process_frame
				var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
				print("DRAW CALLS %s date:%s yaw %.1f %d" % [tier, spot, yaw, calls])
				if calls > budget:
					printerr("over budget: %s date:%s %d > %d" % [tier, spot, calls, budget])
					failed += 1
			remove_child(place)
			place.free()
			await get_tree().process_frame
		# The Night Market hub full (HUB-003 AC1): 30 people, from the south arch, the plaza and a stall.
		var hub := Node3D.new()
		add_child(hub)
		HubDistrict.build(hub)
		var rng := RandomNumberGenerator.new()
		rng.seed = 30
		for i in 29:
			var b: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
			b.puppet = true
			b.display_name = "P%d" % i
			hub.add_child(b)
			b.global_position = HubDistrict.clamp_walkable(Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-20, 20)))
			b.emote = HubProtocol.EMOTES[1 + i % (HubProtocol.EMOTES.size() - 1)]
		HubDistrict.add_crowd(hub, func() -> Array: return [])   # the ambient shoppers and the street too (SYS-W11)
		var street := HubDistrict.add_street(hub)
		for i in 300:
			street.step(1.0 / 30.0)        # traffic on the road
		var train := Train.new()             # the train mid-pass in front of the arch (its worst case)
		train.time_source = func() -> float: return Train.PERIOD * 2.0 + 150.0 / Train.SPEED
		hub.remove_child(HubDistrict.add_train(hub))
		train.tracks = {1: Vector3(0, HubDistrict.RAIL_TOP, HubDistrict.RAIL_Z - 1.5), -1: Vector3(0, HubDistrict.RAIL_TOP, HubDistrict.RAIL_Z + 1.5)}
		hub.add_child(train)
		var view := Camera3D.new()
		view.fov = 70.0
		view.far = 900.0
		hub.add_child(view)
		view.make_current()
		Graphics.apply(hub)
		for shot in [[Vector3(0, 2.6, 22.0), Vector3(0, 1.2, 0)], [Vector3(4, 2.4, 5.0), Vector3(-2, 1.0, -8)], [Vector3(-8, 2.2, -14), Vector3(6, 1.0, 4)]]:
			view.global_position = shot[0]
			view.look_at(shot[1])
			for i in 8:
				await get_tree().process_frame
			var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			print("DRAW CALLS %s hub %s %d" % [tier, str(shot[0]), calls])
			if calls > budget:
				printerr("over budget: %s hub %d > %d" % [tier, calls, budget])
				failed += 1
		remove_child(hub)
		hub.free()
		await get_tree().process_frame
		failed += await _places(tier, budget)
	print("DRAW CALL CHECK " + ("PASS" if failed == 0 else "FAIL"))
	Settings.set_value("graphics", "quality_tier", own_tier)
	# D-1590: the engine can deadlock while it shuts down after some of these scenes (every thread idle, for ever), so
	# the process ends itself. The verdict is the PASS/FAIL line above, never the exit code.
	OS.kill(OS.get_process_id())


## The match places in PLACES, one after another. Returns how many views went over the budget.
func _places(tier: String, budget: int) -> int:
	var failed := 0
	# The other modes' places: Glass Towers (D-1579), LAST TRAIN (D-1583), the prison and the fight club.
	for place: Array in PLACES:
		var v: Node3D = (load(place[1]) as GDScript).new()
		if v is LastTrainMap:
			(v as LastTrainMap).time_source = func() -> float: return 46.0   # under way, a bridge coming
		add_child(v)
		if v is GlassTowersMap:
			v.call("build", false, true)
			(v as GlassTowersMap).palette.night_environment()
		elif v is FortMap:
			var gates := {}
			for id: String in FortLayout.GATES:
				gates[id] = {"kind": "gate", "side": "defend", "team": 0, "pos": FortLayout.GATES[id], "hp": 1.0, "max_hp": 1.0}
			(v as FortMap).build(gates, false, true)
			(v as FortMap).palette.night_environment()
		elif v is TerritoryMap:
			(v as TerritoryMap).build(false, true)
		elif v is HeistBuilding:
			var h: HeistLayout = HeistLayout.practice_layouts()[int((place[0] as String).get_slice(":", 1))]
			(v as HeistBuilding).build(h, false, true)
			HeistMatch.make_props(v, v, h)
			(v as HeistBuilding).palette.night_environment()
		else:
			v.call("build")
		var look := Camera3D.new()
		look.fov = 70.0
		look.far = 900.0
		v.add_child(look)
		look.make_current()
		Graphics.apply(v)
		for shot: Array in place[2]:
			look.global_position = shot[0]
			look.look_at(shot[1])
			for i in 6:
				await get_tree().process_frame
			var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			print("DRAW CALLS %s %s %s %d" % [tier, place[0], str(shot[0]), calls])
			if calls > budget:
				printerr("over budget: %s %s %d > %d" % [tier, place[0], calls, budget])
				failed += 1
		remove_child(v)
		v.free()
		await get_tree().process_frame
	return failed
