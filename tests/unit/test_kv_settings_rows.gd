extends "res://tests/test_case.gd"
## Every row of the settings really does what it says (AD-2), tried in a real night: put one way, look what happens, put the
## other way, look again. A new row without a try here fails the last test. What is only drawn (crosshair, labels, numbers)
## is compared as pictures by tests/tools/kv_settings_pictures.tscn, because tests here have no picture.

const PICTURES := preload("res://tests/tools/kv_settings_pictures.gd")

var tried := {}                          ## not static: with a static here the engine keeps every script of the night at the end, when another test file came first

var n: KvSurviveNight
var w: KvWalker
var s: KvScreen
const HUD := ["kv_set", "kv_places", "kv_places_1", "kv_places_2", "kv_places_3"]
var _kept := {}
var _hud := {}


func _open() -> void:
	_kept = {}
	for k: String in HUD:
		_hud[k] = Settings.get_value("hud", k)
	for tab: String in KvPrefs.TABS:
		for r: Dictionary in KvPrefs.rows(tab):
			if r.has("id") and KvPrefs.standard(r.id) != null:
				_kept[r.id] = KvPrefs.v(r.id)
		KvPrefs.fresh(tab)
	KvSurviveNight.level = 1
	KvSurviveNight.tries = 0
	KvSurviveNight.opening_wanted = false
	n = KvSurviveNight.new()
	n.seed_ = 2
	add_child(n)
	w = n.walker
	s = w.screen
	while not s.enabled:
		await get_tree().physics_frame
	n._others_go(false)
	w.place(Vector3(26.0, 3.2, 0.0), PI / 2.0)
	await _s(0.8)


func _close() -> void:
	n.queue_free()
	await get_tree().process_frame
	for id: String in _kept:
		KvPrefs.put(id, _kept[id])
	for k: String in HUD:                     # the layout of the buttons too: the next test found itself in layout 2
		Settings.set_value("hud", k, _hud[k])
	KvPrefs.forget()
	Graphics.refresh()


func _s(seconds: float) -> void:
	for i in maxi(roundi(seconds * 30.0), 1):
		n.rules.people.me.life = 100.0
		w.needs.warmth = 100.0
		await get_tree().physics_frame


## Puts a row on each of these values, one after the other, and gives back what `look` sees then.
func _each(id: String, values: Array, look: Callable) -> Array:
	tried[id] = true
	var out := []
	for x: Variant in values:
		KvPrefs.put(id, x)
		out.append(await look.call())
	KvPrefs.put(id, KvPrefs.standard(id))
	return out


func _more(id: String, values: Array, look: Callable) -> void:
	var a := await _each(id, values, look)
	assert_true(float(a[1]) > float(a[0]) + 0.0001, "%s: more at %s (%s) than at %s (%s)" % [id, values[1], a[1], values[0], a[0]])


func _is(id: String, values: Array, want: Array, look: Callable) -> void:
	assert_eq(await _each(id, values, look), want, id)


func _gun(kind: String) -> KvGun:
	if n.fists.arm != "":
		n.let_fall("me")
	var d := n.arms.put(kind, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), w.body.global_position + Vector3(0.6, 0.05, 0)))
	n.pick_up(d, "me")
	s.let_go()
	await _s(1.6)
	assert_true(n.fists.gun != null and n.fists.gun.kind == kind, "the %s is in the hand" % kind)
	return n.fists.gun


