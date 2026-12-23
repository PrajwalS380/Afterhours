extends Node
## Draw-call budget per quality tier (GFX-005 AC3). Builds the Harbour on each tier, stands at every sector's
## street view (and each date spot, DATE-006) and counts what the phone would draw; fails if any view goes over `Graphics.PROFILES[tier].draw_calls`.
## Needs a real renderer (not --headless):
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 320x180 \
##     res://tests/tools/draw_call_check.tscn [-- --tier low|medium|high] [--places | --no-places] [--only crew_hq,fort] [--no-occlusion]
## All three tiers take several minutes one after another. In parts: one run per tier (Low and Medium fit side by side, each
## with its own XDG_DATA_HOME, because the tier is a saved setting); --places and --no-places halve a tier again. --only: just the PLACES whose names start like this.
## Prints DRAW CALLS <tier> <place> <count> per view and DRAW CALL CHECK PASS/FAIL.

const Cmdline := preload("res://game/core/cmdline.gd")
const SectorRenders := preload("res://tests/tools/sector_renders.gd")
const BusinessScene := preload("res://game/business/business_scene.gd")
## Views down the roads between the shop-house rows (D-1280): [eye, look at].
const ROAD_VIEWS := {
	"road_ns_east": [Vector3(96, 1.7, 112), Vector3(104, 3, 200)],
	"road_ns_west": [Vector3(-96, 1.7, -60), Vector3(-104, 3, -200)],
	"road_ew_north": [Vector3(-130, 1.7, -96), Vector3(-260, 3, -104)],
	"road_crossing": [Vector3(92, 1.7, -92), Vector3(40, 4, -40)],
}

const BUSINESS := "res://game/business/business.tscn"
## Every fortify upgrade bought: the most a business can hold.
const FORTIFIED := {"shutters": true, "cameras": true, "hidden_room": true, "escape_exit": true, "trap": true, "safe": true}
const WIDE_BUSINESS := [Vector3(-6.0, 1.7, 14.5), Vector3(2.0, 1.6, 0)]
const INSIDE_BUSINESS := [Vector3(6.3, 1.8, 4.4), Vector3(-5.0, 1.0, -4.0)]

