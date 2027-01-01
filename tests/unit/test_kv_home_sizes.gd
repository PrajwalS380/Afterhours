extends "res://tests/test_case.gd"
## The home pages on phones of six sizes, in both languages (AD-2): nothing cut off, nothing under the notch, every button
## as large as a finger. `HomeRuler` measures; here stands what has to be looked at.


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
	for lang: String in ["en", "hi"]:
		TranslationServer.set_locale(lang)
		for phone: String in HomeRuler.PHONES:
			m.as_phone(phone)
			m.home.story.carry = "kestrel"
			for page: String in ["", "nights", "tide", "trail", "sky", "story", "bazaar", "wreck", "wakes", "room"]:
				f.show_page(page)
				await m.measure("home" if page == "" else page)
				n += 1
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
	assert_eq(all.size(), 0, "every page fits")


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
