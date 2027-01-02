class_name KvWreckPage
extends RefCounted
## The wreck of the month (chapter 69) beside you: her side with ten hatches, what lies behind them, and how many tries are
## left at most. You hold what you touch, before it's yours. The pictures of her side are rendered (tools/kv/cove/wreck.py).

const DIR := "res://game/ui/home/wreck/"
const OPENS_S := 1.5
## Where the ten hatches lie in the picture, 0…1 (wreck.py writes them).
const HATCH := [Rect2(0.0547, 0.0797, 0.1390, 0.3661), Rect2(0.2405, 0.0771, 0.1414, 0.3677), Rect2(0.4279, 0.0745, 0.1439, 0.3693), Rect2(0.6169, 0.0719, 0.1464, 0.3709), Rect2(0.8076, 0.0692, 0.1490, 0.3725),
	Rect2(0.0511, 0.5299, 0.1400, 0.3735), Rect2(0.2384, 0.5292, 0.1425, 0.3752), Rect2(0.4273, 0.5286, 0.1451, 0.3768), Rect2(0.6178, 0.5279, 0.1476, 0.3785), Rect2(0.8101, 0.5273, 0.1502, 0.3802)]
const SURE_S := 5.0

var f: KvHomeFace
var p := KvPurse.kept()
var id := ""
var chosen := -1                         ## the hatch under your finger
var shown := ""                          ## what you hold
var got := ""                            ## what the last hatch gave
var _got_s := 0.0
var _open_s := {}                        ## hatch → s since its lid went up here
var _sure := 0.0                         ## "all of it" was touched once
var _order := 0
var _big := Rect2()
var _asked := 0                          ## the wish the server hasn't answered yet
var _asked_shut: Array = []              ## the hatches that were shut then
var _no := ""                            ## why it said no: only "age" is shown


static func of(face: KvHomeFace) -> KvWreckPage:
	var q := KvWreckPage.new()
	q.f = face
	q.id = str(KvWreck.tonight(Time.get_unix_time_from_system()).id)
	q._settle()
	return q


func _settle() -> void:
	if p.line:
		var o := p.line.waiting("wreck")
		_asked = int(o.get("nr", 0)) if o.get("ship", "") == id else 0
		_asked_shut = [int(o.hatch)] if _asked > 0 and int(o.get("hatch", -1)) >= 0 else KvWreck.shut(id, p)
	var had := p.wrecks.has(id) or p.line != null
	KvWreck.holds(id, p)
	if not had:
		p.save()
	chosen = -1
	got = ""
	_open_s = {}
	hold(KvWreck.of(id).top)


func hold(it: String) -> void:
	shown = it
	f.home.try_on(it)


func gone() -> void:
	f.home.film_off()
	f.home.hold()


func choose(q: PackedStringArray) -> void:
	Haptics.buzz(16, 0.35)
	match q[1]:
		"hatch":
			var i := int(q[2])
			var it: String = KvWreck.holds(id, p)[i]
			if p.owned.has(it):
				chosen = -1
				hold(it)
			else:
				chosen = i if KvWreck.mode() != "ordered" or i == KvWreck.shut(id, p)[0] else -1
				got = ""
		"see":
			hold("%s/%s" % [q[2], q[3]])
		"open":
			_open()
		"all":
			if _sure > 0.0:
				_all()
			else:
				_sure = SURE_S           # so much is never one touch
		"next":                              # test builds see all ships, not only this month's
			var all: Array = KvWreck.told().wrecks
			var at := 0
			for i in all.size():
				if all[i].id == id:
					at = i
			id = all[(at + 1) % all.size()].id
			_settle()
		"carry":
			p.wear(shown.get_slice("/", 0), shown.get_slice("/", 1))
			p.save()
			if KvSet.is_set(shown):
				f._slot = "set"
				f.show_page("trunk")
				return
			f.home.story.carry = shown.get_slice("/", 0)
			f.home.story.save()
			f.show_page("bench")


func _word() -> String:
	_order += 1
	return "wreck:%d:%d:%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec(), _order]


func _open() -> void:
	var i := chosen
	if p.line:
		if KvWreck.may(id, i, p):
			_ask([i], i)
		return
	var it := KvWreck.open(id, i, p, _word()) if i >= 0 else ""
	if it != "":
		_opened(i, it)


## Only the server knows what lies there.
func _ask(there: Array, hatch: int) -> void:
	_no = ""
	_asked_shut = there
	_asked = p.line.want({"do": "wreck", "ship": id, "hatch": hatch})