## Every other place a player can stand in: [name, script or scene, [[eye, look at], …]]. An empty view is the place's own camera.
const PLACES := [
	["glass_towers", "res://game/scenes/glass_towers/glass_towers_map.gd", [[Vector3(0, 1.8, 84), Vector3(0, 6, 20)],
		[Vector3(-30, 1.8, 96), Vector3(20, 6, 0)], [Vector3(30, 1.8, -90), Vector3(-20, 6, 0)], [Vector3(-20, 1.8, 17), Vector3(10, 2, -10)]]],
	["last_train", "res://game/modes/last_train/last_train_map.gd", [[Vector3(-30, 2.8, 0), Vector3(30, 2.6, 0)], [Vector3(-30, 5.6, 0), Vector3(30, 5, 0)]]],
	["prison", "res://game/modes/prison/prison_venue.gd", [[Vector3(0, 1.7, 25), Vector3(0, 3, 0)], [Vector3(-11, 1.7, -0.8), Vector3(11, 1.5, -3)]]],
	["prison:escape", "res://game/modes/prison/prison_venue.gd", [[Vector3(0, 1.7, 25), Vector3(0, 3, 0)], [Vector3(-18, 1.7, 25), Vector3(0, 2, 10)]]],   # C-14
	# D-1594: outside the front door, and in a hall looking through the doors (the layout's number is after the name)
	["heist:0", "res://game/modes/heist/heist_building.gd", [[Vector3(-32, 1.8, -2), Vector3(-10, 3, -4)], [Vector3(-9, 1.8, 9), Vector3(10, 1.5, 2)]]],
	["heist:9", "res://game/modes/heist/heist_building.gd", [[Vector3(32, 1.8, 20), Vector3(5, 3, 5)], [Vector3(-44, 2, 28), Vector3(-10, 4, 5)]]],
	["heist:12", "res://game/modes/heist/heist_building.gd", [[Vector3(-34, 1.8, 12), Vector3(-10, 3, 4)], [Vector3(-19, 1.8, 1), Vector3(-5, 1.5, 8)]]],
	["fight_club", "res://game/modes/fight_club/fight_club_venue.gd", [[Vector3(5, 1.8, 13.5), Vector3(-3, 1.2, -9)]]],
	["fort", "res://game/modes/siege/fort_map.gd", [[Vector3(9, 1.7, -48), Vector3(1, 4.5, -20)], [Vector3(24, 6.8, -29), Vector3(-10, 2, 14)]]],
	["pier_zero", "res://game/modes/territory/territory_map.gd", [[Vector3(-26, 9, 34), Vector3(10, 6, -30)], [Vector3(50, 5, 40), Vector3(0, 4, -10)]]],
	# C-05: whole scenes, with the people, vehicles and rain a player meets there (screens and buttons are not counted)
	["business:garage", BUSINESS, [WIDE_BUSINESS, INSIDE_BUSINESS]],
	["business:tea_stall", BUSINESS, [WIDE_BUSINESS, INSIDE_BUSINESS]],
	["business:cafe", BUSINESS, [WIDE_BUSINESS, INSIDE_BUSINESS]],
	["business:shop", BUSINESS, [WIDE_BUSINESS, INSIDE_BUSINESS]],
	["business:courier", BUSINESS, [WIDE_BUSINESS, INSIDE_BUSINESS]],
	["business:workshop", BUSINESS, [WIDE_BUSINESS, INSIDE_BUSINESS]],
	["business:warehouse", BUSINESS, [WIDE_BUSINESS, INSIDE_BUSINESS]],
	["safehouse:loft", "res://game/business/business_venue.gd", [WIDE_BUSINESS, INSIDE_BUSINESS]],
	["safehouse:boat", "res://game/business/business_venue.gd", [WIDE_BUSINESS, INSIDE_BUSINESS]],
	["safehouse:basement", "res://game/business/business_venue.gd", [WIDE_BUSINESS, INSIDE_BUSINESS]],
	["crew_hq:1", "res://game/crew/crew_hq.gd", [[], [Vector3(-3.1, 1.7, -2.6), Vector3(2.0, 1.0, 3.0)]]],
	["crew_hq:2", "res://game/crew/crew_hq.gd", [[], [Vector3(-4.6, 1.7, -3.6), Vector3(3.0, 1.0, 4.0)]]],
	["crew_hq:3", "res://game/crew/crew_hq.gd", [[], [Vector3(-5.6, 1.7, -4.1), Vector3(4.0, 1.0, 4.5)]]],
	["crew_hq:4", "res://game/crew/crew_hq.gd", [[], [Vector3(-6.6, 1.7, -4.6), Vector3(5.0, 1.0, 5.0)]]],
	["hideout", "res://game/hideout/hideout_room.gd", [[]]],
	["range", "res://game/scenes/training/training_range.tscn", [[Vector3(0, 1.7, 43), Vector3(0, 1.5, 0)], [Vector3(10, 1.8, 30), Vector3(-6, 1.0, 44)]]],
	["practice", "res://game/scenes/practice/bot_practice.tscn", [[Vector3(0, 1.7, 30), Vector3(0, 1.5, -10)], [Vector3(-28, 1.7, -28), Vector3(10, 1.5, 10)]]],
	["tutorial_docks", "res://game/tutorial/docks_night.tscn", [[Vector3(1.6, 1.8, 3.5), Vector3(0, 1.6, -40)], [Vector3(-1.5, 1.8, -57), Vector3(8, 2, -92)], [Vector3(0, 1.7, -101), Vector3(0, 1, -130)]]],
	["tutorial_lane", "res://game/tutorial/lane_garage.tscn", [[Vector3(1.4, 1.8, 2.9), Vector3(-0.4, 1.6, -30)], [Vector3(0, 1.7, -38), Vector3(1, 1.6, -60)], [Vector3(-1.0, 1.7, -57.0), Vector3(1.5, 1.2, -76)]]],
	["crime_scene", "res://game/police/crime_scene.gd", [[Vector3(28, 1.9, -35.5), Vector3(10, 1.0, -41)]]],
	["drift", "res://game/scenes/drift/drift_memory.tscn", [[Vector3(0, 2.6, 22), Vector3(0, 1.2, 0)], [Vector3(-8, 2.2, -14), Vector3(6, 1, 4)]]],
	["train_ride", "res://game/scenes/train_ride/train_ride.gd", [[]]],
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
		if not args.has("full-size"):          # few pixels, no smoothing: the same draws in less time
			get_viewport().scaling_3d_scale = 0.25
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		var t0 := Time.get_ticks_msec()
		var budget := int(Graphics.profile().draw_calls)
		if args.has("places") or args.has("only"):   # not the big maps, the date spots and the hub
			failed += await _places(tier, budget, str(args.get("only", "")))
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
			_props_ready(map, cam)
			var calls := await _count()
			worst = maxi(worst, calls)
			print("DRAW CALLS %s %s %d" % [tier, id, calls])
			if calls > budget:
				printerr("over budget: %s %s %d > %d" % [tier, id, calls, budget])
				failed += 1
		for id in ROAD_VIEWS:
			cam.global_position = ROAD_VIEWS[id][0]
			cam.look_at(ROAD_VIEWS[id][1])
			_props_ready(map, cam)
			var calls := await _count()
			worst = maxi(worst, calls)
			print("DRAW CALLS %s %s %d" % [tier, id, calls])
			if calls > budget:
				printerr("over budget: %s %s %d > %d" % [tier, id, calls, budget])
				failed += 1
		print("DRAW CALLS %s worst %d (budget %d)" % [tier, worst, budget])
		print("TIME %s harbour %.1f s" % [tier, (Time.get_ticks_msec() - t0) / 1000.0])
		remove_child(level)
		level.free()
		await get_tree().process_frame
		# Date spots (DATE-006 AC4): from where you arrive, looking all four ways.
		for spot in DateSpots.INFO:
			var place := Node3D.new()
			add_child(place)
			DateSpots.build(place, spot)
			var eye := Camera3D.new()
			eye.fov = 70.0
			eye.far = 900.0
			place.add_child(eye)
			eye.make_current()
			Graphics.apply(place)
			for yaw in [0.0, PI / 2, PI, -PI / 2]:
				eye.global_position = DateSpots.spawn(spot, 0) + Vector3(0, 1.6, 0)
				eye.rotation = Vector3(-0.08, yaw, 0)
				var calls := await _count()
				print("DRAW CALLS %s date:%s yaw %.1f %d" % [tier, spot, yaw, calls])
				if calls > budget:
					printerr("over budget: %s date:%s %d > %d" % [tier, spot, calls, budget])
					failed += 1
			remove_child(place)
			place.free()
			await get_tree().process_frame
		print("TIME %s date spots done %.1f s" % [tier, (Time.get_ticks_msec() - t0) / 1000.0])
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
			var calls := await _count()
			print("DRAW CALLS %s hub %s %d" % [tier, str(shot[0]), calls])
			if calls > budget:
				printerr("over budget: %s hub %d > %d" % [tier, calls, budget])
				failed += 1
		print("TIME %s hub done %.1f s" % [tier, (Time.get_ticks_msec() - t0) / 1000.0])
		remove_child(hub)
		hub.free()
		await get_tree().process_frame
		if not args.has("no-places"):
			failed += await _places(tier, budget)
	print("DRAW CALL CHECK " + ("PASS" if failed == 0 else "FAIL"))
	Settings.set_value("graphics", "quality_tier", own_tier)
	# D-1590: the engine can deadlock while it shuts down after some of these scenes (every thread idle, for ever), so
	# the process ends itself. The verdict is the PASS/FAIL line above, never the exit code.
	OS.kill(OS.get_process_id())


## Draw calls of the view as it is now. Godot goes on drawing what a wall hides for 9 frames after it was last seen, and its
## test for "hidden" trembles a little from frame to frame: so wait that long, then take the highest of the next frames.
## Shadows are three quarters of the work and have no say in what is hidden: they are off while we wait and on when we count.
func _count() -> int:
	var lights := get_tree().root.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.shadow_enabled)
	for l: Light3D in lights:
		l.shadow_enabled = false
	for i in 10:
		await get_tree().process_frame
	for l: Light3D in lights:
		l.shadow_enabled = true
	for i in 2:
		await get_tree().process_frame
	var most := 0
	for i in 4:
		await get_tree().process_frame
		most = maxi(most, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	return most


## The map's props load in the background as you move. Here they must all be there before counting: else the number says how
## fast this computer loads, not what the phone draws (a view came out at 46 in one run and 23 in the next).
func _props_ready(map: HarbourMap, cam: Camera3D) -> void:
	if map.streamer:
		map.streamer.focus = cam
		map.streamer.warm(cam.global_position)


## The places in PLACES, one after another. Returns how many views went over the budget.
func _places(tier: String, budget: int, only := "") -> int:
	var failed := 0
	for place: Array in PLACES:
		if only != "" and not Array(only.split(",")).any(func(n: String) -> bool: return (place[0] as String).begins_with(n)):
			continue
		var t0 := Time.get_ticks_msec()
		var v := make_place(self, place)
		await settle(v)
		var look := Camera3D.new()
		look.fov = 70.0
		look.far = 900.0
		add_child(look)
		look.make_current()
		Graphics.apply(v)
		for n in place[2].size():
			aim(v, look, place[2][n])
			var calls := await _count()
			print("DRAW CALLS %s %s view %d %d" % [tier, place[0], n + 1, calls])
			if calls > budget:
				printerr("over budget: %s %s %d > %d" % [tier, place[0], calls, budget])
				failed += 1
		remove_child(look)
		look.free()
		remove_child(v)
		v.free()
		await get_tree().process_frame
		print("TIME %s %s %.1f s" % [tier, place[0], (Time.get_ticks_msec() - t0) / 1000.0])
	return failed


## Lets a scene finish arriving (people land on their feet), hides its screens, then stops it so every run counts the same.
static func settle(v: Node) -> void:
	for i in 4:
		await v.get_tree().physics_frame
	for c: Node in v.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	if v is RoomView:
		(v as RoomView)._overlay.visible = false
	if v is Control:                             # a room or a ride draws in its own viewport: what lies over it is a screen
		for c: Node in v.get_children():
			if c is Control and not c is SubViewportContainer:
				(c as Control).visible = false
	v.process_mode = Node.PROCESS_MODE_DISABLED


## Looks at a place from one of its views: with `cam`, or with the room's own camera when it draws in its own viewport.
static func aim(v: Node, cam: Camera3D, shot: Array) -> void:
	if shot.is_empty():
		return
	var own: Camera3D = (v as RoomView)._cam if v is RoomView else cam
	own.look_at_from_position(shot[0], shot[1])


## Builds one entry of PLACES under `parent`, dressed and lit as a player meets it (place_render.gd uses it too).
static func make_place(parent: Node, place: Array) -> Node:
	var named := (place[0] as String).get_slice(":", 1)
	if (place[1] as String).ends_with(".tscn"):
		if place[1] == BUSINESS:
			BusinessScene.kind_next = named
			BusinessScene.fortify_next = FORTIFIED.duplicate()
			BusinessScene.seed_next = 11
		TutorialProgress.path = "user://draw_check_tutorial.json"      # a fresh first night, and never the player's own
		TutorialProgress.reset()
		var scene: Node = (load(place[1]) as PackedScene).instantiate()
		for off: String in ["with_backend", "fetch"]:
			if off in scene:
				scene.set(off, false)                       # no server
		parent.add_child(scene)
		return scene
	var v: Node = (load(place[1]) as GDScript).new()
	if v is CrewHQ:
		(v as CrewHQ).level = int(named)
	elif v is PrisonVenue:
		(v as PrisonVenue).escape = named == "escape"
	elif v is BusinessVenue:
		(v as BusinessVenue).kind = named
		(v as BusinessVenue).fortify = FORTIFIED.duplicate()
	if v is LastTrainMap:
		(v as LastTrainMap).time_source = func() -> float: return 46.0   # under way, a bridge coming
	parent.add_child(v)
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
		var h: HeistLayout = HeistLayout.practice_layouts()[int(named)]
		(v as HeistBuilding).build(h, false, true)
		HeistMatch.make_props(v, v, h)
		(v as HeistBuilding).palette.night_environment()
	elif v is CrimeScene:
		(v as CrimeScene).setup(CrimeScene.practice_items(11))
	elif v.has_method("build"):
		v.call("build")
	return v
