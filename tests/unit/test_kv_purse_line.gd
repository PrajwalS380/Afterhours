extends "res://tests/test_case.gd"
## S-24 (LB-1): the phone shows and asks. A pretend server that can be cut off before or after it has heard something.

const F := "user://test_purse_base.cfg"
const S := "user://test_purse_line.cfg"
const NOW := 1798300000.0

var heard: Array = []                    ## what reached the server
var done := {}                           ## phone → how far
var answers := {}
var has := {}                            ## the true purse
var used_up := {}                        ## names of purses taken over
var cut := ""                            ## "before": nothing arrives; "after": it arrives, the answer doesn't
var lies: Array = []                     ## behind the ten hatches: nobody is told
var young := false
var open_ := true                        ## may a tester's purse be taken over?


func _fresh() -> void:
	for f: String in [F, F + ".new", S, S + ".new"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	heard = []
	done = {}
	answers = {}
	has = {}
	used_up = {}
	cut = ""
	open_ = true
	young = false


func _server(what: String, q: Dictionary) -> Dictionary:
	if cut == "before":
		return {"ok": false, "code": 0}
	q = JSON.parse_string(JSON.stringify(q))      # as over a real line: whole numbers come as floats
	heard.append([what, q])
	var more := {}
	match what:
		"kv_purse_get":
			if has.is_empty():
				return {"ok": true, "data": {"joined": false, "take_over": open_}}
		"kv_purse_take":
			if has.is_empty():
				has = {"kauri": 0.0, "moti": 0.0, "mohar": 0.0, "owned": [], "fresh": [], "gifts": [], "on": {}, "stones": [], "opened": {}, "tasks": [{"id": "nights", "got": 1, "need": 10, "done": false}]}
				lies = (KvWreck.of("tin_circus").with + [KvWreck.of("tin_circus").top]) as Array
				lies.reverse()
				var p: Dictionary = q.get("purse", {})
				if p and not used_up.has(p.id):
					used_up[p.id] = 1
					for k: String in ["kauri", "moti", "mohar", "owned", "fresh", "gifts", "on", "stones"]:
						has[k] = p[k]
		"kv_purse_tell":
			more.answers = {}
			for o: Dictionary in q.orders:
				if int(o.nr) > int(done.get(q.phone, 0)):
					done[q.phone] = int(o.nr)
					answers["%s %d" % [q.phone, int(o.nr)]] = _do(o)
				more.answers[str(int(o.nr))] = answers["%s %d" % [q.phone, int(o.nr)]]
			if q.say.has("on"):
				has.on = q.say.on
			has.fresh = has.fresh.filter(func(id: String) -> bool: return not id in q.say.get("seen", []))
			has.gifts = has.gifts.filter(func(id: String) -> bool: return not id in q.say.get("landed", []))
	if cut == "after":
		return {"ok": false, "code": 0}
	more.merge(has.duplicate(true))
	more.wreck = {"mode": "drawn", "id": "tin_circus", "price": 149.0, "days_left": 9.0, "holds": lies.map(func(x: String) -> String: return x if x in has.owned else "")}
	more.now = NOW
	more.merge({"joined": true, "nr": float(done.get(q.phone, 0))})
	return {"ok": true, "data": more}


func _do(o: Dictionary) -> Dictionary:
	match o.do:
		"night":
			has.kauri += 100.0
			return {"ok": true, "kauri": 100.0, "moti": 3.0}
		"chest":
			if has.kauri < 600.0:
				return {"ok": false, "why": "short"}
			has.kauri -= 600.0
			var id := "kestrel/lorry" if not "kestrel/lorry" in has.owned else "kestrel/dusk"
			for k: String in ["owned", "fresh", "gifts"]:
				has[k].append(id)
			return {"ok": true, "got": id}
		"wake":
			has.woken = {o.id: o.power}
			return {"ok": true}
		"wreck":
			if young:
				return {"ok": false, "why": "age"}
			var want := lies.filter(func(x: String) -> bool: return not x in has.owned and (int(o.hatch) < 0 or lies[int(o.hatch)] == x))
			if want.is_empty() or has.mohar < 149.0 * want.size():
				return {"ok": false, "why": "short"}
			has.mohar -= 149.0 * want.size()
			has.owned.append_array(want)
			return {"ok": true, "got": want}
	return {"ok": false}


func _phone() -> KvPurse:
	var p := KvPurse.kept(F)
	var l := KvPurseLine.on(p, S)
	l.ask = _server
	l.sign_in = func() -> bool: return true
	return p


func _story() -> KvStory:
	var s := KvStory.new()
	for k: String in KvStory.COUNTS:
		s.n[k] = 0
	return s


func test_the_servers_numbers_are_the_games_numbers() -> void:
	assert_eq(FileAccess.get_file_as_string("res://server/src/kv/facts.ts"), load("res://server/tools/kv_facts.gd").text(),
		"run: godot --headless --path . --script server/tools/kv_facts.gd")


func test_without_a_server_nothing_is_different() -> void:
	assert_eq(BackendService.base_url, "")
	assert_false(KvPurseLine.wanted())
	assert_true(KvPurse.kept().line == null)


func test_what_was_here_is_handed_over_once() -> void:
	_fresh()
	var p := KvPurse.kept(F)
	p.kauri = 700
	p.give("kestrel", "fern")
	assert_true(p.save())
	p = _phone()
	assert_true(await p.line.sync())
	assert_eq([p.kauri, p.owned.keys()], [700, ["kestrel/fern"]])
	assert_eq(used_up.size(), 1)
	p.line.free()
	DirAccess.remove_absolute(S)              # what the line wrote is lost; the old file knows its name
	has.kauri = 5.0
	p = _phone()
	assert_true(await p.line.sync())
	assert_eq(p.kauri, 5, "the server's word")
	assert_eq(heard.filter(func(h: Array) -> bool: return h[0] == "kv_purse_take").size(), 1)
	has = {}                                 # another account
	p.line.free()
	DirAccess.remove_absolute(S)
	p = _phone()
	assert_true(await p.line.sync())
	assert_eq([p.kauri, p.owned.size(), used_up.size()], [0, 0, 1], "used up")
	p.line.free()


func test_a_server_that_takes_nothing_over_begins_from_nothing() -> void:
	_fresh()
	var p := KvPurse.kept(F)
	p.kauri = 700
	p.save()
	open_ = false
	p = _phone()
	assert_true(await p.line.sync())
	assert_eq(p.kauri, 0)
	assert_false((heard[1][1] as Dictionary).has("purse"), "it isn't even sent")
	p.line.free()
	assert_eq(KvPurse.kept(F).kauri, 700, "and the old file is as it was")


func test_nights_without_a_line_wait_and_are_paid_once() -> void:
	_fresh()
	var p := _phone()
	cut = "before"
	var s := _story()
	s.last = {"kauri": 0, "moti": 0}
	var r := p.night("x", {"level": 1, "seconds": 480, "lasted": 1.0, "beaten": 4}, s, NOW)
	assert_eq([r.kauri, r.waits], [264, true], "what it should bring is shown at once")
	p.night("y", {"level": 1, "seconds": 10, "lasted": 0.0}, s, NOW)
	assert_eq(p.kauri, 0, "but it isn't yours yet")
	assert_false(await p.line.sync())
	assert_true(p.line.lost)
	p.line.free()                            # the app is closed and opened
	p = _phone()
	assert_eq(p.line.waits.size(), 2)
	cut = "after"                            # all arrives, no answer comes back
	for i in 4:
		assert_false(await p.line.sync())
	p.line.free()
	p = _phone()
	cut = ""
	assert_true(await p.line.sync())
	assert_eq([p.kauri, p.line.waits.size(), p.line.lost], [200, 0, false], "two nights, paid once each")
	s.last = {"kauri": 132, "moti": 0}
	p.night("z", {"level": 1, "seconds": 480}, s, NOW)
	assert_true(await p.line.sync())
	assert_eq([s.last.kauri, s.last.moti], [100, 3], "the home page shows the server's number then")
	p.line.free()


func test_nights_that_wait_are_not_handed_over_as_well() -> void:
	_fresh()
	var p := _phone()
	p.line.waits = [{"nr": 1, "do": "night", "night": {"beaten": 3, "up": true, "won": false, "seconds": 400, "arms": {"kestrel": 2}}}]
	p.day = KvPurseLine._today(NOW)
	p.day_nights = 3
	var h := p.line._hand_over()
	assert_eq(h.day_nights, 2)
	assert_eq([h.n.get("nights", 0), h.n.get("beaten", 0)], [0, 0], "never below nothing")
	p.line.free()


func test_what_you_wear_without_a_line_stays_and_is_told_later() -> void:
	_fresh()
	var p := KvPurse.kept(F)
	for k: String in ["lorry", "fern"]:
		p.give("kestrel", k)
	p.save()
	p = _phone()
	assert_true(await p.line.sync())
	cut = "before"
	assert_true(p.wear("kestrel", "lorry"))
	p.save()
	assert_false(await p.line.sync())
	p.line.free()
	p = _phone()
	assert_eq(p.on, {"kestrel": "lorry"})
	assert_eq(p.fresh.keys(), ["kestrel/fern"])
	cut = ""
	assert_true(await p.line.sync())
	assert_eq([p.on, has.on, has.fresh], [{"kestrel": "lorry"}, {"kestrel": "lorry"}, ["kestrel/fern"]])
	var n := heard.size()
	assert_true(await p.line.sync())
	assert_eq(heard.size(), n, "nothing to say: nothing is sent")
	p.line.free()


func test_a_chest_over_a_broken_line() -> void:
	_fresh()
	var p := KvPurse.kept(F)
	p.kauri = 1300
	p.save()
	p = _phone()
	assert_true(await p.line.sync())
	KvPurse._one = p
	KvStory.news = {}
	KvHomeFace._shown_once = true
	var h := KvFireside.new()
	add_child(h)
	h.face.size = Vector2(1600, 720)
	h.face.show_page("bazaar")
	h.face._in = 1.0
	cut = "after"
	h.face.choose("chest:open:bronze")
	h.face.choose("chest:open:bronze")
	h.face.choose("chest:open:silver")
	assert_eq(p.line.waits.size(), 1, "one after the other")
	assert_false(await p.line.sync())
	for i in 3:
		h.face.bazaar.step(0.1)
		h.face.queue_redraw()
		await get_tree().process_frame
	var ids := h.face._hits.map(func(q: Array) -> String: return q[1])
	assert_false("chest:open:bronze" in ids, "it waits, and can't be asked for again")
	assert_true(h.chest == null)
	assert_eq(has.kauri, 700.0, "the server has done it already")
	cut = ""
	assert_true(await p.line.sync())
	h.face.bazaar.step(0.1)
	assert_true(h.chest != null, "and here it stands")
	assert_eq([h.face.bazaar.got, p.kauri, p.owned.keys(), p.gifts], ["kestrel/lorry", 700, ["kestrel/lorry"], []])
	assert_true(await p.line.sync())
	assert_eq(has.gifts, [], "the server knows that it was seen")
	h.face.choose("chest:away")
	h.face.choose("chest:open:bronze")       # the app is closed before the answer: it waits at the shore
	cut = "after"
	await p.line.sync()
	h.free()
	p.line.free()
	cut = ""
	p = _phone()
	assert_true(await p.line.sync())
	assert_eq(p.gifts, ["kestrel/dusk"])
	KvPurse._one = null
	p.line.free()


func test_a_living_gun_wakes_when_the_server_says_so() -> void:
	_fresh()
	var p := KvPurse.kept(F)
	p.give("kestrel", "cloudburst")
	p.moti = 50
	p.save()
	p = _phone()
	assert_true(await p.line.sync())
	var id := "kestrel/cloudburst"
	p.line.state.offers = {id: ["nest", "crown", 7, "flame"]}
	assert_eq(KvWakings.offered(p, id), ["nest", "flame"], "the server says which show themselves; words it can't know are left out")
	assert_eq(KvWakings.wake(p, id, "voice", ""), "not")
	var power: String = KvWakings.offered(p, id)[0]
	assert_eq(KvWakings.wake(p, id, power, ""), "waits")
	assert_eq(KvWakings.wake(p, id, power, ""), "waits")
	assert_eq([p.line.waits.size(), KvWakings.woken(p, id).size()], [1, 0])
	assert_true(await p.line.sync())
	assert_eq(KvWakings.woken(p, id), [power])
	p.line.free()


func test_an_old_copy_of_the_files_does_not_count_from_the_beginning() -> void:
	_fresh()
	var p := _phone()
	done[p.line.phone] = 41
	has = {"kauri": 0.0, "owned": [], "fresh": [], "gifts": [], "on": {}}
	assert_true(await p.line.sync())
	assert_eq(p.line.want({"do": "night", "night": {}}), 42)
	p.line.free()


func test_broken_files_and_strange_answers() -> void:
	_fresh()
	var f := FileAccess.open(S, FileAccess.WRITE)
	f.store_string("[line]\nnr=\"x\"\nwaits=[1, {}, {\"nr\": 3, \"do\": \"night\"}]\nstate={\"joined\": true, \"owned\": 7, \"on\": [], \"tasks\": [4]}\nsay=5\n")
	f.close()
	var p := _phone()
	assert_eq([p.line.waits.size(), p.line.nr, p.owned.size()], [1, 3, 0])
	p.line.ask = func(_w: String, _q: Dictionary) -> Dictionary: return {"ok": true, "data": null}
	assert_false(await p.line.sync())
	p.line.ask = func(_w: String, _q: Dictionary) -> Dictionary: return {"ok": true, "data": {"joined": true, "answers": [], "gifts": 5}}
	assert_false(await p.line.sync(), "no answer to what waits: later again, without running in circles")
	p.line.free()


func test_the_wreck_over_a_broken_line() -> void:
	_fresh()
	var p := KvPurse.kept(F)
	p.mohar = 1490
	p.save()
	p = _phone()
	KvPurse._one = p
	assert_eq(KvWreck.mode(), "off", "no ship before the server has spoken")
	assert_true(await p.line.sync())
	assert_eq([KvWreck.mode(), KvWreck.tonight(0.0).id, KvWreck.days_left(NOW), KvWreck.days_left(NOW + 3 * 86400.0)], ["drawn", "tin_circus", 9, 6], "her month is the server's, whatever this phone's clock says")
	KvStory.news = {}
	KvHomeFace._shown_once = true
	var h := KvFireside.new()
	add_child(h)
	h.face.set_anchors_preset(Control.PRESET_TOP_LEFT)
	h.face.size = Vector2(1600, 720)
	h.face.show_page("wreck")
	h.face._in = 1.0
	assert_eq(KvWreck.holds("tin_circus", p), ["", "", "", "", "", "", "", "", "", ""], "nothing is known of a shut hatch")
	assert_false(JSON.stringify(p.line.state.wreck).contains("/"))
	assert_eq(KvWreck.open("tin_circus", 2, p, "x"), "", "this phone opens nothing by itself")
	cut = "after"
	h.face.choose("wreck:hatch:2")
	h.face.choose("wreck:open")
	h.face.choose("wreck:open")
	h.face.choose("wreck:all")
	h.face.choose("wreck:all")
	assert_eq(p.line.waits.size(), 1, "one after the other")
	assert_false(await p.line.sync())
	assert_false(await p.line.sync())
	for i in 3:
		h.face.wreck.step(0.1)
		h.face.queue_redraw()
		await get_tree().process_frame
	assert_false(h.face._hits.any(func(q: Array) -> bool: return q[1] in ["wreck:open", "wreck:all"]), "it waits")
	assert_eq([p.owned.size(), p.mohar], [0, 1490])
	cut = ""
	assert_true(await p.line.sync())
	h.face.wreck.step(0.1)
	assert_eq([h.face.wreck.got, p.mohar, KvWreck.is_open("tin_circus", 2, p)], [lies[2], 1341, true], "opened once, and here it is")
	h.face.choose("wreck:next")
	assert_false(KvWreck.may_all(h.face.wreck.id, p), "another ship can be looked at, not opened")
	while h.face.wreck.id != "tin_circus":
		h.face.choose("wreck:next")
	h.face.choose("wreck:all")
	h.face.choose("wreck:all")
	assert_true(await p.line.sync())
	h.face.wreck.step(0.1)
	assert_eq([p.owned.size(), p.mohar, KvWreck.shut("tin_circus", p)], [10, 0, []])
	h.free()
	KvPurse._one = null
	p.line.free()


func test_the_wreck_says_eighteen() -> void:
	_fresh()
	var p := KvPurse.kept(F)
	p.mohar = 500
	p.save()
	p = _phone()
	KvPurse._one = p
	young = true
	assert_true(await p.line.sync())
	KvStory.news = {}
	var h := KvFireside.new()
	add_child(h)
	h.face.show_page("wreck")
	h.face.choose("wreck:hatch:0")
	h.face.choose("wreck:open")
	assert_true(await p.line.sync())
	h.face.wreck.step(0.1)
	assert_eq([h.face.wreck._no, p.owned.size(), p.mohar], ["age", 0, 500])
	h.free()
	KvPurse._one = null
	p.line.free()


func test_orders_wait_in_order_though_the_game_is_closed_in_between() -> void:
	_fresh()
	var p := _phone()
	assert_true(await p.line.sync())
	cut = "before"
	var s := _story()
	s.last = {"kauri": 0, "moti": 0}
	p.night("a", {"level": 1, "seconds": 480, "lasted": 1.0, "beaten": 1}, s, NOW)
	assert_false(await p.line.sync())
	p.line.want({"do": "chest", "kind": "bronze"})
	p.line.free()                            # closed
	p = _phone()
	assert_false(await p.line.sync())
	p.night("b", {"level": 1, "seconds": 480, "lasted": 1.0, "beaten": 2}, s, NOW + 600.0)
	p.line.free()                            # and once more
	p = _phone()
	assert_eq(p.line.waits.map(func(o: Dictionary) -> Array: return [o.nr, o.do]), [[1, "night"], [2, "chest"], [3, "night"]])
	heard = []
	cut = ""
	assert_true(await p.line.sync())
	var came := []
	for h: Array in heard:
		if h[0] == "kv_purse_tell":
			came += h[1].orders.map(func(o: Dictionary) -> Array: return [int(o.nr), o.do, int(o.get("night", {}).get("beaten", 0))])
	assert_eq(came, [[1, "night", 1], [2, "chest", 0], [3, "night", 2]], "as it was played, each once")
	p.line.free()


func test_the_game_is_installed_anew() -> void:
	_fresh()
	var p := _phone()
	p.night("a", {"level": 1, "seconds": 480}, _story(), NOW)
	assert_true(await p.line.sync())
	var was := p.line.phone
	var had := p.kauri
	assert_true(had > 0)
	p.line.free()
	for f: String in [F, F + ".new", S, S + ".new"]:          # all of it is gone from the phone
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	p = _phone()
	assert_eq([p.kauri, p.line.nr], [0, 0])
	assert_true(p.line.phone != was, "another name, so its first order isn't an old one")
	heard = []
	assert_true(await p.line.sync())
	assert_eq(p.kauri, had, "the purse is there again")
	assert_false(heard.any(func(h: Array) -> bool: return h[0] == "kv_purse_take"), "and nothing is taken over a second time")
	p.night("b", {"level": 1, "seconds": 480}, _story(), NOW)
	assert_eq(p.line.waits[0].nr, 1)
	assert_true(await p.line.sync())
	assert_true(p.kauri > had, "order 1 of the new phone is done")
	p.line.free()


func test_alone_is_worth_less_and_a_shared_night_is_only_looked_at() -> void:
	_fresh()
	var p := _phone()
	assert_true(await p.line.sync())
	var s := _story()
	s.last = {"kauri": 0, "moti": 0}
	assert_eq(p.line.alone_worth(NOW, 6), 0.5)
	assert_eq([p.line.alone_worth(NOW, 1), p.line.alone_worth(NOW, 5)], [1.0, 1.0], "everybody plays the first levels alone")
	p.line.state.alone = 0.25
	s.level = 40
	assert_eq(p.night("w", {"level": 1, "seconds": 480, "lasted": 1.0, "beaten": 4}, s, NOW).kauri, 66, "level 40 gets no full pay for going back to level 1")
	p.line.waits.clear()
	p.day_nights = 0
	s.level = 6
	assert_eq(p.night("x", {"level": 6, "seconds": 480, "lasted": 1.0, "beaten": 4}, s, NOW).kauri, 66, "the server's own number")
	p.day_nights = KvPurse.FULL_NIGHTS
	assert_eq(p.line.alone_worth(NOW, 6), 0.0, "the thirteenth night of a day")
	assert_eq(p.line.alone_worth(NOW + 86400.0, 6), 0.25)
	assert_true(await p.line.sync())
	p.day = KvPurseLine._today(NOW)
	p.day_nights = 3
	var before := heard.filter(func(h: Array) -> bool: return h[0] == "kv_purse_tell").size()
	KvSurviveLink.counts = true
	assert_eq(KvPurseLine.share(6), 1.0)
	s.last = {"kauri": 0, "moti": 0}
	assert_eq(p.night("y", {"level": 1, "seconds": 480, "lasted": 1.0, "beaten": 4}, s, NOW).kauri, 132, "a server saw it: all of it")
	assert_false(KvSurviveLink.counts, "the next one begins anew")
	assert_eq(p.line.waits.size(), 0, "the phone has nothing to say about it")
	assert_true(await p.line.sync())
	assert_eq(s.last.kauri, 0, "the game server's word isn't here yet")
	has.last = {"at": NOW + 5, "kauri": 264, "moti": 3}
	p.line._hello = false
	assert_true(await p.line.sync())
	assert_eq([s.last.kauri, s.last.moti], [264, 3])
	assert_eq(heard.filter(func(h: Array) -> bool: return h[0] == "kv_purse_tell").size(), before)
	p.line.free()


func test_level_and_embers_are_the_servers() -> void:
	_fresh()
	var p := _phone()
	assert_true(await p.line.sync())
	has.story = {"level": 3, "ring": 40, "in_once": true, "tide": 1, "tide_embers": 410, "tide_best": 2, "past": {"0": 5}, "trail": ["vest", "woolcap"]}
	p.line._hello = false
	assert_true(await p.line.sync())
	var s := KvStory.new()
	s.level = 300                            # somebody wrote that into the file
	s.ring = 299
	s.tide_embers = 99999
	p.line.over(s)
	assert_eq([s.level, s.ring, s.in_once, s.tide_embers, s.tide_best, s.past, s.owned.keys()], [3, 40, true, 410, 2, {"0": 5}, ["vest", "woolcap"]])
	cut = "before"
	s.last = {}
	p.night("x", {"level": 3, "seconds": 480}, s, NOW)
	s.ring = 70
	p.line.over(s)
	assert_eq(s.ring, 70, "a night that the server hasn't heard of yet stays as the phone counted it")
	p.line.free()