func _hear() -> void:
	var a := p.line.answer(_asked)
	if a.is_empty():
		return
	_asked = 0
	if a.get("ok") != true:
		_no = str(a.get("why", ""))
	elif _asked_shut.size() == 1 and a.got.size() == 1:
		_opened(_asked_shut[0], str(a.got[0]))
	else:
		_all_opened(_asked_shut)


func _opened(i: int, it: String) -> void:
	chosen = -1
	got = it
	_got_s = 0.0
	_open_s[i] = 0.0
	Haptics.buzz(45, 0.9)
	hold(it)
	if it == KvWreck.of(id).top:
		f.home.find(it, 1.3)


func _all() -> void:
	_sure = 0.0
	var there := KvWreck.shut(id, p)
	if p.line:
		if KvWreck.may_all(id, p):
			_ask(there, -1)
		return
	var them := KvWreck.open_all(id, p, _word())
	if not them.is_empty():
		_all_opened(there)


func _all_opened(there: Array) -> void:
	for k in there.size():
		_open_s[there[k]] = -0.18 * k        # one lid after the other
	got = KvWreck.of(id).top
	_got_s = -0.18 * there.size()
	Haptics.buzz(60, 1.0)
	hold(got)
	f.home.find(got, 0.18 * there.size() + 1.1)


func step(dt: float) -> void:
	if _asked > 0:
		_hear()
	_sure = maxf(_sure - dt, 0.0)
	_got_s += dt
	for i: int in _open_s:
		_open_s[i] += dt


func draw(r: Rect2, a: float) -> void:
	var h := f.size.y
	KvChestPage.purse(f, p, Vector2(r.end.x, h * 0.065), a, true)
	var finger := KvHomeFace.FINGER * KvHomeFace.dp(f.size)
	var foot := maxf(h * 0.088, finger - h * 0.012)
	var tall := minf(r.size.x / 2.8, h * 0.400)
	tall = clampf(r.size.y - foot - h * 0.032 - finger * 2.0, tall * 0.9, tall)      # two rows below it that a finger can hit
	var wide := minf(r.size.x, tall * 2.8)
	var side := Rect2(r.position.x + (r.size.x - wide) * 0.5, r.position.y, wide, tall)
	_hull(side, a)
	_things(Rect2(r.position.x, side.end.y + h * 0.012, r.size.x, r.end.y - foot - h * 0.024 - side.end.y), a)
	_foot(Rect2(r.position.x, r.end.y - foot, r.size.x, foot), a)


func _hull(c: Rect2, a: float) -> void:
	var h := f.size.y
	var shut: Texture2D = f._pic(DIR + "hatches.webp")
	var open: Texture2D = f._pic(DIR + "hatches_open.webp")
	if shut:
		f.draw_texture_rect(shut, c, false, Color(1, 1, 1, a))
	var all := KvWreck.holds(id, p)
	var rows := HATCH.size()
	for i in rows:
		var u: Rect2 = HATCH[i]
		var q := Rect2(c.position + u.position * c.size, u.size * c.size)
		var it: String = all[i]
		var is_open: bool = p.owned.has(it)
		if is_open:
			var k := smoothstep(0.0, 0.45, float(_open_s.get(i, 9.0)))
			if open:                         # the lid stands up over the hatch
				var o := Rect2(u.position - Vector2(0.028, 0.115), u.size + Vector2(0.056, 0.115)).intersection(Rect2(0, 0, 1, 1))
				f.draw_texture_rect_region(open, Rect2(c.position + o.position * c.size, o.size * c.size), Rect2(o.position * open.get_size(), o.size * open.get_size()), Color(1, 1, 1, a * k))
			var on := smoothstep(0.35, 1.1, float(_open_s.get(i, 9.0))) * a
			var g := KvSeaChests.grade(it)
			f._glow(q.get_center() + Vector2(0, q.size.y * 0.12), 0.080, Color(KvChestPage.TINT[g], (0.75 if g == 3 else 0.42) * on))
			f._thing(DIR + it.replace("/", "_") + ".webp", q.get_center() + Vector2(0, q.size.y * 0.12), _wide(it, q.size.x / h * 1.02, q.size.y / h * 0.66), Color(1.2, 1.2, 1.2, on))
		elif i == chosen:
			var beat := 0.5 + 0.5 * sin(f._t * 5.0)
			f._glow(q.get_center(), 0.115, Color(1.0, 0.70, 0.28, (0.34 + 0.16 * beat) * a))
			f.draw_polyline(f._shut(f._cut(q.grow(-q.size.x * 0.03), 0.008)), Color(1.0, 0.80, 0.42, a), h * 0.0036, true)
		f._hit(q, "wreck:hatch:%d" % i)
	f.draw_polyline(f._shut(f._cut(c, 0.0)), Color(1, 1, 1, 0.14 * a), h * 0.0018, true)


