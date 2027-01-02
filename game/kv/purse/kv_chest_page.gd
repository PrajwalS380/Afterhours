class_name KvChestPage
extends RefCounted
## The Bazaar: three chests the tide has left (chapter 65), with the true chances and the promise on each card, and the
## opening at the shore. It draws with the brush of the home page.

const DIR := "res://game/ui/home/coins/"
const KINDS := ["bronze", "silver", "gold"]
const TINT := [Color(0.62, 0.78, 0.86), Color(0.95, 0.72, 0.36), Color(0.93, 0.44, 0.34), Color(0.78, 0.62, 1.0)]      ## painted, carved, storied, living
const METAL := {"bronze": Color(0.55, 0.78, 0.62), "silver": Color(0.80, 0.90, 1.0), "gold": Color(1.0, 0.78, 0.34)}

var f: KvHomeFace
var p := KvPurse.kept()
var tasks_open := false
var got := ""                            ## "gun/look" that lies in the chest standing on the shore
var kind := ""
var _done_s := 0.0
var _order := 0
var _asked := 0                          ## the wish for a chest that the server hasn't answered yet
var _asked_kind := ""


static func of(face: KvHomeFace) -> KvChestPage:
	var q := KvChestPage.new()
	q.f = face
	if q.p.line:                             # asked for before the line broke, or before the app was closed
		var o := q.p.line.waiting("chest")
		q._asked = int(o.get("nr", 0))
		q._asked_kind = str(o.get("kind", ""))
	q.p.turn_week(Time.get_unix_time_from_system(), face.home.story)
	return q


static func chest_word(k: String) -> String:
	match k:
		"bronze": return KvHomeFace.tr_s("Bronze Chest")
		"silver": return KvHomeFace.tr_s("Silver Chest")
	return KvHomeFace.tr_s("Gold Chest")


static func grade_word(g: int) -> String:
	return [KvHomeFace.tr_s("Painted"), KvHomeFace.tr_s("Carved"), KvHomeFace.tr_s("Storied"), KvHomeFace.tr_s("Living")][g]


static func look_word(id: String) -> String:
	match id:
		"": return KvHomeFace.tr_s("As made")
		"rainkeeper": return KvHomeFace.tr_s("Rainkeeper")
		"night_bus": return KvHomeFace.tr_s("Night Bus")
		"mango_crate": return KvHomeFace.tr_s("Mango Crate")
		"ferry": return KvHomeFace.tr_s("Ferry Stripes")
		"kite": return KvHomeFace.tr_s("Paper Kite")
		"washing_line": return KvHomeFace.tr_s("Washing Line")
		"catch": return KvHomeFace.tr_s("Morning Catch")
		"lorry": return KvHomeFace.tr_s("Lorry Art")
		"monsoon": return KvHomeFace.tr_s("Monsoon")
		"tin_roof": return KvHomeFace.tr_s("Tin Roof")
		"chilli": return KvHomeFace.tr_s("Red Chilli")
		"chart": return KvHomeFace.tr_s("Sea Chart")
		"dusk": return KvHomeFace.tr_s("Dusk")
		"brass_waves": return KvHomeFace.tr_s("Brass Waves")
		"tiger_grain": return KvHomeFace.tr_s("Tiger Grain")
		"net": return KvHomeFace.tr_s("Fishing Net")
		"rope": return KvHomeFace.tr_s("Ship's Rope")
		"fern": return KvHomeFace.tr_s("Fern")
		"cracked_ice": return KvHomeFace.tr_s("Cracked Ice")
		"compass_rose": return KvHomeFace.tr_s("Compass")
		"tide_lines": return KvHomeFace.tr_s("Tide Lines")
		"clockmaker": return KvHomeFace.tr_s("The Clockmaker")
		"ferryman": return KvHomeFace.tr_s("The Ferryman")
		"lightkeeper": return KvHomeFace.tr_s("The Lightkeeper")
		"tailor": return KvHomeFace.tr_s("The Tailor")
		"fisher": return KvHomeFace.tr_s("The Fisher")
		"lorry_driver": return KvHomeFace.tr_s("The Lorry Driver")
		"tea_seller": return KvHomeFace.tr_s("The Tea Seller")
		"tram_driver": return KvHomeFace.tr_s("The Tram Driver")
		"bird_watcher": return KvHomeFace.tr_s("The Bird Watcher")
		"map_maker": return KvHomeFace.tr_s("The Map Maker")
		"radio_mender": return KvHomeFace.tr_s("The Radio Mender")
		"projectionist": return KvHomeFace.tr_s("The Projectionist")
		"salt_tide": return KvHomeFace.tr_s("Salt Tide")
		"moss_garden": return KvHomeFace.tr_s("Moss Garden")
		"gold_seams": return KvHomeFace.tr_s("Gold Seams")
		"cinder": return KvHomeFace.tr_s("Cinder")
		"cloudburst": return KvHomeFace.tr_s("Cloudburst")
		"tin_tiger": return KvHomeFace.tr_s("Tin Tiger")
		"kite_cutter": return KvHomeFace.tr_s("Kite Cutter")
		"three_seventeen": return "3:17"
		"last_tram": return KvHomeFace.tr_s("Last Tram")
		"eelheart": return KvHomeFace.tr_s("Eelheart")
		"atlas_moth": return KvHomeFace.tr_s("Atlas Moth")
		"stepwell": return KvHomeFace.tr_s("Stepwell")
	return id


