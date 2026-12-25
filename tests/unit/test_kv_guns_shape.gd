extends "res://tests/test_case.gd"
## The 14 guns of K-48 (chapter 65): what a player can see of them, and that the rules' numbers still fit.

const HOLDS := {"revolver": 6, "vesper": 15, "bagula": 30, "khatmal": 32, "kestrel": 30, "shikra": 30, "rifle": 5, "longshot": 10, "longeye": 5, "shotgun": 2, "breaker": 6, "winch": 60, "bow": 1, "lamplighter": 1}
const LIMIT := {"near": 12000, "middle": 6000, "far": 1200}


func test_every_gun_has_its_three_levels_and_stays_in_them() -> void:
	assert_eq(KvGunShape.IS.size(), 14)
	for k: String in KvGunShape.IS:
		var n: String = KvGunShape.IS[k]
		for l: String in LIMIT:
			var m := load("res://game/kv/machines/shapes/%s_%s.res" % [n, l]) as ArrayMesh
			var tris := 0
			for i in m.get_surface_count():
				tris += m.surface_get_array_index_len(i) / 3
			assert_between(tris, LIMIT[l] / 4, LIMIT[l], "%s %s" % [n, l])
			assert_eq(m.get_surface_count(), 1, "%s %s is one drawing" % [n, l])


func test_the_old_ones_fit_the_rules_as_they_are() -> void:
	for k: String in ["revolver", "bagula", "rifle", "longeye", "shotgun"]:
		var n := KvGunShape.numbers(k)
		var rule: Dictionary = KvGuns.KINDS[k]
		assert_true((n.muzzle as Vector3).distance_to(rule.muzzle) < 0.002, "%s muzzle %s" % [k, n.muzzle])
		assert_near(n.sight, rule.sight, 0.006, k + " line of sight")


func test_you_see_what_is_in_it() -> void:
	for k: String in HOLDS:
		var g := KvGunShape.make(k, "far")
		assert_eq(g.shape.capacity(), HOLDS[k], k)
		for left: int in [HOLDS[k], 1, 0]:
			g.load_with(left, left > 0)
			var seen := 0
			for i in range(1, HOLDS[k] + 1):
				seen += 1 if g.shape.skeleton.get_bone_pose_scale(g.shape.parts["round_%d" % i]).x > 0.5 else 0
			assert_eq(seen, left, "%s with %d" % [k, left])
		g.free()


func test_you_look_along_the_barrel() -> void:
	for k: String in KvGunShape.IS:
		var g := KvGunShape.make(k, "far")
		var line := g.place("sight_front") - g.place("sight_back")
		assert_true(line.y > 0.05, k)
		assert_true(absf(line.x) < 0.0005 and absf(line.z) < line.y * 0.03, "%s looks along %s" % [k, line])
		g.free()


func test_a_shot_moves_what_it_moves_in_truth() -> void:
	var moves := {"revolver": ["hammer"], "vesper": ["slide", "barrel"], "bagula": ["slide"], "khatmal": ["slide"], "kestrel": ["slide"], "shikra": ["slide"], "rifle": ["bolt", "bolt_turn"], "longeye": ["bolt", "bolt_turn"],
		"longshot": ["slide"], "breaker": ["pump", "slide"], "winch": ["slide"]}
	for k: String in moves:
		var g := KvGunShape.make(k, "far")
		var most := {}
		for i in 41:
			g.move_parts(0.0, 0.0, 1.0 - i / 40.0, 0.0)
			for p: String in moves[k]:
				most[p] = maxf(most.get(p, 0.0), g.shape.share[p])
		for p: String in moves[k]:
			assert_true(most[p] > 0.9, "%s: %s goes %.2f" % [k, p, most[p]])
			assert_near(g.shape.share[p], 0.0, 0.001, "%s: %s is home again" % [k, p])
		g.free()


func test_loading_opens_it_and_shuts_it() -> void:
	for k: String in KvGunShape.IS:
		if k in ["bow", "breaker"]:                               # an arrow is laid on; shells go in from below
			continue
		var g := KvGunShape.make(k, "far")
		g.move_parts(1.0, 0.0, 0.0, 0.0)
		var open: Array = g.shape.share.keys().filter(func(p: String) -> bool: return g.shape.share[p] > 0.6)
		assert_true(open.any(func(p: String) -> bool: return p in ["crane", "magazine", "bolt", "barrels"]), "%s opens %s" % [k, open])
		g.move_parts(0.0, 0.0, 0.0, 0.0)
		for p: String in g.shape.share:
			assert_near(g.shape.share[p], 0.0, 0.001, "%s: %s" % [k, p])
		g.free()