func test_joystick_and_signs() -> void:
	await _open()
	s.let_go()
	var mid := s.spot("stick")
	var r := s.stick_r()
	var far := Vector2(mid.x, mid.y - r * 3.0)
	await _is("stick", ["fixed", "free", "follow"], ["stays", "comes", "follows"], func() -> String:
		var elsewhere := mid + Vector2(r * 1.7, -r * 0.4)
		s.finger_down(0, elsewhere)
		if s._stick < 0:
			s.finger_up(0, elsewhere)
			return "stays"
		s.finger_move(0, far, Vector2.ZERO)
		var out := "comes" if s._stick_from.is_equal_approx(elsewhere) else "follows"
		s.finger_up(0, far)
		return out)
	var pull := func(k: float) -> float:
		s.finger_down(0, mid)
		s.finger_move(0, mid - Vector2(0, k), Vector2.ZERO)
		var y := s.move.y if not s.sprinting else 2.0
		s.finger_up(0, mid)
		return y
	await _more("stick_size", [1.5, 0.6], func() -> float: return pull.call(r * 0.5))
	await _more("dead", [0.30, 0.04], func() -> float: return pull.call(r * 0.2))
	await _is("sprint_pull", [1.0, 1.9], [true, false], func() -> bool: return pull.call(r * 1.5) == 2.0)
	var pressed := [0]
	s.jump_pressed.connect(func() -> void: pressed[0] += 1)
	await _is("tap_area", [1.0, 1.6], [0, 1], func() -> int:
		pressed[0] = 0
		var p := s.spot("jump") + Vector2(0, -s.rad("jump") * 1.25)
		s.finger_down(3, p)
		s.finger_up(3, p)
		return pressed[0])
	await _s(1.5)                            # down again from that jump
	for q: Array in [["crouch", "low", "sits"], ["prone", "lie", "lies"]]:
		await _is(q[0], ["toggle", "hold"], [true, false], func() -> bool:
			s.finger_down(2, s.spot(q[1]))
			await _s(0.3)
			assert_true(s.get(q[2]), "%s goes down" % q[0])
			s.finger_up(2, s.spot(q[1]))
			await _s(0.4)
			var stays: bool = s.get(q[2])
			if stays:
				s.finger_down(2, s.spot(q[1]))
				s.finger_up(2, s.spot(q[1]))
				await _s(0.9)
			return stays)
	await _s(0.5)
	await _is("left", [false, true], [true, false], func() -> bool:
		n._settings(true)                    # as a player does it: in the middle of the night
		await get_tree().process_frame
		n._settings(false)
		await get_tree().process_frame
		return s.spot("stick").x < s.size.x * 0.5)
	n._settings(true)
	n._settings(false)
	await _close()


func test_fire_and_sights() -> void:
	await _open()
	var g := await _gun("kestrel")
	var at := s.spot("fire2")
	await _is("fire_left", ["always", "ads", "off"], [true, false, false], func() -> bool:
		s.finger_down(1, at)
		var out := s.fire_held()
		s.finger_up(1, at)
		return out)
	KvPrefs.put("fire_left", "ads")
	s.gun.aim = true
	assert_true(s._left_fire(), "over the sights it is there")
	KvPrefs.put("fire_left", "always")
	await _s(1.2)
	await _is("fire_drag", [true, false], [true, false], func() -> bool:
		s.finger_down(1, s.spot("big"))
		s.take_look()
		s.finger_move(1, s.spot("big"), Vector2(30, 0))
		var out := s.take_look().length() > 1.0
		s.finger_up(1, s.spot("big"))
		return out)
	await _s(0.5)
	g.aiming = false
	await _is("fire_ads", [true, false], [true, false], func() -> bool:
		s.finger_down(1, s.spot("big"))
		await _s(0.15)
		var out := g.aiming
		s.finger_up(1, s.spot("big"))
		await _s(0.6)
		assert_false(g.aiming, "and down again with the finger")
		return out)
	await _is("ads", ["tap", "hold", "mix"], [[true, true], [false, true], [false, true]], func() -> Array:      # [a long press stays up, a short one]
		var out := []
		for long: bool in [true, false]:
			g.aiming = false
			await _s(0.1)
			s.finger_down(1, s.spot("aim"))
			await _s(0.5 if long else 0.1)
			s.finger_up(1, s.spot("aim"))
			await _s(0.1)
			out.append(g.aiming if long or str(KvPrefs.v("ads")) != "hold" else not g.aiming)
		g.aiming = false
		return out)
	await _is("auto_load", [true, false], [true, false], func() -> bool:
		g.loading = ""
		g.rounds = 0
		g.spare = 30
		await _s(0.8)
		var out := g.loading != ""
		g.loading = ""
		return out)
	g.rounds = 30
	g.loading = ""
	await _is("sprint_drop", [true, false], [false, true], func() -> bool:
		w.place(Vector3(20.0, 3.2, 0.0), -PI / 2.0)
		await _s(0.3)
		g.aiming = false
		s.finger_down(0, s.spot("stick"))
		s.finger_move(0, s.spot("stick") - Vector2(0, s.stick_r() * 1.8), Vector2.ZERO)
		await _s(1.2)
		assert_true(s.sprinting and w.body.horizontal_speed() > KvPace.RUNS, "it runs: %.1f m/s" % w.body.horizontal_speed())
		g.aiming = true
		await _s(0.1)
		var out := g.aiming
		g.aiming = false
		s.finger_up(0, s.spot("stick"))
		await _s(0.4)
		return out)
	await _close()


