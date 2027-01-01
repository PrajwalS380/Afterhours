extends Node
## The player as you see them on the phone, through the game's own camera: walk, sprint, aside, a turn, backwards firing, aiming (chapter 74).
##   xvfb-run -a godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tools/kv_behind_film.tscn -- --dir D
##     [--level 1] [--at 20,0] [--yaw -90] [--part 1/2] [--wear oilskin] [--kind khatmal] [--also shikra] [--to 15]

## --play fire: bursts from behind, standing, walking, aside, then over the sights
const FIRE := [[0.0, Vector2.ZERO, false, 0.0, ""], [0.5, Vector2.ZERO, false, 0.0, "fire"], [1.5, Vector2.ZERO, false, 0.0, ""], [1.9, Vector2(0, 0.6), false, 0.0, "fire"], [2.5, Vector2(0, 0.6), false, 0.0, ""], [2.9, Vector2(1, 0), false, 0.0, "fire"], [3.4, Vector2(-1, 0), false, 0.0, ""], [3.9, Vector2.ZERO, false, 0.0, ""], [4.2, Vector2.ZERO, false, 0.0, "aim"], [4.6, Vector2.ZERO, false, 0.0, "aim fire"]]
## --play peek: beside a wall's edge, out to both sides, firing
const PEEK := [[0.0, Vector2.ZERO, false, 0.0, ""], [0.5, Vector2.ZERO, false, 0.0, "right"], [1.4, Vector2.ZERO, false, 0.0, "right aim"], [1.8, Vector2.ZERO, false, 0.0, "right aim fire"], [2.6, Vector2.ZERO, false, 0.0, ""], [3.2, Vector2.ZERO, false, 0.0, "left"], [4.0, Vector2.ZERO, false, 0.0, "left fire"], [4.8, Vector2.ZERO, false, 0.0, ""]]

## [from s, walk, runs, turn in rad/s, what]
const PLAY := [[0.0, Vector2.ZERO, false, 0.0, ""], [0.6, Vector2(0, 0.45), false, 0.0, ""], [2.6, Vector2(0, 1), true, 0.0, ""], [5.0, Vector2(1, 0.3), false, 0.0, ""], [5.6, Vector2(-1, 0.3), false, 0.0, ""],
	[6.3, Vector2(0, 1), true, -0.5, ""], [7.2, Vector2(0, 1), true, 0.5, ""], [8.1, Vector2.ZERO, false, 0.0, ""], [8.6, Vector2(0, 0.6), false, 0.0, "fire"], [10.0, Vector2.ZERO, false, 0.0, ""], [10.5, Vector2.ZERO, false, 0.0, "aim"], [11.0, Vector2.ZERO, false, 0.0, "aim fire"], [12.0, Vector2.ZERO, false, 0.0, "low"], [12.5, Vector2(0, 1), false, 0.0, "low"], [14.0, Vector2(1, 0.2), false, 0.0, "low"]]
var _n := KvSurviveNight.new()


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = int(a.get("level", 1))
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	seed(7)
	_n.seed_ = 5
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n._wear(str(a.get("wear", "oilskin")))
	_n._others_go(false)
	_n.stopped.new_night(0, 0)
	var w := _n.walker
	w.screen.enabled = true
	w.hold_eye = false
	w.unseen = false
	w.rest = false
	_n._take_in_hand("me", str(a.get("kind", "khatmal")), 30, 90)
	if a.has("also"):
		w.look.sling(1, str(a.also))
	var at := str(a.get("at", "20,0")).split_floats(",")
	var yaw := deg_to_rad(float(a.get("yaw", -90)))
	w.place(Vector3(at[0], _n.lane.plan.level(at[0], at[1]) + 0.05, at[1]), yaw)
	var g := _n.fists.gun
	var part := str(a.get("part", "1/1")).split_floats("/")
	var play: Array = {"peek": PEEK, "fire": FIRE}.get(str(a.get("play", "")), PLAY)
	var all := int(float(a.get("to", 15.0 if play == PLAY else 5.4)) * 60.0)
	get_viewport().disable_3d = true
	for i in 60:
		await get_tree().process_frame
	w.screen.visible = false
	for i in all:
		var now := i / 60.0
		var p: Array = play[0]
		for q: Array in play:
			if now >= q[0]:
				p = q
		_n.rules.people.me.life = 100.0
		w.screen.move = p[1]
		w.screen.sprinting = p[2]
		w.eye.yaw += float(p[3]) / 60.0
		g.aiming = "aim" in str(p[4])
		w.screen.lean = 1 if "right" in str(p[4]) else -1 if "left" in str(p[4]) else 0
		w._crouch = "low" in str(p[4])
		g.held = "fire" in str(p[4])
		if g.held and g._wait <= 0.0:
			_n._pull()
		var mine := i % 2 == 0 and int(i * part[1] / all) == int(part[0]) - 1
		get_viewport().disable_3d = not mine
		await get_tree().process_frame
		if mine:
			w.screen.visible = false
			w.eye.make_current()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/f%04d.jpg" % [a.dir, i / 2], 0.93)
	OS.kill(OS.get_process_id())
