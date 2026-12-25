extends "res://tests/test_case.gd"
## Three ways up the rock of level 25 (chapter 64, S-17): computers climb, leap and crawl while it rises, and turn round
## when a piece is gone.

var _root: Node3D
var _night: Node


class Night extends Node3D:
	var rock: KvRock


func _make(since: float) -> KvRock:
	_root = Node3D.new()
	add_child(_root)
	var lane := KvLane.new()
	lane.quarter = true
	lane.last = "rock"
	lane.lamps = false
	_root.add_child(lane)
	var r := KvSurvive.new()
	r.begin(25, 3, [])
	r.phase = "storm"
	r.t = r.long * KvSurvive.STILL + KvSurvive.STILL_S + since
	var rock := KvRock.new()
	rock.setup(lane.plan, r, 4)
	_root.add_child(rock)
	return rock


## Goes the steps as KvSurvivor does. Returns [reached all, seconds, where].
func _go(rock: KvRock, steps: Array, n_ := "", until := 75.0) -> Array:
	var ways := KvWays.of(rock.plan)
	rock.ways = ways
	var w := KvRunner.new()
	w.ways = ways
	w.who = "gopi"
	_root.add_child(w)
	w.set_physics_process(false)
	w.set_process(false)
	rock.riders = func() -> Array: return [w.body]
	for i in 2:
		await get_tree().physics_frame
	w.place(rock.body.position + KvRockWay.now_at(steps[0], rock.since()) + Vector3(0, 0.05, 0), 0.0)
	w.body.pace.load_kg = 0.0
	for step: Dictionary in steps:
		w.trail.append({"p": rock.body.position + step.at, "yaw": 0.0, "do": "", "rock": step, "slow": step.kind in KvSurvivor.SLOW})
	var s := 0.0
	while w.next < w.trail.size() and s < until and not w.lost:
		rock.rules.t += 1.0 / 30.0
		s += 1.0 / 30.0
		w._see_in = 1.0
		for i in range(maxi(w.next - 1, 0), mini(w.next + 3, w.trail.size())):
			w.trail[i].p = rock.body.position + KvRockWay.now_at(w.trail[i].rock, rock.since())
		var low: bool = w.trail[w.next].rock.kind == "crawl"
		if low != (w.body.stance == PlayerBody.Stance.PRONE):
			w.body._set_stance(PlayerBody.Stance.PRONE if low else PlayerBody.Stance.STAND)
		w._physics_process(1.0 / 30.0)
		if OS.has_environment("TRACE") and int(s * 30) % 5 == 0 and n_ == "masts" and w.next in range(41, 48):
			print("T %.1f next %d at %s climb %s mantle %s %s floor %s" % [s, w.next, w.at() - rock.body.position, w.body.is_climbing(), w.body.is_mantling(), w.body.way_now, w.body.is_on_floor()])
		await get_tree().physics_frame
	var at := w.at() - rock.body.position
	var out := [w.next >= w.trail.size(), s, at, w.next]
	w.queue_free()
	return out


func _end() -> void:
	_root.queue_free()
	await get_tree().physics_frame


func test_computers_get_up_all_three_ways() -> void:
	for n: String in KvRockWay.all():
		var rock := _make(KvRockPlan.FOOT + 1.0)
		var way: Array = KvRockWay.all()[n]
		var r: Array = await _go(rock, way, n)
		assert_true(r[0], "%s: stands at %s after %.0f s, step %d (%s)" % [n, r[2], r[1], r[3], way[mini(r[3], way.size() - 1)]])
		print("ROCK WAY %s: %.0f s, thought %.0f s" % [n, r[1], way[-1].s])
		await _end()


func test_what_breaks_is_left_out() -> void:
	var early := KvRockWay.from_foot(0, 56.0)
	assert_eq(early[-1].at, KvRockWay.all().ledges[-1].at)
	var late := KvRockWay.from_foot(0, 90.0)
	assert_false(late.is_empty())
	assert_true(late.all(func(p: Dictionary) -> bool: return p.breaks > 200.0), "after 90 s only the chimney is left")
	var way: Array = KvRockWay.all().ledges
	var stuck := KvRockWay.from_here(way[12].at, 0, 90.0)
	assert_true(stuck.size() > 20 and stuck[0].at.distance_to(way[12].at) < 2.0, "before the hole: back down")
	assert_eq(stuck[-1].at, KvRockWay.all().chimney[-1].at, "and up the chimney")
	var past := KvRockWay.from_here(way[30].at, 0, 90.0)
	assert_eq(past[-1].at, way[-1].at, "past the hole: on")


func test_the_wreck_takes_people_along() -> void:
	var rock := _make(99.0)
	var ways := KvWays.of(rock.plan)
	rock.ways = ways
	var many := ways.ladders.size()
	var b: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	b.pace = KvPace.new()
	b.ways = ways
	_root.add_child(b)
	rock.riders = func() -> Array: return [b]
	var step: Dictionary = KvRockWay.all().masts.filter(func(p: Dictionary) -> bool: return p.kind == "inside")[4]
	await get_tree().physics_frame
	b.global_position = rock.body.position + KvRockWay.now_at(step, rock.since()) + Vector3(0, 0.05, 0)
	var from := b.global_position
	for i in 150:
		rock.rules.t += 1.0 / 30.0
		b.apply_command(InputCommand.new(), 1.0 / 30.0)
		await get_tree().physics_frame
	assert_near(b.global_position.z - from.z, 6.0, 0.5, "slid with it: %s from %s" % [b.global_position, from])
	assert_true(b.is_on_floor(), "and still stands")
	assert_eq(ways.ladders.size(), many - 1, "the fallen mast broke off at 100 s")
	for i in 540:
		rock.rules.t += 1.0 / 30.0
		b.apply_command(InputCommand.new(), 1.0 / 30.0)
		await get_tree().physics_frame
	assert_true(b.global_position.y < from.y - 5.0, "whoever stays on it falls with it: %s" % b.global_position)
	assert_true(ways.ladders.size() < many, "its climbs are gone")
	await _end()
