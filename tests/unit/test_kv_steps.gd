extends "res://tests/test_case.gd"
## Feet on the ground (chapter 37, piece 10), measured on the real body: flat ground, stairs, slopes, turns, slow phones.

const RISE := 0.17
const TREAD := 0.28
var body: KvBody
var kind := "flat"


func _ground(p: Vector3) -> Dictionary:
	match kind:
		"stairs":
			return {"y": clampi(floori(p.z / TREAD) + 1, 0, 30) * RISE, "n": Vector3.UP}
		"slope":
			return {"y": p.z * 0.3, "n": Vector3(0, 1, -0.3).normalized()}
		"hole":
			return {} if p.z > 2.0 else {"y": 0.0, "n": Vector3.UP}
	return {"y": 0.0, "n": Vector3.UP}


func _start(on: String, z := -1.0) -> void:
	kind = on
	body = KvBody.new()
	body.steps.ground = _ground
	add_child(body)
	body.place(Vector3(0, _height(z), z), 0.0)


func _height(z: float) -> float:
	var g := _ground(Vector3(0, 0, z))
	return g.y if not g.is_empty() else 0.0


## Walks and measures. → {slip, gap, under, back, steps, hips}: worst cases in metres.
func _go(seconds: float, vel_at: Callable, yaw_at: Callable, fps := 60.0) -> Dictionary:
	var out := {"slip": 0.0, "gap": 0.0, "under": 0.0, "back": 0.0, "steps": 0, "jump": 0.0, "spots": []}
	var on_step := func(_i: int, at: Vector3, _w: float) -> void:
		out.steps += 1
		out.spots.append(at)
	body.steps.stepped.connect(on_step)
	var held: Array = [null, null]
	var hips := INF
	var at := body.global_position
	for i in int(seconds * fps):
		var t := i / fps
		var v: Vector3 = vel_at.call(t)
		at += v / fps
		at.y = lerpf(at.y, _height(at.z), 1.0 - exp(-12.0 / fps))
		body.move(1.0 / fps, at, yaw_at.call(t), v)
		for k in 2:
			var f := body.steps.feet[k]
			var e := "_L" if k == 0 else "_R"
			if f.planted:
				if held[k] != null:
					out.slip = maxf(out.slip, minf((held[k][0] as Vector3).distance_to(f.spot), (held[k][1] as Vector3).distance_to(f.spot + Vector3(sin(f.yaw), 0, cos(f.yaw)) * body.steps.ball)))      # the whole foot is still, or its ball is and it swivels on that (D-2006)
				held[k] = [f.spot, f.spot + Vector3(sin(f.yaw), 0, cos(f.yaw)) * body.steps.ball]
				out.gap = maxf(out.gap, body.bone_at("foot" + e).distance_to(body._ankle(f)))
			else:
				held[k] = null
				var g := _ground(f.spot)
				if not g.is_empty():
					out.under = maxf(out.under, float(g.y) - f.spot.y - f.lift)
			var hip := body.bone_at("upperleg01" + e)
			var foot := body.bone_at("foot" + e)
			var front := Vector3(sin(body.steps.yaw), 0, cos(body.steps.yaw))
			out.back = maxf(out.back, (hip.lerp(foot, 0.5) - body.bone_at("lowerleg01" + e)).dot(front))
		var y := body.bone_at("root").y
		if hips < INF:
			out.jump = maxf(out.jump, absf(y - hips) * fps)
		hips = y
	body.steps.stepped.disconnect(on_step)
	return out


func _straight(v: float) -> Callable:
	return func(t: float) -> Vector3: return Vector3(0, 0, move_toward(0.0, v, t * 6.0))


func _none(_t: float) -> float:
	return 0.0


