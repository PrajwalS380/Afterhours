extends Node
## The game under somebody's hand from far away: real finger touches on a screen of a phone's shape, and pictures of what
## the player sees (D-1783). Between two orders the whole game stands still. Orders come as a file:
##   godot --path . --fixed-fps 30 --resolution 1066x480 res://tests/tools/play_by_hand.tscn -- --dir <dir> [--scene res://…]
##   <dir>/do.txt, one order a line, x and y from 0 to 1 across the screen:
##     tap x y [s] · down finger x y · move finger x y s · up finger · drag x0 y0 x1 y1 s · wait s · film s every
##     rec · cut (a film of all that happens between, 10 pictures a second) · say words (a line under the film)
##     shot · away s (another app in front) · back · where · low (memory is short) · quit
##   then <dir>/go. When all is done stands <dir>/done with what happened; pictures are <dir>/0001.png and on.

var dir := ""
var _n := 0
var _t := 0.0
var _down := {}
var _at := {}                            ## finger -> where it is
var _told: Array[String] = []
var _film: FileAccess                    ## a line for each picture of the film: time, fingers, words
var _shots := 0
var _words := ""
var _tick := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	dir = a[a.find("--dir") + 1]
	DirAccess.make_dir_recursive_absolute(dir)
	KvSurfaces.unpack = true                                 # no phone chip here that reads packed pictures
	Graphics.set_process(false)                              # this machine is slow, the player's phone is not
	var scene: String = a[a.find("--scene") + 1] if a.has("--scene") else "res://game/kv/lab/lab.tscn"
	_draw_world(false)
	get_tree().root.child_entered_tree.connect(func(n: Node) -> void: _told.append("%.1f scene %s" % [_t, n.name]))
	(func() -> void:
		get_tree().current_scene = null                       # or it would be freed with the scene it leaves
		get_tree().change_scene_to_file(scene)
		_play()).call_deferred()


func _play() -> void:
	while true:
		await _frames(1)
		while not FileAccess.file_exists(dir + "/go"):
			OS.delay_msec(60)                                # nothing moves while somebody thinks
		DirAccess.remove_absolute(dir + "/go")
		_told.clear()
		for l in FileAccess.get_file_as_string(dir + "/do.txt").split("\n", false):
			await _do(l.strip_edges().split(" ", false))
		var f := FileAccess.open(dir + "/done.part", FileAccess.WRITE)
		f.store_string("t %.1f\n" % _t + "\n".join(_told))
		f.close()
		DirAccess.rename_absolute(dir + "/done.part", dir + "/done")


