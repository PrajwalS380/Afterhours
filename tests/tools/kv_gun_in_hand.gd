extends Node
## Each gun in the hands: carried, over the sights from beside and through your own eyes, while loading. In the lane by day.
##   xvfb-run -a godot --path . --resolution 960x540 --fixed-fps 30 res://tests/tools/kv_gun_in_hand.tscn -- --out DIR --only kestrel,winch [--x 3] [--shots low,ads,load,own,eye]

var _n := KvSurviveNight.new()
var _c := Camera3D.new()


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(1)
	KvSurfaces.unpack = true
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_n.seed_ = 5
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n._others_go(false)
	var w := _n.walker
	w.hold_eye = false
	w.unseen = false
	w.rest = false
	_n._wear("wool")
	add_child(_c)
	_c.fov = 34.0
	var lamp := OmniLight3D.new()
	lamp.light_energy = 1.6
	lamp.omni_range = 9.0
	add_child(lamp)
	for i in 20:
		await get_tree().process_frame
	for kind: String in str(a.get("only", "kestrel")).split(","):
		w.place(Vector3(38.0, _n.lane.plan.level(38.0, 0.3) + 0.05, 0.3), PI / 2)
		w.eye.yaw = -PI / 2
		w.eye.pitch = -0.02
		w.eye.first_person = false
		_n.pick_up(_n.arms.put(kind, Transform3D(Basis.IDENTITY, Vector3(0, -50, 0)), int(a.get("x", 0))), "me")
		var g := _n.fists.gun
		var l := w.look
		for shot: String in str(a.get("shots", "low,ads,load,own,eye")).split(","):
			g.stop()
			g.rounds = g.holds()
			_n.rules.people.me.life = 100.0
			w.needs.warmth = 90.0
			get_viewport().disable_3d = true      # only what is kept is drawn
			w.eye.first_person = shot in ["own", "eye"]
			g.aiming = shot in ["ads", "eye"]
			for i in 40:
				await get_tree().process_frame
			if shot == "load":
				g.rounds = 0
				g.aiming = false
				g.reload()
				for i in int((float(g.numbers().open) + 0.4 * float(g.numbers().each)) * 30.0) + 2:
					await get_tree().process_frame
			var f := Basis(Vector3.UP, w.facing)
			var mid := w.body.global_position + Vector3.UP * 1.30
			_c.look_at_from_position(mid + f * Vector3(-1.45, 0.25, 1.05), mid + f * Vector3(0, -0.05, 0.25))
			lamp.position = _c.position + Vector3.UP * 0.8
			(_c if shot in ["low", "ads", "load"] else w.eye).make_current()
			w.screen.visible = false
			get_viewport().disable_3d = false
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [a.out, kind, shot])
			var c_ := w.eye.global_transform.affine_inverse()
			for q: String in ["upperarm01_R", "lowerarm01_R", "wrist_R", "lowerarm01_L", "wrist_L"]:
				print("  %s from the eye %s" % [q, (c_ * l.bone_at(q)).snappedf(0.01)])
			print("HELD %s %s palm %.3f m off, left hand %.3f m off, state %s" % [kind, shot, (l.global_transform * l._palm).distance_to(l.held_at), l.bone_at("wrist_L").distance_to(l.reach[0]), _n.rules.people.me.state])
	OS.kill(OS.get_process_id())
