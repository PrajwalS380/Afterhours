extends Node
## Your back to a wall, the real player through the game's own camera: back until it stops, stand, turn, along it, fire (D-2017):
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_wall_film.tscn -- [--kind kestrel] [--at 20,0] [--yaw 0] [--level 1]
## Says twice a second how far back the camera stands.

## seconds, move, turn rad/s, what
const STEPS := [[0.6, Vector2.ZERO, 0.0, ""], [1.8, Vector2(0, -1), 0.0, ""], [1.0, Vector2.ZERO, 0.0, ""], [1.0, Vector2.ZERO, 0.9, ""], [1.0, Vector2.ZERO, -0.9, ""], [1.4, Vector2(1, 0), 0.0, ""], [1.4, Vector2(-1, 0), 0.0, ""],
	[1.2, Vector2.ZERO, 0.0, "fire"], [1.2, Vector2.ZERO, 0.0, "aim"], [1.6, Vector2(0, 1), 0.0, ""]]


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(1)
	KvSurfaces.unpack = true
	KvSurviveNight.level = int(a.get("level", 1))
	KvGroundPlan.wanted = true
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
	if a.get("kind", "") != "none":
		n._take_in_hand("me", str(a.get("kind", "kestrel")), 30, 90)
	w.look.wear([])
	var at := str(a.get("at", "20,0")).split_floats(",")
	w.place(Vector3(at[0], n.lane.plan.level(at[0], at[1]) + 0.05, at[1]), deg_to_rad(float(a.get("yaw", 0))))
	for s: Array in STEPS:
		var t := 0.0
		while t < float(s[0]):
			n.rules.people.me.life = 100.0
			w.screen.move = s[1]
			var gun := n.fists.gun
			if gun:
				gun.aiming = s[3] == "aim"
				if s[3] == "fire" and gun._wait <= 0.0 and t > 0.25 and t < float(s[0]) - 0.3:
					gun.rounds = gun.holds()
					n._pull()
			await get_tree().process_frame
			t += get_process_delta_time()
			w.eye.yaw += float(s[2]) * get_process_delta_time()
			if Engine.get_process_frames() % 15 == 0:
				print("WALL at %s back %.2f m, lens %.0f" % [w.body.global_position.snapped(Vector3.ONE * 0.1), w.eye._far, w.eye.fov])
	get_tree().quit()