static func task_word(t: String) -> String:
	match t:
		"nights": return KvHomeFace.tr_s("Play nights")
		"in": return KvHomeFace.tr_s("Survive")
		"beaten": return KvHomeFace.tr_s("Beat people")
		"heads": return KvHomeFace.tr_s("Head shots")
		"hits": return KvHomeFace.tr_s("Hit with shots")
		"blows": return KvHomeFace.tr_s("Strike")
		"coats": return KvHomeFace.tr_s("Put on coats")
		"won": return KvHomeFace.tr_s("Last one in")
	return KvHomeFace.tr_s("Minutes out there")


func choose(q: PackedStringArray) -> void:
	match q[1]:
		"tasks": tasks_open = not tasks_open
		"open": _open(q[2])
		"wear":
			var at := got.split("/")
			if at[0] == "wear":              # clothes: you have them on at once
				var slot: String = KvWardrobe.of(at[1]).slot
				p.fresh.erase(got)
				p.save()
				_close()
				f.home.story.wear[slot] = ""
				p.wear(slot, "")
				f.put(slot, at[1])
				f._slot = slot
				f.show_page("trunk")
				return
			p.wear(at[0], at[1])
			p.save()
			f.home.story.carry = at[0]
			f.home.story.save()
			_close()
			f.home.hold()
			f.show_page("bench")
		"away": _close()
	Haptics.buzz(16, 0.35)