func test_a_found_magazine_is_seen() -> void:
	for k: String in ["vesper", "bagula", "khatmal", "kestrel", "shikra", "longshot", "winch"]:
		var g := KvGunShape.make(k, "far")
		for which: String in ["", "long", "quick"]:
			g.magazine(which)
			for p: String in ["long", "quick"]:
				var there: bool = g.shape.skeleton.get_bone_pose_scale(g.shape.parts["magazine_%s_off" % p]).x > 0.5
				assert_eq(there, p == which, "%s %s" % [k, which])
		g.free()


func test_the_bow_bends_and_its_wire_does_not_get_longer() -> void:
	var g := KvGunShape.make("bow", "far")
	var before := 0.0
	for i in 11:
		var hand := g.draw(i / 10.0)
		assert_true(-hand.y >= before - 0.0001, "the hand goes back")
		before = -hand.y
		for nm: String in ["up", "low"]:
			var stretched: float = g.shape.skeleton.get_bone_pose_scale(g.shape.parts["wire_" + nm]).y
			assert_between(stretched, 0.97, 1.03, "wire at %d" % i)
		var arrow := g.shape.skeleton.get_bone_pose_position(g.shape.parts.arrow).z
		assert_near(arrow, -hand.y, 0.002, "the arrow lies on the wire")
	assert_between(before, 0.50, 0.75, "drawn to the cheek")
	g.free()


## KvGuns gives these shapes out, and what the rules say about a gun is where one sees it.
func test_the_rules_and_the_shapes_agree() -> void:
	for k: String in KvGuns.KINDS:
		var r: Dictionary = KvGuns.KINDS[k]
		var n := KvGunShape.numbers(k)
		assert_true((n.muzzle as Vector3).distance_to(r.muzzle) < 0.003, "%s: shoots from %s, its mouth is at %s" % [k, r.muzzle, n.muzzle])
		assert_near(n.sight, r.sight, 0.001, "%s: over the sights" % k)
		assert_near(KvArms.LONG[k], n.muzzle.y, 0.013, k)
		assert_near(KvArms.BACK[k], n.long - n.muzzle.y, 0.013, k)
		var g := KvGuns.make(k, 3)
		assert_true(g is KvGunShape, k)
		if r.has("more"):
			for p: String in ["long", "quick"]:
				assert_true((g as KvGunShape).shape.skeleton.get_bone_pose_scale((g as KvGunShape).shape.parts["magazine_%s_off" % p]).x > 0.5, "%s %s: both at once" % [k, p])
		g.free()


func test_the_magazine_goes_where_the_hand_goes() -> void:
	for k: String in KvGuns.KINDS:
		var g := KvGuns.make(k) as KvGunShape
		assert_eq(g.has_node("Magazine"), KvGuns.KINDS[k].has("magazine"), k)
		if g.has_node("Magazine"):
			var m: MeshInstance3D = g.get_node("Magazine")
			var box := m.mesh.get_aabb()
			assert_between(box.size.length(), 0.05, 0.30, "%s: %s" % [k, box])
			var b: int = g.shape.parts.magazine
			var home := g.shape.skeleton.get_bone_pose_position(b)
			m.position = Vector3(-0.10, 0.05, -0.20)
			assert_true((KvGunShape.TURN * (g.shape.skeleton.get_bone_pose_position(b) - home)).distance_to(m.position) < 0.0001, k)
		g.free()


func test_one_sees_how_many_are_left() -> void:
	for k: String in ["kestrel", "breaker", "shotgun"]:
		var g := KvGuns.make(k) as KvGunShape
		var seen := func() -> int:
			var n := 0
			for i in range(1, g.shape.capacity() + 1):
				n += int(g.shape.skeleton.get_bone_pose_scale(g.shape.parts["round_%d" % i]).x > 0.5)
			return n
		g.shows(1, 4)
		assert_eq(seen.call(), 4 if k == "breaker" else 1, k)
		g.shows(99, 99)
		assert_eq(seen.call(), g.shape.capacity(), k)
		g.free()
