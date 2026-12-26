extends Node
## What you see from behind (D-1871): pictures in the lane, in a fight, over the sights, crouching, in a house, with others at 6 to 45 m.
##   xvfb-run -a godot --path . --resolution 1200x540 --fixed-fps 30 res://tests/tools/kv_view_shot.tscn -- --out DIR [--level 1] [--screen] [--tabs 1]

## name, x, z, look yaw (deg), what: walk, run, aim, crouch, fight, stand
const AT := [["walk", 20.0, 0.0, -90.0], ["run", 30.0, 0.0, -90.0], ["aim", 38.0, 0.3, -90.0], ["crouch", 45.0, 0.0, -90.0], ["back", 60.0, 0.0, 90.0], ["room", 0.0, 0.0, 0.0], ["low", 30.0, 0.0, -90.0]]

var _n := KvSurviveNight.new()


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(a.get("out", "user://"))
	DirAccess.make_dir_recursive_absolute(out)
	Graphics.force_tier(1)
	KvSurfaces.unpack = true
	KvSurviveNight.level = int(a.get("level", 1))
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_n.seed_ = 5
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	var w := _n.walker
	w.hold_eye = false
	w.unseen = false
	w.rest = false
	w.eye.first_person = false
	_n._others_go(false)
	for s: Array in AT:
		w.place(Vector3(s[1], _n.lane.plan.level(s[1], s[2]) + 0.05, s[2]), deg_to_rad(s[3]) + PI)
		if s[0] == "room":
			var q := _n.lane.plan.plot("S1")
			w.place(Vector3((q.x0 + q.x1) * 0.5, q.floor + 0.05, 4.2), 0.0)
		w.eye.yaw = deg_to_rad(s[3])
		w.eye.pitch = -0.10 if s[0] != "low" else 0.25
		var ahead := Vector3(-sin(w.eye.yaw), 0, -cos(w.eye.yaw))
		var i := 0
		for o: KvSurvivor in _n.others.values():
			if i > 6:
				break
			var p: Vector3 = w.body.global_position + ahead * [6.0, 10.0, 15.0, 21.0, 28.0, 36.0, 45.0][i] + ahead.cross(Vector3.UP) * [0.8, -0.7, 0.3, -0.5, 0.6, 0.0, 0.4][i]
			p.y = _n.lane.plan.level(p.x, p.z) + 0.05
			o.place(p, 0.0)
			i += 1
		for f in 75:
			w.screen.move = Vector2(0, 1.0 if s[0] == "run" else 0.45) if s[0] in ["walk", "run", "back"] else Vector2.ZERO
			w.body.stance = PlayerBody.Stance.CROUCH if s[0] == "crouch" else PlayerBody.Stance.STAND
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(s[0] + ".png"))
		if s[0] == "walk":                       # the screen (chapter 65): with a gun, the wheel open, one sign touched
			w.screen.move = Vector2.ZERO
			w.screen.places.fresh()
			w.screen.enabled = true
			w.screen.visible = true
			process_mode = Node.PROCESS_MODE_ALWAYS
			_n.fists.arm = ""
			if a.has("look"):
				w.look.looks = {"kestrel": str(a.look)}
				KvTakedown.worn = w.look.looks
			var tabs: Array = KvPrefs.TABS if a.has("tabs") else ["controls", "cross"]
			for shot: String in (["voice", "voices"] if a.has("talk") else []) + ["gun", "bag", "fell", "trunk", "open", "arrange", "map", "near"] + (["living", "living_aim"] if a.has("look") else []) + tabs:      # --look "cloudburst|voice,flame,nest,rising|0"
				w.screen.gun = {"kind": str(a.get("gun", "rifle")), "rounds": 4, "holds": 6, "spare": 6, "aim": false, "up": 1.0, "ads": 0.0, "spread": 14.0, "loading": false}
				_n.set_process(false)
				w.set_process(false)
				w.set_physics_process(false)
				_n.set_physics_process(false)
				w.screen.arranging = shot == "arrange"
				w.screen.chosen = "aim" if shot == "arrange" else ""
				if shot.begins_with("voice"):        # --talk: you speak to your team and two others are heard
					_n.voice.mic = KvVoice.TEAM
					_n.voice.level = 0.8
					_n.voice.ear = KvVoice.NEAR if shot == "voice" else KvVoice.OFF
					for q: int in [1, 4, 7]:
						_n.voice._heard[q] = Time.get_ticks_msec() + 100000
					_n.voice.silent = {4: true} if shot == "voices" else {}
					w.screen.voices_open = shot == "voices"
				else:
					w.screen.voices_open = false
				if shot == "bag":
					_n._take_in_hand("me", "kestrel", 24, 60)
					_n.fists.sling(1, {"kind": "rifle", "rounds": 4, "spare": 9, "x": 0, "left": 0})
					_n.fists.pockets = {"wrap": 3, "kit": 1, "tea": 1, "boom": 2, "fog": 1}
					_n.wear = "wool"
					_n.rules.people.me.life = 60.0
					w.screen.bag.open = true
					_n._bag_knows()
				elif shot == "fell":
					w.screen.bag.open = false
					var ids: Array = _n.others.keys()
					for e: Array in [[ids[0], ids[1], "shotgun", false], [ids[2], "", "cold", false], [ids[3], "me", "kestrel", true]]:
						var who: KvSurvive.Person = _n.rules.people[e[0]]
						who.by = e[1]
						who.with = e[2]
						who.head = e[3]
						_n._say_fall(e[0], true)
					w.screen.takedown.mine = 3
				elif shot == "trunk":
					var p: Vector3 = w.body.global_position + ahead * 1.5 + ahead.cross(Vector3.UP) * 0.95
					p.y = _n.lane.plan.level(p.x, p.z)
					_n.trunks.put(p, w.eye.yaw + 0.3, {"coat": "wool", "arm": "kestrel", "rounds": 9, "spare": 20}, str(a.get("look", "")))
					w.eye.pitch = -0.35
				elif shot == "open":
					_n.trunks.open(_n.trunks.all[-1], "")
				if shot in ["bag", "fell", "trunk", "open"]:
					w.set_process(true)
					w.set_physics_process(true)
					for q in (30 if shot == "fell" else 14):
						await get_tree().process_frame
						if shot == "fell" and q in [4, 9]:
							await RenderingServer.frame_post_draw
							get_viewport().get_texture().get_image().save_png(out.path_join("fell%d.png" % q))
				if shot.begins_with("living"):
					w.eye.pitch = -0.02
					w.screen.takedown.big = {}
					w.eye.first_person = shot == "living_aim"
					_n._take_in_hand("me", "kestrel", 24, 60)
					w.set_process(true)
					w.set_physics_process(true)
					_n.set_process(true)
					_n.set_physics_process(true)
					_n.fists.gun.aiming = shot == "living_aim"
					for q in 22:
						await get_tree().process_frame
					_n.fists.gun.pull()
					for q in 2:
						await get_tree().process_frame
					_n.set_process(false)
				if shot in ["map", "near"]:
					w.screen.enabled = true
					_n._map(true)
					_n._on_map(w.body.global_position + Vector3(18, 0, 3), 90.0)
					_n._knows_map(0.01)
					for q in 2:
						await get_tree().process_frame
					_n.big_map._in = 1.0
					if shot == "near":
						_n.big_map.chart.px = 22.0 * w.screen.size.y / 1080.0 * 1.6
						_n.big_map.mark(w.screen.size * Vector2(0.62, 0.35))
						_n.big_map.chart.mid = Vector2(w.body.global_position.x, w.body.global_position.z)
						_n.big_map._settle(1.0)
				elif _n.big_map:
					_n._map(false)
				if shot in tabs:
					_n._settings(true)
					_n.set_page.show_tab(shot)
					_n.set_page._in = 1.0
				w.screen.queue_redraw()
				for q in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out.path_join(shot + ".png"))
			w.screen.arranging = false
			_n._settings(false)
			if "--screen" in OS.get_cmdline_user_args():
				break
		print("VIEW ", s[0], " far ", snappedf(w.eye.global_position.distance_to(w.look.bone_at("head")), 0.01), " fov ", snappedf(w.eye.fov, 0.1))
	get_tree().quit()
