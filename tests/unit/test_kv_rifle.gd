extends "res://tests/test_case.gd"
## With a long gun people go as people with a long gun do (chapter 75). Its movements may be missing: then everybody goes as before, and nothing breaks.


## Somebody with that gun goes `v` for `s` seconds. [body, the most a hand moved in one picture against the hips (m), book]
func _goes(kind: String, v: Vector3, s: float, low := 0.0) -> Array:
	var c := Camera3D.new()
	add_child(c)
	c.position = Vector3(0, 1.6, -5)
	c.make_current()
	var b := KvBody.new()
	b.who = "p_ishan"
	add_child(b)
	b.hold(kind)
	b.at_ease = 1.0
	b.crouch = low
	await get_tree().process_frame
	var at := Vector3.ZERO
	var hand := Vector3.INF
	var most := 0.0
	var books := {}
	for i in int(s * 60.0):
		var now_ := v * smoothstep(0.0, 0.5, i / 60.0)
		at += now_ / 60.0
		c.position = at + Vector3(0, 1.6, -5)
		b.move(1.0 / 60.0, at, 0.0, now_)
		var h := b.bone_at("spine01") - at
		if hand.is_finite():
			most = maxf(most, h.distance_to(hand))
		hand = h
		if b.steps.motion:
			books[b.steps.motion.book] = true
	c.queue_free()
	return [b, most, books]


func test_a_long_gun_brings_its_own_strides_and_a_pistol_does_not() -> void:
	for kind: String in ["kestrel", "revolver", ""]:
		var r: Array = await _goes(kind, Vector3(0, 0, 4.7), 1.5)
		var b: KvBody = r[0]
		assert_true(b.steps.motion != null, "near enough to be recorded: %s" % kind)
		var wanted := KvMotion.RIFLE if kind == "kestrel" and KvMotion.has(KvMotion.RIFLE) else KvMotion.FREE
		assert_eq(b.steps.motion.book, wanted, kind)
		assert_eq(b.carries().is_empty(), wanted == KvMotion.FREE, "only then the gun goes as theirs")
		b.queue_free()


func test_going_over_from_one_to_the_other_is_never_a_jerk() -> void:
	for v: Vector3 in [Vector3(0, 0, 4.7), Vector3(3.4, 0, 3.4), Vector3(4.2, 0, 0), Vector3(0, 0, -3.5)]:
		var r: Array = await _goes("kestrel", v, 1.6)
		assert_true(r[1] < 0.035, "the chest against the feet, going %s: %.3f m in one picture" % [v, r[1]])
		r[0].queue_free()


## One recording had a lost marker: the hips turned by 20 degrees for one picture (D-1995).
func test_with_empty_hands_nobody_lurches() -> void:
	for v: Vector3 in [Vector3(0, 0, 1.4), Vector3(0, 0, 4.7), Vector3(3.4, 0, 3.4), Vector3(-3.4, 0, 3.4), Vector3(-4.2, 0, 0), Vector3(0, 0, -3.5)]:
		var r: Array = await _goes("", v, 1.6)
		assert_true(r[1] < 0.035, "the chest against the feet, going %s: %.3f m in one picture" % [v, r[1]])
		r[0].queue_free()


## The palm at the trigger goes over as softly as hips and arms when one stride gives way to another, and when they stop (D-1996).
func test_the_gun_never_jumps() -> void:
	var b := KvBody.new()
	b.who = "p_ishan"
	add_child(b)
	var c := Camera3D.new()
	add_child(c)
	c.make_current()
	b.hold("kestrel")
	b.at_ease = 1.0
	await get_tree().process_frame
	var at := Vector3.ZERO
	var v := Vector3.ZERO
	var was := Vector3.INF
	var most := 0.0
	var seen := 0
	for to: Vector3 in [Vector3(0, 0, 3.4), Vector3(3.4, 0, 0), Vector3(-3.4, 0, 0), Vector3(0, 0, 4.9), Vector3(0, 0, 1.4), Vector3.ZERO]:
		for i in 60:
			v = v.move_toward(to, 14.0 / 60.0)
			at += v / 60.0
			c.position = at + Vector3(0, 1.6, -5)
			b.move(1.0 / 60.0, at, 0.0, v)
			var r := b.carries()
			if r.is_empty() or float(r[2]) < 0.15:
				was = Vector3.INF
				continue
			seen += 1
			var p: Vector3 = r[0] - at
			if was.is_finite():
				most = maxf(most, p.distance_to(was))
			was = p
	assert_true(most < 0.07, "%.3f m in one picture" % most)
	assert_true(seen > 120 or not KvMotion.has(KvMotion.RIFLE), "and it was seen: %d" % seen)
	b.queue_free()
	c.queue_free()


