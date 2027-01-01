extends "res://tests/test_case.gd"
## The proof street (K-55): its files are there and small, its houses stop what they show, its stairs can be climbed.

const DIR := "res://game/kv/world/street/"


func test_every_piece_is_there_and_small() -> void:
	for q: Dictionary in KvStreet.STREETS:
		var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + q.looks + "street.json"))
		assert_true(told.files.size() > 30, "rooms and sides are apart")
		var all := 0
		for f: String in told.files:
			var p: String = DIR + q.looks + f + ".res"
			assert_true(ResourceLoader.exists(p), f)
			var many := FileAccess.get_file_as_bytes(p).size()
			assert_true(many <= 204800, f + " is under 200 KB")
			all += many
		print("STREET ", q.looks, " ", all / 1024, " KB")
		assert_true(all < (7 if q.looks == "looks/" else 6) * 1024 * 1024, "%s: %d KB, the first was let have 7 MB, the second 6" % [q.looks, all / 1024])
	for n: String in KvStreet.LAYERS:
		for kind: String in ["_colour", "_form"]:
			assert_true(ResourceLoader.exists(DIR + "pictures/" + n + kind + ".webp"), n + kind)


func test_every_surface_says_where_it_is_from() -> void:
	var said := FileAccess.get_file_as_string("res://docs/kaalvansh/sources.md")
	if said.is_empty():                                  # docs aren't in an export
		return
	assert_eq(said.count("The proof street (K-55)"), KvStreet.LAYERS.size(), "one line for each photographed surface")
	assert_eq(said.count("Photographed surface"), said.count("CC0: free for any use"), "all are free")


func test_the_street_builds_and_changes_its_hour() -> void:
	var s := KvStreet.new()
	add_child(s)
	for m: Node in s.find_children("*", "MeshInstance3D", true, false):
		assert_true((m as MeshInstance3D).layers == KvStreet.HOUSES, "lamps for people leave the houses alone")
	for h: String in KvStreet.HOURS:
		s.hour(h)
		assert_eq(s.look.get_shader_parameter("wet"), KvStreet.HOURS[h].wet, h)
	s.night(0.3, 0.0)
	assert_eq(s.look.get_shader_parameter("wet"), 0.3, "the night's own rain")
	assert_eq(s.look.get_shader_parameter("lamp_light"), Vector3.ZERO, "the city's wire is dead")
	assert_true(s.lamps.all(func(o: OmniLight3D) -> bool: return not o.visible), "for people too")
	s.night(0.3, 1.0)
	s.lamp(1, 0.0)
	assert_eq(s.lamps[1].light_energy, 0.0, "shot out")
	assert_true(s.lamps[0].light_energy > 0.0, "the others burn")
	assert_eq(s.look.get_shader_parameter("darks"), 1, "its light leaves the walls")
	s.queue_free()
	await get_tree().process_frame


static func _weight(s: KvStreet) -> int:
	var n := 0
	for q: Dictionary in s.parts.values():                # what gives way is gone
		s._fade(q, 1.0)
	for m: Node in s.find_children("*", "MeshInstance3D", true, false):
		var q := m as MeshInstance3D
		if q.visible and q.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			n += q.mesh.surface_get_array_index_len(0) / 3
	return n


## What a phone has to carry (K-55): on Middle from each room at most 120,000 triangles, from the street 150,000, from 18 m
## outside 60,000, from far 6,000 and two draws. The same wherever it stands and whatever way it looks.
func test_it_is_light_from_everywhere_and_in_every_place() -> void:
	await _is_light(0)


func test_chawl_and_godown_are_light_from_everywhere() -> void:
	await _is_light(1)


