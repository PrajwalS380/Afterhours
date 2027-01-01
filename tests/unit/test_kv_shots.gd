extends "res://tests/test_case.gd"
## What a shot is to ears and eyes: every gun has its own voice, brass falls and lies, nothing piles up.


func _tree() -> SceneTree:
	return Engine.get_main_loop()


func test_every_gun_has_a_voice_of_its_own() -> void:
	var heard := {}
	for k: String in KvGuns.KINDS:
		assert_true(KvShots.TAIL.has(k) and KvShots.CASE.has(k), k)
		var a := KvShots.stream(KvShots.voice(k)) as AudioStreamWAV
		var b := KvShots.stream(KvShots.voice(k)) as AudioStreamWAV
		assert_true(a != null and a != b, "%s: never the same twice in a row" % k)
		heard[a.data.slice(0, 4000)] = k
		for w: String in ["tail_" + KvShots.TAIL[k], "far_" + KvShots.TAIL[k], KvShots.hand(k, "open"), KvShots.hand(k, "round"), KvShots.hand(k, "shut")]:
			assert_true(KvShots.stream(w) != null, w)
	assert_true(heard.size() >= KvGuns.KINDS.size() - 1, "only the two long rifles share a barrel")


func test_sound_needs_time_to_come() -> void:
	var s := KvShots.new()
	add_child(s)
	s.sound("rifle", "a", Vector3(80, 1, 0), false, Vector3.ZERO)
	assert_true(s._later.size() >= 1, "it is on its way")
	assert_between(s._later[0].s, 0.18, 0.26, "80 m")
	var n := s._later.size()
	s.sound("rifle", "me", Vector3.ZERO, true, Vector3.INF)
	assert_true(s._later.size() - n <= 1, "your own you hear at once; only the walls answer later")
	s.queue_free()


func test_brass_falls_and_lies() -> void:
	var floor_ := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(20, 1, 20)
	c.position = Vector3(300, -0.5, 300)
	floor_.add_child(c)
	add_child(floor_)
	var s := KvShots.new()
	add_child(s)
	s.set_process(false)
	for i in 3:
		await _tree().physics_frame
	for i in 60:                             # two bursts: no more than it may be
		s.case("kestrel", Vector3(300, 1.4, 300), Vector3.RIGHT, Vector3.UP)
	assert_eq(s._cases.size(), KvShots.CASES)
	for i in 120:
		s._process(1.0 / 30.0)
	for q: Dictionary in s._cases:
		assert_true(not q.moves, "it has come to rest")
		assert_between((q.n as Node3D).global_position.y, 0.0, 0.03, "on the ground")
		assert_true((q.n as Node3D).global_position.x > 300.2, "to the right")
	s.queue_free()
	floor_.queue_free()


func test_a_burst_leaves_one_answer() -> void:
	var s := KvShots.new()
	add_child(s)
	for i in 20:
		s.sound("khatmal", "me", Vector3.ZERO, true, Vector3.INF)
		s.flash(Vector3.ZERO, Vector3.FORWARD, 0.65)
	assert_eq(s._tails.size(), 1)
	assert_eq(s._flames.size(), 4)
	s.queue_free()


## How it jumps in the hand is how it kicks; between two shots of a burst the sights come back.
func test_the_heavier_it_kicks_the_more_it_jumps() -> void:
	var g := KvGun.of("khatmal", null, 30, 0)
	g._blow = 1.0
	for i in 2:
		g.kick = 0.0
	var peak := 0.0
	for i in 8:
		g._wait = 1.0
		g.step(1.0 / 120.0)
		peak = maxf(peak, g.kick)
	assert_true(peak > 0.4, "one feels each shot: %.2f" % peak)
	assert_true(g.kick < peak * 0.55, "and it is nearly back when the next comes: %.2f of %.2f" % [g.kick, peak])


## Over the sights the smoke stays thin: the lamp of the flash, far stronger than any lantern, doesn't light it.
func test_the_flash_does_not_light_the_smoke() -> void:
	var s := KvShots.new()
	add_child(s)
	s.flash(Vector3.ZERO, Vector3.BACK, 1.0)
	s.smoke(Vector3.ZERO, Vector3.BACK, 1.0, 1.0)
	var lamps := s.find_children("*", "OmniLight3D", true, false)
	var smoke := s.find_children("*", "CPUParticles3D", true, false)
	assert_true(lamps.size() > 0 and smoke.size() == 1, "both are there")
	for l: OmniLight3D in lamps:
		assert_eq(l.light_cull_mask & (smoke[0] as CPUParticles3D).layers, 0, "not this one")
	assert_true((smoke[0] as CPUParticles3D).layers & 0xFFFFF != 0, "a lantern still does")
	s.queue_free()


## The owner, 1 January: no smoke and no big fire when you shoot; they hide the other one and cost pictures (D-1998).
func test_a_burst_leaves_no_smoke_and_no_blinking_lamp() -> void:
	var g := KvGuns.new()
	add_child(g)
	var nothing := {"at": Vector3(0, 0, 20), "far": 20.0, "wall": false, "who": "", "normal": Vector3.ZERO}
	for kind: String in KvGuns.KINDS:
		for i in 6:
			g.fire(kind, Vector3.ZERO, Vector3.BACK, nothing, Vector3.INF, null, "me")
		assert_eq(g.find_children("*", "CPUParticles3D", true, false).size(), 0, kind + ": no smoke")
		if KvGuns.KINDS[kind].has("auto"):
			assert_true(g.shots._flames.all(func(f: Dictionary) -> bool: return f.flame.visible and not f.light.visible), kind + ": a spark at the mouth, the street stays as it is")
		for f: Dictionary in g.shots._flames:
			assert_true(f.big < 0.95 and f.light.omni_range < 5.0, "%s: small, %.2f" % [kind, f.big])
			f.light.visible = false
	g._flash(Vector3.ZERO, Vector3.UP, 3.2)
	assert_true(g.find_children("*", "CPUParticles3D", true, false).size() == 1, "a grenade still has its cloud")
	g.queue_free()