func test_feet_do_not_slide_at_any_speed() -> void:
	for v: float in [0.4, 1.1, 1.6, 2.6, 3.4, 5.8, -1.1]:
		for fps: float in [15.0, 30.0, 60.0]:
			_start("flat")
			var r := _go(4.0, _straight(v), _none, fps)
			assert_true(r.slip < 0.0005, "%s m/s at %d fps: a planted foot moved %.4f m" % [v, fps, r.slip])
			assert_true(r.gap < 0.025, "%s m/s at %d fps: the leg misses its foot by %.3f m" % [v, fps, r.gap])
			assert_true(r.under < 0.005, "%s m/s: a foot goes %.3f m into the ground" % [v, r.under])
			assert_true(r.back < 0.02, "%s m/s: a knee bends backwards (%.3f)" % [v, r.back])
			var want := absf(v) * 4.0 / KvSteps.along(KvSteps.STRIDE, absf(v)) * 2.0 / (0.8 if v < 0.0 else 1.0)
			assert_true(absf(r.steps - want) <= maxf(2.5, want * 0.20) or absf(v) < 0.5 and r.steps <= 12, "%s m/s at %d fps: %d steps, people take %.0f" % [v, fps, r.steps, want])
			body.free()


func test_on_stairs_the_whole_sole_is_on_the_tread() -> void:
	for down in [false, true]:
		_start("stairs", 6.0 if down else -0.5)
		var r := _go(5.0, _straight(-0.9 if down else 0.9), func(_t: float) -> float: return PI if down else 0.0)
		assert_true(r.steps >= 7, "%d steps" % r.steps)
		var bad := 0
		for p: Vector3 in r.spots:
			var way := -1.0 if down else 1.0
			if p.z > 0.3 and p.z < 5.7 and _height(p.z + way * 0.10) != _height(p.z - way * 0.05):
				bad += 1
		assert_eq(bad, 0, "steps over an edge, going %s, of %d" % ["down" if down else "up", r.steps])
		assert_true(r.gap < 0.045, "leg misses the foot by %.3f" % r.gap)      # only in the first step down from standing
		assert_true(r.under < 0.01, "a foot goes %.3f m through a step" % r.under)
		assert_true(r.jump < 2.2, "the hips jump: %.2f m/s" % r.jump)
		body.free()


func test_hurrying_on_stairs() -> void:
	for v: float in [1.6, 3.4]:
		for down in [false, true]:
			_start("stairs", 7.5 if down else -0.5)
			var r := _go(2.0, _straight(-v if down else v), func(_t: float) -> float: return PI if down else 0.0)
			assert_true(r.slip < 0.0005 and r.gap < 0.13 and r.under < 0.02, "%s m/s %s: %s" % [v, "down" if down else "up", [r.slip, r.gap, r.under]])
			body.free()


func test_it_costs_little() -> void:
	_start("flat")
	var t0 := Time.get_ticks_usec()
	_go(4.0, _straight(1.6), _none)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / 240.0
	print("KvBody: %.2f ms a tick with measuring" % ms)
	assert_true(ms < 6.0, "%.2f ms" % ms)
	body.free()


func test_on_a_slope_the_soles_lie_flat() -> void:
	_start("slope")
	var r := _go(4.0, _straight(1.4), _none)
	assert_true(r.gap < 0.02, "%.3f" % r.gap)
	assert_true(r.under < 0.01, "%.3f" % r.under)
	for f in body.steps.feet:
		assert_true(f.normal.dot(Vector3(0, 1, -0.3).normalized()) > 0.99)
	body.free()


func test_stopping_and_standing() -> void:
	_start("flat")
	_go(2.0, _straight(1.6), _none)
	_go(1.5, func(t: float) -> Vector3: return Vector3(0, 0, maxf(1.6 - t * 8.0, 0.0)), _none)
	var r := _go(6.0, func(_t: float) -> Vector3: return Vector3.ZERO, _none)
	assert_eq(r.steps, 0, "a standing person's feet stay where they are")
	for f in body.steps.feet:
		assert_true(f.planted and absf(f.roll) < 0.01)
		assert_true(Vector2(f.spot.x, f.spot.z).distance_to(Vector2(body.global_position.x, body.global_position.z)) < 0.26, "feet under the body")
	body.free()


