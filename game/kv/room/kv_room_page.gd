class_name KvRoomPage
extends RefCounted
## The room, drawn over the shore (chapter 66). In none yet: make one, or six letters from a friend. Inside: the modes as
## pictures, the rules as small plates (gold when they aren't as usual), everybody as a lamp in their team, and START.
## It draws with the brush of the home page (KvHomeFace) and says what was touched as "room:…".

const SIGN := {"kv_survive": "m_climb", "kv_deathmatch": "m_walk", "kv_ladder": "m_water", "kv_armoury": "m_armoury", "kv_duel": "m_duel", "kv_snipers": "m_snipers", "kv_hardcore": "m_hardcore"}
const MODES := ["kv_survive", "kv_deathmatch", "kv_ladder", "kv_armoury", "kv_duel", "kv_snipers", "kv_hardcore"]
const KEYS := ["ABCDEFGH", "JKMNPQRS", "TUVWXYZ2", "3456789"]
const SAYS_S := 3.0
const OUT_S := 3.0                       ## s: so long a face stays lit for the second touch that sends them out

var f: KvHomeFace
var r: KvLobby
var typed := ""
var asks := false                        ## the list of friends instead of the seats
var _says := ""
var _good := true
var _says_s := 0.0
var deck: KvDeckWait                     ## where the room waits, while there is one
var _sure := false                       ## one more touch: leave
var _out := ""                           ## one more touch on this face: out of the room
var _out_s := 0.0


static func of(face: KvHomeFace) -> KvRoomPage:
	var p := KvRoomPage.new()
	p.f = face
	p.r = KvLobby.kept()
	p.r.level_most = face.home.story.level
	p.r.dress = p._dress
	p.r.said.connect(p.say)
	p.r.starts.connect(p._goes)
	p.r.open()
	return p


func _dress() -> Dictionary:
	var s := f.home.story
	return {"who": s.who, "wear": s.wear.values().filter(func(k: String) -> bool: return k != ""), "set": str(f.home.purse.worn().get("set", ""))}


func gone() -> void:
	r.dress = Callable()
	r.said.disconnect(say)
	r.starts.disconnect(_goes)
	if is_instance_valid(deck):
		deck.goes = true
	deck = null


func say(words: String, good: bool) -> void:
	_says = words
	_good = good
	_says_s = SAYS_S


func step(dt: float) -> void:
	_says_s = maxf(_says_s - dt, 0.0)
	_out_s = maxf(_out_s - dt, 0.0)
	if _out_s == 0.0:
		_out = ""
	r.poll(dt)
	if r.inside() and deck == null and KvDeckWait.wanted:
		deck = KvDeckWait.of(f.home, r)
	elif not r.inside() and is_instance_valid(deck):
		deck.goes = true
		deck = null


static func mode_word(m: String) -> String:
	match m:
		"kv_survive": return KvHomeFace.tr_s("Survive")
		"kv_deathmatch": return KvHomeFace.tr_s("Team Deathmatch")
		"kv_duel": return KvHomeFace.tr_s("Duel")
		"kv_snipers": return KvHomeFace.tr_s("Snipers Only")
		"kv_hardcore": return KvHomeFace.tr_s("Hardcore")
		"kv_ladder": return KvHomeFace.tr_s("Gun Ladder")
	return KvHomeFace.tr_s("Armoury")


static func rule_word(q: String) -> String:
	match q:
		"level": return KvHomeFace.tr_s("Level")
		"team_size": return KvHomeFace.tr_s("Team")
		"bots": return KvHomeFace.tr_s("Bots")
		"bots_skill": return KvHomeFace.tr_s("Bot skill")
		"view": return KvHomeFace.tr_s("View")
		"friendly_fire": return KvHomeFace.tr_s("Friendly fire")
		"length": return KvHomeFace.tr_s("Length")
		"guns": return KvHomeFace.tr_s("Guns")
		"crates": return KvHomeFace.tr_s("Crates")
		"damage": return KvHomeFace.tr_s("Damage")
		"weather": return KvHomeFace.tr_s("Weather")
		"start": return KvHomeFace.tr_s("Start with")
		"assist": return KvHomeFace.tr_s("Aim assist")
		"crosshair": return KvHomeFace.tr_s("Crosshair")
	return ""


