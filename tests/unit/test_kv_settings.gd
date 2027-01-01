extends "res://tests/test_case.gd"
## The settings (D-1880): every row stands for something real, fits, is kept, and can be put back.

var _was := {}


func _tree() -> SceneTree:
	return Engine.get_main_loop()


func _keep() -> void:
	_was = {}
	for tab: String in KvPrefs.TABS:
		for r: Dictionary in KvPrefs.rows(tab):
			if r.has("id") and KvPrefs.standard(r.id) != null:
				_was[r.id] = KvPrefs.v(r.id)


func _back() -> void:
	for id: String in _was:
		KvPrefs.put(id, _was[id])
	KvPrefs.forget()


func _panel(size: Vector2) -> KvSettings:
	var p := KvSettings.new()
	_tree().root.add_child(p)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.size = size
	return p


func _press(p: KvSettings, at: Vector2, to := Vector2.INF) -> void:
	p._down(at)
	if to.is_finite():
		p._move(at.lerp(to, 0.5))
		p._move(to)
		p._up(to)
	else:
		p._up(at)


func test_every_row_stands_for_something() -> void:
	var many := 0
	var all := ""
	for f: String in ["face/kv_prefs", "face/kv_screen", "face/kv_cross", "play/kv_eye", "play/kv_walker", "survive/kv_survive_night", "face/kv_say", "net/kv_voice"]:
		all += FileAccess.get_file_as_string("res://game/kv/%s.gd" % f)
	var used := all.substr(all.find("# ----"))
	for tab: String in KvPrefs.TABS:
		assert_true(KvPrefs.title(tab) != "" and KvSettings.SIGNS.has(tab) and KvSigns.picture(KvSettings.SIGNS[tab]) != null, tab)
		for r: Dictionary in KvPrefs.rows(tab):
			if not r.has("id") or r.k == "do" or r.id in ["view", "set", "preset"]:
				continue
			many += 1
			var d: Variant = KvPrefs.standard(r.id)
			assert_true(d != null, "%s has a start" % r.id)
			if not KvPrefs.ELSEWHERE.has(r.id):
				var n := used.count('"%s"' % r.id)
				assert_true(n >= 2 or r.id.begins_with("cam_") or r.id.begins_with("ads_"), "%s changes nothing (%d)" % [r.id, n])
			match r.k:
				"slide": assert_true(float(d) >= r.from - 0.001 and float(d) <= r.to + 0.001, r.id)
				"pick": assert_true(r.of.any(func(o: Array) -> bool: return o[0] == d), r.id)
				"ink": assert_true(KvPrefs.INKS.has(d), r.id)
				"switch": assert_true(d is bool, r.id)
	assert_true(many >= 75, "%d options" % many)


func test_a_thumb_changes_it_and_it_stays() -> void:
	_keep()
	var p := _panel(Vector2(1600, 720))
	p.show_tab("controls")
	var find := func(id: String) -> int:
		for i in p._rows.size():
			if p._rows[i].get("id", "") == id:
				return i
		return -1
	KvPrefs.put("crouch", "toggle")
	var i: int = find.call("crouch")
	_press(p, p.choices(i)[1].get_center())
	KvPrefs.forget()
	assert_eq(KvPrefs.v("crouch"), "hold", "written down")
	i = find.call("stick_size")
	var b := p.bar(i)
	_press(p, b.get_center(), Vector2(b.end.x + 200, b.get_center().y))
	KvPrefs.forget()
	assert_eq(KvPrefs.v("stick_size"), 1.5, "to its end and no farther")
	# down the list with a finger, without touching any value
	var was := KvPrefs.v("stick_size") as float
	_press(p, b.get_center(), b.get_center() - Vector2(0, 200))
	assert_true(p._scroll > 100.0 and KvPrefs.v("stick_size") == was, "%.0f" % p._scroll)
	assert_true(p._scroll <= p._long() + 0.1)
	_press(p, p.fresh_at().get_center())
	assert_eq([KvPrefs.v("crouch"), KvPrefs.v("stick_size")], ["toggle", 1.0], "as it came")
	_press(p, p.tab_at(4).get_center(), p.tab_at(1).get_center())
	assert_true(p._tab_scroll > 100.0 and p.tab == "controls", "the sections roll under a thumb, and none opens")
	_press(p, p.tab_at(6).get_center())
	assert_eq(p.tab, KvPrefs.TABS[6])
	var ends := []
	p.closed.connect(func() -> void: ends.append("shut"))
	p.leaves.connect(func() -> void: ends.append("out"))
	_press(p, p.exit_at().get_center())
	assert_eq(ends, [], "at home there is no match to leave")
	p.in_night = true
	_press(p, p.exit_at().get_center())
	_press(p, p.close_at())
	_press(p, p.exit_at().get_center(), p.close_at())
	assert_eq(ends, ["out", "shut"], "a finger that slides onto the cross shuts nothing")
	p.queue_free()
	_back()