## Decided and written down first; only then the chest stands there.
func _open(k: String) -> void:
	if got != "" or _asked > 0:
		return
	if p.line:
		_asked_kind = k
		_asked = p.line.want({"do": "chest", "kind": k})
		return
	_order += 1
	var id := KvSeaChests.open(k, p, "chest:%d:%d:%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec(), _order])
	if id != "":
		_land(k, id)


func _land(k: String, id: String) -> void:
	got = id
	kind = k
	_done_s = 0.0
	f.home.land_chest(k, id)


## The server has opened it: now it stands there.
func _hear() -> void:
	var a := p.line.answer(_asked)
	if a.is_empty() or got != "":
		return
	_asked = 0
	if a.get("ok") == true:
		p.gifts.erase(str(a.got))
		p.save()
		_land(_asked_kind, str(a.got))


## A gift needs no key of yours: it stands there, and the lock is the same.
func gift() -> void:
	if got == "" and not p.gifts.is_empty():
		got = str(p.gifts.pop_front())
		p.save()
		kind = "gold" if KvSeaChests.grade(got) == 3 else "silver"
		_done_s = 0.0
		f.home.land_chest(kind, got)


func _close() -> void:
	got = ""
	f.home.chest_away()


## The finger on the lock. A touch after it gave shows everything at once.
func press(down: bool) -> void:
	var c: KvChest = f.home.chest
	if c == null:
		return
	if down and c.at >= KvChest.HOLD and not c.done:
		c.show_at(KvChest.ALL)
	elif not down:
		c.let_go()


func step(dt: float) -> void:
	if _asked > 0:
		_hear()
	var c: KvChest = f.home.chest
	if c == null:
		return
	if f._from.is_finite() and c.at < KvChest.HOLD:
		c.hold(dt)
	if c.done:
		_done_s += dt


static func coin(face: KvHomeFace, which: String, c: Vector2, wide: float, a: float) -> void:
	face._thing(DIR + which + ".webp", c, wide, Color(1, 1, 1, a))


static func purse(f: KvHomeFace, p: KvPurse, at: Vector2, a: float, gold := false) -> void:
	var h := f.size.y
	var x := at.x
	for q: Array in ([["moti", p.moti, 0.130], ["kauri", p.kauri, 0.175]] if not gold else [["mohar", p.mohar, 0.165]]):
		x -= h * q[2]
		var r := Rect2(x, at.y, h * q[2], h * 0.056)
		f._glass(r, 0.013, a)
		coin(f, q[0], r.position + Vector2(h * 0.028, h * 0.028), 0.040 if q[0] == "moti" else 0.050, a)
		f._say(r.position + Vector2(h * 0.054, h * 0.041), str(q[1]), 0.034, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - h * 0.068, f._bold)
		x -= h * 0.010
	waits(f, p, Vector2(x - h * 0.030, at.y + h * 0.028), a)


## Something isn't told to the server yet: a broken line, and how many.
static func waits(f: KvHomeFace, p: KvPurse, at: Vector2, a: float) -> void:
	if p.line == null or not p.line.lost:
		return
	KvSigns.draw(f, "no_line", at, f.size.y * 0.020, Color(KvHomeFace.COLD, a))
	if p.line.waits:
		f._say(at + Vector2(-f.size.y * 0.130, f.size.y * 0.012), str(p.line.waits.size()), 0.030, Color(KvHomeFace.COLD, a), HORIZONTAL_ALIGNMENT_RIGHT, f.size.y * 0.100, f._bold)


func draw(r: Rect2, a: float) -> void:
	var h := f.size.y
	purse(f, p, Vector2(r.end.x, h * 0.065), a)
	if tasks_open:
		_tasks(Rect2(r.position, Vector2(r.size.x, r.size.y - h * 0.105)), a)
	else:
		var tall := (r.size.y - h * 0.105 - h * 0.024) / 3.0
		for i in 3:
			_chest(Rect2(r.position + Vector2(0, i * (tall + h * 0.012)), Vector2(r.size.x, tall)), KINDS[i], a)
	var b := Rect2(r.position.x, r.end.y - h * 0.088, r.size.x, h * 0.088)
	f._card(b, "chest:tasks", tasks_open, a)
	var done := p.tasks(f.home.story).filter(func(t: Dictionary) -> bool: return t.done).size()
	f._say(b.position + Vector2(h * 0.026, h * 0.057), KvHomeFace.tr_s("This week"), 0.038, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, b.size.x * 0.4, f._bold)
	for i in KvPurse.TASKS_NEED:
		var c := Vector2(b.position.x + b.size.x * 0.56 + i * h * 0.036, b.get_center().y)
		f._disc(c, h * 0.012, a, i < done)
	coin(f, "moti", Vector2(b.end.x - h * 0.095, b.get_center().y), 0.040, a * (0.4 if p.week_paid else 1.0))
	f._say(Vector2(b.end.x - h * 0.070, b.position.y + h * 0.057), str(KvPurse.TASK_MOTI), 0.036, Color(1, 1, 1, a * (0.4 if p.week_paid else 1.0)), HORIZONTAL_ALIGNMENT_LEFT, h * 0.05, f._bold)


func _chest(c: Rect2, k: String, a: float) -> void:
	var h := f.size.y
	var of: Dictionary = KvSeaChests.KINDS[k]
	var no := KvSeaChests.shut(k, p)
	f._card(c, "", false, a)
	f.draw_line(c.position + Vector2(h * 0.014, 0), Vector2(c.end.x - h * 0.014, c.position.y), Color(METAL[k], 0.9 * a), h * 0.0036, true)
	var left := 0.290 if c.size.x > h * 0.76 else 0.180      # a folding phone: a smaller chest, so that the words have room
	var mid := Vector2(c.position.x + h * left * 0.5, c.get_center().y)
	f._glow(mid, 0.17, Color(METAL[k], (0.34 if no == "" else 0.16) * a))
	f._thing(DIR + "chest_" + k + ".webp", mid, minf(left - 0.025, c.size.y / h * 1.25), Color(1.12, 1.10, 1.06, a) if no == "" else Color(0.62, 0.66, 0.74, a))
	var x := c.position.x + h * left
	var wide := c.end.x - x - h * 0.020
	f._say(Vector2(x, c.position.y + h * 0.047), chest_word(k), 0.042, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, wide - h * 0.165, f._bold)
	var odds := KvSeaChests.odds(k, p)
	var row := 0
	for g in 4:
		if odds[g] <= 0.0:
			continue
		var y := c.position.y + h * (0.081 + 0.030 * row)
		f.draw_circle(Vector2(x + h * 0.008, y - h * 0.009), h * 0.0068, Color(TINT[g], a), true, -1.0, true)
		f._say(Vector2(x + h * 0.018, y), str(snappedf(odds[g], 0.1)).trim_suffix(".0") + "%", 0.028, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_RIGHT, h * 0.062, f._bold)
		f._say(Vector2(x + h * 0.090, y), grade_word(g), 0.026, Color(TINT[g].lerp(Color.WHITE, 0.45), a), HORIZONTAL_ALIGNMENT_LEFT, wide - h * 0.280)
		row += 1
	var dress := KvSeaChests.dresses(k, p)
	if dress > 0.0:                          # …of which clothes
		var y := c.position.y + h * (0.081 + 0.030 * row)
		KvSigns.draw(f, "coat", Vector2(x + h * 0.008, y - h * 0.009), h * 0.0125, Color(1, 1, 1, 0.85 * a))
		f._say(Vector2(x + h * 0.018, y), str(snappedf(dress, 0.1)).trim_suffix(".0") + "%", 0.028, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_RIGHT, h * 0.062, f._bold)
		f._say(Vector2(x + h * 0.090, y), KvHomeFace.tr_s("Clothes"), 0.026, Color(1, 1, 1, 0.8 * a), HORIZONTAL_ALIGNMENT_LEFT, wide - h * 0.280)
	var b := Rect2(c.end.x - h * 0.200, c.end.y - h * 0.094, h * 0.184, h * 0.078)
	if no == "all":                          # nothing is taken from who has everything
		f._tick(b.get_center(), a)
		return
	if _asked > 0 and _asked_kind == k:      # the server is asked
		f._card(b, "", false, a)
		if p.line.lost:
			KvSigns.draw(f, "no_line", b.position + Vector2(h * 0.030, h * 0.039), h * 0.018, Color(KvHomeFace.COLD, a))
		f._say(b.position + Vector2(h * 0.052, h * 0.050), KvHomeFace.tr_s("Waiting"), 0.030, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, b.size.x - h * 0.062, f._bold)
		return
	if _asked > 0:                           # one after the other
		no = "short"
	f._card(b, "chest:open:" + k if no == "" else "", no == "", a)
	if no == "":                             # as high as a finger
		f._hit(b.grow_individual(0, maxf(KvHomeFace.FINGER * KvHomeFace.dp(f.size) - b.size.y, 0.0), 0, 0), "chest:open:" + k)
	var with := "kauri" if of.kauri > 0 else "moti"
	coin(f, with, b.position + Vector2(h * 0.034, h * 0.039), 0.050 if with == "kauri" else 0.040, a if no == "" else 0.55 * a)
	f._say(b.position + Vector2(h * 0.062, h * 0.054), str(maxi(of.kauri, of.moti)), 0.042, Color(1.0, 0.90, 0.66, a) if no == "" else Color(1.0, 0.62, 0.52, 0.8 * a), HORIZONTAL_ALIGNMENT_CENTER, b.size.x - h * 0.076, f._bold)
	if of.every > 1 and KvSeaChests.promised(k, p):           # five lamps: the last one is the promise
		var until := KvSeaChests.until(k, p)
		var every: int = of.every
		var right := c.end.x - h * 0.030
		f._say(Vector2(right - h * 0.170, c.position.y + h * 0.071), grade_word(of.least), 0.026, Color(TINT[of.least].lerp(Color.WHITE, 0.4), a), HORIZONTAL_ALIGNMENT_RIGHT, h * 0.180)
		for i in every:
			var at := Vector2(right - (every - 1 - i) * h * 0.030, c.position.y + h * 0.034)
			var last: bool = i == every - 1
			var lit: bool = i < every - until
			f.draw_circle(at, h * (0.0095 if last else 0.0060), Color(TINT[of.least], a) if last else Color(1.0, 0.76, 0.36, a) if lit else Color(1, 1, 1, 0.20 * a), true, -1.0, true)
			if last and until == 1:
				f._glow(at, 0.045, Color(TINT[of.least], 0.8 * a))


func _tasks(c: Rect2, a: float) -> void:
	var h := f.size.y
	var all := p.tasks(f.home.story)
	var tall := c.size.y / all.size()
	for i in all.size():
		var t: Dictionary = all[i]
		var q := Rect2(c.position + Vector2(0, i * tall), Vector2(c.size.x, tall - h * 0.010))
		var by := 60 if t.id == "long" else 1
		f._card(q, "", t.done, a)
		f._say(Vector2(q.position.x + h * 0.024, q.get_center().y + h * 0.004), task_word(t.id), 0.036, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, q.size.x * 0.6, f._bold)
		f._bar(Rect2(q.position.x + h * 0.024, q.end.y - h * 0.020, q.size.x - h * 0.170, h * 0.010), float(t.got) / t.need, a)
		if t.done:
			f._tick(Vector2(q.end.x - h * 0.060, q.get_center().y), a)
		else:
			f._say(Vector2(q.end.x - h * 0.130, q.get_center().y + h * 0.013), "%d/%d" % [t.got / by, t.need / by], 0.034, Color(KvHomeFace.INK, a), HORIZONTAL_ALIGNMENT_RIGHT, h * 0.110, f._bold)


## At the shore: a ring round your finger, then what it was.
func draw_open(a: float) -> void:
	var h := f.size.y
	var c: KvChest = f.home.chest
	if c == null:
		return
	var mid := Vector2(f.size.x * 0.5, h * 0.86)
	f._fade(Rect2(0, h * 0.62, f.size.x, h * 0.24), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.008, 0.008, 0.012, a), Color(0.008, 0.008, 0.012, a))      # the shore ends in the dark
	f._fade(Rect2(0, h * 0.86, f.size.x, h * 0.14), Color(0.008, 0.008, 0.012, a), Color(0.008, 0.008, 0.012, a), Color(0.008, 0.008, 0.012, a), Color(0.008, 0.008, 0.012, a))
	if c.at < KvChest.HOLD:
		var k := c.at / KvChest.HOLD
		var on := smoothstep(0.7, 1.2, f._in * 1.2) * a
		f._glow(mid, 0.12, Color(METAL[kind], (0.35 + 0.15 * sin(f._t * 4.0)) * on))
		f.draw_circle(mid, h * 0.062, Color(0.02, 0.025, 0.035, 0.62 * on), true, -1.0, true)
		f.draw_arc(mid, h * 0.062, 0, TAU, 64, Color(1, 1, 1, 0.28 * on), h * 0.004, true)
		f.draw_arc(mid, h * 0.062, -PI * 0.5, -PI * 0.5 + TAU * k, 64, Color(METAL[kind], on), h * 0.009, true)
		KvSigns.draw(f, "key", mid, h * 0.030, Color(1, 1, 1, on))
		return
	var k := smoothstep(0.05, 0.55, _done_s) * a
	if k <= 0.0:
		return
	var at := got.split("/")
	var g := KvSeaChests.grade(got)
	f._fade(Rect2(0, h * 0.60, f.size.x, h * 0.40), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.01, 0.012, 0.018, 0.94 * k), Color(0.01, 0.012, 0.018, 0.94 * k))
	f._glow(Vector2(f.size.x * 0.5, h * 0.78), 0.30, Color(TINT[g], 0.24 * k))
	f._say(Vector2(f._l, h * (0.775 + 0.02 * (1.0 - k))), KvHomeFace.piece_word(at[1]) if at[0] == "wear" else look_word(at[1]), 0.105, Color(1, 1, 1, k), HORIZONTAL_ALIGNMENT_CENTER, f._r - f._l, f._wide)
	f._say(Vector2(f._l, h * 0.825), "%s · %s" % [KvHomeFace.slot_word(KvWardrobe.of(at[1]).slot) if at[0] == "wear" else KvHomeFace.arm_word(at[0]), grade_word(g)], 0.040, Color(TINT[g].lerp(Color.WHITE, 0.3), k), HORIZONTAL_ALIGNMENT_CENTER, f._r - f._l, f._bold)
	if k > 0.9:
		var w := Vector2(h * 0.300, h * 0.092)
		for q: Array in [[-1, KvHomeFace.tr_s("Keep"), "chest:away", false], [1, KvHomeFace.tr_s("Put it on") if at[0] == "wear" else KvHomeFace.tr_s("Carry it"), "chest:wear", true]]:
			var b := Rect2(Vector2(f.size.x * 0.5 + int(q[0]) * (w.x * 0.5 + h * 0.010) - w.x * 0.5, h * 0.865), w)
			f._card(b, q[2], q[3], k)
			f._say(b.position + Vector2(h * 0.014, h * 0.062), q[1], 0.046, Color(1.0, 0.90, 0.66, k) if q[3] else Color(1, 1, 1, k), HORIZONTAL_ALIGNMENT_CENTER, w.x - h * 0.028, f._bold)