static func value_word(q: String, v: Variant) -> String:
	if v is bool:
		return KvHomeFace.tr_s("On") if v else KvHomeFace.tr_s("Off")
	if q == "team_size":
		return {1: KvHomeFace.tr_s("Solo"), 2: KvHomeFace.tr_s("Duo"), 4: KvHomeFace.tr_s("Squad")}.get(int(v), str(int(v)))
	if q in ["length", "crates", "damage"]:
		return "× " + str(snappedf(float(v), 0.01)).trim_suffix(".0")
	if v is int or v is float:
		return str(int(v))
	match str(v):
		"fill": return KvHomeFace.tr_s("Fill up")
		"off": return KvHomeFace.tr_s("Off")
		"only": return KvHomeFace.tr_s("Only bots")
		"normal": return KvHomeFace.tr_s("Normal")
		"easy": return KvHomeFace.tr_s("Easy")
		"hard": return KvHomeFace.tr_s("Hard")
		"free": return KvHomeFace.tr_s("Free")
		"tpp": return "TPP"
		"fpp": return "FPP"
		"all": return KvHomeFace.tr_s("All")
		"pistol": return KvHomeFace.tr_s("Pistols")
		"smg": return "SMG"
		"ar": return "AR"
		"shotgun": return KvHomeFace.tr_s("Shotguns")
		"sniper": return KvHomeFace.tr_s("Snipers")
		"none": return KvHomeFace.tr_s("None")
		"level": return KvHomeFace.tr_s("As usual")
		"clear": return KvHomeFace.tr_s("Clear night")
		"rain": return KvHomeFace.tr_s("Rain")
		"fog": return KvHomeFace.tr_s("Fog")
		"snow": return KvHomeFace.tr_s("Snowfall")
		"storm": return KvHomeFace.tr_s("Storm")
		"empty": return KvHomeFace.tr_s("Nothing")
		"dressed": return KvHomeFace.tr_s("A coat")
		"armed": return KvHomeFace.tr_s("Coat and guns")
	return str(v)


# ---------------------------------------------------------------- touched

func choose(p: PackedStringArray) -> void:
	var what := p[1]
	if what != "leave":
		_sure = false
	if what != "kick":
		_out = ""
	match what:
		"make": r.make()
		"key":
			typed = KvLobby.clean(typed + p[2])
			if typed.length() == KvLobby.LONG:
				_join()
		"rub": typed = typed.left(-1)
		"paste":
			typed = KvLobby.clean(DisplayServer.clipboard_get())
			if typed.length() == KvLobby.LONG:
				_join()
		"accept": r.accept(p[2])
		"mode": r.set_mode(p[2])
		"turn": r.turn(p[2], int(p[3]) if p.size() > 3 else 1)
		"new": r.as_new()
		"sit": r.sit(int(p[2]))
		"copy":
			DisplayServer.clipboard_set(str(r.room.get("code", "")))
			say(KvHomeFace.tr_s("Copied"), true)
		"code": r.new_code()
		"use": r.use_key(p[2])
		"ask":
			asks = not asks
			if asks:
				r.look_round()
		"invite": r.invite(p[2])
		"kick":                              # a slip of the finger throws nobody out
			if _out == p[2]:
				_out = ""
				r.kick(p[2])
			else:
				_out = p[2]
				_out_s = OUT_S
		"leave":
			if _sure:
				_sure = false
				asks = false
				r.leave()
			else:
				_sure = true
		"start":
			if await r.start():
				f.go_room()
	Haptics.buzz(14, 0.35)


func _join() -> void:
	if await r.join(typed):
		typed = ""


## Everybody of this room goes at once.
func _goes(m: Dictionary) -> void:
	f.go_online(m)


# ---------------------------------------------------------------- drawn

func draw(a: float) -> void:
	var h := f.size.y
	var dark := 1.0 - 0.75 * (deck.shine if is_instance_valid(deck) else 0.0)      # the deck is dark enough by itself
	f._fade(Rect2(0, 0, f.size.x, h), Color(0.015, 0.018, 0.026, 0.55 * a * dark), Color(0.015, 0.018, 0.026, 0.55 * a * dark), Color(0.010, 0.012, 0.018, 0.80 * a * dark), Color(0.010, 0.012, 0.018, 0.80 * a * dark))
	f._back(a)
	f._say(Vector2(f._l + h * 0.115, h * 0.122), KvHomeFace.tr_s("Room"), 0.088, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.40, f._wide)
	if r.inside():
		_inside(a)
	else:
		_outside(a)
	if _says_s > 0.0:
		var k := smoothstep(0.0, 0.3, _says_s) * a
		var w := h * 0.70
		var q := Rect2(f.size.x * 0.5 - w * 0.5, h * 0.022, w, h * 0.062)
		f._glass(q, 0.014, k)
		f._say(Vector2(q.position.x + h * 0.02, q.position.y + h * 0.043), _says, 0.032, Color(KvHomeFace.GLOW if _good else Color(1.0, 0.56, 0.42), k), HORIZONTAL_ALIGNMENT_CENTER, w - h * 0.04)