func test_turning_on_the_spot_takes_steps() -> void:
	_start("flat")
	var r := _go(2.0, func(_t: float) -> Vector3: return Vector3.ZERO, func(t: float) -> float: return minf(t * 3.0, PI))
	assert_true(r.steps >= 3 and r.steps <= 12, "%d steps" % r.steps)
	assert_true(r.slip < 0.0005)
	for f in body.steps.feet:
		assert_true(absf(wrapf(f.yaw - PI, -PI, PI)) < 0.6, "the feet came along: %.2f" % f.yaw)
	body.free()


func test_zigzag_and_edges() -> void:
	_start("flat")
	var zig := func(t: float) -> Vector3: return Vector3(sin(t * 5.0) * 3.0, 0, cos(t * 5.0) * 3.0)
	var r := _go(4.0, zig, func(t: float) -> float: return fmod(t * 5.0, TAU))
	assert_true(r.slip < 0.0005 and r.gap < 0.06, "running a tight circle: %s %s" % [r.slip, r.gap])
	body.free()
	_start("hole", 1.0)
	r = _go(1.5, _straight(1.0), _none)
	assert_true(body.bone_at("head").is_finite(), "no ground ahead does no harm")
	body.free()


func test_a_teleport_is_not_a_step() -> void:
	_start("flat")
	body.move(0.016, Vector3(50, 0, 50), 1.0, Vector3.ZERO)
	for f in body.steps.feet:
		assert_true(f.planted and f.spot.distance_to(Vector3(50, 0, 50)) < 0.3)
	body.free()


func test_both_people_are_whole() -> void:
	KvShade.wanted = false                   # a night before this test may have asked for simple shadows
	for who: String in KvBody.WEAR:
		var b := KvBody.new()
		b.who = who
		add_child(b)
		b.place(Vector3.ZERO, 0.0)
		var tris := 0
		for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			for s in m.mesh.get_surface_count():
				tris += (m.mesh as ArrayMesh).surface_get_array_index_len(s) / 3
			assert_true(m.material_override != null, m.name)
		assert_true(tris > 15000 and tris <= 45000, "%s: %d triangles (chapter 25 allows 45,000)" % [who, tris])
		assert_true(b.bone_at("head").y > 1.35 and b.bone_at("head").y < 1.75)
		b.free()


## The owner's word of 25 December: "Avatar is bending his knee while walking and running" (D-1862).
func test_people_walk_on_straight_legs() -> void:
	for who: String in KvBody.WEAR:
		for v: float in [1.3, 1.7, 3.4, 5.8]:
			var b := KvBody.new()
			b.who = who
			add_child(b)
			b.place(Vector3.ZERO, 0.0)
			var stands := []                 # the knee in the middle of standing on it
			var lands := []                  # and as the foot comes down. Both read from the foot itself, not from a clock (D-1977)
			var swings := 0.0
			var spins := 0.0
			var last := -1.0
			var on: Array[float] = []
			for i in 240:
				b.move(1.0 / 60.0, Vector3(0, 0, v * i / 60.0), 0.0, Vector3(0, 0, v))
				var up := b.bone_at("lowerleg01_L") - b.bone_at("upperleg01_L")
				var knee := rad_to_deg(up.angle_to(b.bone_at("foot_L") - b.bone_at("lowerleg01_L")))
				if i > 60:
					if b.steps.feet[0].planted:
						on.append(knee)
					else:
						if on.size() > 3:
							lands.append(on[1])
							stands.append(on.slice(on.size() * 45 / 100, on.size() * 62 / 100 + 1).max())
						on = []
					swings = maxf(swings, knee)
					spins = maxf(spins, absf(knee - last) * 60.0)
				last = knee
			var stand: float = stands.max()
			var word := "%s at %.1f m/s: stands %.0f, lands %.0f, swings %.0f, %.0f a second" % [who, v, stand, lands.max(), swings, spins]
			# what the recorded people themselves do, and what is published about walking and running (chapter 73): a knee gives
			# 15 to 25 degrees as it takes the weight, runners 40 to 50, and it swings through at 60 and at 90 to 120
			assert_true(stand < (30.0 if v < 2.0 else 54.0), word)
			assert_true(lands.max() < (43.0 if v < 2.0 else 56.0), word)
			assert_true(swings > (50.0 if v < 2.0 else 80.0) and swings < 128.0, word)
			assert_true(spins < (1400.0 if v < 2.0 else 1900.0), "a jerk — " + word)
			b.free()