func test_bolt_gun_and_shotgun_can_wait_for_the_finger_to_go_up() -> void:
	await _open()
	for q: Array in [["bolt_fire", "rifle"], ["pump_fire", "shotgun"]]:
		var g := await _gun(q[1])
		await _is(q[0], ["tap", "release"], [[1, 1], [0, 1]], func() -> Array:      # shots [while it is down, after]
			g.rounds = g.holds()
			await _s(2.0)
			s.finger_down(1, s.spot("big"))
			await _s(0.4)
			var down := g.holds() - g.rounds
			s.finger_up(1, s.spot("big"))
			await _s(0.4)
			return [down, g.holds() - g.rounds])
	await _close()


func test_aim_assist_slows_the_finger_over_somebody() -> void:
	await _open()
	var g := await _gun("kestrel")
	var o: KvSurvivor = n.others.values()[0]
	for q: KvSurvivor in n.others.values():
		if q != o:
			q.body.global_position = Vector3(200, 60, 200)
	w.place(Vector3(20.0, 3.2, 0.0), -PI / 2.0)
	await _s(0.5)
	o.body.global_position = w.body.global_position + Vector3(6, 0.1, 0)
	await _s(0.3)
	assert_true(n.sees("me", o.id), "nothing stands between")
	var slow := func() -> float:
		var to := n.where(o.id) + Vector3.UP * 1.1 - w.eye.global_position
		w.eye.yaw = atan2(-to.x, -to.z)
		w.eye.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		await _s(0.1)
		n._assist(g)
		return w.friction
	await _more("assist", [false, true], slow)
	await _more("assist_much", [0.1, 1.0], slow)
	KvPrefs.put("assist", false)
	assert_eq(await slow.call(), 0.0, "off is off")
	await _close()


func test_camera() -> void:
	await _open()
	var back := func() -> float:
		await _s(1.5)
		return w.eye.global_position.distance_to(w.look.bone_at("head"))
	await _more("far", [0.75, 1.5], back)
	await _more("high", [-0.3, 0.6], func() -> float:
		await _s(1.5)
		return w.eye.global_position.y)
	await _more("fov_tpp", [50.0, 75.0], func() -> float:
		await _s(1.5)
		return w.eye.fov)
	var aside := func() -> float:            # how far right of you the camera stands
		await _s(1.5)
		return (w.eye.global_position - w.body.global_position).dot(Basis(Vector3.UP, w.eye.yaw).x)
	await _more("side", ["left", "right"], aside)
	await _more("aside", [0.0, 1.6], aside)
	var run := func(measure: Callable) -> float:
		w.place(Vector3(20.0, 3.2, 0.0), -PI / 2.0)
		await _s(1.0)
		s.finger_down(0, s.spot("stick"))
		s.finger_move(0, s.spot("stick") - Vector2(0, s.stick_r() * 1.8), Vector2.ZERO)
		await _s(1.5)
		var out: float = measure.call()
		s.finger_up(0, s.spot("stick"))
		await _s(0.8)
		return out
	await _more("rush", [false, true], func() -> float: return await run.call(func() -> float: return w.eye.fov))
	KvPrefs.put("rush", false)
	await _more("smooth", [0.0, 2.5], func() -> float: return await run.call(func() -> float: return w.eye.global_position.distance_to(w.look.bone_at("head"))))      # it stays farther behind while you run
	KvPrefs.put("rush", true)
	await _more("free_back", [true, false], func() -> float:
		var p := s.spot("eye")
		s.finger_down(1, p)
		s.finger_move(1, p, Vector2(160, 0))
		await _s(0.1)
		s.finger_up(1, p)
		await _s(1.5)
		var out := w.eye.aside_look.length()
		w.eye.aside_look = Vector2.ZERO
		return out)
	n._settings(true)                        # the row TPP / FPP
	tried["view"] = true
	n.set_page._put("view", true)
	n._settings(false)
	await _s(1.2)
	assert_true(w.eye.own(), "through your own eyes")
	await _more("fov_fpp", [60.0, 90.0], func() -> float:
		await _s(1.5)
		return w.eye.fov)
	n._settings(true)
	assert_true(n.set_page.value("view"), "the row knows it")
	n.set_page._put("view", false)
	n._settings(false)
	await _s(1.2)
	assert_false(w.eye.own(), "and back")
	await _close()


