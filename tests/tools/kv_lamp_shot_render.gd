extends Node3D
## Pictures of lamps that are shot out (K-36), in the survival night before the power goes:
##   … res://tests/tools/kv_lamp_shot_render.tscn -- --out <dir> [--tier 1] --shots "x,z,yaw,pitch,name,lamp:seconds;…"
## Instead of yaw: "L10" looks at lamp 10, "G10" at the ground below it, and then pitch is how wide the picture is (degrees high).
## lamp: which one is hit from where you stand (0: none), seconds: how long ago the picture is.


var _cam := Camera3D.new()


func _ready() -> void:
	_cam.near = 0.05
	add_child(_cam)
	KvSurfaces.unpack = true
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(a.get("out", "user://shots"))
	Graphics.force_tier(int(a.get("tier", 1)))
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
	n.set_physics_process(false)
	for text in str(a.shots).split(";"):
		var q := text.split(",")
		var aims := q[2][0] in ["L", "G"]
		n.walker.place(Vector3(float(q[0]), n.lane.plan.level(float(q[0]), float(q[1])) + 0.05, float(q[1])), 0.0 if aims else float(q[2]))
		n.walker.eye.pitch = 0.0 if aims else float(q[3])
		n.walker.eye.first_person = true
		RenderingServer.render_loop_enabled = false
		for i in 60:
			await get_tree().physics_frame
		if aims:
			var at := KvLampGlass.middle(n.lane.plan, int(q[2].substr(1)))
			_cam.global_position = n.walker.eye.global_position
			_cam.look_at(at if q[2][0] == "L" else Vector3(at.x, n.lane.plan.level(at.x, 0.0), at.z * 0.6))
			_cam.fov = float(q[3])
			_cam.make_current()
			n.walker.look.visible = false                        # his head would stand in the picture
		else:
			_cam.clear_current()
			n.walker.look.visible = true
		var hit := q[5].split(":")
		if int(hit[0]) > 0:
			var from := n.walker.eye.global_position
			var to := KvLampGlass.middle(n.lane.plan, int(hit[0])) + (n.lane.lights.look.moved().get(int(hit[0]), Vector3.ZERO) as Vector3)
			var way := from.direction_to(to)
			n.guns.fire("revolver", from + way * 0.5, way, KvGuns.trace(get_world_3d().direct_space_state, from, way, [], "me"), Vector3.INF)
			for i in int(float(hit[1]) * 30.0):
				await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for i in 1 if int(hit[0]) > 0 else 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(q[4] + ".png"))
		print(q[4], " out ", n.lane.lights.gone(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_window().size = Vector2i(160, 72)
	for i in 60:
		await RenderingServer.frame_post_draw
	get_tree().quit()