## All ten, the great one large: touch one and you hold it.
func _things(c: Rect2, a: float) -> void:
	var h := f.size.y
	var w := KvWreck.of(id)
	var lines := 3 if c.size.y >= KvHomeFace.FINGER * KvHomeFace.dp(f.size) * 3.0 else 2      # not high enough for three fingers: five and four
	var cols := ceili(9.0 / lines)
	var gap := h * 0.008
	var big := Rect2(c.position, Vector2(c.size.x * (0.32 if lines == 3 else 0.235), c.size.y))
	_big = big
	_thing(big, w.top, a, true)
	var from := big.end.x + gap
	var box := Vector2((c.end.x - from - gap * (cols - 1)) / cols, (c.size.y - gap * (lines - 1)) / lines)
	for i in 9:
		_thing(Rect2(Vector2(from + (i % cols) * (box.x + gap), c.position.y + (i / cols) * (box.y + gap)), box), w.with[i], a, false)


func _thing(q: Rect2, it: String, a: float, big: bool) -> void:
	var h := f.size.y
	var g := KvSeaChests.grade(it)
	var mine := p.owned.has(it)
	var tint: Color = KvChestPage.TINT[g]
	f._card(q, "wreck:see:%s:%s" % [it.get_slice("/", 0), it.get_slice("/", 1)], shown == it, a)
	f.draw_line(q.position + Vector2(h * 0.012, 0), Vector2(q.end.x - h * 0.012, q.position.y), Color(tint, 0.9 * a), h * 0.0028, true)
	var gun := DIR + it.replace("/", "_") + ".webp"
	var look := KvChestPage.look_word(it.get_slice("/", 1))
	if big:
		f._glow(q.get_center() - Vector2(0, h * 0.02), 0.15, Color(tint, 0.42 * a))
		f._thing(gun, q.get_center() - Vector2(0, q.size.y * 0.12), q.size.x / h * 0.86, Color(1.15, 1.15, 1.15, a))
		f._say(Vector2(q.position.x + h * 0.014, q.end.y - h * 0.048), look, 0.040, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, q.size.x - h * 0.028, f._bold)
		f._say(Vector2(q.position.x + h * 0.014, q.end.y - h * 0.018), "%s · %s" % [KvHomeFace.slot_word("set") if KvSet.is_set(it) else KvHomeFace.arm_word(it.get_slice("/", 0)), KvChestPage.grade_word(g)], 0.024, Color(tint.lerp(Color.WHITE, 0.4), a), HORIZONTAL_ALIGNMENT_LEFT, q.size.x - h * 0.028)
	else:
		if q.size.x < h * 0.20:              # a narrow screen: the name stands under it
			f._thing(gun, q.get_center() - Vector2(0, h * 0.028), _wide(it, minf(q.size.x / h * 0.84, 0.13), 0.060), Color(1.15, 1.15, 1.15, a))
			var at := look.rfind(" ")
			if look.length() > 11 and at > 0:      # a long name stands on two lines
				f._say(Vector2(q.position.x + h * 0.004, q.end.y - h * 0.041), look.left(at), 0.022, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, q.size.x - h * 0.008, f._bold)
				look = look.substr(at + 1)
			f._say(Vector2(q.position.x + h * 0.004, q.end.y - h * 0.010), look, 0.022, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, q.size.x - h * 0.008, f._bold)
			if mine:
				f._tick(Vector2(q.end.x - h * 0.020, q.position.y + h * 0.020), a)
			return
		f._thing(gun, Vector2(q.position.x + h * 0.046, q.get_center().y), _wide(it, 0.074, q.size.y / h * 0.80), Color(1.15, 1.15, 1.15, a))
		f._say(Vector2(q.position.x + h * 0.086, q.get_center().y + h * 0.009), look, 0.026, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, q.size.x - h * 0.092, f._bold)
	if KvWreck.mode() == "ordered" and not mine and not big:      # which hatch it lies behind
		f._say(q.position + Vector2(h * 0.006, h * 0.024), str(KvWreck.holds(id, p).find(it) + 1), 0.022, Color(KvHomeFace.COLD, a))
	if mine:
		f._tick(Vector2(q.end.x - h * 0.020, q.position.y + h * 0.020) if big else q.position + Vector2(h * 0.018, h * 0.019), a)


## As wide as asked, or less for a pistol, which is nearly as tall as it's wide.
func _wide(it: String, most: float, tall: float) -> float:
	var t: Texture2D = f._pic(DIR + it.replace("/", "_") + ".webp")
	return minf(most, tall * t.get_width() / t.get_height()) if t else most


