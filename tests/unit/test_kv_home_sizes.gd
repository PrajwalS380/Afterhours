extends "res://tests/test_case.gd"
## The home pages on phones of six sizes, in both languages (AD-2): nothing cut off, nothing under the notch, every button
## as large as a finger. `HomeRuler` measures; here stands what has to be looked at.

const OPEN := {}                          ## page → findings that are known: none any more


func _purse() -> void:
	var p := KvPurse.new()
	p.file = "user://test_sizes.cfg"
	p.kauri = 123450                         # a rich one: long numbers
	p.moti = 4321
	p.mohar = 9999
	for id: String in ["cloudburst", "lorry", "clockmaker"]:
		p.give("kestrel", id)
	for id: String in KvSet.SETS:
		p.give("set", id)
	KvPurse._one = p


func test_every_page_on_every_phone() -> void:
	var was := TranslationServer.get_locale()
	_purse()
	KvStory.news = {}
	KvHomeFace._shown_once = true
	var m := HomeRuler.new()
	add_child(m)
	m.open()
	var f := m.face
	var n := 0
	var story := KvStory.kept("user://test_sizes_story.cfg")
	story.night({"level": story.level, "people": 12, "before": 7, "lasted": 0.96, "up": true, "won": true, "beaten": 3, "downs": 3, "hits": 21, "blows": 40, "shots": 9, "shots_hit": 4, "heads": 1, "seconds": 470, "arms": {"bat": 2, "revolver": 1}})
	var after := story.last.duplicate(true)
	after.merge({"kauri": 240, "moti": 15}, true)
	for lang: String in ["en", "hi"]:
		TranslationServer.set_locale(lang)
		for phone: String in HomeRuler.PHONES:
			m.as_phone(phone)
			m.home.story.carry = "kestrel"
			for page: String in ["", "nights", "tide", "trail", "sky", "story", "bazaar", "wreck", "wakes", "room"]:
				f.show_page(page)
				await m.measure("home" if page == "" else page)
				n += 1
			f.show_page("")                          # nothing told to the server yet
			var line := KvPurseLine.new()
			line.lost = true
			line.waits.resize(12)
			m.home.purse.line = line
			await m.measure("home")
			m.home.purse.line = null
			line.free()
			f._news = after                          # just back from a night: what it brought is told
			for at: float in [3.0, 5.0]:
				f._tells = at
				await m.measure("home")
				n += 1
			f._tells = -1.0
			f._news = {}
			f.show_page("room")                      # from inside
			f.room.r.looking = false
			f.room.r._make_here("kv_deathmatch")
			await m.measure("room")
			f.room.r.leave()
			n += 2
			for slot: String in ["who", "set"] + KvWardrobe.SLOTS:
				f.show_page("trunk")
				f._slot = slot
				await m.measure("trunk " + slot)
				n += 1
			for kind: String in KvFrames.KINDS:
				f.show_page("frames")
				f._kind = kind
				await m.measure("frames " + kind)
				n += 1
			for gun: String in ["kestrel", "knife"]:
				f.show_page("bench")
				m.home.story.carry = gun
				await m.look()
				var shown := {}
				for k in f._roll_most + 1:        # the whole list, row by row
					f._roll = k
					await m.measure("bench " + gun)
					n += 1
					for q: Array in f._hits:
						shown[q[1]] = true
				for k: String in KvHomeFace.arms():
					assert_true(shown.has("carry:" + k), "%s can be reached on a %s phone" % [k, phone])
			f.show_page("")
	m.close()
	m.queue_free()
	TranslationServer.set_locale(was)
	KvPurse._one = null
	var all: Array = m.found.keys()
	all.sort()
	for k: String in all:
		print("  %s  [%s]" % [k, ", ".join(m.found[k])])
	print("measured %d pages" % n)
	# OPEN may only shrink; everything else has to be clean.
	var open := {}
	var rest := []
	for k: String in all:
		var page := k.get_slice(":", 0)
		if OPEN.has(page) and (k.contains(": small button") or page == "bazaar" and k.contains(": too small to read")):
			open.get_or_add(page, {})[k.get_slice(" (", 0)] = true      # each button once, whatever the phone
		else:
			rest.append(k)
	for page: String in open:
		open[page] = open[page].size()
	print("still open: ", open)
	assert_eq(rest, [], "every other page fits")
	for page: String in OPEN:
		assert_true(int(open.get(page, 0)) <= OPEN[page], "%s: %d, it may be %d at most" % [page, open.get(page, 0), OPEN[page]])


func test_the_page_starts_below_a_camera_at_the_top() -> void:
	_purse()
	KvHomeFace._shown_once = true
	var h := KvFireside.new()
	add_child(h)
	SafeArea.override = {"left": 0.0, "top": 40.0, "right": 0.0, "bottom": 10.0}
	h.face.fit()
	var all := h.face.get_viewport_rect().size
	assert_eq([h.face.position.y, h.face.size.y], [40.0, all.y - 50.0])
	SafeArea.override = {}
	h.face.fit()
	assert_eq([h.face.position.y, h.face.size.y], [0.0, all.y])
	h.free()
	KvPurse._one = null


## A room with ten in it, every rule, guests to send away, friends to ask, and four invitations outside.
func test_full_rooms_on_every_phone() -> void:
	_purse()
	KvHomeFace._shown_once = true
	var m := HomeRuler.new()
	add_child(m)
	m.open()
	var f := m.face
	for phone: String in HomeRuler.PHONES:
		m.as_phone(phone)
		for mode: String in KvRoomPage.MODES:
			f.show_page("room")
			var r := f.room.r
			r.looking = false
			r._make_here(mode)
			r.local = false
			r.room.code = "K7QP2M"
			r.room.kv.key = "none"
			for together: bool in [true, false]:      # all in two teams, or each in their own
				r.room.members.resize(1)
				var most: int = mini(10, r.many()) if r.many() > 1 else 10
				for i in range(1, most):
					r.room.members.append({"user_id": "u%d" % i, "username": "Friend %d" % i, "team": i % 2 if together else i, "owner": false, "here": i != 2})
				if together and KvMatch.sides_of(mode) or not together and not KvMatch.sides_of(mode) and int(r.room.get("team_size", 1)) <= 2:
					await m.measure("full room %s" % mode)
			f.room.asks = true
			r.friends = range(8).map(func(i: int) -> Dictionary: return {"user_id": "f%d" % i, "username": "Friend %d" % i, "status": "online"})
			await m.measure("friends")
			f.room.asks = false
			r.room = {}
			r.invites = range(4).map(func(i: int) -> Dictionary: return {"id": "i%d" % i, "from": {"username": "Friend %d" % i}, "mode": mode, "people": 3})
			await m.measure("invitations")
			r.invites = []
			r.friends = []
	m.close()
	m.queue_free()
	KvLobby._kept = null
	KvPurse._one = null
	for k: String in m.found:
		print("  %s  [%s]" % [k, ", ".join(m.found[k])])
	assert_eq(m.found.keys(), [], "a full room fits too")