func test_it_fits_every_phone() -> void:
	for wide: float in [1.33, 1.6, 1.78, 2.22, 2.4]:
		var p := _panel(Vector2(720.0 * wide, 720))
		assert_true(Rect2(Vector2.ZERO, p.size).encloses(p.box()), "%.2f" % wide)
		assert_eq(p.box(), Rect2(Vector2.ZERO, p.size), "the whole screen (AD-5; a small panel was too small for a finger)")
		for tab: String in KvPrefs.TABS:
			p.show_tab(tab)
			for i in p._rows.size():
				var r: Dictionary = p._rows[i]
				if r.has("label") and r.k != "head":
					var px := p.TYPE.get_string_size(r.label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(0.0420 * 720)).x
					assert_true(px * 0.72 < p._label_wide(i, p.row_at(i)), "%s is too long" % r.label)
		p.queue_free()


func test_broken_values_come_as_new() -> void:
	_keep()
	Settings.set_value("kv", "stick_size", "big")
	Settings.set_value("kv", "assist", 3)
	Settings.set_value("kv", "sens", NAN)
	KvPrefs.forget()
	assert_eq([KvPrefs.v("stick_size"), KvPrefs.v("assist"), KvPrefs.v("sens")], [1.0, true, 1.0])
	_back()


func test_what_they_do() -> void:
	_keep()
	for tab: String in KvPrefs.TABS:
		KvPrefs.fresh(tab)
	assert_true(absf(KvPrefs.turn(0.0, false, false, false) - 1.0) < 0.001, "as before when nothing was changed")
	KvPrefs.put("ads_scope", 0.5)
	assert_true(absf(KvPrefs.turn(1.0, true, false, true) - 0.5) < 0.001 and KvPrefs.turn(1.0, true, false, false) == 1.0, "only while firing through a scope")
	assert_eq(KvPrefs.tilt(Vector3(1, 1, 0), 0.1, 1.0, false, false, false), Vector2.ZERO, "off")
	KvPrefs.put("gyro", "ads")
	assert_eq(KvPrefs.tilt(Vector3(1, 1, 0), 0.1, 0.0, false, false, false), Vector2.ZERO)
	assert_true(KvPrefs.tilt(Vector3(1, 1, 0), 0.1, 1.0, false, false, false).distance_to(Vector2(0.1, 0.1)) < 0.001)
	KvPrefs.put("gyro_flip_y", true)
	assert_true(KvPrefs.tilt(Vector3(1, 1, 0), 0.1, 1.0, false, false, false).y < 0.0)
	var e := Environment.new()
	KvPrefs.paint(e)
	assert_false(e.adjustment_enabled, "costs nothing as it came")
	KvPrefs.put("bright", 1.3)
	KvPrefs.paint(e)
	assert_true(e.adjustment_enabled and absf(e.adjustment_brightness - 1.3) < 0.01)
	KvPrefs.put("db_steps", 0.0)
	assert_true(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(KvStepSound.BUS)) < -70.0)
	assert_eq(AudioServer.get_bus_send(AudioServer.get_bus_index(KvSound.GUNS)), StringName(KvSound.WORLD), "3:17 silences the guns too")
	assert_true(AudioServer.get_bus_index(KvSound.WORLD) < AudioServer.get_bus_index(KvSound.GUNS))
	var p := Graphics.as_wished(Graphics.cut_profile(2, 0), "off", "4x", "low", 0.5)
	assert_eq([p.shadows, p.msaa, p.texture_bias, p.scale], [false, Viewport.MSAA_4X, 1.0, 0.5])
	assert_eq(Graphics.as_wished(Graphics.cut_profile(1, 0), "auto", "auto", "auto", 1.0), Graphics.cut_profile(1, 0))
	_back()