func _do(o: PackedStringArray) -> void:
	if o.is_empty():
		return
	print("HAND %d ms, game %.1f s, %s, draws %s %d" % [Time.get_ticks_msec(), _t, " ".join(o), RenderingServer.render_loop_enabled, Engine.get_frames_drawn()])
	match o[0]:
		"tap":
			_touch(5, _px(o[1], o[2]), true)
			await _secs(float(o[3]) if o.size() > 3 else 0.12)
			_touch(5, _at[5], false)
			await _frames(2)
		"down":
			_touch(int(o[1]), _px(o[2], o[3]), true)
			await _frames(1)
		"move":
			await _slide(int(o[1]), _px(o[2], o[3]), float(o[4]))
		"up":
			_touch(int(o[1]), _at[int(o[1])], false)
			await _frames(1)
		"drag":
			_touch(6, _px(o[1], o[2]), true)
			await _frames(1)
			await _slide(6, _px(o[3], o[4]), float(o[5]))
			_touch(6, _at[6], false)
			await _frames(1)
		"wait":
			await _secs(float(o[1]))
		"film":
			var left := float(o[1])
			while left > 0.0:
				await _secs(float(o[2]))
				left -= float(o[2])
				await _shot()
		"rec":
			DirAccess.make_dir_recursive_absolute(dir + "/film")
			for old in DirAccess.get_files_at(dir + "/film"):    # never two films in one
				if old.ends_with(".jpg"):
					DirAccess.remove_absolute(dir + "/film/" + old)
			_film = FileAccess.open(dir + "/film/film.txt", FileAccess.WRITE)
			_shots = 0
		"cut":
			_film.close()
			_film = null
		"say":
			_words = " ".join(o.slice(1))
		"shot":
			await _shot()
		"away":
			get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
			await _secs(float(o[1]))
			get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
			get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		"back":
			get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
			await _frames(2)
		"where":                                             # for finding out why, never for playing
			var n := get_tree().current_scene as KvNight
			var sn := get_tree().current_scene as KvSurviveNight
			if sn:
				var sp: KvSurvive.Person = sn.rules.people.me
				_told.append("%.1f %s@%d at %.1v yaw %.2f %s life %d warm %d wet %d wears %s taken %d | %s" % [_t, sn.rules.phase, sn.rules.t, sn.walker.body.global_position, sn.walker.eye.yaw, sp.state, sp.life, sn.walker.needs.warmth, sn.walker.needs.wet, sn.wear, sn.rules.taken, sn.walker.screen.hand.chosen.get("id", "")])
				_told.append("   " + ", ".join(sn.others.values().filter(func(o: KvSurvivor) -> bool: return o.at().distance_to(sn.walker.body.global_position) < 15.0).map(func(o: KvSurvivor) -> String: return "%s %s %s %.0v" % [o.id, sn.rules.people[o.id].state, o.want, o.at()])))
			if n:
				var w := n.walker
				_told.append("%.1f at %.2v yaw %.2f pitch %.2f speed %.1f" % [_t, w.body.global_position, w.eye.yaw, w.eye.pitch, w.body.horizontal_speed()])
				_told.append("   clues %s buttons %s" % [n.case.book.clues.map(func(c: Dictionary) -> String: return c.id), w.options.call().map(func(o: Dictionary) -> String: return str(o.id))])
		"skip":                                              # to a later second of a survival night, to look at one part of it
			(get_tree().current_scene as KvSurviveNight).rules.t = float(o[1])
		"be":                                                # x, z, yaw
			var w2 := (get_tree().current_scene as KvSurviveNight).walker
			w2.place(KvShelters.world(Vector2(float(o[1]), -float(o[2])), (get_tree().current_scene as KvSurviveNight).lane.plan) + Vector3(0, 0.05, 0), float(o[3]))
			await _frames(3)
		"crate":                                             # stands before crate <n>
			var n3 := get_tree().current_scene as KvSurviveNight
			var d3: Dictionary = n3.crates.all[int(o[1])]
			n3.walker.place(d3.stand + Vector3(0, 0.05, 0), atan2(-(d3.at.x - d3.stand.x), -(d3.at.z - d3.stand.z)))
			await _frames(3)
		"arm":                                               # arm <me|p0…> <bamboo|bat|umbrella>
			(get_tree().current_scene as KvSurviveNight).pick_up((get_tree().current_scene as KvSurviveNight).arms.put(o[2], Transform3D.IDENTITY), o[1])
		"meet":                                              # one of the others stands before you
			var n3 := get_tree().current_scene as KvSurviveNight
			var o3: KvSurvivor = n3.others[o[1]]
			var e3 := n3.walker.eye.yaw
			o3.place(n3.walker.body.global_position + Vector3(-sin(e3), 0.05, -cos(e3)) * float(o[2]), 0.0)
			o3.hit_by("me")
			n3._foe = o[1]
			n3._foe_s = 3.0
			if o.size() > 3:
				n3.rules.people[o[1]].life = float(o[3])
				o3._think_in = 99.0              # stands and takes it
				o3.want = ""
				o3.trail = []
		"low":
			get_tree().root.propagate_notification(MainLoop.NOTIFICATION_OS_MEMORY_WARNING)
		"quit":
			get_tree().quit()


func _px(x: String, y: String) -> Vector2:
	return Vector2(float(x), float(y)) * Vector2(DisplayServer.window_get_size())


func _touch(finger: int, at: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = on
	Input.parse_input_event(e)
	_at[finger] = at
	if on:
		_down[finger] = true
	else:
		_down.erase(finger)


func _slide(finger: int, to: Vector2, s: float) -> void:
	var from: Vector2 = _at[finger]
	var n := maxi(int(s * 30.0), 1)
	for i in n:
		var p := from.lerp(to, (i + 1.0) / n)
		var e := InputEventScreenDrag.new()
		e.index = finger
		e.position = p
		e.relative = p - _at[finger]
		e.velocity = e.relative * 30.0
		Input.parse_input_event(e)
		_at[finger] = p
		await _frames(1)


func _secs(s: float) -> void:
	await _frames(maxi(int(s * 30.0), 1))


func _frames(n: int) -> void:
	for i in n:
		_tick += 1
		var now := _film != null and _tick % 3 == 0
		if now:
			_draw_world(true)
		await get_tree().process_frame
		_t += 1.0 / 30.0
		if now:
			await RenderingServer.frame_post_draw
			_shots += 1
			get_viewport().get_texture().get_image().save_jpg(dir + "/film/%05d.jpg" % _shots, 0.9)
			var where: Array = _down.keys().map(func(f: int) -> String: return "%.0f,%.0f" % [_at[f].x, _at[f].y])
			_film.store_line("%.2f|%s|%s" % [_t, " ".join(where), _words])
			_film.flush()
			_draw_world(false)


func _shot() -> void:
	_draw_world(true)
	for i in 3:                                              # lamps, mirrors and pictures need a frame to settle
		await RenderingServer.frame_post_draw
	_n += 1
	get_viewport().get_texture().get_image().save_png(dir + "/%04d.png" % _n)
	_draw_world(false)


## Without a graphics chip a picture takes seconds: it draws only when somebody looks.
func _draw_world(on: bool) -> void:
	RenderingServer.render_loop_enabled = on
	get_tree().root.disable_3d = not on
