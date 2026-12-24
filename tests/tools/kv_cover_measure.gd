extends Node3D
## 200 holes in the lane (K-33): how long a picture takes and how many draws it needs, before and after, from the same place.
##   … res://tests/tools/kv_cover_measure.tscn -- [--tier 0] [--out dir]

const HOLES := 200


func _ready() -> void:
	KvSurfaces.unpack = true
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 0)))
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	var n := KvSurviveNight.new()
	n.seed_ = 2
	add_child(n)
	Graphics.set_process(false)
	n._awake = 20.0
	n.feel.lids = 0.0
	n.walker.hold_eye = false
	n.walker.unseen = false
	n.walker.rest = false
	n._others_go(false)
	n.stopped.new_night(0, 0)
	n.rules.phase = "first"
	n.rules.wave.emit("first")
	for i in 40:
		n._process(0.5)
	n.set_physics_process(false)
	n.walker.place(Vector3(24.0, n.lane.plan.level(24.0, 0.3) + 0.05, 0.3), -1.35)
	n.walker.eye.first_person = true
	for i in 60:
		await get_tree().process_frame
	var cam := get_viewport().get_camera_3d()
	for id: String in n.cover.skins.ready_:
		n.cover.skins.all_of(id)
	get_tree().paused = true                                    # nothing else changes between the two
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var worst := 0
	var sum := 0
	var shots := 0
	while n.cover.holes < HOLES and shots < 2000:
		shots += 1
		var way := (cam.global_basis * Basis(Vector3.UP, rng.randf_range(-0.75, 0.75)) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.3))) * Vector3.FORWARD
		var hit := KvGuns.trace(get_world_3d().direct_space_state, cam.global_position, way, [], "me")
		var t := Time.get_ticks_usec()
		n.cover.shot(cam.global_position, way, hit, 1.0)
		t = Time.get_ticks_usec() - t
		worst = maxi(worst, t)
		sum += t
		if shots % 5 == 0:
			await get_tree().process_frame
	get_tree().paused = false
	n.cover.pieces.process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 90:
		await get_tree().physics_frame                          # what fell lies
	get_tree().paused = true
	for i in 30:
		await get_tree().process_frame
	if a.has("out"):
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(a.out).path_join("holes_%d.png" % Graphics.tier))
	var c := n.cover
	var sets := {"all": [], "none": [c]}
	if a.has("parts"):                                          # which part of it costs how much
		sets.merge({"no small holes": [c.marks], "no plates": [c.plates], "no pieces": [c.pieces], "no panes": [c.panes.drawn]})
	var times := {}
	for round_ in 7:                                            # in turns: this machine isn't equally fast all the time
		for k: String in sets:
			for x: Node3D in sets[k]:
				x.visible = false
			(times.get_or_add(k, []) as Array).append(await _time(5))
			for x: Node3D in sets[k]:
				x.visible = true
	for k: String in times:
		(times[k] as Array).sort_custom(func(p: Array, q: Array) -> bool: return p[1] < q[1])
		print("PART %-16s draws %d, %.1f ms" % [k, times[k][3][0], times[k][3][1]])
	print("COVER tier %d: %d holes from %d shots, %d of them drawn, %d plates | draws %d -> %d | picture %.1f -> %.1f ms | a shot %.2f ms, the worst %.2f ms" % [
		Graphics.tier, c.holes, shots, c._who.filter(func(w: Variant) -> bool: return w != null).size(), range(c._who.size()).filter(func(i: int) -> bool: return c._who[i] != null and c._solid[i]).size(),
		times.none[3][0], times.all[3][0], times.none[3][1], times.all[3][1], sum / 1000.0 / shots, worst / 1000.0])
	get_tree().paused = false
	get_tree().quit()


## [draws, the middle picture time of some pictures in ms]
func _time(many: int) -> Array:
	var all: Array[float] = []
	var last := 0
	for i in many + 2:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if i >= 2:
			all.append((now - last) / 1000.0)
		last = now
	all.sort()
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), all[many / 2]]
