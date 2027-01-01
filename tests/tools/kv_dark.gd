extends Node
## How well one sees at places of the night, away from lamps and beside them (D-2019): a picture at each, its mean brightness, and that of the person in the middle.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 res://tests/tools/kv_dark.tscn -- --out DIR [--level 6] [--at "292,-34;20,0"]

func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(1)
	KvSurfaces.unpack = true
	KvSurviveNight.level = int(a.get("level", 6))
	KvGroundPlan.wanted = KvSurviveNight.level >= 6
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	seed(7)
	var n := KvSurviveNight.new()
	n.seed_ = 5
	add_child(n)
	Graphics.set_process(false)
	n._awake = 20.0
	n.feel.lids = 0.0
	n._others_go(false)
	n.stopped.new_night(0, 0)
	var w := n.walker
	w.screen.enabled = true
	w.hold_eye = false
	w.unseen = false
	w.rest = false
	n._take_in_hand("me", "kestrel", 30, 90)
	w.look.wear([])
	var k := 0
	for p: String in str(a.get("at", "292,-34;255,0;330,60;20,0;45,0")).split(";"):
		var q := p.split_floats(",")
		w.place(KvShelters.world(Vector2(q[0], q[1]), n.lane.plan) + Vector3(0, 0.05, 0), deg_to_rad(float(a.get("yaw", -90))))
		get_viewport().disable_3d = true
		for i in 170:
			n.rules.people.me.life = 100.0
			if i == 160:
				get_viewport().disable_3d = false
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var pic := get_viewport().get_texture().get_image()
		pic.save_png("%s/dark_%d.png" % [a.get("out", "."), k])
		k += 1
		var all := pic.duplicate() as Image
		all.resize(16, 8, Image.INTERPOLATE_LANCZOS)
		var sum := 0.0
		for x in 16:
			for y in 8:
				sum += all.get_pixel(x, y).get_luminance()
		print("DARK %s: lamps %.3f, exposed %.2f, mean %.0f of 255" % [p, n.lane.lights.lit(), n._air.tonemap_exposure, sum / 128.0 * 255.0])
	OS.kill(OS.get_process_id())