## Left, right, left with a gun up (D-1868): nobody does the splits, no foot slides, the hips stay ahead (D-2015; before, they turned right into the way).
func test_changing_sides_in_a_fight() -> void:
	_start("flat")
	var stand := body.bone_at("root").y
	var pace := KvPace.new()
	var v := [Vector3.ZERO]
	var low := [INF]
	var turned := [0.0, 0.0]
	var go := func(t: float) -> Vector3:
		var side := 1.0 if int(t / 0.5) % 2 == 0 else -1.0
		var now: Vector3 = v[0]
		v[0] = now.move_toward(Vector3(side * 3.4, 0, 0), pace.accel(now.length(), 3.4, now.normalized().dot(Vector3(side, 0, 0))) / 60.0)
		low[0] = minf(low[0], body.bone_at("root").y)
		turned[0] = maxf(turned[0], body.steps.turned)
		turned[1] = minf(turned[1], body.steps.turned)
		return v[0]
	var r := _go(4.0, go, _none)
	assert_true(r.slip < 0.0005, "a foot slides %.4f" % r.slip)
	assert_true(r.gap < 0.03, "a leg misses its foot by %.3f" % r.gap)
	assert_true(stand - float(low[0]) < 0.17, "the body sinks %.2f m" % (stand - float(low[0])))
	assert_true(turned[0] > 0.1 and turned[1] < -0.1, "the hips give a little to each side: %s" % [turned])
	assert_true(turned[0] < 0.4 and turned[1] > -0.4, "but they look ahead, as the recorded people's do (D-2015): %s" % [turned])
	body.free()


## Up the stairs the leg that carries gets straight; before, everybody ran up in a squat.
func test_legs_get_straight_on_stairs() -> void:
	for v: float in [1.1, 2.3]:
		_start("stairs", -0.5)
		var best := [0.0]
		var see := func(_t: float) -> Vector3:
			if body.global_position.y > 0.5:
				var hip := body.bone_at("upperleg01_L")
				var foot := body.bone_at("foot_L")
				best[0] = maxf(best[0], hip.distance_to(foot) / body._leg())
			return Vector3(0, 0, v)
		_go(4.5 / v, see, _none)
		assert_true(best[0] > 0.98, "at %.1f m/s the leg reaches %.3f of its length" % [v, best[0]])
		body.free()


## A thumb whips you round on the spot: no leg goes through the other (D-2018).
func test_no_legs_cross_in_a_quick_turn() -> void:
	for q: Array in [[PI / 2.0, 7.8], [PI, 7.8], [PI, 12.5], [-PI, 12.5], [-PI / 2.0, 15.0]]:
		_start("flat")
		var least := [1.0]
		var yaw := [0.0]
		var turn := func(t: float) -> float:
			var left := Vector3(cos(yaw[0]), 0, -sin(yaw[0]))
			least[0] = minf(least[0], (body.bone_at("foot_L") - body.bone_at("foot_R")).dot(left))
			yaw[0] = signf(q[0]) * minf(maxf(t - 0.5, 0.0) * float(q[1]), absf(q[0]))
			return yaw[0]
		var r := _go(2.0, func(_t: float) -> Vector3: return Vector3.ZERO, turn)
		assert_true(least[0] > -0.10, "%.0f degrees at %.0f: a foot is %.2f m on the wrong side" % [rad_to_deg(q[0]), rad_to_deg(q[1]), -least[0]])
		assert_true(r.slip < 0.0005, "and no foot slides: %.4f" % r.slip)
		body.free()