## Finger and phone turn the picture, as fast as it is set.
func test_sensitivity_and_gyroscope() -> void:
	await _open()
	await _gun("longshot")
	n.set_process(false)                     # else the gun says how far you are over the sights
	n.set_physics_process(false)
	var at := s.size * Vector2(0.62, 0.35)
	var turned := func(own: bool, aim: float, glass: bool, fires: bool, by: Vector2, gyro := Vector3.ZERO) -> Vector2:
		w.eye.first_person = own
		w.eye.inside = 1.0 if own else 0.0
		w.eye.aim = aim
		w.through_glass = glass
		w.friction = 0.0
		w.eye.yaw = 0.0
		w.eye.pitch = 0.0
		s.let_go()
		s.take_look()
		if fires:
			s._fire = 5
		s.finger_down(4, at)
		s.finger_move(4, at, by)
		Input.set_gyroscope(gyro)
		w._process(1.0 / 30.0)
		Input.set_gyroscope(Vector3.ZERO)
		s.finger_up(4, at)
		s._fire = -1
		return Vector2(w.eye.yaw, w.eye.pitch)
	var side := Vector2(20, 0)
	# row → [own eyes, over the sights, through glass, firing]
	for q: Array in [["cam_tpp", false, 0.0, false, false], ["cam_fpp", true, 0.0, false, false], ["cam_iron", true, 1.0, false, false], ["cam_scope", true, 1.0, true, false],
			["ads_tpp", false, 0.0, false, true], ["ads_fpp", true, 0.0, false, true], ["ads_iron", true, 1.0, false, true], ["ads_scope", true, 1.0, true, true]]:
		var a := await _each(q[0], [0.5, 2.0], func() -> float: return absf(turned.call(q[1], q[2], q[3], q[4], side).x))
		assert_near(a[1] / a[0], 4.0, 0.05, "%s turns four times as far" % q[0])
		for other: Array in [["cam_tpp", false, 0.0, false, false], ["ads_scope", true, 1.0, true, true]]:      # and nothing else moves with it
			if other[0] != q[0]:
				var x: float = turned.call(other[1], other[2], other[3], other[4], side).x
				KvPrefs.put(q[0], 2.0)
				assert_near(turned.call(other[1], other[2], other[3], other[4], side).x, x, 0.0001, "%s leaves %s alone" % [q[0], other[0]])
				KvPrefs.put(q[0], 1.0)
	var plain := func(by: Vector2) -> Vector2: return turned.call(false, 0.0, false, false, by)
	await _more("sens", [0.5, 2.0], func() -> float: return absf(plain.call(side).x))
	await _more("sens_up", [0.3, 2.0], func() -> float: return absf(plain.call(Vector2(0, 20)).y))
	await _more("accel", [0.0, 1.0], func() -> float: return absf(plain.call(Vector2(300, 0)).x))
	await _more("flip_y", [true, false], func() -> float: return plain.call(Vector2(0, -20)).y)
	await _more("cam_free", [0.5, 2.0], func() -> float:
		w.eye.aside_look = Vector2.ZERO
		s.let_go()
		s.finger_down(1, s.spot("eye"))
		s.finger_move(1, s.spot("eye"), Vector2(20, 0))
		w._process(1.0 / 30.0)
		var out := absf(w.eye.aside_look.x)
		s.finger_up(1, s.spot("eye"))
		w.eye.aside_look = Vector2.ZERO
		return out)
	tried["preset"] = true
	var page := KvSettings.new()
	add_child(page)
	page._put("preset", 1.5)
	assert_eq(KvPrefs.v("sens"), 1.5, "a preset is a sensitivity")
	page.queue_free()
	KvPrefs.put("sens", 1.0)
	# the phone itself is turned
	var round_ := Vector3(0, 0.5, 0)
	await _is("gyro", ["off", "ads", "always"], [[false, false], [false, true], [true, true]], func() -> Array:
		return [absf(turned.call(false, 0.0, false, false, Vector2.ZERO, round_).x) > 0.001, absf(turned.call(true, 1.0, false, false, Vector2.ZERO, round_).x) > 0.001])
	KvPrefs.put("gyro", "always")
	for q: Array in [["gyro_tpp", false, 0.0, false, false], ["gyro_fpp", true, 0.0, false, false], ["gyro_iron", true, 1.0, false, false], ["gyro_scope", true, 1.0, true, false], ["gyro_fire", false, 0.0, false, true]]:
		await _more(q[0], [0.5, 2.0], func() -> float: return absf(turned.call(q[1], q[2], q[3], q[4], Vector2.ZERO, round_).x))
	await _more("gyro_up", [0.5, 2.0], func() -> float: return absf(turned.call(false, 0.0, false, false, Vector2.ZERO, Vector3(0.5, 0, 0)).y))
	await _more("gyro_flip_x", [true, false], func() -> float: return turned.call(false, 0.0, false, false, Vector2.ZERO, round_).x)
	await _more("gyro_flip_y", [true, false], func() -> float: return turned.call(false, 0.0, false, false, Vector2.ZERO, Vector3(0.5, 0, 0)).y)
	await _close()