func _foot(c: Rect2, a: float) -> void:
	var h := f.size.y
	var n := KvWreck.shut(id, p).size()
	var wide := h * 0.250
	if KvWreck.test_build() and KvWreck.told().wrecks.size() > 1:
		var q := Rect2(c.position, Vector2(maxf(h * 0.070, c.size.y - h * 0.010), c.size.y))
		f._card(q, "wreck:next", false, a)
		KvSigns.draw(f, "go_on", q.get_center(), h * 0.018, Color(1, 1, 1, 0.8 * a))
		c = c.grow_individual(-q.size.x - h * 0.010, 0, 0, 0)
	var mine := p.owned.has(shown) and chosen < 0      # with a hatch under the finger one wants to open it
	var words := Rect2(c.position, Vector2(c.size.x - (wide + h * 0.012) * (1.0 if mine or n <= 1 else 2.0), c.size.y))
	if words.size.x < h * 0.19:              # no room between the buttons: over the great one
		words = Rect2(_big.position + Vector2(h * 0.006, h * 0.008), Vector2(_big.size.x - h * 0.012, h * 0.080))
	if n > 0 and not p.owned.has(KvWreck.of(id).top):      # every shut hatch is the same try
		f.draw_circle(words.position + Vector2(h * 0.020, h * 0.029), h * 0.0085, Color(KvChestPage.TINT[3], a), true, -1.0, true)
		f._say(words.position + Vector2(h * 0.036, h * 0.041), KvHomeFace.tr_s("1 in %d") % n if KvWreck.mode() == "drawn" else KvHomeFace.tr_s("Hatch %d") % KvWreck.HOLDS, 0.036, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, words.size.x - h * 0.040, f._bold)
	f._say(words.position + Vector2(h * 0.010, h * 0.076), KvWreck.left_word(Time.get_unix_time_from_system()), 0.026, Color(KvHomeFace.COLD, a), HORIZONTAL_ALIGNMENT_LEFT, words.size.x - h * 0.010)
	var b := Rect2(c.end.x - wide, c.position.y, wide, c.size.y)
	if mine:
		f._card(b, "wreck:carry", true, a)
		f._say(Vector2(b.position.x + h * 0.010, b.get_center().y + h * 0.014), KvHomeFace.tr_s("Put it on") if KvSet.is_set(shown) else KvHomeFace.tr_s("Carry it"), 0.042, Color(1.0, 0.90, 0.66, a), HORIZONTAL_ALIGNMENT_CENTER, b.size.x - h * 0.020, f._bold)
		return
	if n == 0:
		return
	if _asked > 0:                           # the server is asked; without a line that can take long
		f._card(b, "", false, a)
		if p.line.lost:
			KvSigns.draw(f, "no_line", Vector2(b.position.x + h * 0.034, b.get_center().y), h * 0.020, Color(KvHomeFace.COLD, a))
		f._say(Vector2(b.position.x + h * 0.060, b.get_center().y + h * 0.012), KvHomeFace.tr_s("Waiting"), 0.036, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, b.size.x - h * 0.076, f._bold)
		return
	if _no == "age":
		f._card(b, "", false, a)
		f._say(Vector2(b.position.x + h * 0.010, b.get_center().y + h * 0.014), "18+", 0.042, Color(1, 1, 1, 0.7 * a), HORIZONTAL_ALIGNMENT_CENTER, b.size.x - h * 0.020, f._bold)
		return
	_pay(b, "wreck:open", KvHomeFace.tr_s("Open"), KvWreck.price(), chosen >= 0 and KvWreck.may(id, chosen, p), a)
	if n > 1:
		var all := KvWreck.rest(id, p)
		_pay(Rect2(b.position - Vector2(wide + h * 0.012, 0), b.size), "wreck:all", KvHomeFace.tr_s("Sure?") if _sure > 0.0 else KvHomeFace.tr_s("All"), all, KvWreck.may_all(id, p), a, _sure > 0.0)


func _pay(b: Rect2, what: String, word: String, much: int, can: bool, a: float, on := false) -> void:
	var h := f.size.y
	f._card(b, what if can else "", can and (on or what == "wreck:open"), a)
	var k := a if can else 0.45 * a
	f._say(Vector2(b.position.x + h * 0.016, b.get_center().y + h * 0.013), word, 0.036, Color(1, 1, 1, k), HORIZONTAL_ALIGNMENT_LEFT, h * 0.090, f._bold)
	KvChestPage.coin(f, "mohar", Vector2(b.end.x - h * 0.115, b.get_center().y), 0.046, k)
	f._say(Vector2(b.end.x - h * 0.092, b.get_center().y + h * 0.014), str(much), 0.040, Color(1.0, 0.90, 0.66, k), HORIZONTAL_ALIGNMENT_LEFT, h * 0.086, f._bold)