func test_crouched_they_go_low_and_stay_low() -> void:
	for v: Vector3 in [Vector3(0, 0, 1.3), Vector3(1.2, 0, 0), Vector3(0, 0, -1.0)]:
		var r: Array = await _goes("kestrel", v, 2.0, 1.0)
		var b: KvBody = r[0]
		if KvMotion.has(KvMotion.LOW):
			assert_eq(b.steps.motion.book, KvMotion.LOW)
		var high := (b.bone_at("head").y - b.global_position.y) / b.hip_height
		assert_true(high > 0.9 and high < 1.55, "going %s the head is %.2f hip heights up" % [v, high])
		assert_true(r[1] < 0.035, "no jerk, going %s: %.3f m" % [v, r[1]])
		b.queue_free()


func test_a_missing_set_changes_nothing() -> void:
	var m := KvMotion.new()
	m.begin(Vector3.ZERO, 0.0, Vector3.ZERO, Vector3(0.1, 0, 0), Vector3(-0.1, 0, 0), 0.0, 0.0)
	m.use("nobody_has_this")
	assert_eq(m.book, KvMotion.FREE)
	assert_eq(m.palm(), Vector3.ZERO)


func test_the_pack_lies_along_the_whole_back() -> void:
	var b := KvBody.new()
	b.who = "p_ishan"
	add_child(b)
	b.wear(KvWardrobe.laden("oilskin"))
	await get_tree().process_frame
	b.move(0.016, Vector3.ZERO, 0.0, Vector3.ZERO)
	assert_true(b.worn.pack.position.distance_to(b.worn.pack.home) < 0.12, "standing, it is where its straps come from")
	assert_true(absf(b.worn.pack.basis.determinant() - 1.0) < 0.001, "never stretched")
	b.queue_free()


## From behind one saw a man with crossed legs (owner, 1 January 2027): the hips pointed 40 degrees to the right while he went straight
## ahead. Hips and knees point where one goes, and no foot stands on the other one's side (D-2000).
func test_the_legs_go_where_he_goes() -> void:
	var tool: GDScript = load("res://tests/tools/kv_legs.gd")
	for q: Array in [["kestrel", Vector3(0, 0, 1.9), 0.0, 14.0, 0.0], ["kestrel", Vector3(0, 0, 4.7), 0.0, 14.0, 0.0], ["kestrel", Vector3(0, 0, 6.5), 0.0, 14.0, 0.0], ["revolver", Vector3(0, 0, 4.7), 0.0, 14.0, 0.0],
			["kestrel", Vector3(0, 0, -3.5), 0.0, 16.0, 0.0], ["kestrel", Vector3(0, 0, 2.0), 0.0, 16.0, 1.0], ["kestrel", Vector3(4.2, 0, 0), 50.0, 20.0, 0.0], ["kestrel", Vector3(-4.2, 0, 0), -50.0, 20.0, 0.0]]:
		var r: Array = await _goes(q[0], q[1], 1.4, q[4])
		var b: KvBody = r[0]
		var said := [0.0, 0.0, 0.0, 0.0, 0.0]
		for i in 48:
			b.move(1.0 / 60.0, b.global_position + (q[1] as Vector3) / 60.0, 0.0, q[1])
			var g: Array = tool.measure(b, atan2(q[1].x, q[1].z))
			for k in 5:
				said[k] += g[k] / 48.0
		for k in 3:
			assert_near(said[k], q[2], q[3], "%s going %s: %s" % [q[0], q[1], ["hips", "left knee", "right knee"][k]])
		assert_true(said[4] < 0.2 and said[3] > 0.05, "%s going %s: feet %.2f m apart, crossed %.0f %%" % [q[0], q[1], said[3], said[4] * 100.0])
		b.queue_free()


## … and from the first step on: who sets off straight ahead took the steps of somebody who goes askew to the right (D-2003).
func test_the_first_steps_are_straight() -> void:
	var tool: GDScript = load("res://tests/tools/kv_legs.gd")
	for to: float in [1.9, 4.7]:
		for wait: int in [60, 75, 97]:
			var b := KvBody.new()
			b.who = "p_ishan"
			add_child(b)
			b.hold("kestrel")
			b.aim = 1.0
			b.aim_way = Vector3.BACK
			await get_tree().process_frame
			var at := Vector3.ZERO
			var v := Vector3.ZERO
			var worst := 0.0
			var crossed := 0.0
			for i in wait + 54:
				if i >= wait:
					v = v.move_toward(Vector3(0, 0, to), 18.0 / 60.0)
				at += v / 60.0
				b.move(1.0 / 60.0, at, 0.0, v)
				if i > wait + 6:
					var g: Array = tool.measure(b, 0.0)
					worst = maxf(worst, maxf(absf(g[0]), (absf(g[1]) + absf(g[2])) * 0.5))
					crossed += g[4] / 47.0
			assert_true(worst < 20.0 and crossed < 0.15, "to %.1f m/s after %d pictures: hips and knees at most %.0f degrees askew, feet crossed %.0f %%" % [to, wait, worst, crossed * 100.0])
			b.queue_free()