func _is_light(street: int) -> void:
	var s := KvStreet.new(false, street)
	add_child(s)
	s.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(200, 3, -80))
	var worst := 0
	var near := INF
	for r: Array in s.told.seen.rooms:
		var b := KvStreet._box(r)
		for q: Vector2 in [Vector2(0.1, 0.1), Vector2(0.9, 0.1), Vector2(0.5, 0.5), Vector2(0.1, 0.9), Vector2(0.9, 0.9)]:
			var p := b.position + b.size * Vector3(q.x, 0.45, q.y)
			s.look_from(s.transform * p, 1)
			assert_true(s.parts.keys().any(func(k: String) -> bool: return k.get_slice("/", 0) == r[0] and s.parts[k].level == 0), "%s: one's own room is there" % r[0])
			var n := _weight(s)
			worst = maxi(worst, n)
			near = minf(near, s.cut)
			assert_true(n <= 120000, "%s: %d triangles" % [r[0], n])
		if near < 4.0:
			print("STREET ", r[0], " cut at ", near)
		near = INF
	print("STREET heaviest room ", worst)
	worst = 0
	for i in int(s.body.size.x / 2.0) - 1:
		for z: float in [1.0, 3.75, 6.5]:
			s.look_from(s.transform * Vector3(s.body.position.x + 1.0 + i * 2.0, 1.7, z), 1)
			worst = maxi(worst, _weight(s))
			near = minf(near, s.cut)
	print("STREET heaviest place outside ", worst, " cut at ", near)
	assert_true(worst <= 150000, "%d in the street" % worst)
	for p: Vector3 in [Vector3(-40, 2, 4), Vector3(s.body.end.x + 20, 2, 4), Vector3(9, 2, -40), Vector3(9, 2, s.body.end.z + 20), Vector3(-34, 6, -34)]:
		s.look_from(s.transform * p, 1)
		assert_true(_weight(s) <= 60000 and _weight(s) > 5000, "%s: %d triangles from outside" % [p, _weight(s)])
	s.look_from(s.transform * Vector3(-90, 2, 4), 1)
	assert_true(_weight(s) <= 6000 and _weight(s) > 1500, "%d from far" % _weight(s))
	assert_true(s.is_far, "far")
	s.queue_free()
	await get_tree().process_frame


func test_both_houses_stand_on_both_sides() -> void:
	var a := 0
	var b := 0
	for q: Array in KvStreet.blocks():
		assert_true(q[1].x > 0.0 and q[1].y > 0.0 and q[1].z > 0.0, "a block has a size")
		if q[0].z < 0.0:
			a += 1
		elif q[0].z > KvStreet.WIDE:
			b += 1
	assert_true(a > 100 and b > 60, "%d and %d blocks" % [a, b])
	assert_eq(KvStreet.eyes(Vector3(5, 1.6, 3.7)), 1.0, "the street is bright")
	assert_true(KvStreet.eyes(Vector3(5, 1.6, -9)) > 1.5, "a hall is dim: eyes open")


## A person who follows the stairs of both houses gets to the top without a step higher than 0.5 m.
func test_stairs_go_up_in_small_steps() -> void:
	for id: String in ["merchant", "works", "chawl", "godown"]:
		var q: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + id + ".json"))
		var tops := []
		for b: Dictionary in q.boxes:
			if b.name in ["step", "landing", "floor"]:
				tops.append(float(b.y1))
		tops.sort()
		var last := 0.0
		for y: float in tops:
			assert_true(y - last < 0.5, "%s: from %.2f to %.2f" % [id, last, y])
			last = maxf(last, y)


## The ways of both houses (K-55): from any point one gets outside, no walk goes through a block, cover covers, and what is to
## lie or burn somewhere has room there.
func test_the_ways_through_both_houses_are_real() -> void:
	_ways_are_real(0)


func test_the_ways_through_chawl_and_godown_are_real() -> void:
	_ways_are_real(1)


