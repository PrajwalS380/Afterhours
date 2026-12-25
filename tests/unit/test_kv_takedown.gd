extends "res://tests/test_case.gd"
## Who felled whom, and the trunk that stays (chapter 67, S-33).


func _e(who: String, by: String, out: bool, mine := false) -> Dictionary:
	return {"who": who, "by": by, "with": "kestrel", "head": false, "out": out, "mine": mine, "ours": false, "face": "sohan", "face_by": "gopi" if by != "" else "", "name": who, "name_by": by, "look": ""}


func test_down_first_and_gone_later_is_one_line() -> void:
	var t := KvTakedown.new()
	t.add(_e("p1", "p2", false))
	t.add(_e("p1", "p2", true))
	assert_eq(t.rows.size(), 1)
	assert_true(t.rows[0].out)
	assert_eq(t.mine, 0)
	t.free()


func test_yours_stays_when_many_fall_at_once() -> void:
	var t := KvTakedown.new()
	t.add(_e("p1", "me", true, true))
	for i in 7:
		t.add(_e("p%d" % (i + 2), "", true))
	assert_eq(t.rows.size(), KvTakedown.MOST)
	assert_true(t.rows.any(func(r: Dictionary) -> bool: return r.mine), "yours isn't pushed out")
	assert_eq(t.mine, 1)
	assert_eq(t.big.who, "p1")
	t._process(KvTakedown.BIG_S + 0.1)
	assert_true(t.big.is_empty(), "the large one is short")
	t._process(KvTakedown.STAYS)
	assert_true(t.rows.is_empty())
	t.free()


## Bled out long after the strip had gone: it comes once more, and counts once.
func test_late_and_counted_once() -> void:
	var t := KvTakedown.new()
	t.add(_e("p1", "me", false, true))
	assert_eq(t.mine, 0, "down isn't out")
	t._process(KvTakedown.STAYS + 1.0)
	t.add(_e("p1", "me", true, true))
	assert_eq(t.rows.size(), 1)
	assert_eq(t.mine, 1)
	t.free()


func test_every_face_and_every_hand_has_a_picture() -> void:
	for who: String in KvSurvivor.BODIES + KvBody.PLAYERS:
		if who != "arjun":
			assert_true(KvTakedown.face("face_" + who) != null, "a face for " + who)
	for kind: String in KvArms.KINDS:
		assert_true(KvTakedown.face(kind) != null, "an outline for " + kind)


func test_who_did_it_is_remembered() -> void:
	var r := KvSurvive.new()
	r.add("a")
	r.add("b")
	r.hurt("a", 40.0, "b", "rifle", true)
	assert_eq(r.people.a.by, "", "still standing")
	r.hurt("a", 80.0, "b", "rifle", true)
	assert_eq([r.people.a.by, r.people.a.with, r.people.a.head], ["b", "rifle", true])
	r.hurt("b", 500.0, "", "cold")
	assert_eq([r.people.b.by, r.people.b.with], ["", "cold"])


## The tin trunk is cut where its lid begins, and nothing of it is lost.
func test_the_lid_and_the_body_are_the_whole_trunk() -> void:
	var two := KvTrunks.halves()
	var body: AABB = two[0].get_aabb()
	var lid: AABB = two[1].get_aabb()
	assert_near(body.end.y, KvTrunks.CUT, 0.002)
	assert_near(lid.position.y, 0.0, 0.002)
	assert_near(KvTrunks.CUT + lid.end.y, KvTrunks.SIZE.y, 0.01)


## Somebody falls: a moment later their trunk stands there with exactly what they had, and they are gone.
func test_the_trunk_holds_what_they_had() -> void:
	KvSurviveNight.level = 3
	KvSurviveNight.opening_wanted = false
	var n := KvSurviveNight.new()
	n.seed_ = 5
	add_child(n)
	for i in 40:
		await get_tree().physics_frame
	var o: KvSurvivor = n.others.values()[0]
	o.wear = "wool"
	n._take_in_hand(o.id, "kestrel", 17, 23, KvGun.LONG_MAG)
	n.rules.hurt(o.id, 500.0, "me", "revolver", true)
	assert_eq(n.walker.screen.takedown.rows.size(), 1, "one strip, though they went down and out at once")
	assert_eq(n.walker.screen.takedown.mine, 1)
	assert_eq(n.trunks.all.size(), 0, "not in the same moment")
	for i in 80:
		await get_tree().physics_frame
	assert_eq(n.trunks.all.size(), 1)
	var d: Dictionary = n.trunks.all[0]
	assert_eq([d.coat, d.arm, d.rounds, d.spare, d.x], ["wool", "kestrel", 17, 23, KvGun.LONG_MAG])
	assert_false(o.look.visible, "only the trunk is there")
	assert_true(d.at.distance_to(o.at()) < 2.3)
	var before := [n.clothes.hang.size(), n.arms.lies.size()]
	n.trunks.open(d, "me")
	assert_eq([n.clothes.hang.size(), n.arms.lies.size()], [before[0] + 1, before[1] + 1], "the things themselves")
	var gun: Dictionary = n.arms.lies[-1]
	assert_eq([gun.kind, gun.rounds, gun.spare, gun.x], ["kestrel", 17, 23, KvGun.LONG_MAG])
	n.trunks.open(d, "me")
	assert_eq(n.arms.lies.size(), before[1] + 1, "never twice")
	assert_true(n.trunks.bandage(d))
	assert_false(n.trunks.bandage(d), "one bandage, once")
	KvSurviveNight.opening_wanted = true
	n.queue_free()
	await get_tree().process_frame


## Two who fall on the same spot: their trunks stand beside each other.
func test_two_trunks_keep_apart() -> void:
	var floor_ := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(20, 1, 20)
	c.position.y = -0.5
	floor_.add_child(c)
	add_child(floor_)
	var t := KvTrunks.new()
	add_child(t)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for i in 6:
		t.put(t.spot(Vector3(0, 0.4, 0), [Vector3(1.0, 0, 0)]), 0.0)
	for i in 6:
		assert_near(t.all[i].at.y, 0.0, 0.01)
		for j in i:
			assert_true(t.all[i].at.distance_to(t.all[j].at) >= KvTrunks.APART - 0.01)
	t.queue_free()
	floor_.queue_free()