## From running ahead to going back: the only foot that holds the body pushes off and isn't lifted early, so none glides (D-2007).
func test_turning_back_no_foot_glides() -> void:
	var sum := 0.0
	for start in range(80, 104, 3):                      # at any moment of a stride
		var b := KvBody.new()
		b.who = "p_ishan"
		add_child(b)
		b.hold("kestrel")
		b.aim = 1.0
		b.aim_way = Vector3.BACK
		await get_tree().process_frame
		var at := Vector3.ZERO
		var v := Vector3.ZERO
		var was := []
		for i in start + 60:
			v = v.move_toward(Vector3(0, 0, 4.7 if i < start else -3.5), 18.0 / 60.0)
			at += v / 60.0
			b.move(1.0 / 60.0, at, 0.0, v)
			var now := [b.bone_at("foot_L"), b.bone_at("foot_R")]
			if i > start:
				for k in 2:
					if now[k].y < 0.10 and was[k].y < 0.10:
						sum += Vector2(now[k].x - was[k].x, now[k].z - was[k].z).length()
			was = now
		b.queue_free()
	assert_true(sum / 8.0 < 0.10, "a low foot glides %.3f m in a second" % (sum / 8.0))


## Owner, 1 January: "avatar is holding gun wrongly towards right". Carried, it points ahead or over the left shoulder, hardly swings, and whoever carries it stands upright (D-2008).
func test_the_carried_gun_never_points_right_and_nobody_stoops() -> void:
	for c: Array in [[Vector3(0, 0, 1.9), 11.0], [Vector3(0, 0, 4.7), 15.0], [Vector3(0, 0, 6.5), 23.0], [Vector3(4.2, 0, 0), 17.0], [Vector3(-4.2, 0, 0), 17.0], [Vector3(0, 0, -3.5), 9.0], [Vector3(-3.3, 0, 3.3), 16.0]]:
		var r: Array = await _goes("kestrel", c[0], 1.0)
		var b: KvBody = r[0]
		var at: Vector3 = b.steps.pos * Vector3(1, 0, 1)
		var eye := Camera3D.new()              # far from every camera people go more simply
		add_child(eye)
		eye.make_current()
		var yaws := []
		var tall := Vector3.ZERO
		for i in 90:
			at += c[0] / 60.0
			eye.position = at + Vector3(0, 1.6, -5)
			b.move(1.0 / 60.0, at, 0.0, c[0])
			var g := b.carries()
			assert_eq(g.size(), 3, "%s: it is shown how they carry it" % c[0])
			yaws.append(rad_to_deg(atan2(g[1].x, g[1].z)))
			tall += b.bone_at("head") - (b.bone_at("upperleg01_L") + b.bone_at("upperleg01_R")) * 0.5
		assert_true(yaws.min() > -3.0 and yaws.max() < 60.0, "%s: the barrel points %.0f to %.0f degrees to the left" % [c[0], yaws.min(), yaws.max()])
		assert_true(yaws.max() - yaws.min() < 30.0, "%s: it swings %.0f degrees" % [c[0], yaws.max() - yaws.min()])
		var ahead := rad_to_deg(atan2(tall.z, tall.y))
		var side := rad_to_deg(atan2(tall.x, tall.y))
		assert_true(ahead < c[1] and ahead > -4.0, "%s: leans %.0f degrees ahead" % [c[0], ahead])
		assert_true(absf(side) < 5.0, "%s: leans %.0f degrees aside" % [c[0], side])
		eye.queue_free()
		b.queue_free()
		await get_tree().process_frame


## With a pistol or nothing in the hands one also runs sideways and back with the hips ahead, in the steps of somebody with a rifle:
## before, legs and toes stood 80 degrees to the side (D-2015). Straight ahead it stays the free run, with swinging arms.
func test_sideways_without_a_rifle_the_legs_look_ahead_too() -> void:
	if not KvMotion.has(KvMotion.RIFLE):
		return
	for kind: String in ["", "revolver"]:
		for way: Vector3 in [Vector3(4.2, 0, 0), Vector3(-4.2, 0, 0), Vector3(0, 0, -3.5), Vector3(0, 0, 4.7)]:
			var b := KvBody.new()
			add_child(b)
			b.hold(kind)
			b.place(Vector3.ZERO, 0.0)
			var at := Vector3.ZERO
			var aside := 0.0
			var many := 0
			for i in 90:
				at += way / 60.0
				b.move(1.0 / 60.0, at, 0.0, way)
				if i > 40:
					var h: Vector3 = b.bone_at("upperleg01_L") - b.bone_at("upperleg01_R")
					aside += absf(rad_to_deg(atan2(-h.z, h.x)))
					many += 1
			var free: bool = b.steps.motion != null and b.steps.motion.book == KvMotion.FREE
			assert_true(free == (way.z > 0.0), "%s %s goes by the book %s" % [kind, way, b.steps.motion.book if b.steps.motion else "none"])
			assert_true(aside / many < 65.0, "%s %s: the hips stand %.0f degrees aside" % [kind, way, aside / many])
			b.free()