func _ways_are_real(street: int) -> void:
	var blocks := KvStreet.blocks(street)
	var boxes: Array[AABB] = []
	for b: Array in blocks:
		boxes.append(AABB(b[0] - b[1] * 0.5, b[1]))
	var inside := func(p: Vector3, r: float) -> int:
		for i in boxes.size():
			if boxes[i].grow(r).has_point(p):
				return i
		return -1
	for id: String in KvStreet.STREETS[street].houses:
		var w := KvStreet.ways(id)
		assert_true(w.points.size() > 120 and w.cover.size() > 150, "%s: %d points, %d cover" % [id, w.points.size(), w.cover.size()])
		var kinds := {}
		var next := {}
		for l: Array in w.links:
			kinds[l[2]] = int(kinds.get(l[2], 0)) + 1
			if l[2] in ["walk", "door", "stair"]:                            # on foot: no window, no leap. So a wound or a full bag stops nobody
				next.get_or_add(l[0], []).append(l[1])
				next.get_or_add(l[1], []).append(l[0])
			if l[2] in ["walk", "door"]:
				var a: Vector3 = w.points[l[0]][0]
				var b: Vector3 = w.points[l[1]][0]
				for k in 9:
					var hit: int = inside.call(a.lerp(b, k / 8.0) + Vector3.UP * 1.1, 0.12)
					assert_true(hit < 0, "%s: from %s to %s stands %s" % [id, a, b, blocks[hit][2] if hit >= 0 else ""])
			elif l[2] == "jump":
				assert_true(w.points[l[0]][0].y - w.points[l[1]][0].y < 4.7, "a leap one survives")
		for k: String in ["walk", "door", "window", "stair", "jump"]:
			var least := 2 if id == "godown" and k == "stair" else 3      # a godown has two stairs
			assert_true(int(kinds.get(k, 0)) >= least, "%s: %s %d" % [id, k, kinds.get(k, 0)])
		var first := -1
		for i in w.points.size():
			if w.points[i][1] == "outside":
				first = i
		var got := {first: true}
		var todo := [first]
		while not todo.is_empty():
			for o: int in next.get(todo.pop_back(), []):
				if not got.has(o):
					got[o] = true
					todo.append(o)
		assert_eq(got.size(), w.points.size(), "%s: every point can be reached on foot" % id)
		for c: Array in w.cover:
			var p: Vector3 = c[0]
			assert_true(inside.call(p + Vector3.UP * 0.9, 0.05) < 0, "%s: nobody hides inside of something, %s" % [id, p])
			assert_true(c[2] > 0.8, "high enough to kneel behind")
			assert_true(range(1, 9).any(func(k: int) -> bool: return inside.call(p + c[1] * 0.09 * k + Vector3.UP * 0.8, 0.02) >= 0), "%s: there is something before %s" % [id, p])
		for c: Array in w.crates:
			assert_true(inside.call(c[0] + Vector3.UP * 0.4, 0.2) < 0, "%s: a crate has room at %s" % [id, c[0]])
		for f: Vector3 in w.fires:
			assert_true(inside.call(f + Vector3.UP * 0.75, 0.6) < 0, "%s: a fire has room at %s" % [id, f])
		assert_true(w.crates.size() >= 8 and w.coats.size() >= 4 and not w.fires.is_empty(), "places")


## A bullet puts a lamp of a street out, like every other lamp (KvLamps).
func test_lamps_of_the_island_can_be_shot() -> void:
	var was := KvGroundPlan.wanted
	KvGroundPlan.wanted = true
	var plan := KvLanePlan.make(true)
	KvGroundPlan.wanted = was
	if not plan.wide:
		assert_true(false, "no plan of the big island")
		return
	var list := KvLamps.table(plan)
	var own := list.filter(func(l: Dictionary) -> bool: return l.n >= KvTownLamps.FROM)
	assert_eq(own.size(), KvTowns.all().reduce(func(n: int, t: Dictionary) -> int: return n + KvTownLamps.each(t.kind).size(), 0), "lamps of all streets")
	for l: Dictionary in [own[1], own[own.size() - 1], own[45]]:
		assert_eq(KvLampGlass.lamp(plan, l.n).id, l.id, "found by its number")
	for l: Dictionary in list:
		assert_eq(KvLampGlass.lamp(plan, l.n).n, l.n, "every number")
	var l: Dictionary = own[21]
	assert_eq(l.kind, "lantern", "a lantern")
	var hit := KvLampGlass.hit(plan, l.at + Vector3(0.3, -0.1, 5), l.at + Vector3(-0.3, 0.1, -5))
	assert_true(hit.has(l.n), "a bullet meets it")
	var look := KvTownsLook.new()
	add_child(look)
	look._dark(l.id)
	assert_eq(look.streets[1].alive[1], 0.0, "it is dark there")
	assert_eq(look.streets[0].alive[1], 1.0, "and nowhere else")
	look.queue_free()
	await get_tree().process_frame


