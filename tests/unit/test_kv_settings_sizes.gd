extends "res://tests/test_case.gd"
## The settings on phones of six sizes, in both languages, at home and in a night (AD-2, AD-5). Nothing may be cut off or
## under the notch, every button is at least 48 dp each way, and every section can be rolled into sight.

const FINGER := 48.0


class Ink extends KvSettings:
	var words := []                          ## [text, px, width it has, room]

	func _word(s: String, r: Rect2, px: float, c: Color, how := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		if s != "":
			var z := int(px * _h())
			while z > 8 and TYPE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > r.size.x:
				z -= 1
			words.append([s, z, TYPE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x, r.size.x])
		super(s, r, px, c, how)


func test_every_section_on_every_phone() -> void:
	var was := TranslationServer.get_locale()
	var bad := {}
	var least := {}
	var small := {}
	for night: bool in [false, true]:
		for lang: String in ["en", "hi"]:
			TranslationServer.set_locale(lang)
			for phone: String in HomeRuler.PHONES:
				var q: Array = HomeRuler.PHONES[phone]
				var px := Vector2(q[0])
				var k := maxf(1280.0 / px.x, 720.0 / px.y)
				var dp: float = q[1] / 160.0 * k
				var p := Ink.new()
				p.in_night = night
				SafeArea.override = {"left": q[2][0] * k, "top": q[2][1] * k, "right": q[2][2] * k, "bottom": q[2][3] * k}
				add_child(p)
				p.set_anchors_preset(Control.PRESET_TOP_LEFT)
				p.size = px * k
				var free := Rect2(q[2][0] * k, q[2][1] * k, p.size.x - (q[2][0] + q[2][2]) * k, p.size.y - (q[2][1] + q[2][3]) * k)
				if not free.encloses(p.box()):
					bad["%s: the page is under the notch" % phone] = true
				for tab: String in KvPrefs.TABS:
					p.show_tab(tab)
					p._in = 1.0
					p._rolls_side = false
					var t := p.tab_at(KvPrefs.TABS.find(tab))
					if not p.sections().grow(1.0).encloses(t):
						bad["%s: the section %s is out of sight" % [phone, tab]] = true
					while true:                  # the whole list
						p.words = []
						p.queue_redraw()
						await get_tree().process_frame
						await get_tree().process_frame
						for w: Array in p.words:
							if w[2] > w[3] + 1.0:
								bad["%s/%s %s: cut off «%s»" % [phone, lang, tab, w[0]]] = true
							if w[1] / dp < HomeRuler.SMALLEST:
								small[w[0]] = minf(small.get(w[0], 99.0), w[1] / dp)
						if p._scroll >= p._long():
							break
						p._roll(p.page().size.y * 0.8)
					for i in p._rows.size():
						match str(p._rows[i].k):
							"head", "show": pass
							"pick", "ink":
								for c: Rect2 in p.choices(i):
									_least(least, "colour" if p._rows[i].k == "ink" else "choice", Vector2(c.size.x, minf(c.size.y + 0.02 * p._h(), p.row_at(i).size.y)) / dp)
									if c.position.x < p.row_at(i).position.x + p.row_at(i).size.x * 0.2:
										bad["%s %s: no room for the name of %s" % [phone, tab, p._rows[i].id]] = true
							_: _least(least, "row", p.row_at(i).size / dp)
				for i in KvPrefs.TABS.size():
					_least(least, "tab", p.tab_at(i).size / dp)
				_least(least, "reset", p.fresh_at().size / dp)
				_least(least, "close", Vector2.ONE * 0.15 * p._h() / dp)
				if night:
					_least(least, "exit", p.exit_at().size / dp)
				p.free()
				SafeArea.override = {}
	TranslationServer.set_locale(was)
	print("settings, smallest in dp: ", least, "  hard to read: ", small)
	assert_eq(bad.keys(), [], "nothing cut off, nothing under the notch")
	for what: String in least:
		for axis in 2:
			assert_true(least[what][axis] >= FINGER - 0.1, "%s: %.1f dp" % [what, least[what][axis]])


func _least(all: Dictionary, what: String, s: Vector2) -> void:
	all[what] = s.min(all.get(what, s))
