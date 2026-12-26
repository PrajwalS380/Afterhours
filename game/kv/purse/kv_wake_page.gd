class_name KvWakePage
extends RefCounted
## The page of a Living gun (chapter 67). You hold it beside this; around its sign burn the powers that are awake. Two that
## could wake glimmer. Touch one and the gun shows what it does; then you choose.

const SHOW_S := 3.2

var f: KvHomeFace
var p := KvPurse.kept()
var id := ""
var chosen := ""
var _s := -1.0                           ## s since it began to show itself
var _shots := 0
var runs := 1.0                          ## 0: it stands, for a picture
var _nest: KvNest
var _order := 0
var _woke_s := 9.0


static func of(face: KvHomeFace) -> KvWakePage:
	var q := KvWakePage.new()
	q.f = face
	var gun: String = face.home.story.carry
	q.id = gun + "/" + str(q.p.on.get(gun, ""))
	return q


func living() -> KvLiving:
	var g := f.home.you.held as KvGunShape
	return g.living if g else null


func design() -> int:
	return KvWakings.colours(p, id)


func choose(q: PackedStringArray) -> void:
	match q[1]:
		"show": show(q[2])
		"wake":
			_order += 1
			if KvWakings.wake(p, id, chosen, "wake:%d:%d:%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec(), _order]) == "":
				p.save()
				stop()
				f.home.hold()
				_woke_s = 0.0
				show(chosen)
				Haptics.buzz(60, 0.9)
				return
		"colour":
			stop()
			p.design[id] = clampi(int(q[2]), 0, 2)
			p.save()
			f.home.hold()
	Haptics.buzz(16, 0.35)


func show(power: String) -> void:
	stop()
	chosen = power
	var l := living()
	if l == null:
		return
	l.powers = KvWakings.woken(p, id) + [power]
	l.set_process(false)                     # for a moment this page is its heart
	_s = 0.0
	_shots = 0
	var you := f.home.you.global_position
	match power:
		"nest":
			_nest = KvGunLook.nest(id.get_slice("/", 1), design())
			f.home.add_child(_nest)
			_nest.global_position = you + Vector3(0.10, 0.0, -1.10)
			_nest.global_position.y = f.home.land.ground(_nest.global_position.x, _nest.global_position.z)
		"soul":
			f.home.add_child(KvGunLook.soul(id.get_slice("/", 1), you + Vector3(0.4, -1.2, -1.6), 0.8, design()))


func stop() -> void:
	_s = -1.0
	if is_instance_valid(_nest):
		_nest.queue_free()
	_nest = null
	var l := living()
	if l:
		l.powers = KvWakings.woken(p, id)
		l.loads(0.0)
		l.rises(0.0)
		l.beats(69.0)
		l.set_process(true)


func step(dt: float) -> void:
	_woke_s += dt
	dt *= runs
	var l := living()
	if _s < 0.0 or l == null:
		return
	_s += dt
	if _s >= SHOW_S:
		stop()
		return
	var k := _s / SHOW_S
	var beat := fposmod(_s * (2.4 if chosen == "breath" else 1.15), 1.0)
	l.lives(dt, clampf(exp(-beat * 9.0) + 0.6 * exp(-absf(beat - 0.28) * 14.0), 0.0, 1.0), l.global_basis.inverse() * (Vector3.DOWN if chosen != "breath" else Vector3(sin(_s * 3.0), -1.0, 0.0)))
	match chosen:
		"rising":
			l.rises(sin(PI * k))
			l.grown(int(k * 6.0))
		"hands": l.loads(smoothstep(0.05, 0.40, k) * smoothstep(0.85, 0.55, k))
		"nest":
			if is_instance_valid(_nest):
				_nest.opens(smoothstep(0.15, 0.55, k))
				if k > 0.72:
					_nest.empty()
		"voice", "touch":
			if _shots < 4 and _s > 0.25 + _shots * 0.62:
				_shots += 1
				var from := (f.home.you.held as KvGunShape).to_global((f.home.you.held as KvGunShape).place("muzzle"))
				var way := l.global_basis.y.normalized()
				if chosen == "voice":
					l.fired()
					f.home.add_child(KvGunLook.line(l.kind, from, from + way * 6.0, design()))
				else:
					var at := f.home.you.global_position + Vector3(0.35 + 0.14 * _shots, 0.0, -0.9)
					at.y = f.home.land.ground(at.x, at.z) + 0.03
					f.home.add_child(KvGunLook.touch(l.kind, at, Vector3.UP, design()))


func draw(r: Rect2, a: float) -> void:
	var h := f.size.y
	if not KvWakings.is_living(id):
		return
	KvChestPage.purse(f, p, Vector2(r.end.x, h * 0.065), a)
	var has := KvWakings.woken(p, id)
	var two := KvWakings.offered(p, id)
	var light := Color(str(KvLiving.KINDS[id.get_slice("/", 1)].designs[design()].light_c))
	var foot := h * 0.190
	var mid := Vector2(r.get_center().x, r.position.y + (r.size.y - foot) * 0.5)
	var out := Vector2(minf(r.size.x * 0.5 - h * 0.075, h * 0.36), (r.size.y - foot) * 0.5 - h * 0.062)
	f._glow(mid, 0.26, Color(light, (0.22 + 0.30 * exp(-2.0 * _woke_s)) * a))
	var sign_ := KvGunLook.sign(id.get_slice("/", 1))
	var w := Vector2(out.x * 1.42, out.x * 1.42 * 160.0 / 512.0)
	f.draw_texture_rect(sign_, Rect2(mid - w * 0.5, w), false, Color(light.lerp(Color.WHITE, 0.5), a))
	var all := KvLiving.POWERS
	for i in all.size():
		var u := TAU * (i + 0.5) / all.size() - PI * 0.5
		var c := mid + Vector2(cos(u), sin(u)) * out
		var on: bool = all[i] in has
		var may: bool = all[i] in two
		var pick: bool = all[i] == chosen
		var beat := 0.5 + 0.5 * sin(f._t * 3.2 + i)
		if on or may or pick:
			f._glow(c, 0.070, Color(light, (0.55 if on else 0.18 + 0.22 * beat) * a))
		f.draw_circle(c, h * 0.034, Color(0.020, 0.028, 0.040, 0.88 * a), true, -1.0, true)
		f.draw_arc(c, h * 0.034, 0, TAU, 40, Color(light if on or pick else Color.WHITE, (1.0 if pick else 0.75 if on else 0.30 + 0.35 * beat if may else 0.16) * a), h * (0.005 if pick else 0.0032), true)
		if on:
			f._flame(c + Vector2(0, h * 0.004), h * 0.016, a)
		else:                                # an unlit wick
			f.draw_line(c + Vector2(0, h * 0.014), c - Vector2(0, h * 0.006), Color(1, 1, 1, (0.75 if may else 0.28) * a), h * 0.004, true)
		f._say(Vector2(c.x - h * 0.085, c.y + h * 0.062), KvWakings.power_word(all[i]), 0.028, Color(1, 1, 1, (1.0 if on or may or pick else 0.45) * a), HORIZONTAL_ALIGNMENT_CENTER, h * 0.170, f._bold)
		f._hit(Rect2(c - Vector2(h * 0.050, h * 0.042), Vector2(h * 0.100, h * 0.106)), "wakes:show:" + all[i])
	if chosen == "flame" and _s >= 0.0:
		KvGunLook.flame(id.get_slice("/", 1), f, mid + Vector2(w.x * 0.42, h * 0.075), mid + Vector2(-w.x * 0.42, h * 0.075), clampf(_s / 1.6, 0.0, 1.0), a, design())
	_foot(Rect2(r.position.x, r.end.y - foot, r.size.x, foot), two, a)


func _foot(r: Rect2, two: Array, a: float) -> void:
	var h := f.size.y
	for i in 3:                              # its three colours
		var d: Dictionary = KvLiving.KINDS[id.get_slice("/", 1)].designs[i]
		var c := Vector2(r.position.x + h * (0.045 + 0.082 * i), r.position.y + h * 0.048)
		var q := PackedVector2Array()
		for j in 25:
			q.append(c + Vector2.from_angle(PI * j / 24.0 + PI * 0.75) * h * 0.027)
		f.draw_circle(c, h * 0.027, Color(Color(str(d.metal_c)), a), true, -1.0, true)
		f.draw_colored_polygon(q, Color(Color(str(d.enamel_c)), a))
		if i == design():
			f.draw_arc(c, h * 0.036, 0, TAU, 40, Color(KvHomeFace.GLOW, a), h * 0.0042, true)
		f._hit(Rect2(c - Vector2.ONE * h * 0.040, Vector2.ONE * h * 0.080), "wakes:colour:%d" % i)
	var n := KvWakings.woken(p, id).size()
	if n >= KvWakings.NIGHTS.size():
		return
	var due := KvWakings.due(p, id) > 0
	var left := KvWakings.nights_left(p, id)
	var need: int = KvWakings.NIGHTS[n]
	var y := r.position.y + h * 0.100
	if not due:                              # the way to the next one, by playing
		KvSigns.draw(f, "moon", Vector2(r.position.x + h * 0.030, y + h * 0.042), h * 0.020, Color(1, 1, 1, a))
		f._bar(Rect2(r.position.x + h * 0.066, y + h * 0.036, r.size.x * 0.34, h * 0.012), 1.0 - float(left) / need, a)
		f._say(Vector2(r.position.x + h * 0.080 + r.size.x * 0.34, y + h * 0.054), "%d/%d" % [need - left, need], 0.034, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.12, f._bold)
	if chosen not in two:
		return
	var may := due or p.moti >= KvWakings.MOTI
	var b := Rect2(r.end.x - h * 0.270, y, h * 0.270, h * 0.086)
	f._card(b, "wakes:wake" if may else "", may, a)
	f._say(b.position + Vector2(h * 0.016, h * 0.058), KvHomeFace.tr_s("Wake"), 0.042, Color(1.0, 0.90, 0.66, a) if may else Color(1, 1, 1, 0.5 * a), HORIZONTAL_ALIGNMENT_CENTER, b.size.x - h * (0.032 if due else 0.130), f._bold)
	if not due:
		KvChestPage.coin(f, "moti", Vector2(b.end.x - h * 0.086, b.get_center().y), 0.040, a)
		f._say(Vector2(b.end.x - h * 0.062, b.position.y + h * 0.057), str(KvWakings.MOTI), 0.038, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.05, f._bold)