func test_the_screen_listens() -> void:
	_keep()
	for tab: String in ["controls", "combat"]:
		KvPrefs.fresh(tab)
	var s := KvScreen.new()
	_tree().root.add_child(s)
	s.set_anchors_preset(Control.PRESET_TOP_LEFT)
	s.size = Vector2(1600, 720)
	s.places.fresh()
	s.gun = {"kind": "rifle", "rounds": 3, "holds": 5, "spare": 5, "aim": false, "up": 1.0, "ads": 0.0, "spread": 9.0, "loading": false}
	var aims := [0]
	s.aim_pressed.connect(func() -> void:
		aims[0] += 1
		s.gun.aim = not s.gun.aim)
	KvPrefs.put("ads", "hold")
	s.finger_down(0, s.spot("aim"))
	assert_true(s.gun.aim, "down: up to the eye")
	s.finger_move(0, s.spot("aim"), Vector2(7, 0))
	assert_eq(s.take_look(), Vector2(7, 0), "and that finger aims")
	s.finger_up(0, s.spot("aim"))
	assert_false(s.gun.aim, "let go: down again")
	KvPrefs.put("ads", "tap")
	s.finger_down(0, s.spot("aim"))
	s.finger_up(0, s.spot("aim"))
	assert_true(s.gun.aim and aims[0] == 3)
	KvPrefs.put("fire_left", "off")
	s.finger_down(0, s.spot("fire2"))
	assert_false(s.fire_held())
	s.finger_up(0, s.spot("fire2"))
	KvPrefs.put("fire_drag", false)
	s.finger_down(0, s.spot("big"))
	s.finger_move(0, s.spot("big"), Vector2(9, 0))
	assert_eq(s.take_look(), Vector2.ZERO)
	s.finger_up(0, s.spot("big"))
	KvPrefs.put("stick", "fixed")
	s.finger_down(0, s.spot("stick") - Vector2(0, s.stick_r()))
	assert_true(s.move.y > 0.95, "a fixed stick goes where the thumb is: %s" % s.move)
	s.finger_up(0, Vector2.ZERO)
	s.finger_down(0, Vector2(700, 60))
	assert_eq(s.move, Vector2.ZERO)
	s.finger_up(0, Vector2.ZERO)
	KvPrefs.put("crouch", "hold")
	var downs := [0]
	s.crouch_pressed.connect(func() -> void:
		downs[0] += 1
		s.sits = not s.sits)
	s.finger_down(0, s.spot("low"))
	s.finger_up(0, s.spot("low"))
	assert_true(downs[0] == 2 and not s.sits, "held: up again when the finger goes")
	s.queue_free()
	_back()


## A bolt gun that fires when the finger goes up doesn't fire because a call came in.
func test_no_shot_from_a_lost_finger() -> void:
	var s := KvScreen.new()
	_tree().root.add_child(s)
	s.size = Vector2(1600, 720)
	s.gun = {"kind": "rifle", "rounds": 3, "holds": 5, "spare": 5, "aim": false, "up": 1.0, "ads": 0.0, "spread": 9.0, "loading": false}
	var seen := []
	s.fire_let_go.connect(func() -> void: seen.append(s.broke))
	s.finger_down(0, s.spot("big"))
	s.let_go()
	s.finger_down(0, s.spot("big"))
	s.finger_up(0, s.spot("big"))
	assert_eq(seen, [true, false])
	s.queue_free()


## The autoloads reach the face of the game, and on a clean copy they are read before any font or picture is ready (build 446).
func test_the_face_waits_for_fonts_and_pictures() -> void:
	for f: String in DirAccess.get_files_at("res://game/kv/face"):
		if f.ends_with(".gd"):
			var t := FileAccess.get_file_as_string("res://game/kv/face/" + f)
			for e: String in [".ttf\")", ".png\")", ".webp\")", ".wav\")", ".ogg\")"]:
				for line: String in t.split("\n"):
					assert_false("preload(" in line and e in line, "%s: %s" % [f, line])