## As the recorded people do it: the inner foot first and well round, then the outer one, and no leg is wrung (chapter 72, M-4).
func test_the_inner_foot_turns_first() -> void:
	for way: float in [1.0, -1.0]:
		for fast: float in [1.6, 3.5, 7.0]:
			var s := KvSteps.new()
			s.reset(Vector3.ZERO, 0.0)
			var first := -1
			var wrung := 0.0
			var both := 0
			var many := 0
			var was := [true, true]
			for i in 240:
				var t := i / 60.0
				s.step(1.0 / 60.0, Vector3.ZERO, way * minf(smoothstep(0.0, 0.3, t) * t * fast, PI / 2.0), Vector3.ZERO)
				for k in 2:
					var f := s.feet[k]
					if was[k] and not f.planted:
						many += 1
						if first < 0:
							first = k
					was[k] = f.planted
					wrung = maxf(wrung, absf(wrapf(f.yaw - f.side * s.toe_out - s.yaw, -PI, PI)))
				both += 1 if not s.feet[0].planted and not s.feet[1].planted else 0
			assert_eq(first, 0 if way > 0.0 else 1, "the inner foot goes first at %.1f" % fast)
			if fast < 3.0:                                   # a right angle in less than half a second is over before two feet can be
				assert_true(wrung < 0.85, "no leg is wrung: %.2f" % wrung)
			assert_eq(both, 0, "one foot always stands")
			assert_true(many >= 2 and many <= 6, "%d steps for a right angle at %.1f" % [many, fast])
			for f in s.feet:
				var off := wrapf(f.yaw - f.side * s.toe_out - s.yaw, -PI, PI)
				assert_true(absf(off) < 0.5, "it stands straight again: %.2f" % off)


## However fast one turns on the spot: no foot on the ground points far away from the hips, or the knee bows outward (D-2006).
func test_no_leg_twists_when_one_turns_fast() -> void:
	for quick: float in [3.0, 6.0, 9.0]:
		_start("flat", 0.0)
		var worst := 0.0
		for i in 90:
			var yaw := minf(i / 60.0 * quick, PI)
			body.move(1.0 / 60.0, Vector3.ZERO, yaw, Vector3.ZERO)
			for f in body.steps.feet:
				if f.planted:
					worst = maxf(worst, absf(wrapf(f.yaw - f.side * body.steps.toe_out - yaw - body.steps.turned, -PI, PI)))
		assert_true(worst < 0.75, "at %.0f rad/s a foot points %.0f degrees away" % [quick, rad_to_deg(worst)])
		body.free()


## Half round in half a second: the foot that goes far is lifted and doesn't slide over the ground, and no toes point far out afterwards (D-2010).
func test_who_whips_round_lifts_the_feet_and_stands_straight_after() -> void:
	for way: float in [1.0, -1.0]:
		var s := KvSteps.new()
		s.reset(Vector3.ZERO, 0.0)
		var high := [0.0, 0.0]
		for i in 90:
			s.step(1.0 / 60.0, Vector3.ZERO, way * minf(i / 60.0 * TAU, PI), Vector3.ZERO)
			for k in 2:
				high[k] = maxf(high[k], s.feet[k].lift)
		assert_true(high.min() > 0.045, "%s m are they lifted" % [high])
		for f in s.feet:
			var out := rad_to_deg(wrapf(f.yaw - f.side * s.toe_out - s.yaw, -PI, PI))
			assert_true(absf(out) < 16.0, "it points %.0f degrees away from where it belongs" % out)


