extends Node
## What the island sounds like, as the phone would play it (AD-3): stands and walks at chosen places of a real night and writes
## the sound into a film; prints how loud each bus is. Listen to the .avi, or measure its sound.
##   xvfb-run -a godot --path . --resolution 320x180 --fixed-fps 30 --write-movie D/hear.avi res://tests/tools/kv_island_hear.tscn -- [--level 6] [--solo KvRest] [--only walk]

const BUSES := ["Master", "KvWorld", "KvRain", "KvRest", "KvGuns", "KvSteps"]
var _n := KvSurviveNight.new()
var _t := 0.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(0)
	KvSurviveNight.level = int(a.get("level", 6))
	KvSurviveNight.opening_wanted = false
	seed(7)
	_n.seed_ = 5
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n._others_go(false)
	_n.stopped.new_night(0, 0)
	_n.walker.hold_eye = false
	_n.walker.unseen = false
	_n.walker.rest = false
	get_viewport().disable_3d = true
	for i in 90:
		await get_tree().process_frame
	_n.walker.screen.visible = false
	var g := KvGroundPlan.the()
	var only := str(a.get("only", ""))
	if only in ["", "stand"]:
		await _at("by the sea, under palms", _palm(true), 24.0)
		await _at("palms, far from the sea", _palm(false), 14.0)
	if only in ["", "room"]:
		await _at("in a house", Vector3(36, _n.lane.plan.level(36, -8), -8), 20.0)
	if only in ["", "walk"]:
		for k in KvGrounds.OF.size():
			var at := _ground(g, k)
			if at.is_finite():
				await _at("walks on " + KvGrounds.OF[k], at, 5.0, 0.6)
	if only == "probe":                      # how large each place seems
		for x in range(6, 110, 6):
			for z: float in [-8.0, 0.0, 3.0, 8.0]:
				_n.walker.place(Vector3(x, _n.lane.plan.level(x, z) + 0.1, z), PI)
				for i in 16:
					await get_tree().process_frame
				var p := _n.walker.surroundings()
				var r := _n.isle.rooms
				print("PROBE (%d, %d) y %.1f roof %.1f walls %.1f | open %.2f sky %.1f room %.1f m echo %.2f" % [x, z, _n.walker.body.global_position.y, p.roof, p.walls, r.open, r.sky, r.size, KvRoomSound.echo({"open": r.open, "sky": r.sky, "size": r.size})])
	if only == "cost":                       # what it asks of the processor
		for where: Array in [["under palms by the sea", _palm(true)], ["in a house", Vector3(36, _n.lane.plan.level(36, -8), -8)], ["in the lane", Vector3(20, _n.lane.plan.level(20, 0), 0)]]:
			_n.walker.place(where[1] + Vector3.UP * 0.1, PI)
			for i in 30:
				await get_tree().process_frame
			var p := _n.walker.surroundings()
			var all := PackedFloat32Array()
			for i in 3000:
				var t0 := Time.get_ticks_usec()
				_n.isle.hear(_n.walker.eye.global_position, p.roof, p.walls, 1.0 / 30.0, [_n.walker.body.get_rid()])
				all.append((Time.get_ticks_usec() - t0) / 1000.0)
			var sum := 0.0
			for v in all:
				sum += v
			all.sort()
			print("COST %s: mean %.4f ms, one in a hundred over %.3f ms" % [where[0], sum / all.size(), all[int(all.size() * 0.99)]])
	if only in ["", "shot"]:
		for far: float in [25.0, 60.0, 110.0]:      # along the lane
			await _at("shots %d m away" % far, Vector3(6, _n.lane.plan.level(6, 0) + 0.05, 0), 8.0, 0.0, far)
	get_tree().quit()


func _palm(shore: bool) -> Vector3:
	var g := KvGroundPlan.the()
	for c: Array in KvIslandSound.palms().values():
		for p: Vector3 in c:
			var off := g.off_shore(p.x, p.z)
			if (off > -12.0 and off < -3.0) if shore else off < -70.0:
				return Vector3(p.x + 1.5, g.level(p.x + 1.5, p.z), p.z)
	return Vector3.INF


## Where 7 m ahead is the same ground too.
func _ground(g: KvGroundPlan, k: int) -> Vector3:
	for x in range(int(KvGroundPlan.X0) + 5, int(KvGroundPlan.X0 + KvGroundPlan.SIZE) - 5, 4):
		for z in range(int(KvGroundPlan.Z0) + 5, int(KvGroundPlan.Z0 + KvGroundPlan.SIZE) - 15, 4):
			if KvGroundPlan.beyond(x, z) and range(0, 9, 2).all(func(d: int) -> bool: return g.kind(x, z + d) == k and g.off_shore(x, z + d) < 0.0 and KvGroundPlan.beyond(x, z + d)):
				return Vector3(x, g.level(x, z), z)
	return Vector3.INF


func _at(what: String, at: Vector3, s: float, walk := 0.0, shot := 0.0) -> void:
	var w := _n.walker
	w.place(at + Vector3.UP * 0.1, PI)
	w.screen.enabled = true
	var sum := {}
	var top := {}
	var under := {}
	var frames := int(s * 30.0)
	for i in frames:
		_n.rules.people.me.life = 100.0
		w.screen.move = Vector2(0, walk) if i > 30 else Vector2.ZERO
		if shot > 0.0 and i % 75 == 40:
			for k in 3:
				_n.guns.shots.sound("kestrel", "p9", at + Vector3(shot, 1.5, 0), false, w.eye.global_position)
				for j in 3:
					await get_tree().process_frame
		await get_tree().process_frame
		_t += 1.0 / 30.0
		if walk > 0.0 and _n.steps.last.get("who", "x") == "":
			under[_n.steps.last.surface] = true
		for b: String in BUSES:
			var n := AudioServer.get_bus_index(b)
			if n >= 0 and i > 30:
				var v := maxf(AudioServer.get_bus_peak_volume_left_db(n, 0), AudioServer.get_bus_peak_volume_right_db(n, 0))
				sum[b] = sum.get(b, 0.0) + db_to_linear(v)
				top[b] = maxf(top.get(b, -80.0), v)
	var line := ""
	for b: String in sum:
		line += "  %s %.0f/%.0f" % [b, linear_to_db(maxf(sum[b] / frames, 0.0001)), top[b]]
	print("HEAR %6.1f s  %s %s%s | mean/peak dB%s | echo %.2f, room %.1f m, open %.2f" % [_t - s, what, at.round(), " " + str(under.keys()) if walk > 0.0 else "", line, _n.isle.rooms.wet, _n.isle.rooms.size, _n.isle.rooms.open])
