extends Node
## Crouching, lying and crawling with a gun, the real player through the game's own camera (D-2014):
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_low_film.tscn -- [--kind kestrel]

## seconds, move, turn rad/s, and what is pressed when it begins
const STEPS := [[0.7, Vector2.ZERO, 0.0, ""], [1.6, Vector2(0, 1), 0.0, ""], [1.0, Vector2.ZERO, 0.0, "low"], [2.0, Vector2(0, 1), 0.0, ""], [1.2, Vector2(-1, 0), 0.0, ""], [1.2, Vector2.ZERO, 0.0, "fire"],
	[1.3, Vector2.ZERO, 0.0, "lie"], [3.0, Vector2(0, 1), 0.0, ""], [1.4, Vector2(-0.7, 0.7), 0.3, ""], [1.6, Vector2.ZERO, 0.0, "fire"], [1.6, Vector2.ZERO, 0.0, "aim"], [1.2, Vector2.ZERO, 0.0, "lie"], [1.6, Vector2(0, 1), 0.0, ""]]

## --about 1: running every way with what --kind says ("none": empty hands), always looking ahead (D-2015)
const ABOUT := [[0.7, Vector2.ZERO, 0.0, ""], [1.6, Vector2(0, 1), 0.0, ""], [1.0, Vector2.ZERO, 0.0, ""], [1.6, Vector2(-1, 0), 0.0, ""], [1.8, Vector2(1, 0), 0.0, ""], [1.5, Vector2(0, 1), 0.0, ""], [1.6, Vector2(0, -1), 0.0, ""],
	[1.5, Vector2(-0.7, 0.7), 0.0, ""], [1.5, Vector2(0.7, 0.7), 0.0, ""], [1.4, Vector2(0, 0.45), 0.0, ""], [1.4, Vector2(-0.45, 0), 0.0, ""], [1.0, Vector2.ZERO, 0.0, ""]]

## --about 2: running and turning as a thumb does it: 90 and 180 degrees in a fifth of a second, a zigzag, a long bend, and turning on the spot
const TURNS := [[0.5, Vector2.ZERO, 0.0, ""], [1.4, Vector2(0, 1), 0.0, ""], [0.2, Vector2(0, 1), 7.85, ""], [1.2, Vector2(0, 1), 0.0, ""], [0.2, Vector2(0, 1), -7.85, ""], [1.2, Vector2(0, 1), 0.0, ""],
	[0.25, Vector2(0, 1), 12.57, ""], [1.4, Vector2(0, 1), 0.0, ""], [0.3, Vector2(0, 1), 3.5, ""], [0.3, Vector2(0, 1), -3.5, ""], [0.3, Vector2(0, 1), 3.5, ""], [0.3, Vector2(0, 1), -3.5, ""], [2.0, Vector2(0, 1), 1.4, ""],
	[0.8, Vector2.ZERO, 0.0, ""], [0.2, Vector2.ZERO, 7.85, ""], [1.0, Vector2.ZERO, 0.0, ""], [0.25, Vector2.ZERO, -12.57, ""], [1.0, Vector2.ZERO, 0.0, ""]]

## --about 3, with a rifle that has a scope: raise it, look across slowly and quickly, fire twice, follow while walking, crouch, lower it; then quickly up, fire, down (D-2021)
const SCOPE := [[0.6, Vector2.ZERO, 0.0, ""], [1.2, Vector2.ZERO, 0.0, "aim"], [1.2, Vector2.ZERO, 0.06, "aim"], [0.4, Vector2.ZERO, -0.35, "aim"], [1.0, Vector2.ZERO, 0.0, "aim"], [1.6, Vector2.ZERO, 0.0, "shot"], [1.6, Vector2.ZERO, 0.0, "shot"],
	[1.4, Vector2(0.5, 0.0), 0.0, "aim"], [1.2, Vector2(0, 0.5), 0.0, "aim"], [0.9, Vector2.ZERO, 0.0, ""], [0.45, Vector2.ZERO, 0.0, "aim"], [0.3, Vector2.ZERO, 0.0, "shot"], [1.2, Vector2.ZERO, 0.0, ""]]


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(1)
	KvSurfaces.unpack = true
	KvSurviveNight.level = 6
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
	w.place(KvShelters.world(Vector2(292, -34), n.lane.plan) + Vector3(0, 0.05, 0), deg_to_rad(float(a.get("yaw", -90))))
	for s: Array in ({"1": ABOUT, "2": TURNS, "3": SCOPE}.get(str(a.get("about", "")), STEPS)):
		match s[3]:
			"low": w.screen.crouch_pressed.emit()
			"lie": w.screen.lie_pressed.emit()
		var t := 0.0
		var shot: bool = s[3] == "shot"
		while t < float(s[0]):
			n.rules.people.me.life = 100.0
			w.screen.move = s[1]
			var gun := n.fists.gun
			if gun:
				gun.aiming = s[3] in ["aim", "shot"]
				if shot and gun._wait <= 0.0 and t > 0.2:
					shot = false
					gun.rounds = gun.holds()
					n._pull()
			if gun and s[3] == "fire" and gun._wait <= 0.0 and t > 0.25 and t < float(s[0]) - 0.3:
				gun.rounds = gun.holds()
				n._pull()
			await get_tree().process_frame
			t += get_process_delta_time()
			w.eye.yaw += float(s[2]) * get_process_delta_time()
	get_tree().quit()
