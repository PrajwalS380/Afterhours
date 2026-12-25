extends "res://tests/test_case.gd"
## Embers, levels and the numbers of My Story (D-1849, D-1850).

const F := "user://test_kv_story.cfg"
const NOW := float(KvEmbers.TIDE_0 + 100)


func _new() -> KvStory:
	DirAccess.remove_absolute(F)
	return KvStory.kept(F, NOW)


func _good(level := 1, more := {}) -> Dictionary:
	var d := {"level": level, "people": 12, "before": 6, "lasted": 0.95, "up": true, "won": false, "beaten": 1}
	d.merge(more, true)
	return d


func test_one_good_night_is_not_enough_two_are() -> void:
	var s := _new()
	s.night(_good())
	assert_eq(s.level, 1, "one night survived: still level 1")
	assert_true(s.last.got >= 75 and s.last.got < 150, "a good night is worth %d" % s.last.got)
	s.night(_good())
	assert_eq(s.level, 2)
	assert_true(s.last.rose and s.ring <= int(KvEmbers.CARRY) and not s.in_once)


func test_a_full_ring_waits_for_a_survived_night() -> void:
	var s := _new()
	for i in 9:
		s.night(_good(1, {"up": false, "lasted": 0.7}))
	assert_eq(s.level, 1)
	assert_eq(s.ring, KvEmbers.needs(1))
	assert_true(s.last.waits)
	s.night(_good())
	assert_eq(s.level, 2)


func test_going_out_early_costs_from_level_six_but_never_a_level() -> void:
	var early := {"up": false, "before": 0, "lasted": 0.04, "beaten": 0, "people": 50}
	assert_true(KvEmbers.night(_good(1, early)).all >= 0)
	assert_true(KvEmbers.night(_good(6, early)).all < 0)
	var s := _new()
	s.level = 6
	s.ring = 5
	s.night(_good(6, early))
	assert_eq(s.ring, 0)
	assert_eq(s.level, 6)
	assert_eq(s.tide_embers, 0)


func test_an_easier_night_counts_half_and_opens_nothing() -> void:
	var s := _new()
	s.level = 10
	s.night(_good(1))
	assert_eq(s.last.got, KvEmbers.night(_good(1)).all / 2)
	assert_false(s.in_once)


func test_the_clock_of_the_season() -> void:
	assert_eq(KvEmbers.clock(0).hour, 0)
	assert_eq(KvEmbers.clock(KvEmbers.HOUR).hour, 1)
	assert_eq(KvEmbers.clock(KvEmbers.from_hour(12)).hour, 12)
	assert_false(KvEmbers.clock(KvEmbers.from_hour(12)).top)
	assert_true(KvEmbers.clock(KvEmbers.TOP).top)
	for e in range(0, 12000, 37):
		assert_between(KvEmbers.clock(e).next, 0.0, 1.0)
	assert_eq(KvEmbers.tide(NOW), 1)
	assert_eq(KvEmbers.tide(NOW + KvEmbers.TIDE_S), 2)
	assert_eq(KvEmbers.tide(0), 1, "a clock from 1970")
	assert_between(KvEmbers.tide_left_days(NOW), 1, 84)


func test_a_new_season_remembers_the_best_hour() -> void:
	var s := _new()
	s.tide_embers = 1000
	s.tide_best = 3
	s.save()
	var later := KvStory.kept(F, NOW + KvEmbers.TIDE_S)
	assert_eq(later.tide_embers, 500)
	assert_eq(later.past["1"], 3)
	later.save()
	var back := KvStory.kept(F, NOW)           # somebody set the phone's clock back
	assert_eq(back.tide, 2)
	assert_eq(back.tide_embers, 500)


func test_it_is_kept_and_nonsense_counts_as_nothing() -> void:
	var s := _new()
	s.night(_good(1, {"beaten": 3, "shots": 10, "shots_hit": 4, "arms": {"stick": 2, "fists": 1}, "won": true}))
	s.save()
	var t := KvStory.kept(F, NOW)
	assert_eq(t.n.beaten, 3)
	assert_eq(t.n.won, 1)
	assert_eq(t.best_arm(), "stick")
	assert_near(t.aim_share(), 0.4, 0.001)
	assert_eq(t.today.size(), 1)
	var c := ConfigFile.new()
	c.set_value("night", "level", "seven")
	c.set_value("embers", "ring", -50)
	c.set_value("embers", "past", [1])
	c.set_value("story", "arms", {"stick": "many", "gun": -4})
	c.set_value("story", "today", {"a": 1})
	c.set_value("story", "beaten", INF)
	c.save(F)
	t = KvStory.kept(F, NOW)
	assert_eq([t.level, t.ring, t.n.beaten, t.arms.size(), t.today.size()], [1, 0, 0, 0, 0])


func test_deeds_belong_to_whoever_did_it() -> void:
	var d := KvDeeds.new()
	var blow := {"hurt": 12.0, "how": "fist"}
	d.went_down(10.0, "p1")                    # alone: the fall is heard first
	d.hit(10.0, "p1", "me", blow, "stick")
	d.hit(20.0, "p2", "me", blow, "stick")     # shared: the blow may be heard first
	d.went_down(20.2, "p2")
	d.hit(30.0, "p3", "me", blow, "")          # another one finished it
	d.went_down(31.5, "p3")
	d.hit(31.5, "p3", "p9", blow, "")
	d.hit(40.0, "p4", "me", blow, "")          # the cold took them, long after
	d.went_down(80.0, "p4")
	d.hit(50.0, "me", "p1", blow, "")
	d.hit(51.0, "s/2", "me", blow, "")
	assert_eq(d.downs, 2)
	assert_eq(d.beaten(), 2)
	d.up_again("p2")
	assert_eq(d.beaten(), 1)
	d.went_out(60.0, "p1")
	assert_eq(d.arms(), {"stick": 1})
	assert_eq(d.hits, 4)


func test_a_night_is_counted_from_the_rules() -> void:
	var r := KvSurvive.new()
	r.begin(1, 3, [])
	for id: String in ["me", "a", "b", "c"]:
		r.add(id)
	r.t = 100.0
	r.hurt("a", 500.0)
	r.t = 200.0
	r._out(r.people.a)
	r.t = 240.0
	r._out(r.people.me)
	r.t = 300.0
	r._out(r.people.b)
	var n := KvDeeds.new().night(r, false)
	assert_eq(n.before, 1)
	assert_eq(KvStory.place(n), 3)
	assert_near(n.lasted, 240.0 / r.long, 0.001)
