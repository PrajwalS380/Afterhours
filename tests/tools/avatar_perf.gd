extends Node
## Avatar performance budget (AVA-011). Twelve people (the LAST CALL worst case) walking at near, middle and far
## distances from a third-person camera, on each tier. Measures what they add to a frame: draw calls, triangles
## and CPU time (animation and skinning setup), plus how long a new look takes to build.
## Needs a real renderer (not --headless):
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 320x180 \
##     res://tests/tools/avatar_perf.tscn [-- --tier low|medium|high]
## Prints AVATAR PERF lines and AVATAR PERF PASS/FAIL. Frame time on software Vulkan says nothing about a phone's
## GPU, so only the CPU side and the counts are checked here; the phone check is AC2 (owner, reference phone).

const Cmdline := preload("res://game/core/cmdline.gd")
const PEOPLE := 12
const MAX_CALLS_EACH := 3.0          ## AC1 (main pass, without shadows)
const MAX_TRIS_EACH := 6000.0        ## average over the twelve
const MAX_CPU_MS := 8.0              ## a quarter of a 30 FPS frame for twelve animated people
const MAX_BUILD_MS := 60.0           ## a new look, both distances (cached looks cost ~1 ms)

## Where the twelve stand: four near (3–6 m), four in the middle (8–14 m), four far (16–30 m).
const SPOTS := [Vector3(-1.2, 0, 3), Vector3(1.0, 0, 4), Vector3(-0.4, 0, 5), Vector3(1.8, 0, 6),
	Vector3(-3, 0, 8), Vector3(2.5, 0, 10), Vector3(-1, 0, 12), Vector3(4, 0, 14),
	Vector3(-6, 0, 16), Vector3(3, 0, 20), Vector3(-2, 0, 25), Vector3(7, 0, 30)]


func _ready() -> void:
	var args := Cmdline.current()
	var tiers: Array = [str(args.tier)] if args.has("tier") else ["low", "high"]
	var failed := 0
	for ti in tiers.size():
		var tier: String = tiers[ti]
		Settings.set_value("graphics", "quality_tier", tier)
		Graphics.refresh()
		var stage := _stage()
		add_child(stage)
		Graphics.apply(stage)
		var base := await _measure(40)
		var rng := RandomNumberGenerator.new()
		rng.seed = 11 + ti   # different looks per tier, so each tier builds new meshes
		var t0 := Time.get_ticks_usec()
		var built := 0.0
		for i in PEOPLE:
			var r := AvatarRecipe.random(rng)
			r.set_face("jaw", i % AvatarRecipe.FACE_STEPS)   # twelve different looks: nothing comes from the cache
			var b0 := Time.get_ticks_usec()
			var h := StandInHuman.new()
			r.apply_to(h)
			h.walking = true
			h.speed = 0.0
			stage.add_child(h)
			built = maxf(built, (Time.get_ticks_usec() - b0) / 1000.0)
			h.position = SPOTS[i]
			h.rotation.y = rng.randf() * TAU
			h.set_shadows(bool(Graphics.profile().shadows))
		var all_ms := (Time.get_ticks_usec() - t0) / 1000.0
		var with := await _measure(60)
		var calls: float = (with.calls - base.calls) / PEOPLE
		var tris: float = (with.tris - base.tris) / PEOPLE
		# CPU: the twelve people's animation step timed directly. (Frame process time on a software renderer
		# swings with the renderer's own threads, so it can't be compared run to run.)
		var people := stage.get_children().filter(func(n: Node) -> bool: return n is StandInHuman)
		var c0 := Time.get_ticks_usec()
		for f in 60:
			for h: StandInHuman in people:
				h._process(1.0 / 30.0)
		var cpu: float = (Time.get_ticks_usec() - c0) / 1000.0 / 60.0
		print("AVATAR PERF %s draw calls each %.2f (with shadows %s), triangles each %d, cpu %.2f ms, build worst %.1f ms (all %.0f ms)" % [
			tier, calls, str(Graphics.profile().shadows), roundi(tris), cpu, built, all_ms])
		var calls_cap := MAX_CALLS_EACH * (2.0 if bool(Graphics.profile().shadows) else 1.0)   # + one shadow pass
		if calls > calls_cap:
			printerr("over budget: %s draw calls each %.2f > %.1f" % [tier, calls, calls_cap])
			failed += 1
		if not bool(Graphics.profile().shadows) and tris > MAX_TRIS_EACH:   # with shadows each person is drawn again per cascade
			printerr("over budget: %s triangles each %d" % [tier, roundi(tris)])
			failed += 1
		if cpu > MAX_CPU_MS:
			printerr("over budget: %s cpu %.2f ms" % [tier, cpu])
			failed += 1
		if built > MAX_BUILD_MS:
			printerr("over budget: %s build %.1f ms" % [tier, built])
			failed += 1
		remove_child(stage)
		stage.free()
		await get_tree().process_frame
	print("AVATAR PERF " + ("PASS" if failed == 0 else "FAIL"))
	get_tree().quit(0 if failed == 0 else 1)


## Average draw calls and triangles over `frames` frames.
func _measure(frames: int) -> Dictionary:
	for i in 30:
		await get_tree().process_frame
	var calls := 0.0
	var tris := 0.0
	for i in frames:
		await get_tree().process_frame
		calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		tris += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	return {"calls": calls / frames, "tris": tris / frames}


func _stage() -> Node3D:
	var stage := Node3D.new()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.03, 0.03, 0.05)
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	stage.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	floor_mesh.mesh = plane
	stage.add_child(floor_mesh)
	var cam := Camera3D.new()
	cam.fov = 70.0
	stage.add_child(cam)
	cam.position = Vector3(0, 1.9, -1.5)
	cam.rotation_degrees = Vector3(-8, 180, 0)
	cam.current = true
	return stage
