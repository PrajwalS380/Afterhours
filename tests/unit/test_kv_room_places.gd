extends "res://tests/test_case.gd"
## The Armoury and the deck of the ferry (K-50): the stored light fits the shapes, one can walk to every table, the straw goes
## the same everywhere, fifty people find room on the deck, and she sails without a jerk.

const P := preload("res://game/kv/world/armoury/kv_armoury_plan.gd")


func test_the_stored_light_fits_its_shapes() -> void:
	for made: Array in [[KvArmoury.make(), KvArmoury.PIECES], [KvFerryDeck.make(), KvFerryDeck.PIECES]]:
		for n: String in made[1]:
			var b: KvBakedBuild = made[0][n].build
			assert_true(b.fit, "%s: bake it again (tools/kv/baked/bake.sh)" % n)
			assert_true(b.many > 1000 and b.light.size() == b.many * 3, "%s: %d points, %d stored" % [n, b.many, b.light.size() / 3])
			var most := 0
			for i in range(0, b.light.size(), 7):
				most = maxi(most, b.light[i])
			assert_true(most > 90, "%s is lit" % n)


func test_everybody_reaches_every_table_and_the_bench() -> void:
	var solid := []
	for b: Array in P.blocks():
		solid.append(AABB(b[1], b[2] - b[1]).grow(0.0))
	var free := func(x: float, z: float) -> bool:
		for y: float in [0.3, 1.0, 1.6]:
			for d: Vector2 in [Vector2.ZERO, Vector2(0.28, 0), Vector2(-0.28, 0), Vector2(0, 0.28), Vector2(0, -0.28)]:
				for a: AABB in solid:
					if a.has_point(Vector3(x + d.x, y, z + d.y)):
						return false
		return true
	var first: Vector3 = P.start(0).origin
	var seen := {}
	var line := [Vector2i(roundi(first.x * 4), roundi(first.z * 4))]
	seen[line[0]] = true
	while line:
		var c: Vector2i = line.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var e := c + d
			if not seen.has(e) and absi(e.x) < 40 and e.y > -8 and e.y < 112 and free.call(e.x / 4.0, e.y / 4.0):
				seen[e] = true
				line.append(e)
	var near := func(at: Vector3, far: float) -> bool:
		for c: Vector2i in seen:
			if Vector2(c.x / 4.0 - at.x, c.y / 4.0 - at.z).length() < far:
				return true
		return false
	for i in 10:
		assert_true(near.call(P.start(i).origin, 0.3), "start %d is free" % i)
		assert_true(near.call(P.booth(i).origin, 0.45), "booth %d" % i)
	for k: String in P.GUNS:
		assert_true(near.call(P.spot("gun/" + k, k).origin, 0.95), "the table with %s" % k)
	for i in 24:
		assert_true(near.call(P.spot("look/%d" % i, "kestrel").origin, 1.2), "look %d" % i)


func test_the_straw_goes_the_same_for_everybody_and_never_jumps() -> void:
	for i in P.STRAW.size():
		var was: Vector3 = P.straw_at(i, 0.0)[0]
		for k in range(1, 900):
			var a: Array = P.straw_at(i, k / 30.0)
			var step := was.distance_to(a[0])
			assert_true(step <= 0.2, "straw %d at %.2f s: %.3f m" % [i, k / 30.0, step]) if step > 0.2 else null
			assert_true(absf(a[0].x) < P.RANGE - 0.4, "straw %d stays in the range" % i) if absf(a[0].x) >= P.RANGE - 0.4 else null
			was = a[0]
		assert_eq(P.straw_at(i, 12.34), P.straw_at(i, 12.34))


func test_a_bullet_finds_straw_plates_and_the_wall_behind() -> void:
	var hall := KvArmoury.new()
	add_child(hall)
	await get_tree().physics_frame
	await get_tree().physics_frame
	hall.go(2.0)
	var space := get_viewport().world_3d.direct_space_state
	var from: Vector3 = P.booth(3).origin + Vector3(0, 1.55, -0.6)
	for i in P.STRAW.size():
		var to: Vector3 = P.straw_at(i, 2.0)[0] + Vector3(0, 1.25, 0)
		var hit := KvGuns.trace(space, from, from.direction_to(to), hall.people(), "", 120.0)
		assert_true(str(hit.who).begins_with("straw/"), "straw %d stands free: %s" % [i, hit])
	for i in P.PLATES.size():
		assert_eq(hall.plate(from, from + (KvPlates.at(i) - from) * 1.02), i, "plate %d stands free" % i)
	var past := KvGuns.trace(space, from, Vector3(0.0, 0.0, -1.0), [], "", 120.0)
	assert_true(past.wall and past.far > 95.0, "the end of the range: %.1f m" % past.far)
	hall.hit("straw/0", Vector3(-3.6, 1.7, -15.0), Vector3(0, 0, -1), "head", 72.4)
	assert_eq("".join(hall.board._goal).strip_edges(), "72")
	hall.queue_free()
	await get_tree().process_frame


func test_fifty_people_find_room_on_the_deck() -> void:
	var at := []
	for i in 50:
		var p := KvFerryDeck.stand(i).origin
		assert_true(absf(p.x) < KvFerryDeck.half(p.z) - 0.35, "%d stands on board: %s" % [i, p])
		assert_true(p.z < KvFerryDeck.HOUSE - 0.35, "%d stands before the saloon: %s" % [i, p])
		for q: Vector3 in at:
			assert_true(p.distance_to(q) > 0.6, "%d has room: %s %s" % [i, p, q]) if p.distance_to(q) <= 0.6 else null
		at.append(p)
	assert_true(KvFerryDeck.stand(0).origin.z < at.slice(1).map(func(p: Vector3) -> float: return p.z).min() - 0.9, "you stand before all others")


func test_the_ferry_sails_softly_and_says_when_it_is_gone() -> void:
	var was := Vector2.ZERO
	var fast := 0.0
	for k in 300:
		var g := KvFerryDeck.gone_by(k / 30.0)
		assert_true(g.x >= was.x and g.y >= was.y, "never back") if g.x < was.x or g.y < was.y else null
		var f := (g.x - was.x) * 30.0
		assert_true(f - fast < 0.09, "no jerk at %.1f s" % (k / 30.0)) if f - fast >= 0.09 else null
		fast = f
		was = g
	assert_true(KvFerryDeck.gone_by(KvFerryDeck.LEAVES_S).y > 3.0, "the quay is out of reach")
	var deck := KvFerryDeck.new()
	add_child(deck)
	var told := [0]
	deck.gone.connect(func() -> void: told[0] += 1)
	deck.cast_off()
	for i in int(KvFerryDeck.LEAVES_S * 30.0) + 20:
		deck._process(1.0 / 30.0)
	assert_eq(told[0], 1)
	deck.moor()
	deck._process(0.03)
	assert_eq(deck.quay.position, Vector3.ZERO)
	deck.queue_free()
	await get_tree().process_frame


func test_a_place_that_is_begun_and_never_shown_leaves_nothing() -> void:
	for n: Node3D in [KvArmoury.new(), KvFerryDeck.new()]:
		n.begin()
		n.free()
	assert_true(true)