## What a finger needs, in points of this page.
func finger() -> float:
	return KvHomeFace.FINGER * KvHomeFace.dp(f.size)


## left column, right column. `least`: so wide the right one has to be.
func columns(least := 0.0) -> Array:
	var h := f.size.y
	var all := f._r - f._l - h * 0.05
	var w := minf(h * 0.86, all * 0.5)
	var right := maxf(w, minf(least, all * 0.66))
	var left := minf(w, all - right)
	return [Rect2(f._l, h * 0.162, left, h * 0.80), Rect2(f._r - right, h * 0.162, right, h * 0.80)]


func _outside(a: float) -> void:
	var h := f.size.y
	var c := columns(finger() * 8.0)
	var left: Rect2 = c[0]
	var make := Rect2(left.position, Vector2(left.size.x, h * 0.355))
	f._painting(f._pic(KvHomeFace.LOOKS + "m_climb.webp"), make, 0.024, Color(1, 1, 1, a) if f._down != "room:make" else Color(1.2, 1.15, 1.05, a), Vector2(0.5, 0.42))
	f._fade(Rect2(make.position + Vector2(h * 0.003, h * 0.14), Vector2(make.size.x - h * 0.006, make.size.y - h * 0.164)), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.01, 0.012, 0.018, 0.94 * a), Color(0.01, 0.012, 0.018, 0.94 * a))
	f._framed("card", make.grow(h * 0.003), 0.070, a)
	f._say(Vector2(make.position.x + h * 0.034, make.end.y - h * 0.082), KvHomeFace.tr_s("Make a room"), 0.074, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, make.size.x - h * 0.07, f._wide)
	var y := make.end.y - h * 0.036
	KvSigns.draw(f, "people", Vector2(make.position.x + h * 0.048, y - h * 0.011), h * 0.016, Color(KvHomeFace.GLOW, a))
	f._say(Vector2(make.position.x + h * 0.074, y), KvHomeFace.tr_s("Free for 10"), 0.032, Color(KvHomeFace.INK, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.4)
	_line(Vector2(make.end.x - h * 0.05, make.position.y + h * 0.05), a)
	f._hit(make, "room:make")
	f._say(Vector2(left.position.x, make.end.y + h * 0.060), KvHomeFace.tr_s("Invitations"), 0.034, Color(KvHomeFace.GLOW, a), HORIZONTAL_ALIGNMENT_LEFT, left.size.x, f._bold)
	y = make.end.y + h * 0.080
	var tall := maxf(finger(), h * 0.084)
	var across := 1 if y + 4.0 * tall <= left.end.y else 2      # four at most, in two rows where buttons are large
	var w := (left.size.x - h * 0.012 * (across - 1)) / across
	for i in 4:
		var q := Rect2(left.position.x + (i % across) * (w + h * 0.012), y + (i / across) * tall, w, tall - h * 0.010)
		if i >= r.invites.size():
			if i < 2:
				f._glass(q, 0.012, a * 0.45)
			continue
		var v: Dictionary = r.invites[i]
		f._card(q, "room:accept:" + str(v.id), false, a)
		var from := str(v.get("from", {}).get("username", "?"))
		var to := "%s  %d" % [mode_word(str(v.get("mode", ""))), int(v.get("people", 1))]
		if across == 1:
			f._say(Vector2(q.position.x + h * 0.026, q.get_center().y + h * 0.013), from, 0.036, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, w * 0.45, f._bold)
			f._say(Vector2(q.position.x + w * 0.52, q.get_center().y + h * 0.011), to, 0.028, Color(KvHomeFace.COLD, a), HORIZONTAL_ALIGNMENT_RIGHT, w * 0.44)
		else:
			f._say(Vector2(q.position.x + h * 0.016, q.get_center().y - h * 0.006), from, 0.036, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, w - h * 0.032, f._bold)
			f._say(Vector2(q.position.x + h * 0.016, q.get_center().y + h * 0.036), to, 0.028, Color(KvHomeFace.COLD, a), HORIZONTAL_ALIGNMENT_LEFT, w - h * 0.032)
	_pad(c[1], a)


## Is there a line to the server? A small sign says it.
func _line(p: Vector2, a: float) -> void:
	var h := f.size.y
	f._glass(Rect2(p - Vector2.ONE * h * 0.028, Vector2.ONE * h * 0.056), 0.012, a)
	if r.looking:
		f.draw_arc(p, h * 0.015, f._t * 5.0, f._t * 5.0 + 4.2, 24, Color(KvHomeFace.GLOW, a), h * 0.0034, true)
	else:
		KvSigns.draw(f, "people" if r.online() else "no_line", p, h * 0.017, Color(KvHomeFace.GLOW if r.online() else KvHomeFace.COLD, a))


## Six fields and every letter a code can have: no keyboard over half of the picture, no letters that look alike.
func _pad(c: Rect2, a: float) -> void:
	var h := f.size.y
	var gap := h * 0.012
	var w := (c.size.x - gap * 5.0) / 6.0
	var step := maxf(finger(), h * 0.118)    # from one row of keys to the next
	var last := maxf(finger() - gap, h * 0.090)
	var field := clampf(c.size.y - step * 4.0 - last - h * 0.020, h * 0.080, h * 0.130)
	for i in KvLobby.LONG:
		var q := Rect2(c.position.x + i * (w + gap), c.position.y, w, field)
		f._glass(q, 0.014, a, i < typed.length())
		f._framed("slot_on" if i == typed.length() else "slot", q.grow(h * 0.002), 0.030, a)
		if i < typed.length():
			f._say(Vector2(q.position.x, q.get_center().y + h * 0.031), typed[i], 0.092 * field / (h * 0.130), Color(1.0, 0.90, 0.68, a), HORIZONTAL_ALIGNMENT_CENTER, w, f._wide)
	var y := c.position.y + field + h * 0.020
	var cols := 8
	var kw := (c.size.x - gap * (cols - 1)) / cols
	var kh := step - gap
	for i in KEYS.size():
		var row: String = KEYS[i]
		for j in row.length():
			var id := "room:key:" + row[j]
			var q := Rect2(c.position.x + j * (kw + gap), y + i * (kh + gap), kw, kh)
			f._card(q, id, false, a)
			f._say(Vector2(q.position.x, q.get_center().y + h * 0.021), row[j], 0.058, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, kw, f._bold)
	var rub := Rect2(c.position.x + 7 * (kw + gap), y + 3 * (kh + gap), kw, kh)
	f._card(rub, "room:rub", false, a)
	KvSigns.draw(f, "undo", rub.get_center(), h * 0.021, Color(KvHomeFace.GLOW, a))
	var paste := Rect2(c.position.x, y + 4 * (kh + gap), c.size.x, last)
	f._card(paste, "room:paste", false, a)
	KvSigns.draw(f, "paper", paste.position + Vector2(h * 0.050, last * 0.5), h * 0.020, Color(KvHomeFace.GLOW, a))
	f._say(Vector2(paste.position.x + h * 0.02, paste.get_center().y + h * 0.015), KvHomeFace.tr_s("Paste code"), 0.044, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, paste.size.x - h * 0.04, f._bold)


func _inside(a: float) -> void:
	var h := f.size.y
	var c := columns()
	_code(a)
	_modes(c[0], a)
	var modes := 2.0 * maxf(finger(), h * 0.112)
	_rules(Rect2(c[0].position + Vector2(0, modes), c[0].size - Vector2(0, modes)), a)
	var right: Rect2 = c[1]
	var low := h * 0.200
	if asks:
		_ask(Rect2(right.position, right.size - Vector2(0, low)), a)
	else:
		_seats(Rect2(right.position, right.size - Vector2(0, low)), a)
	_below(right, a)


## The code as six plates, copy, another one, and the key of the room.
func _code(a: float) -> void:
	var h := f.size.y
	var code := str(r.room.get("code", ""))
	var x := f._r
	if r.local or code == "":
		var q := Rect2(x - h * 0.360, h * 0.060, h * 0.360, h * 0.070)
		f._glass(q, 0.014, a)
		KvSigns.draw(f, "telephone", q.position + Vector2(h * 0.038, h * 0.035), h * 0.018, Color(KvHomeFace.COLD, a))
		f._say(Vector2(q.position.x + h * 0.070, q.position.y + h * 0.048), KvHomeFace.tr_s("On this phone"), 0.034, Color(KvHomeFace.INK, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.27, f._bold)
		return
	var each := maxf(finger(), h * 0.082)    # from one button to the next
	for q: Array in ([["as_new", "room:code"]] if bool(r.room.get("mine", false)) else []) + [["paper", "room:copy"]]:
		x -= each
		var b := Rect2(x + h * 0.010, h * 0.058, each - h * 0.010, h * 0.072)
		f._card(b, q[1], false, a)
		KvSigns.draw(f, q[0], b.get_center(), h * 0.018, Color(KvHomeFace.GLOW, a))
	for i in range(code.length() - 1, -1, -1):
		x -= h * 0.056 + (h * 0.016 if i == 2 else 0.0)
		var b := Rect2(x, h * 0.054, h * 0.052, h * 0.080)
		f._glass(b, 0.010, a, true)
		f._say(Vector2(b.position.x, b.position.y + h * 0.061), code[i], 0.062, Color(1.0, 0.90, 0.68, a), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, f._wide)
	var kind := str(r.room.get("kv", {}).get("key", "none")) if r.room.get("kv") is Dictionary else "none"
	x -= h * 0.020
	for q: String in ["room", "master"]:
		if kind == q or kind == "none" and bool(r.room.get("mine", false)):
			var wide := maxf(finger(), h * 0.088)
			x -= wide
			var b := Rect2(x, h * 0.058, wide - h * 0.008, h * 0.072)
			f._card(b, "room:use:" + q if kind != q else "", kind == q, a)
			KvSigns.draw(f, "key", b.get_center() - Vector2(h * 0.018 if kind != q else 0.0, 0), h * 0.015, Color(Color(1.0, 0.80, 0.30) if q == "master" else Color(0.80, 0.86, 0.92), a))
			if kind != q:
				f._say(Vector2(b.get_center().x + h * 0.010, b.position.y + h * 0.048), str(int(r.keys.get(q, 0))), 0.034, Color(KvHomeFace.INK, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.03, f._bold)


func _modes(c: Rect2, a: float) -> void:
	var h := f.size.y
	var across := 4                          # two rows
	var w := (c.size.x - h * 0.012 * (across - 1)) / across
	var step := maxf(finger(), h * 0.112)
	for i in MODES.size():
		var m: String = MODES[i]
		var on := str(r.room.mode) == m
		var q := Rect2(c.position + Vector2((i % across) * (w + h * 0.012), (i / across) * step), Vector2(w, step - h * 0.010))
		var dim := 1.05 if on or f._down == "room:mode:" + m else 0.55
		f._painting(f._pic(KvHomeFace.LOOKS + SIGN[m] + ".webp"), q, 0.018, Color(dim, dim, dim, a), Vector2(0.5, 0.45))
		f._fade(Rect2(q.position + Vector2(h * 0.003, q.size.y - h * 0.072), Vector2(w - h * 0.006, h * 0.069)), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.85 * a), Color(0, 0, 0, 0.85 * a))
		f._framed("slot_on" if on else "slot", q.grow(h * 0.003), 0.032, a)
		f._say(Vector2(q.position.x + h * 0.012, q.end.y - h * 0.018), mode_word(m), 0.034, Color(Color(1.0, 0.90, 0.68) if on else KvHomeFace.INK, a), HORIZONTAL_ALIGNMENT_CENTER, w - h * 0.024, f._bold)
		if r.leads():
			f._hit(Rect2(q.position, Vector2(w, step)), "room:mode:" + m)


## Two beside each other with the word before the value; where buttons are large, more beside each other with the word above it.
## A touch on the right half goes on, one on the left half back. In a narrow plate there is only on, and after the last comes the first.
func _rules(c: Rect2, a: float) -> void:
	var h := f.size.y
	var all := r.rules_here()
	var least := maxf(finger(), h * 0.066)
	var lines := maxi(floori((c.size.y + h * 0.004) / least), 1)
	var cols := maxi(ceili(all.size() / float(lines)), 2)
	var tall := clampf(c.size.y / ceilf(all.size() / float(cols)), least, maxf(least, h * 0.090))
	var w := (c.size.x - h * 0.012 * (cols - 1)) / cols
	var above := cols > 2
	var back := w * (0.5 if above else 0.42)
	for i in all.size():
		var id: String = all[i]
		var q := Rect2(c.position + Vector2((i % cols) * (w + h * 0.012), (i / cols) * tall), Vector2(w, tall - h * 0.010))
		var gold := not r.as_usual(id)
		var shut := r.shut(id)
		f._card(q, "", false, a)
		if gold:
			f.draw_polyline(f._shut(f._cut(q, 0.014)), Color(1.0, 0.76, 0.30, 0.95 * a), h * 0.0030, true)
		if f._down.begins_with("room:turn:" + id + ":"):
			f._glass(q, 0.014, a, true)
		var y := q.get_center().y
		var ink := Color(Color(1.0, 0.82, 0.42) if gold else Color.WHITE, a * (0.45 if shut else 1.0))
		var room := h * (0.034 if r.leads() else 0.018)
		if above:
			f._say(Vector2(q.position.x + h * 0.012, y - h * 0.014), rule_word(id), 0.026, Color(KvHomeFace.INK, 0.72 * a), HORIZONTAL_ALIGNMENT_LEFT, w - h * 0.024)
			f._say(Vector2(q.position.x + h * 0.012, y + h * 0.032), value_word(id, r.value(id)), 0.036, ink, HORIZONTAL_ALIGNMENT_LEFT, w - h * 0.012 - room, f._bold)
			y += h * 0.019
		else:
			f._say(Vector2(q.position.x + h * 0.016, y + h * 0.010), rule_word(id), 0.026, Color(KvHomeFace.INK, 0.72 * a), HORIZONTAL_ALIGNMENT_LEFT, w * 0.42)
			f._say(Vector2(q.position.x + w * 0.44, y + h * 0.012), value_word(id, r.value(id)), 0.034, ink, HORIZONTAL_ALIGNMENT_RIGHT, w * 0.56 - room, f._bold)
		if not r.leads():
			continue
		if shut:
			KvSigns.draw(f, "key", Vector2(q.end.x - h * 0.019, y), h * 0.011, Color(1.0, 0.80, 0.30, 0.8 * a))
		else:
			var p := Vector2(q.end.x - h * 0.017, y)
			f.draw_polyline(PackedVector2Array([p + Vector2(-h * 0.005, -h * 0.010), p + Vector2(h * 0.005, 0), p + Vector2(-h * 0.005, h * 0.010)]), Color(KvHomeFace.GLOW, a), h * 0.0034, true)
		if minf(back, w - back) < finger() - h * 0.008:
			f._hit(Rect2(q.position, Vector2(w, tall)), "room:turn:" + id + ":1")
			continue
		f._hit(Rect2(q.position, Vector2(back, tall)), "room:turn:" + id + ":-1")
		f._hit(Rect2(q.position + Vector2(back, 0), Vector2(w - back, tall)), "room:turn:" + id + ":1")


## Each team a plate, each person a lamp with their face. A free place burns low: touch it and sit there.
func _seats(c: Rect2, a: float) -> void:
	var h := f.size.y
	var by := {}
	var mine := -1
	for p: Dictionary in r.room.members:
		var t := int(p.get("team", 0))
		by[t] = by.get(t, []) + [p]
		if KvLobby.is_me(p):
			mine = t
	var size: int = KvMatch.MODES[r.room.mode].sizes[0] if not r.room.has("team_size") else int(r.room.team_size)
	var mode := str(r.room.mode)
	var bots: int = r.many() - r.room.members.size()
	var teams: Array = [0, 1]
	var sides := KvMatch.sides_of(mode)
	if not sides:              # those with people, and one more to sit down in
		teams = by.keys()
		teams.sort()
		for t in int(r.room.teams):
			if not by.has(t):
				teams.append(t)
				break
	var each := size
	var cols := 2 if sides or each <= 2 else 1
	if not sides and each <= 2 and ceili(teams.size() / 2.0) * finger() > c.size.y - h * 0.05:
		cols = 3
	var w := (c.size.x - h * 0.012 * (cols - 1)) / cols
	var rows := ceili(teams.size() / float(cols))
	var tall := minf(c.size.y if sides else h * 0.150, (c.size.y - h * 0.05) / rows) if rows > 0 else c.size.y
	for i in teams.size():
		var t: int = teams[i]
		var q := Rect2(c.position + Vector2((i % cols) * (w + h * 0.012), (i / cols) * tall), Vector2(w, tall - h * 0.012))
		if q.end.y > c.end.y + h * 0.01:
			break
		var tint: Color = KvTally.SIDES["team%d" % t] if sides else Color(0.80, 0.60, 0.32)
		var sit := "room:sit:%d" % t if t != mine and by.get(t, []).size() < each else ""
		f._card(q, "", false, a)
		if sit != "" and f._down == sit:
			f._glass(q, 0.014, a, true)
		f.draw_line(q.position + Vector2(h * 0.012, 0), Vector2(q.end.x - h * 0.012, q.position.y), Color(tint, a), h * 0.0044, true)
		_team(q, by.get(t, []), each, tint, a, bots if sides else 0, sit)
	if bots > 0 and not sides:
		var p := Vector2(c.position.x + h * 0.03, c.end.y - h * 0.020)
		KvSigns.draw(f, "people", p, h * 0.015, Color(KvHomeFace.COLD, a))
		f._say(p + Vector2(h * 0.028, h * 0.011), KvHomeFace.tr_s("+ %d bots") % bots, 0.030, Color(KvHomeFace.COLD, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.3)


func _team(q: Rect2, people: Array, each: int, tint: Color, a: float, bots: int, sit: String) -> void:
	var h := f.size.y
	var across: int = {8: 2, 10: 5}.get(each, each)
	var down := ceili(each / float(across))
	var cell := Vector2(q.size.x / across, (q.size.y - h * 0.012) / down)
	var close := across > 4 or each == 8 or cell.x < finger() * 1.9      # many beside each other: the name stands under the face
	var z := minf(cell.y * 0.40, h * 0.036) if not close else minf(cell.x * 0.42, h * 0.032)
	for i in each:
		var at := q.position + Vector2(cell.x * (i % across), h * 0.010 + cell.y * (i / across))
		var p := at + (Vector2(cell.x * 0.5, z + h * 0.012) if close else Vector2(z + h * 0.012, cell.y * 0.5))
		if i >= people.size():
			if sit != "":
				f._hit(Rect2(at, cell), sit)
			f.draw_circle(p, z, Color(0, 0, 0, 0.45 * a), true, -1.0, true)
			f.draw_arc(p, z, 0, TAU, 32, Color(tint, (0.55 if bots > 0 else 0.28) * a), h * 0.0022, true)
			if bots > 0:
				KvSigns.draw(f, "people", p, z * 0.45, Color(tint, 0.40 * a))
			continue
		var who: Dictionary = people[i]
		var me := KvLobby.is_me(who)
		var here := bool(who.get("here", true))
		f._glow(p, z / h * 1.9, Color(1.0, 0.62, 0.26, (0.45 if here else 0.0) * a))
		f.draw_circle(p, z, Color(0.05, 0.04, 0.035, a), true, -1.0, true)
		if me:
			_round(f.home.portrait(), p, z * 0.94, Color(1.15, 1.12, 1.08, a))
		else:
			var g := KvTakedown.face("face_" + str(KvDeckWait.dress_of(who).who))      # the one who stands on the deck
			if g == null:
				g = KvTakedown.face("face_" + KvDeckWait.body_of(KvDeckWait.who_is(who)))
			if g:
				_round(g, p, z * 0.94, Color(1, 1, 1, a) if here else Color(0.40, 0.48, 0.60, a))
		f.draw_arc(p, z, 0, TAU, 40, Color(tint, a), h * (0.0040 if me else 0.0024), true)
		if bool(who.get("owner", false)):
			KvSigns.draw(f, "light", p + Vector2(z * 0.75, -z * 0.75), h * 0.011, Color(1.0, 0.82, 0.42, a))
		var name_: String = f.home.story.shown() if me else str(who.get("username", "?"))
		var kicks := r.leads() and not me and not bool(who.get("owner", false))
		var lit := kicks and _out == str(who.user_id)
		if lit:
			f.draw_circle(p, z, Color(0.10, 0.02, 0.01, 0.62 * a), true, -1.0, true)
			f.draw_arc(p, z, 0, TAU, 40, Color(1.0, 0.45, 0.30, a), h * 0.0050, true)
			KvSigns.draw(f, "no", p, z * 0.52, Color(1.0, 0.62, 0.48, a))
		if close:
			f._say(Vector2(at.x + h * 0.003, p.y + z + h * 0.030), name_, 0.024, Color(Color.WHITE if here else KvHomeFace.COLD, a), HORIZONTAL_ALIGNMENT_CENTER, cell.x - h * 0.006, f._bold)
			if kicks and not lit:
				KvSigns.draw(f, "no", p + Vector2(z * 0.8, -z * 0.7), h * 0.010, Color(1.0, 0.56, 0.42, a))
			if kicks:
				f._hit(Rect2(at.x + h * 0.003, at.y, cell.x - h * 0.006, cell.y), "room:kick:" + str(who.user_id))
			continue
		f._say(p + Vector2(z + h * 0.012, h * 0.011), name_, 0.030, Color(Color.WHITE if here else KvHomeFace.COLD, a), HORIZONTAL_ALIGNMENT_LEFT, cell.x - z * 2.0 - h * (0.070 if kicks else 0.034), f._bold)
		if kicks:
			var k := Vector2(at.x + cell.x - h * 0.028, p.y)
			KvSigns.draw(f, "no", k, h * 0.011, Color(1.0, 0.56, 0.42, a))
			var z_ := maxf(finger(), h * 0.060)
			f._hit(Rect2(at.x + cell.x - z_, p.y - minf(z_, cell.y) * 0.5, z_, minf(z_, cell.y)), "room:kick:" + str(who.user_id))


func _round(t: Texture2D, c: Vector2, z: float, tint: Color) -> void:
	if t == null:
		return
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 32:
		var d := Vector2.from_angle(TAU * i / 32.0)
		pts.append(c + d * z)
		uv.append(Vector2(0.5, 0.5) + d * 0.46)
	f.draw_colored_polygon(pts, tint, uv, t)


## Friends, those who are awake first.
func _ask(c: Rect2, a: float) -> void:
	var h := f.size.y
	if r.friends.is_empty():
		f._glass(Rect2(c.position, Vector2(c.size.x, h * 0.20)), 0.016, a)
		KvSigns.draw(f, "people" if r.online() else "no_line", c.position + Vector2(c.size.x * 0.5, h * 0.075), h * 0.034, Color(KvHomeFace.COLD, a))
		f._say(Vector2(c.position.x + h * 0.03, c.position.y + h * 0.158), KvHomeFace.tr_s("No friends yet") if r.online() else KvHomeFace.tr_s("No line to the server"), 0.034, Color(KvHomeFace.INK, a), HORIZONTAL_ALIGNMENT_CENTER, c.size.x - h * 0.06)
		return
	var tall := maxf(finger(), h * 0.078)
	var lines := maxi(int(c.size.y / tall), 1)
	var cols := 1 if r.friends.size() <= lines else 2
	var w := (c.size.x - h * 0.012 * (cols - 1)) / cols
	for i in mini(r.friends.size(), lines * cols):
		var p: Dictionary = r.friends[i]
		var on := KvLobby.awake(p)
		var q := Rect2(c.position + Vector2((i % cols) * (w + h * 0.012), (i / cols) * tall), Vector2(w, tall - h * 0.010))
		f._card(q, "room:invite:" + str(p.user_id), false, a)
		f.draw_circle(q.position + Vector2(h * 0.026, q.size.y * 0.5), h * 0.008, Color(0.56, 0.90, 0.50, a) if on else Color(KvHomeFace.INK, 0.25 * a), true, -1.0, true)
		f._say(Vector2(q.position.x + h * 0.046, q.get_center().y + h * 0.012), str(p.get("username", "?")), 0.034, Color(1, 1, 1, a if on else 0.6 * a), HORIZONTAL_ALIGNMENT_LEFT, w - h * 0.110, f._bold)
		KvSigns.draw(f, "come", Vector2(q.end.x - h * 0.034, q.get_center().y), h * 0.018, Color(KvHomeFace.GLOW, a))


## Leave, invite, START.
func _below(c: Rect2, a: float) -> void:
	var h := f.size.y
	var y := h * 0.792
	var small := Vector2(maxf(h * 0.120, finger() - h * 0.008), h * 0.130)
	for q: Array in [["leave", "room:leave", 0], ["come" if not asks else "people", "room:ask", 1]]:
		if q[1] == "room:ask" and r.local:
			continue
		var b := Rect2(Vector2(c.position.x + int(q[2]) * (small.x + h * 0.012), y), small)
		var hot: bool = q[1] == "room:leave" and _sure
		f._card(b, q[1], hot, a)
		KvSigns.draw(f, q[0], b.get_center() - Vector2(0, h * 0.014), h * 0.026, Color(Color(1.0, 0.56, 0.42) if hot else KvHomeFace.INK, a))
		f._say(Vector2(b.position.x, b.end.y - h * 0.018), KvHomeFace.tr_s("Leave") if q[2] == 0 else KvHomeFace.tr_s("Invite"), 0.026, Color(KvHomeFace.INK, 0.85 * a), HORIZONTAL_ALIGNMENT_CENTER, small.x)
	var used := small.x * (1.0 if r.local else 2.0) + h * 0.012 * (2.0 if not r.local else 1.0)
	var go := Rect2(c.position.x + used, y - h * 0.012, c.size.x - used, h * 0.165)
	if bool(r.room.get("mine", false)):
		f._enamel(go, KvHomeFace.tr_s("START"), "room:start", a)
	else:
		f._glass(go.grow(-h * 0.012), 0.016, a)
		f._say(Vector2(go.position.x + h * 0.02, go.get_center().y + h * 0.014), KvHomeFace.tr_s("The host starts"), 0.038, Color(KvHomeFace.GLOW, a * (0.75 + 0.25 * sin(f._t * 2.4))), HORIZONTAL_ALIGNMENT_CENTER, go.size.x - h * 0.04, f._bold)