func test_what_is_picked_up_by_itself() -> void:
	await _open()
	var at := Vector3(26.0, 3.2, 0.0)
	var lies := func(kind: String) -> Dictionary: return n.arms.put(kind, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), w.body.global_position + Vector3(0.5, 0.05, 0)))
	await _is("pick_gun", ["off", "empty", "better"], ["", "revolver", "revolver"], func() -> String:
		w.place(at, PI / 2.0)
		n.fists.hold("")
		var d: Dictionary = lies.call("revolver")
		await _s(1.6)
		var out := str(n.fists.arm) if n.fists.gun == null else str(n.fists.gun.kind)
		if out == "":
			n.arms.take(d, "nobody")
		n.fists.hold("")
		return out)
	await _is("pick_coat", [false, true], [false, true], func() -> bool:
		w.place(at, PI / 2.0)
		n.wear = ""
		n.clothes.put("wool", w.body.global_position + Vector3(0.5, 1.2, 0))
		await _s(2.0)
		return n.wear == "wool")
	await _is("pick_wrap", [false, true], [true, false], func() -> bool:      # does the bandage still lie there?
		w.place(at, PI / 2.0)
		var d: Dictionary = n.trunks.put(w.body.global_position + Vector3(0.9, 0.0, 0), 0.0)
		n.trunks.open(d, "me")
		await _s(2.0)
		return d.bandage)
	await _close()


func test_picture_and_frame_rate() -> void:
	await _open()
	await _is("quality", ["low", "medium", "high"], [0, 1, 2], func() -> int: return int(Graphics.tier))
	KvPrefs.put("quality", "high")
	await _is("cap", [30, 60], [30, 60], func() -> int: return Engine.max_fps)
	var vp := get_viewport()
	await _more("render", [0.5, 1.0], func() -> float: return vp.scaling_3d_scale)
	await _is("shadows", ["off", "on"], [false, true], func() -> bool: return bool(Graphics.profile().shadows))
	await _is("aa", ["off", "2x", "4x"], [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X], func() -> int: return vp.msaa_3d)
	await _more("texture", ["high", "low"], func() -> float: return vp.texture_mipmap_bias)
	await _is("saver", [false, true], [2, 0], func() -> int: return int(Graphics.tier))
	KvPrefs.put("quality", "auto")
	for q: Array in [["bright", 0.7, 1.5, "adjustment_brightness"], ["contrast", 0.8, 1.3, "adjustment_contrast"], ["colour", 0.0, 1.5, "adjustment_saturation"], ["style", "mono", "vivid", "adjustment_saturation"]]:
		await _more(q[0], [q[1], q[2]], func() -> float:
			await _s(0.1)
			return float(n._air.get(q[3])) if n._air.adjustment_enabled else 1.0)
	await _close()


func test_sounds_and_voices() -> void:
	await _open()
	var loud := func(bus: String) -> float: return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))
	for q: Array in [["master", "Master"], ["db_guns", KvSound.GUNS], ["db_steps", KvStepSound.BUS], ["db_rain", KvSound.RAIN], ["db_world", KvSound.REST]]:
		var a := await _each(q[0], [0.0, 0.5, 1.0], func() -> float: return loud.call(q[1]))
		assert_true(a[0] <= -60.0 and a[1] > a[0] and a[2] > a[1], "%s: silent, soft, full: %s" % [q[0], a])
	await _more("through", ["phones", "phone"], func() -> float: return loud.call(KvStepSound.BUS) - loud.call(KvSound.RAIN))
	await _more("db_voice", [0.2, 1.5], func() -> float: return KvVoice.db())
	for q: Array in [["off", 0], ["team", 1], ["near", 2]]:      # as the next night begins with it
		KvPrefs.put("hear", q[0])
		assert_eq(KvSurviveNight.EARS.find(str(KvPrefs.v("hear"))), q[1], "hear")
	tried["hear"] = true
	# in the middle of a night too, not only when the next one begins
	assert_eq(await _each("hear", ["off", "team", "near"], func() -> int:
		n._settings(true)
		n.set_page._put("hear", KvPrefs.v("hear"))
		n._settings(false)
		return n.voice.ear), [0, 1, 2], "hear, at once")
	await _close()