## Down the stairs the body is lower than what the player stands on. The gun goes down with it: in its place it was beside the
## head (D-2011). And hair knows its head: bent down or on stairs it stays on it.
func test_down_the_stairs_the_gun_stays_before_the_body_and_the_hair_on_the_head() -> void:
	_start("stairs", 6.5)
	var cam := Camera3D.new()
	add_child(cam)
	body.loose_k = 1.0
	body.hold("kestrel")
	var g := KvGun.of("kestrel", body, 3, 30)
	var at := body.global_position
	var high := [-INF, INF]
	var away := 0.0
	for i in 90:
		at.z -= 3.4 / 60.0
		at.y = lerpf(at.y, _height(at.z), 1.0 - exp(-12.0 / 60.0))
		at.y = maxf(at.y, at.z / TREAD * RISE + 0.10)             # the player's own shape goes down a slope, not from step to step
		cam.position = at + Vector3(0, 1.6, 3.0)
		g.step(1.0 / 60.0)
		g.pose(at, PI, at + Vector3(0, 1.62, -0.10), Vector3(0, 0, -1))
		body.move(1.0 / 60.0, at, PI, Vector3(0, 0, -3.4))
		if i < 30:
			continue
		var h: float = body.held.global_position.y - body.bone_at("head").y
		high = [maxf(high[0], h), minf(high[1], h)]
		var m: ShaderMaterial = body.hair()[0]
		var back: Transform3D = m.get_shader_parameter("head_back")
		away = maxf(away, (back * body.bone_local("head")).distance_to(body.bone_rest("head")))
	assert_true(high[0] < -0.20 and high[1] > -0.55, "the hand is %.2f to %.2f m over the head" % [high[1], high[0]])
	assert_true(away < 0.002, "the hair thinks its head is %.2f m from where it is" % away)
	g.stop()
	body.free()
	cam.free()


## On the belly the gun points ahead with both hands on it, and crouched it is before the chest, not beside the face (D-2014).
## Crawling, the left arm pulls and the gun goes along in the right hand, still pointing ahead.
func test_low_and_lying_both_hands_hold_the_gun_ahead() -> void:
	_start("flat", 6.5)
	var cam := Camera3D.new()
	add_child(cam)
	for kind: String in ["kestrel", "khatmal"]:
		body.hold(kind)
		var g := KvGun.of(kind, body, 3, 30)
		for way: String in ["low", "lies", "crawls"]:
			var at := body.global_position
			body.crouch = 1.0 if way == "low" else 0.0
			body.flat = 0.0 if way == "low" else 1.0
			at = Vector3(at.x, 0, at.z) if way == "low" else body.steps.pos
			var speed := 1.1 if way == "crawls" else 0.0
			var off := 0.0
			var left := [INF, 0.0]
			for i in 80:
				at.z -= speed / 60.0
				cam.position = at + Vector3(0, 1.6, 3.0)
				g.step(1.0 / 60.0)
				g.pose(at, PI, body.bone_at("head") + Vector3(0, 0.06, -0.10), Vector3(0, 0, -1))
				body.move(1.0 / 60.0, at, PI, Vector3(0, 0, -speed))
				if i < 30:
					continue
				off = maxf(off, rad_to_deg((body.held.global_basis.y.normalized() * Vector3(1, 0, 1)).angle_to(Vector3(0, 0, -1))))
				var d: float = body.bone_at("wrist_L").distance_to(body.reach[0])
				left = [minf(left[0], d), maxf(left[1], d)]
			assert_true(off < 14.0, "%s %s: the gun points %.0f degrees aside" % [kind, way, off])
			assert_true(body.held.global_position.y < body.bone_at("head").y - (0.25 if way == "low" else 0.0), "%s %s: below the head" % [kind, way])
			if way == "crawls":
				assert_true(left[0] > 0.3, "%s: the left arm pulls, %.2f m from the gun" % [kind, left[0]])
			else:
				assert_true(left[1] < 0.17, "%s %s: the left hand is %.2f m from the gun" % [kind, way, left[1]])
		g.stop()
	body.free()
	cam.free()