## Under the godown's high lamps and with one's back to them people were black: the lamps reach the floor, and the walls give light back.
func test_people_are_not_black_in_the_houses() -> void:
	var was := KvGroundPlan.wanted
	KvGroundPlan.wanted = true
	var of := KvTownLamps.table()
	var t: Dictionary = KvTowns.all().filter(func(q: Dictionary) -> bool: return q.kind == 1)[0]
	KvGroundPlan.wanted = was
	for p: Vector3 in [Vector3(16, 1.6, 3.5), Vector3(20, 1.6, 12), Vector3(34.5, 3.4, 18), Vector3(34.5, 6.0, 14.6), Vector3(22, 6.0, 9), Vector3(6, 1.6, 20)]:
		assert_true(KvLamps.in_houses(of, t.at * p).length() > 0.2, "light from the walls at %s: %.2f" % [p, KvLamps.in_houses(of, t.at * p).length()])
	assert_true(KvLamps.in_houses(of, t.at * Vector3(16, 1.6, 90)).length() < 0.01, "none on the open land")
	for l: Dictionary in of:
		l.out = true
	assert_eq(KvLamps.in_houses(of, t.at * Vector3(20, 1.6, 12)), Vector3.ZERO, "shot out: dark")
	var big := KvTownLamps.each(1).filter(func(l: Array) -> bool: return l[3] > 3.0)
	assert_true(big.size() >= 4, "the godown's big lamps")
	for l: Array in big:
		assert_true(KvStreet.reach(l[3]) > l[1] + 3.0, "%.1f m high, it lights people on the floor round it" % l[1])


## In a doorway, in the thickness of the wall, one sees the room and the ground outside.
func test_in_a_doorway_nothing_is_missing() -> void:
	var s := KvStreet.new(false)
	add_child(s)
	var n: int = s._names.find("street:ground/0")
	for k in 12:
		var p := Vector3(0.03 + k * 0.06, 1.68, -6.55)
		var now := s.seen(p).map(func(q: int) -> int: return q)
		assert_true(now.has(n), "the yard's ground from %s" % p)
		assert_true(now.any(func(i: int) -> bool: return str(s._names[i]).begins_with("merchants:hall")), "the hall from %s" % p)
	s.queue_free()


## Six surfaces nobody stands close to have half the dots, and quality Low has a shader of its own.
func test_the_smaller_surfaces_and_the_low_shader() -> void:
	var both: Array = KvStreet.NEAR_ONES + KvStreet.WIDE_ONES
	both.sort()
	var all: Array = KvStreet.LAYERS.duplicate()
	all.sort()
	assert_eq(both, all, "each surface is in one of the two stacks")
	for i in KvStreet.LAYERS.size():                          # as wide_one() and place_of() in the shader count them
		var wide := i < 2 or i > 7
		var list: Array = KvStreet.WIDE_ONES if wide else KvStreet.NEAR_ONES
		assert_eq(list[i if i < 2 else i - 6 if wide else i - 2], KvStreet.LAYERS[i])
	for n: String in KvStreet.WIDE_ONES:
		assert_eq((load(KvStreet.DIR + "pictures/" + n + "_colour.webp") as Texture2D).get_width(), 512, n)
	var s := KvStreet.new()
	for tier: int in [0, 1, 2, 0]:
		s.look_from(Vector3(8, 1.7, 4), tier)
		for m: ShaderMaterial in s.looks + [s.fading]:
			assert_eq(m.shader.resource_path.contains("_low"), tier == 0, "Low has the cheap one, the others the full one")
			assert_eq(m.shader.resource_path.contains("_fades"), m == s.fading)
			assert_true(m.get_shader_parameter("light_tex") != null and m.get_shader_parameter("form_wide") != null, "it keeps its pictures")
	s.free()


## A crate in the middle of a room left its halves joined only round the whole house: robots ran 90 m to a place 3 m away (K-60).
func test_robots_need_no_way_round_the_house() -> void:
	for q: Array in [["merchant", Vector3(10.3, 0, -5.5), Vector3(12.1, 0, -6.9)], ["tram_shed", Vector3(18, 0, -19), Vector3(24, 0, -19)], ["tram_shed", Vector3(24, 0, -19), Vector3(27, 0, -21)]]:
		var w := KvStreet.ways(q[0])
		var n := AStar3D.new()
		for i in w.points.size():
			n.add_point(i, w.points[i][0])
		for l: Array in w.links:
			if l[2] in ["walk", "door", "stair"]:
				n.connect_points(l[0], l[1], not l[3])
		var path := n.get_point_path(n.get_closest_point(q[1]), n.get_closest_point(q[2]))
		var far := 0.0
		for i in range(1, path.size()):
			far += path[i].distance_to(path[i - 1])
		assert_true(path.size() > 1 and far < q[1].distance_to(q[2]) * 2.0 + 3.0, "%s: %.1f m for %.1f m" % [q[0], far, q[1].distance_to(q[2])])