func test_map_names_and_language() -> void:
	await _open()
	await _more("map_far", [70.0, 16.0], func() -> float:
		await _s(0.1)
		return s.chart.px)
	await _is("map_turns", [true, false], [true, false], func() -> bool:
		w.eye.yaw = 0.3
		await _s(0.1)
		var was := s.chart.turn
		w.eye.yaw = 1.3
		await _s(0.1)
		return absf(angle_difference(was, s.chart.turn)) > 0.5)
	await _is("map_heard", [false, true], [false, true], func() -> bool:
		await _s(0.1)
		return s.chart.hears)
	await _is("fell_names", [false, true], [false, true], func() -> bool:
		await _s(0.1)
		return s.takedown.names)
	await _is("calm", [false, true], [false, true], func() -> bool:
		await _s(0.1)
		return s.takedown.calm)
	await _is("language", ["en", "hi"], ["Controls", "कंट्रोल"], func() -> String: return KvPrefs.title("controls"))
	await _close()


func test_layouts_are_kept_apart() -> void:
	await _open()
	tried["set"] = true
	n._settings(true)
	var p := n.set_page
	var was: int = p.value("set")
	p._put("set", 1)
	s.places.fresh()
	var as_it_came := s.places.where("jump")
	s.places.note()
	s.places.at["jump"] = as_it_came + Vector2(-0.1, 0.0)
	s.places.save()
	p._put("set", 2)
	s.places.fresh()
	assert_true(s.places.where("jump").is_equal_approx(as_it_came), "layout 3 is another one")
	p._put("set", 1)
	assert_true(s.places.where("jump").is_equal_approx(as_it_came + Vector2(-0.1, 0.0)), "layout 2 kept it")
	p.show_tab("hud")
	for i in p._rows.size():                 # "Reset this layout"
		if p._rows[i].get("id", "") == "set_fresh":
			p._tap(i, p.row_at(i).get_center())
	assert_true(s.places.where("jump").is_equal_approx(as_it_came), "and is as it came")
	p._put("set", was)
	n._settings(false)
	await _close()


## Nobody can feel a phone here. So the real lines run, with a list in the place of the motor.
func test_vibration() -> void:
	var was := {}
	for id: String in ["buzz", "buzz_much", "buzz_fire", "buzz_hit"]:
		was[id] = KvPrefs.v(id)
		KvPrefs.put(id, KvPrefs.standard(id))
	var felt := _script("res://game/ui/haptics.gd", "Input.vibrate_handheld(", "_motor(", "static var felt := []\nstatic func _motor(ms: int, much: float) -> void:\n\tfelt.append(much)\n")
	var strong := func() -> float:
		felt.felt.clear()
		felt.buzz(50, 1.0)
		return 0.0 if felt.felt.is_empty() else felt.felt[0]
	await _more("buzz", [false, true], strong)
	await _more("buzz_much", [0.1, 1.0], strong)
	for id: String in ["buzz_fire", "buzz_hit"]:
		var asks := _script("res://game/kv/face/kv_prefs.gd", "		Haptics.buzz(ms, much)", "		asked.append(id)", "static var asked := []\n")
		await _is(id, [false, true], [0, 1], func() -> int:
			asks.forget()
			asks.asked.clear()
			asks.buzz(id, 30, 1.0)
			return asks.asked.size())
	for id: String in was:
		KvPrefs.put(id, was[id])
	KvPrefs.forget()


func _script(file: String, line: String, other: String, more: String) -> GDScript:
	var t := FileAccess.get_file_as_string(file)
	assert_true(t.count(line) == 1, "%s has that line" % file)
	var g := GDScript.new()
	g.source_code = t.replace(line, other).replace(t.get_slice("\n", 0) + "\n", "") + "\n\n" + more
	assert_eq(g.reload(), OK)
	return g


func test_z_no_row_was_forgotten() -> void:
	var forgotten := []
	for tab: String in KvPrefs.TABS:
		for r: Dictionary in KvPrefs.rows(tab):
			if r.has("id") and not tried.has(r.id) and r.id not in PICTURES.ROWS and r.id not in ["arrange", "set_fresh"]:
				forgotten.append(r.id)
	assert_eq(forgotten, [], "every row is tried")
