extends "res://tests/test_case.gd"
## The rock of level 25 (chapter 63): its shape, its time, and that a body really walks up to the top while it moves.


func test_only_the_last_level_of_the_quarter_ends_on_it() -> void:
	for n in range(1, 25):
		assert_true(KvGround.at_level(n).last != "rock", "level %d" % n)
	assert_eq(KvGround.at_level(25).last, "rock")


func test_the_ledge_is_flat_across_and_never_too_steep() -> void:
	var a := 0.0
	while a < KvRockPlan.END - 0.05:
		var p := KvRockPlan.ledge(a)
		var out := Vector2(p.x, p.z) - KvRockPlan.AT
		var o := out.normalized()
		for d: float in [-1.4, 0.0, 1.4]:
			var q := KvRockPlan.AT + o * (out.length() + d)
			assert_near(KvRockPlan.height(q.x, q.y), p.y, 0.35, "at %.2f, %.1f beside" % [a, d])
		var n := KvRockPlan.ledge(a + 0.05)
		assert_true((n.y - p.y) / Vector2(n.x - p.x, n.z - p.z).length() < tan(deg_to_rad(38.0)), "steep at %.2f" % a)
		a += 0.1


func test_it_never_falls_back_and_the_slab_reaches_it() -> void:
	var was := -INF
	for i in 300:
		var s := i * 0.5
		var now := KvRockPlan.rise(s)
		assert_true(now > was - 0.12, "at %.1f" % s)
		was = now
		assert_true(KvRockPlan.tilt(s) < deg_to_rad(33.0))
	assert_near(KvRockPlan.sea(0.0, 3.2), 3.2, 0.01, "no jump at the start")
	assert_near(KvRockPlan.sea(10.0, 3.2), 0.0, 0.01, "it ran out")


## One body walks the whole way as the computers do, while the rock still rises.
func test_a_body_walks_up_while_it_rises() -> void:
	var root := Node3D.new()
	add_child(root)
	var lane := KvLane.new()
	lane.quarter = true
	lane.last = "rock"
	lane.lamps = false
	root.add_child(lane)
	var r := KvSurvive.new()
	r.begin(25, 3, [])
	r.phase = "storm"
	var from := r.long * KvSurvive.STILL + KvSurvive.STILL_S
	r.t = from + KvRockPlan.FOOT + 2.0
	var rock := KvRock.new()
	rock.setup(lane.plan, r, 4)
	root.add_child(rock)
	var w := KvWalker.new()
	root.add_child(w)
	rock.riders = func() -> Array: return [w.body]
	w.set_physics_process(false)
	w.set_process(false)
	await get_tree().physics_frame
	w.place(Vector3(-2, lane.plan.data.foot + 0.1, 70), 0.0)
	var way := KvGround.of(true, "rock").way(Vector2(-2, -70), Vector2(KvRockPlan.AT.x - 2.0, -KvRockPlan.AT.y))
	assert_true(way.size() > 20, "a way up: %d" % way.size())
	var next := 1
	var ticks := 0
	while next < way.size() and ticks < 4500:
		r.t += 1.0 / 30.0
		var me := w.body.global_position
		var to := Vector2(way[next].x - me.x, -way[next].y - me.z)
		if to.length() < 0.6:
			next += 1
			continue
		var c := InputCommand.new()
		c.move = Vector2(0, 1)
		c.yaw = atan2(-to.x, -to.y)
		w.body.apply_command(c, 1.0 / 30.0)
		await get_tree().physics_frame
		ticks += 1
	var at := w.body.global_position
	assert_eq(next, way.size(), "it got to %s after %d s, %d of %d" % [at, ticks / 30, next, way.size()])
	assert_true(at.y > rock.top() - 0.8, "on the top: %.1f of %.1f" % [at.y, rock.top()])
	print("ROCK: up in %d s" % (ticks / 30))
	root.queue_free()
	await get_tree().physics_frame
