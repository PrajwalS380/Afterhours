extends Node3D
## Pictures of crates (K-35) in the survival night:
##   … res://tests/tools/kv_crate_render.tscn -- --out <dir> [--tier 1] [--seed 5] [--level 6] --shots "what,how,name;…"
## what: a crate's number, "sea0…2" for one from the sea, or "swim1:8" for the first one 8 s before it lands.
## how: "shut" or "open", then ":away:side:yaw:pitch" to stand elsewhere (metres, radians added).


func _ready() -> void:
	KvSurfaces.unpack = true
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(a.get("out", "user://shots"))
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurviveNight.level = int(a.get("level", 1))
	KvSurviveNight.opening_wanted = false
	var n := KvSurviveNight.new()
	n.seed_ = int(a.get("seed", 5))
	add_child(n)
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
	for text in str(a.shots).split(";"):
		var q := text.split(",")
		var how := (q[1] + ":0:0:0:0").split(":")
		var at := Vector3.ZERO
		var way := Vector3.BACK
		var look_at_ := Vector3.ZERO
		var c := {}
		if q[0].begins_with("swim"):
			var k := int(q[0].substr(4, 1))
			var s: Dictionary = n.crates.sea[k]
			n.rules.t = s.at_s - float(q[0].get_slice(":", 1))
			_sea(n)
			await get_tree().physics_frame
			await get_tree().physics_frame
			look_at_ = n.crates._swims[k].position
			at = s.where.origin
		else:
			if q[0].begins_with("sea"):
				var k := int(q[0].substr(3))
				if n.rules.t < n.crates.sea[k].at_s:
					n.rules.t = n.crates.sea[k].at_s + 0.1
					_sea(n)
				await get_tree().physics_frame
				await get_tree().physics_frame
				c = n.crates.all.filter(func(d: Dictionary) -> bool: return d.sea)[k]
			else:
				c = n.crates.all[int(q[0])]
			if how[0] == "open":
				n.crates.open(c, "me")
			way = (c.where as Transform3D).basis.z
			look_at_ = c.at
			at = c.stand
		at += way * float(how[1]) + Vector3.UP.cross(way) * float(how[2])
		n.walker.place(Vector3(at.x, n.lane.plan.level(at.x, at.z) + 0.05, at.z), 0.0)
		n.walker.eye.first_person = true
		var d := look_at_ - (n.walker.body.global_position + Vector3.UP * 1.6)
		n.walker.eye.yaw = atan2(-d.x, -d.z) + float(how[3])
		n.walker.eye.pitch = asin(d.normalized().y) + float(how[4])
		for i in 40:
			await get_tree().physics_frame
			if q[0].begins_with("swim"):
				n.rules.t = n.crates.sea[int(q[0].substr(4, 1))].at_s - float(q[0].get_slice(":", 1))
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(q[2] + ".png"))
		print(q[2], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " kind ", c.get("kind", -1), " water ", snappedf(n.flood.level, 0.01))
		RenderingServer.render_loop_enabled = false
	RenderingServer.render_loop_enabled = true
	get_window().size = Vector2i(160, 72)
	for i in 60:
		await RenderingServer.frame_post_draw
	get_tree().quit()


## The weather and the sea of this second, at once.
func _sea(n: KvSurviveNight) -> void:
	n.rules.step(0.001)
	for i in 30:
		n._process(0.5)
	n.flood.stand_at(KvSeaCrates.sea(n.rules.t, n.rules.level, n.rules.long))
