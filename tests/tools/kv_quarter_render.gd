extends Node3D
## Pictures of the port quarter (K-37) in the survival night, and what they cost:
##   … res://tests/tools/kv_quarter_render.tscn -- --out <dir> [--tier 1] [--seed 5] [--level 6] [--t 60] [--plain] [--who] [--alone] --shots "x,z,yaw,pitch,name[,third][,y7.6][,t33];…"
## --plain: without KvQuarterLook, as it was before. Prints draws, and draws with the quarter's looks hidden.


func _ready() -> void:
	KvSurfaces.unpack = true
	var args := OS.get_cmdline_user_args()
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(a.get("out", "user://shots"))
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurviveNight.level = int(a.get("level", 6))
	KvSurviveNight.opening_wanted = false
	KvQuarterLook.off = "--plain" in args
	KvGroundPlan.wanted = not "--narrow" in args          # the big island (chapter 70)
	var t0 := Time.get_ticks_msec()
	var n := KvSurviveNight.new()
	n.seed_ = int(a.get("seed", 5))
	add_child(n)
	print("NIGHT built in %d ms" % (Time.get_ticks_msec() - t0))
	Graphics.set_process(false)
	n._awake = 20.0
	n.feel.lids = 0.0
	n.walker.hold_eye = false
	n.walker.unseen = false
	n.walker.rest = false
	n._others_go(false)
	n.stopped.new_night(0, 0)
	RenderingServer.render_loop_enabled = false
	for i in 6:
		await get_tree().physics_frame
	if a.has("t"):
		n.rules.t = float(a.t)
		n.rules.step(0.001)
		for i in 30:
			n._process(0.5)
	for id in str(a.get("out_lamps", "")).split(",", false):
		n.lane.lights.put_out("quarter/lamp/" + id, Vector3(1, 0, 0))
	for text in str(a.shots).split(";"):
		var q := text.split(",")
		var x := float(q[0])
		var z := float(q[1])
		var high := float(q[5].substr(1)) if q.size() > 5 and q[5].begins_with("y") else n.lane.plan.level(x, z)      # "y7.6": on a deck or a roof
		n.walker.eye.first_person = true
		var y: float = n.lane.plan.level(x, z)
		for more: String in q.slice(5):          # "y7.6": stand that high, "t33": so many seconds into the night, "third": see yourself
			if more == "third":
				n.walker.eye.first_person = false
			elif more[0] == "y":
				y = float(more.substr(1))
			elif more[0] == "t":
				n.rules.t = float(more.substr(1)) - 1.4
		n.walker.place(Vector3(x, y + 0.05, z), float(q[2]))
		n.walker.eye.yaw = float(q[2])
		n.walker.eye.pitch = float(q[3])
		for i in 40:
			await get_tree().physics_frame
		if "--alone" in OS.get_cmdline_user_args():
			n.process_mode = Node.PROCESS_MODE_DISABLED      # or the night shows them again
			for o: KvSurvivor in n.others.values():
				o.visible = false
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(q[4] + ".png"))
		var all := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var corners := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var look: Node3D = n.lane.quarter_look
		if look:
			look.visible = false
			for i in 3:
				await RenderingServer.frame_post_draw
			look.visible = true
			print("%s draws %d, of them the quarter's %d; triangles %d, the quarter's %d" % [q[4], all, all - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), corners, corners - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		else:
			print("%s draws %d; triangles %d" % [q[4], all, corners])
		n.process_mode = Node.PROCESS_MODE_INHERIT
		if "--ms" in OS.get_cmdline_user_args():                  # how long the ground alone takes to paint: with it and without, in turns
			var v := get_viewport().get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(v, true)
			n.process_mode = Node.PROCESS_MODE_DISABLED
			var sums := [[], []]
			for i in 16:
				n.lane.wide_look.visible = i % 2 == 0
				for k in 3:
					await RenderingServer.frame_post_draw
				(sums[i % 2] as Array).append(RenderingServer.viewport_get_measured_render_time_gpu(v))
			for t: Array in sums:
				t.sort()
			print("MS %s: %.1f ms, without the island's ground %.1f ms" % [q[4], sums[0][4], sums[1][4]])
			n.lane.wide_look.visible = true
			n.process_mode = Node.PROCESS_MODE_INHERIT
		if "--moon" in OS.get_cmdline_user_args():                # what the moon's shadows cost
			for way: Array in [["as it is", true, n._moon.directional_shadow_mode, 45.0], ["one part, 45 m", true, 0, 45.0], ["one part, 30 m", true, 0, 30.0], ["none", false, 0, 30.0]]:
				n._moon.shadow_enabled = way[1]
				n._moon.directional_shadow_mode = way[2]
				n._moon.directional_shadow_max_distance = way[3]
				for i in 4:
					await RenderingServer.frame_post_draw
				print("MOON %s: %d draws, %d triangles" % [way[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		if "--needless" in OS.get_cmdline_user_args():
			await _needless(n, q[4])
		if "--shade" in OS.get_cmdline_user_args():
			await _shade(n, q[4])
		if a.has("who") or "--who" in OS.get_cmdline_user_args():
			await _who(n, q[4])
		RenderingServer.render_loop_enabled = false
	RenderingServer.render_loop_enabled = true
	get_window().size = Vector2i(160, 72)
	for i in 60:
		await RenderingServer.frame_post_draw
	get_tree().quit()


## Whose draws and triangles they are: each part of the night is hidden once.
func _who(n: KvSurviveNight, what: String) -> void:
	var count := func() -> Vector2i:
		for i in 3:
			await RenderingServer.frame_post_draw
		return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	n.process_mode = Node.PROCESS_MODE_DISABLED
	await count.call()                       # with nothing moving any more, shadows are drawn less often
	var all: Vector2i = await count.call()
	print("WHO %s all: %d draws, %d triangles" % [what, all.x, all.y])
	var sums := {}
	var found := []
	for from: Node in [n, n.lane]:
		for c in from.get_children():
			if not c is Node3D or not c.visible or c == n.lane:
				continue
			c.visible = false
			var less: Vector2i = await count.call()
			c.visible = true
			if less != all:                  # some shadows are drawn again only now and then: that's nobody's
				found.append([c, less, await count.call()])
	for q: Array in found:
			var c: Node = q[0]
			var less: Vector2i = q[1]
			all = q[2]
			if all != less:
				var k: String = "somebody" if n.others.values().has(c) else (str(c.get_script().resource_path).get_file() if c.get_script() else str(c.name)).rstrip("0123456789")
				if k.begins_with("@") and c.get_child_count() > 0:
					k = "of " + str(c.get_child(0).name).rstrip("0123456789@") + " " + str(c.get_child_count())
				if c.get_child_count() > 0 and c.get_child(0) is WorldEnvironment:
					k = "the moon's shadows"
				if c is KvHouse and "--houses" in OS.get_cmdline_user_args():
					k += " " + str(c.name)
				sums[k] = sums.get(k, Vector3i.ZERO) + Vector3i(1, all.x - less.x, all.y - less.y)
	var names := sums.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return sums[a].z > sums[b].z)
	for k: String in names.slice(0, 26):
		print("WHO %s   %s ×%d: %d draws, %d triangles" % [what, k, sums[k].x, sums[k].y, sums[k].z])
	n.process_mode = Node.PROCESS_MODE_INHERIT


## Who throws shadows, and what the moon's picture of them costs: each group's shadows are switched off once.
func _shade(n: KvSurviveNight, what: String) -> void:
	n.process_mode = Node.PROCESS_MODE_DISABLED
	var count := func() -> Vector2i:
		for i in 3:
			await RenderingServer.frame_post_draw
		return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var groups := {}
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not g.is_visible_in_tree():
			continue
		var from: Node = g
		while from != n and not from.get_script():
			from = from.get_parent()
		var k := str(from.get_script().resource_path).get_file() + (" shadow only" if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else "")
		groups.get_or_add(k, []).append(g)
	await count.call()
	var all: Vector2i = await count.call()
	var out := []
	for k: String in groups:
		var was: Array = groups[k].map(func(g: GeometryInstance3D) -> int: return g.cast_shadow)
		for g: GeometryInstance3D in groups[k]:
			if k.ends_with("only"):
				g.visible = false
			else:
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var less: Vector2i = await count.call()
		for i in groups[k].size():
			if k.ends_with("only"):
				groups[k][i].visible = true
			else:
				groups[k][i].cast_shadow = was[i]
		if "--names" in OS.get_cmdline_user_args():
			print("NAMES ", k, " ", groups[k].map(func(g: GeometryInstance3D) -> String: return "%s/%s" % [g.get_parent().get_parent().name if g.get_parent() else "", g.name]).slice(0, 24))
		out.append([all.y - less.y, all.x - less.x, k, groups[k].size()])
		all = await count.call()
	out.sort()
	out.reverse()
	for o: Array in out.slice(0, 14):
		print("SHADE %s   %s ×%d: %d draws, %d triangles" % [what, o[2], o[3], o[1], o[0]])
	n.process_mode = Node.PROCESS_MODE_INHERIT


## Which parts are drawn though nobody sees them: each is hidden once, and the changed pixels are counted, looking four ways.
func _needless(n: KvSurviveNight, what: String) -> void:
	n.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = 0.0
	var eye: Camera3D = get_viewport().get_camera_3d()
	var was := eye.global_transform
	var shot := func() -> Array:
		for i in 3:
			await RenderingServer.frame_post_draw
		return [get_viewport().get_texture().get_image(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
	for k in 4:
		eye.global_transform = Transform3D(Basis(Vector3.UP, k * PI / 2) * was.basis, was.origin)
		for from: Node in [n, n.lane]:
			for c in from.get_children():
				if not c is Node3D or not c.visible or c == n.lane or c.get_script() == null:
					continue
				var all: Array = await shot.call()
				c.visible = false
				var less: Array = await shot.call()
				c.visible = true
				if all[1] - less[1] < 1500:
					continue
				var a: PackedByteArray = all[0].get_data()
				var b: PackedByteArray = less[0].get_data()
				var size: int = a.size() / (all[0].get_width() * all[0].get_height())
				var other := 0
				for i in range(0, a.size(), size):
					other += int(absi(a[i] - b[i]) + absi(a[i + 1] - b[i + 1]) + absi(a[i + 2] - b[i + 2]) > 12)
				print("NEEDLESS %s %d %s: %d triangles, %d pixels" % [what, k * 90, str(c.get_script().resource_path).get_file(), all[1] - less[1], other])
	eye.global_transform = was
	Engine.time_scale = 1.0
	n.process_mode = Node.PROCESS_MODE_INHERIT
