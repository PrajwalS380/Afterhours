class_name KvScreen
extends Control
## The screen while playing: almost empty (piece 14, chapter 23).
## Left half: a stick that begins where the thumb lands and is only seen while it's used. Right half: look around.
## Right corner: one big button that shows what is near, and nothing when nothing is. Top corner: your level as a clock.
## It knows nothing about the world: KvHand decides, whoever owns this feeds it.

signal crouch_pressed
signal jump_pressed
signal view_pressed                      ## its own sign: from your own eyes, or from behind you. The eye never does that (D-1877)
signal lie_pressed
signal wheel_pressed                    ## the settings of the night
signal flicked(way: Vector2)             ## from the big button, when its option says "flick": x right, y down
signal fire_pressed
signal fire_let_go
signal aim_pressed
signal load_pressed
signal mode_pressed                      ## single or automatic: on the card of the gun in the hand
signal mic_pressed                       ## voices: off, team, near
signal ear_pressed
signal toss_wanted(kind: String)
signal map_pressed                      ## the small map: open the large one
signal changes(dt: float)                ## while it's being arranged, each picture
signal arranged                         ## the buttons are where they shall be: go on
signal leaves                            ## out of this night
signal flick_over                        ## that finger is up again

const STICK_ZONE := 0.45                 ## the left part of the screen
const SLIDE_OFF := 1.7                   ## × radius: further away, the finger has changed its mind
const FLICK := 0.62                      ## × radius: so far, and it was a flick
const TOUCH_MORE := 1.25                 ## a thumb may miss the picture by this much
const TELL_S := 5.0
const WORD_TIMES := 5                    ## the word is shown the first few times, then the sign is enough
const INK := Color(0.96, 0.93, 0.85)
const GLOW := Color(0.95, 0.69, 0.29)

var hand := KvHand.new()
var level := 1
var move := Vector2.ZERO                 ## x right, y forward, length ≤ 1
var sprinting := false
var enabled := true: set = _set_enabled
var mirrored := false                    ## for left-handed players
var places := KvButtons.saved()
var arranging := false: set = _set_arranging      ## the game waits, every button can be moved and made bigger
var gun := {}                            ## {rounds, holds, spare, aim, up, spread, loading} while one is in the hand, {} = none
var seen := {}                           ## verb → how often it was used

var _stick := -1
var _stick_from := Vector2.ZERO
var _stick_at := Vector2.ZERO
var _look := -1
var _look_sum := Vector2.ZERO
var _big := -1
var _low := -1
var _lean := -1                          ## the finger on the sign for looking round an edge
var _lean_s := 0.0
var _lean_was := 0
var lean := 0                            ## −1 left, 1 right: you lean that way until you tap it again, or only while you hold it (D-1993)
const HOLD_MS := 380
var voice: KvVoice                       ## set by the night
var name_of_num := Callable()            ## num → the name of who speaks
var face_of_num := Callable()            ## num → whose face that is
var voices_open := false                 ## the speaker held: who spoke tonight, each can be made silent
var _ear_at := 0
var _small := {}                         ## finger → the small sign it's on: lie, view, wheel, run
var lies := false                        ## on the belly now
var sits := false
var own_eyes := false
var runs_on := false                     ## keeps running without a thumb
var chosen := ""                         ## arranging: the sign whose size and shine the leaf in the middle shows
var wheel := KvWheel.new()
var chart := KvChart.new()              ## the small map; whoever owns the night fills its `facts`
var takedown := KvTakedown.new()       ## who felled whom
var toss_path := PackedVector2Array()   ## while the finger is on the sign: where it would go
var _toss := -1
var _care := -1
var bag := KvBag.new()                 ## what you carry: the card at the lower edge and the roll
var _leaf := -1                          ## the finger on that leaf
var _fire := -1
var _jump := -1
var _aim := -1
var _aim_s := 0.0
var _aim_was := false
var no_names := false                    ## … and without anybody's name
var no_cross := false                    ## a room without the point in the middle
var broke := false                       ## the fingers are gone because the app went away: no shot from that
var _mark := 0.0                         ## a shot has hit: 1 → 0
var _mark_hard := false
var _fps_s := 0.0
var _fps := 0
var _round := -1                         ## the finger on the eye
var _round_sum := Vector2.ZERO
var _big_from := Vector2.ZERO
var _flick := -1                         ## a finger that flicked and is still down
var _held := {}                          ## arranging: finger → where it is
var _moves := ""                         ## the button under the first finger
var _off := Vector2.ZERO                 ## the finger beside its middle
var _before := []                        ## place and size before this finger
var _spread := 0.0                       ## two fingers: how far apart at first
var _tops := -1                          ## a finger on one of the signs above
var _show := 0.0                         ## 0..1, how much of the big button is seen
var _shown := {}                         ## stays while fading out
var _shake := 0.0
var _told := []                          ## signs of the body waiting to be seen: "cold", "wet"
var _told_s := 0.0
var _clock_s := 4.0                      ## the clock is seen for a while, then rests


func _init() -> void:                    # its child from the first moment: gone with it, also when it was never shown
	chart.torn = true
	chart.visible = false
	add_child(chart)
	add_child(takedown)
	add_child(bag)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mirrored = bool(Settings.get_value("hud", "kv_left"))
	wheel.screen = self
	hand.done.connect(func(o: Dictionary) -> void: seen[o.verb] = int(seen.get(o.verb, 0)) + 1)
	hand.refused.connect(func(_o: Dictionary, why: String) -> void: _shake = 0.25 if why == "early" else 0.0)


func _notification(what: int) -> void:
	# A call comes in, the app goes to the back: no finger stays pressed.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		let_go()


func _input(e: InputEvent) -> void:
	if not enabled:
		return
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			finger_down(e.index, e.position)
		else:
			finger_up(e.index, e.position, e.canceled)
	elif e is InputEventScreenDrag:
		finger_move(e.index, e.position, e.relative)


func finger_down(i: int, p: Vector2) -> void:
	if arranging:
		_arrange_down(i, p)
		return
	if bag.finger_down(i, p):
		return
	if _on("bag", p):
		bag.open = not bag.open
		return
	for k in 2:
		if places.there("guns") and guns_card(k).grow(_r(0.004)).has_point(p):
			if bag.slot(k).is_empty():
				bag.open = not bag.open
			elif k == int(bag.has.get("hand", -1)) and gun.get("modes", false) and mode_chip(k).has_point(p):
				mode_pressed.emit()
			else:
				bag.asks.emit("slot/%d" % k, {})
			return
	if voices_open:                          # a name: silent or not. Its flag: somebody shall listen to that. Anywhere else: shut
		var row := voice_row_at(p)
		if row >= 0 and KvWhoSpoke.flag_of(voice_row(voice.spoke().find(row))).has_point(p):
			voice.report(row)
		elif row >= 0:
			voice.hush(row, not voice.silent.has(row))
		else:
			voices_open = false
		return
	if _toss < 0 and bag.thrown() != "" and _on("toss", p):
		_toss = i                                # hold it and look where it shall go; let go, and it flies; slide off, and it stays
		return
	if _care < 0 and bag.best_help() != "" and _on("care", p):
		_care = i
		bag.mend(bag.best_help())
		return
	if _big < 0 and not _shown.is_empty() and p.distance_to(big_at()) <= big_r() * float(KvPrefs.v("tap_area")):
		_big = i
		_big_from = p
		hand.press()
	elif not gun.is_empty() and _fire < 0 and (_on("big", p) or _left_fire() and _on("fire2", p)):
		_fire = i                                # and the same finger may look around while it stays
		bag.open = false
		fire_pressed.emit()
	elif not gun.is_empty() and _on("aim", p):
		_aim = i
		_aim_s = 0.0
		_aim_was = gun.aim
		if not (_aim_was and str(KvPrefs.v("ads")) == "hold"):
			aim_pressed.emit()
	elif chart.visible and _on("map", p):
		map_pressed.emit()
	elif not gun.is_empty() and _on("load", p):
		load_pressed.emit()
	elif _jump < 0 and _on("jump", p):
		_jump = i                                # at once, not when the finger goes up
		jump_pressed.emit()
	elif _round < 0 and _on("eye", p):
		_round = i
	elif _low < 0 and _on("low", p):
		_low = i                                 # at once, when the finger comes down
		crouch_pressed.emit()
	elif _lean < 0 and _on("lean", p):
		_lean = i
		_lean_s = 0.0
		_lean_was = lean
		lean = -1 if p.x < spot("lean").x else 1
	elif _small_under(p) != "":
		_small[i] = _small_under(p)
		match _small[i]:
			"lie":
				runs_on = false
				lie_pressed.emit()
			"view": view_pressed.emit()
			"mic": mic_pressed.emit()
			"ear": _ear_at = Time.get_ticks_msec()
			"run":
				runs_on = not runs_on
				_run_on()
	elif _stick < 0 and (p.distance_to(spot("stick")) <= stick_r() * 1.5 if fixed() else _on_stick_side(p)):
		_stick = i
		runs_on = false
		move = Vector2.ZERO
		sprinting = false
		_stick_from = spot("stick") if fixed() else p
		_stick_at = p
		if fixed():
			_pull_stick(p)
	elif _on_stick_side(p) and not fixed():
		pass
	elif _look < 0:
		_look = i


func fixed() -> bool:
	return str(KvPrefs.v("stick")) == "fixed"


func stick_r() -> float:
	return rad("stick") * float(KvPrefs.v("stick_size"))


func _left_fire() -> bool:
	var how := str(KvPrefs.v("fire_left"))
	return how == "always" or how == "ads" and gun.get("aim", false)


func _pull_stick(p: Vector2) -> void:
	var far := float(KvPrefs.v("sprint_pull"))
	var dead := float(KvPrefs.v("dead"))
	_stick_at = p
	var pull := (p - _stick_from) / stick_r()
	var n := pull.length()
	move = Vector2.ZERO if n < dead else (Vector2(pull.x, -pull.y) / n) * clampf((n - dead) / (1.0 - dead), 0.0, 1.0)
	sprinting = n > far and -pull.y > absf(pull.x)
	# The stick follows a thumb that wanders, so turning back is always near.
	if str(KvPrefs.v("stick")) == "follow" and n > far * 1.25:
		_stick_from = p - (p - _stick_from).limit_length(stick_r() * far * 1.25)


## A shot of mine has hit. `hard`: the head, or it was the last one.
func hit_mark(hard: bool) -> void:
	_mark = 1.0
	_mark_hard = hard


## Is that finger on this sign, and is the sign there?
func _on(id: String, p: Vector2) -> bool:
	return places.there(id) and p.distance_to(spot(id)) <= rad(id) * float(KvPrefs.v("tap_area"))


func _small_under(p: Vector2) -> String:
	for id: String in ["lie", "view", "wheel", "run", "mic", "ear"]:
		if _on(id, p):
			return id
	return ""


func _run_on() -> void:
	if _stick < 0:
		move = Vector2(0, 1) if runs_on else Vector2.ZERO
		sprinting = runs_on


func finger_move(i: int, p: Vector2, by: Vector2) -> void:
	if arranging:
		_arrange_move(i, p)
		return
	if bag.finger_move(i, p):
		return
	if i == _toss:
		_look_sum += by
		return
	if i == _care:
		return
	if i == _stick:
		_pull_stick(p)
	elif i == _look or i == _jump or i == _aim or i == _fire and KvPrefs.v("fire_drag"):
		_look_sum += by
	elif i == _round:
		_round_sum += by
	elif i == _lean:                         # slide across it: to the other side
		if absf(p.x - spot("lean").x) > rad("lean") * 0.18:
			lean = -1 if p.x < spot("lean").x else 1
	elif i == _big and hand.locked().get("flick", false):
		if p.distance_to(_big_from) > big_r() * FLICK:
			_big = -1
			_flick = i
			hand.release(true)
			flicked.emit((p - _big_from).normalized())
	elif i == _big and p.distance_to(big_at()) > big_r() * SLIDE_OFF:
		_big = -1
		hand.release(true)


func finger_up(i: int, p: Vector2, broken := false) -> void:
	if arranging:
		_arrange_up(i, p, broken)
		return
	if bag.finger_up(i, p, broken):
		return
	if i == _toss:
		_toss = -1
		if not broken and not _on("low", p) and not _on("bag", p):
			toss_wanted.emit(bag.thrown())
		return
	if i == _care:
		_care = -1
		bag.mend("")
		return
	if i == _stick:
		_stick = -1
		move = Vector2.ZERO
		sprinting = false
	elif i == _look:
		_look = -1
	elif i == _round:
		_round = -1
	elif _small.has(i):
		var id: String = _small[i]
		_small.erase(i)
		if id == "ear" and Time.get_ticks_msec() - _ear_at < HOLD_MS:
			ear_pressed.emit()
		if id == "lie" and lies and str(KvPrefs.v("prone")) == "hold":
			lie_pressed.emit()
		if id == "wheel" and not broken and p.distance_to(spot(id)) < rad(id) * SLIDE_OFF:      # when it goes up: a thumb that brushed it opens nothing
			wheel_pressed.emit()
	elif i == _jump:
		_jump = -1
	elif i == _aim:
		_aim = -1
		var how := str(KvPrefs.v("ads"))
		if (how == "hold" or how == "mix" and _aim_s > 0.28 and not _aim_was) and gun.get("aim", false):
			aim_pressed.emit()               # let go: down again
	elif i == _fire:
		_fire = -1
		fire_let_go.emit()
	elif i == _lean:
		_lean = -1
		if broken or _lean_s > 0.28 or lean == _lean_was:
			lean = 0
	elif i == _low:
		_low = -1
		if sits and str(KvPrefs.v("crouch")) == "hold":
			crouch_pressed.emit()
	elif i == _flick:
		_flick = -1
		flick_over.emit()
	elif i == _big:
		_big = -1
		hand.release(broken)


func let_go() -> void:
	bag._let_go()
	_toss = -1
	_care = -1
	if _big >= 0:
		hand.release(true)
	if _flick >= 0:
		_flick = -1
		flick_over.emit()
	if _fire >= 0:
		_fire = -1
		broke = true
		fire_let_go.emit()
		broke = false
	_aim = -1
	_stick = -1
	_jump = -1
	_round = -1
	_round_sum = Vector2.ZERO
	_look = -1
	_big = -1
	_low = -1
	_lean = -1
	lean = 0
	_small = {}
	runs_on = false
	_leaf = -1
	_look_sum = Vector2.ZERO
	move = Vector2.ZERO
	sprinting = false


func take_look() -> Vector2:
	var d := _look_sum
	_look_sum = Vector2.ZERO
	return d


## Is the finger still on the trigger? An automatic gun asks.
func fire_held() -> bool:
	return _fire >= 0 and not arranging


## The same for the finger on the eye.
func take_round() -> Vector2:
	var d := _round_sum
	_round_sum = Vector2.ZERO
	return d


func looks_round() -> bool:
	return _round >= 0


## Something is about to matter: one small sign, once, for a few seconds. Never two at the same time.
func tell(what: String) -> void:
	if what not in _told:
		_told.append(what)


func set_level(n: int) -> void:
	level = clampi(n, 1, 720)
	_clock_s = 4.0


## Level 1 is 3:17, level 720 is 3:17 once more, twelve hours later: one level is one minute.
static func level_clock(n: int) -> String:
	var m := (3 * 60 + 17 + n - 1) % 720
	return "%d:%02d" % [12 if m < 60 else floori(m / 60.0), m % 60]


func _process(delta: float) -> void:
	if arranging:
		changes.emit(delta)
	_place_chart()
	_place_takedown()
	_place_bag()
	_line(delta)
	_aim_s += delta
	_lean_s += delta
	if voice and "ear" in _small.values() and Time.get_ticks_msec() - _ear_at >= HOLD_MS and not voice.spoke().is_empty():
		voices_open = true
	_mark = maxf(_mark - delta / 0.28, 0.0)
	_fps_s -= delta
	if _fps_s <= 0.0:
		_fps_s = 0.5
		_fps = roundi(Engine.get_frames_per_second())
	if not hand.chosen.is_empty():
		_shown = hand.chosen
	var want := 1.0 if not hand.chosen.is_empty() else 0.0
	_show = move_toward(_show, want, delta / (0.12 if want > 0.0 else 0.25))
	if _show <= 0.0 and _big < 0:
		_shown = {}
	_shake = maxf(_shake - delta, 0.0)
	_clock_s = maxf(_clock_s - delta, 0.0)
	if not _told.is_empty():
		_told_s += delta
		if _told_s > TELL_S:
			_told_s = 0.0
			_told.pop_front()
	queue_redraw()


## The small map lies where its sign was put, as big and as clear as you like it.
func _place_chart() -> void:
	chart.visible = enabled and places.there("map") and chart.facts.has("at")
	if not chart.visible:
		return
	var r := rad("map")
	chart.position = spot("map") - Vector2(r, r)
	chart.size = Vector2(r, r) * 2.0
	chart.modulate.a = places.clear("map") * _shine()
	chart.px = r / float(KvPrefs.v("map_far"))
	chart.small = clampf(places.big("map"), 0.7, 1.4)
	chart.mid = Vector2(chart.facts.at.x, chart.facts.at.z)
	chart.turn = PI - float(chart.facts.yaw) if KvPrefs.v("map_turns") else float(KvChart.LANDS[chart.land].turn)
	chart.hears = bool(KvPrefs.v("map_heard"))


func _place_bag() -> void:
	var s := _safe()
	bag.visible = enabled and not arranging
	bag.shine = _shine()
	bag.calm = Settings.reduced_motion()
	var w := minf(_r(1.16), s.size.x * 0.53)
	bag.cloth = Rect2(s.get_center().x - w / 2.0, s.position.y + s.size.y * 0.475, w, s.size.y * 0.375)


func tosses_now() -> bool:
	return _toss >= 0


## Two cards on one strap. The one in the hand hangs higher and in the light.
func guns_card(k: int) -> Rect2:
	var r := rad("guns")
	var up := r * 0.16 if k == int(bag.has.get("hand", -1)) else 0.0
	var left := 1 - k if mirrored else k
	var s := _safe().size
	var long := KvButtons.reach(s.x / maxf(s.y, 1.0)) * r
	return Rect2(spot("guns") + Vector2((left - 1) * long + r * 0.10, -r - up), Vector2(long - r * 0.20, r * 1.92))


## Single or automatic: its own corner of the card.
func mode_chip(k: int) -> Rect2:
	var c := guns_card(k)
	return Rect2(c.end.x - c.size.y * 0.80, c.position.y, c.size.y * 0.80, c.size.y)


func _draw_guns() -> void:
	_sign("bag", false, "", bag.open)
	var best := bag.best_help()
	if best != "":
		_sign("care", _care >= 0, bag.sign_of(best))
		if bag.mending() > 0.0 and places.there("care"):
			draw_arc(spot("care"), rad("care") * 1.12, -PI / 2.0, -PI / 2.0 + TAU * bag.mending(), 40, GLOW, _r(0.007), true)
	var what := bag.thrown()
	if what != "":
		_sign("toss", _toss >= 0, what + "_", _toss >= 0)
		_number(spot("toss") + Vector2(rad("toss"), rad("toss")) * 0.72, bag.many(what), rad("toss") * 0.72)
	for i in toss_path.size():
		draw_circle(toss_path[i], _r(0.0045 if i < toss_path.size() - 1 else 0.012), Color(GLOW, 0.9 - 0.5 * i / 40.0), i < toss_path.size() - 1, -1.0 if i < toss_path.size() - 1 else 2.5, true)
	if not places.there("guns"):
		return
	var a := places.clear("guns") * _shine()
	var y := guns_card(0).position.y + rad("guns") * 0.10
	for q: float in [0.0, _r(0.007)]:        # the strap they hang on
		draw_line(Vector2(minf(guns_card(0).position.x, guns_card(1).position.x) - _r(0.012), y + q), Vector2(maxf(guns_card(0).end.x, guns_card(1).end.x) + _r(0.012), y + q), Color(0.33, 0.20, 0.10, 0.9 * a), _r(0.006), true)
	for k in 2:
		_card(k, a)


func _card(k: int, a: float) -> void:
	var c := guns_card(k)
	var h := c.size.y
	var d := bag.slot(k)
	var on := k == int(bag.has.get("hand", -1))
	_leather(c, a * (1.0 if on else 0.72 if not d.is_empty() else 0.45), on)
	if d.is_empty():
		KvSigns.draw(self, "arm_rifle", c.get_center(), h * 0.26, Color(INK, 0.16 * a))
		return
	var armed: bool = KvGuns.is_gun(d.kind)
	_side(str(d.kind), Rect2(c.position + Vector2(h * 0.08, h * 0.10), Vector2(c.size.x - h * (0.86 if armed else 0.16), h * 0.80)), Color(1.0, 0.96, 0.88, a) if on else Color(INK, 0.55 * a))
	if not armed:
		return
	var holds := int(KvGuns.KINDS[d.kind].get("more" if int(d.get("x", 0)) & KvGun.LONG_MAG else "holds", KvGuns.KINDS[d.kind].holds))
	var ink := Color(Color(1.0, 0.42, 0.30) if int(d.rounds) * 4 <= holds else INK, a * (1.0 if on else 0.6))
	var x := c.end.x - h * 0.84
	var modes: bool = KvGuns.KINDS[d.kind].has("one")
	draw_string(TYPE, Vector2(x, c.position.y + h * 0.48), str(d.rounds), HORIZONTAL_ALIGNMENT_CENTER, h * 0.46 if modes else h * 0.8, int(h * 0.46), ink)
	draw_string(TYPE, Vector2(x, c.position.y + h * 0.82), str(d.spare), HORIZONTAL_ALIGNMENT_CENTER, h * 0.46 if modes else h * 0.8, int(h * 0.29), Color(INK, 0.6 * a))
	if modes:
		var m := Rect2(c.end.x - h * 0.38, c.position.y + h * 0.16, h * 0.30, h * 0.68)
		draw_rect(m, Color(1.0, 0.70, 0.30, (0.22 if on else 0.08) * a))
		KvSigns.draw(self, "one" if d.get("single", false) else "many", m.get_center(), h * 0.125, Color(GLOW if on else INK, a * (1.0 if on else 0.45)))


func _number(p: Vector2, n: int, z: float) -> void:
	draw_string_outline(TYPE, p - Vector2(z, -z * 0.35), str(n), HORIZONTAL_ALIGNMENT_CENTER, z * 2.0, int(z), int(z * 0.3), Color(0, 0, 0, 0.75))
	draw_string(TYPE, p - Vector2(z, -z * 0.35), str(n), HORIZONTAL_ALIGNMENT_CENTER, z * 2.0, int(z), Color(INK, _shine()))


func _leather(r: Rect2, a: float, lit := false) -> void:
	var e := r.size.y * 0.16
	var p := PackedVector2Array([r.position + Vector2(e, 0), Vector2(r.end.x - e, r.position.y), Vector2(r.end.x, r.position.y + e), Vector2(r.end.x, r.end.y - e), r.end - Vector2(e, 0), Vector2(r.position.x + e, r.end.y), Vector2(r.position.x, r.end.y - e), r.position + Vector2(0, e)])
	draw_polygon(p, PackedColorArray([Color(0.13, 0.095, 0.065, 0.80 * a), Color(0.13, 0.095, 0.065, 0.80 * a), Color(0.10, 0.07, 0.05, 0.80 * a), Color(0.05, 0.036, 0.026, 0.84 * a), Color(0.05, 0.036, 0.026, 0.84 * a), Color(0.05, 0.036, 0.026, 0.84 * a), Color(0.05, 0.036, 0.026, 0.84 * a), Color(0.10, 0.07, 0.05, 0.80 * a)]))
	p.append(p[0])
	draw_polyline(p, Color(Color(1.0, 0.72, 0.32) if lit else Color(0.66, 0.50, 0.28), 0.9 * a), maxf(r.size.y * (0.045 if lit else 0.03), 1.2), true)


func _side(kind: String, r: Rect2, c: Color) -> void:
	var t := KvTakedown.own_face(kind)
	if t:
		var s := t.get_size() * minf(r.size.x / t.get_size().x, r.size.y / t.get_size().y)
		draw_texture_rect(t, Rect2(r.get_center() - s / 2.0, s), false, c)


func _place_takedown() -> void:
	var t := takedown
	t.visible = enabled and not arranging
	t.shows = [places.there("feed"), places.there("fell")]
	t.shine = [places.clear("feed") * _shine(), places.clear("fell") * _shine()]
	t.calm = Settings.reduced_motion()
	t.names = bool(KvPrefs.v("fell_names")) and not no_names
	var r := rad("feed")
	t.row = r * 0.92
	t.feed = Rect2(spot("feed") - Vector2(r, r), Vector2(r * 5.9, r * 2.0))
	t.at = spot("fell")
	t.tall = rad("fell") * 1.30


func big_at() -> Vector2:
	return spot("big" if gun.is_empty() else "hand")


func big_r() -> float:
	return rad("big" if gun.is_empty() else "hand")


func spot(id: String) -> Vector2:
	return _at(places.where(id))


func rad(id: String) -> float:
	return _r(places.radius(id))


func low_at() -> Vector2:
	return spot("low")


func jump_at() -> Vector2:
	return spot("jump")


func eye_at() -> Vector2:
	return spot("eye")


# ---------------------------------------------------------------- putting the buttons where you like them (D-1837)

var TYPE: Font = load("res://game/ui/type/Khand-Medium.ttf")      ## not preload, see KvSettings
const TOPS := ["go_on", "undo", "as_new", "set", "left_hand", "leave"]      ## the signs above, from the left


func _set_arranging(on: bool) -> void:
	if on == arranging:
		return
	let_go()
	arranging = on
	_held = {}
	_moves = ""
	chosen = ""
	_tops = -1
	if not on:
		places.save()
		Settings.set_value("hud", "kv_left", mirrored)
	queue_redraw()


func top_at(k: int) -> Vector2:
	var s := _safe()
	return s.position + Vector2(s.size.x * (0.5 + (k - (TOPS.size() - 1) * 0.5) * 0.075), s.size.y * 0.12)


func _arrange_down(i: int, p: Vector2) -> void:
	if _leaf >= 0:
		return
	_held[i] = p
	if _held.size() == 2 and _moves != "":
		_spread = maxf((_held.values()[0] as Vector2).distance_to(_held.values()[1]), 1.0)
		_before[1] = places.big(_moves)
		return
	if _held.size() > 1:
		return
	for k in TOPS.size():
		if p.distance_to(top_at(k)) < _r(0.062) * TOUCH_MORE:
			_tops = k
			return
	var near := INF
	for id: String in KvButtons.OF:
		var d := p.distance_to(spot(id)) / rad(id)
		if d < TOUCH_MORE and d < near:
			near = d
			_moves = id
	if _moves == "":
		_held.erase(i)
		if wheel.down(p):
			_leaf = i
		else:
			chosen = ""
	else:
		chosen = _moves
		places.note()
		_off = p - spot(_moves)
		_before = [places.where(_moves), places.big(_moves), places.big(_moves)]
		_held = {i: p}


func _arrange_move(i: int, p: Vector2) -> void:
	if i == _leaf:
		wheel.move(p)
		return
	if not _held.has(i):
		return
	_held[i] = p
	if _moves == "":
		return
	if _held.size() >= 2:
		var v := _held.values()
		places.size[_moves] = clampf(_before[1] * (v[0] as Vector2).distance_to(v[1]) / _spread, KvButtons.SMALL, KvButtons.BIG)
	elif i == _held.keys()[0]:
		_put(_moves, p - _off)


## Always whole on the screen, clear of the notch.
func _put(id: String, p: Vector2) -> void:
	var s := _safe()
	var r := rad(id) + 2.0
	p = p.clamp(s.position + Vector2(r, r), s.end - Vector2(r, r))
	var n := (p - s.position) / s.size
	places.at[id] = Vector2(1.0 - n.x if mirrored else n.x, n.y)


## From the leaf in the middle: only as big as there is room.
func resize(id: String, v: float) -> void:
	var was := [places.at.get(id), places.size.get(id)]
	var s := _safe()
	places.size[id] = clampf(v, KvButtons.SMALL, KvButtons.BIG)
	_put(id, spot(id))
	if places.under(id, s.size.x / maxf(s.size.y, 1.0)) != "":
		places.at[id] = was[0] if was[0] != null else places.BEGINS[places.set_][id][0] if places.BEGINS[places.set_].has(id) else KvButtons.OF[id][0]
		places.size[id] = was[1] if was[1] != null else 1.0


func _arrange_up(i: int, p: Vector2, broken: bool) -> void:
	if i == _leaf:
		_leaf = -1
		wheel.up()
		return
	_held.erase(i)
	if _tops >= 0:
		var k := _tops
		_tops = -1
		if not broken and p.distance_to(top_at(k)) < _r(0.062) * SLIDE_OFF:
			match TOPS[k]:
				"go_on": arranged.emit()
				"as_new":
					places.note()
					places.fresh()
					chosen = ""
				"undo":
					if places.undo():
						Haptics.buzz(16, 0.3)
				"set":
					places.use(places.set_ + 1)
					chosen = ""
				"left_hand": mirrored = not mirrored
				"leave": leaves.emit()
		return
	if _moves == "":
		return
	if not _held.is_empty():                 # the other finger may go on moving it
		_off = (_held.values()[0] as Vector2) - spot(_moves)
		return
	_put(_moves, spot(_moves))               # it may have grown over the edge
	var s := _safe()
	if places.under(_moves, s.size.x / maxf(s.size.y, 1.0)) != "":      # never one on another: back where it was
		places.at[_moves] = _before[0]
		places.size[_moves] = _before[2]
		Haptics.buzz(60, 0.6)
	_moves = ""


func _draw_arranging() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.03, 0.04, 0.42))
	var s := _safe()
	wheel.draw()
	for id: String in KvButtons.OF:
		var bad := id == _moves and places.under(id, s.size.x / maxf(s.size.y, 1.0)) != ""
		if id == "stick" and not fixed():
			continue
		var here := places.there(id)
		_disc(spot(id), rad(id), (0.35 + 0.65 * places.clear(id)) if here else 0.28, id == chosen)
		KvSigns.draw(self, KvButtons.OF[id][2], spot(id), rad(id) * 0.52, Color(Color(0.95, 0.35, 0.25) if bad else GLOW if id == chosen else INK, (0.35 + 0.6 * places.clear(id)) if here else 0.35))
		if not here:
			draw_line(spot(id) + Vector2(-0.6, 0.6) * rad(id), spot(id) + Vector2(0.6, -0.6) * rad(id), Color(0.95, 0.35, 0.25, 0.8), 3.0, true)
		if id == chosen:
			draw_arc(spot(id), rad(id) + _r(0.012), 0, TAU, 64, Color(0.95, 0.35, 0.25) if bad else GLOW, 3.0, true)
	for k in TOPS.size():
		var r := _r(0.050) * (0.92 if _tops == k else 1.0)
		_disc(top_at(k), r, 1.0, k == 0 or TOPS[k] == "left_hand" and mirrored)
		if TOPS[k] == "set":                     # four small lights: which layout
			for q in KvButtons.SETS:
				draw_circle(top_at(k) + Vector2((q - 1.5) * r * 0.42, r * 0.02), r * (0.17 if q == places.set_ else 0.11), GLOW if q == places.set_ else Color(INK, 0.35), true, -1.0, true)
		else:
			KvSigns.draw(self, TOPS[k], top_at(k), r * 0.50, Color(INK, 0.95))


## Dark wood in a brass ring, light from above on the left. `lit`: it works now.
func _disc(p: Vector2, r: float, a: float, lit := false) -> void:
	draw_circle(p, r, Color(0.060, 0.048, 0.038, 0.56 * a), true, -1.0, true)
	var w := maxf(r * 0.055, 1.5)
	draw_arc(p, r, 0, TAU, 56, Color(0.95, 0.66, 0.28, 0.95 * a) if lit else Color(0.62, 0.47, 0.26, 0.72 * a), w, true)
	draw_arc(p, r, PI * 1.02, PI * 1.62, 20, Color(1.0, 0.90, 0.66, 0.62 * a), w * 0.75, true)
	draw_arc(p, r - w * 1.3, 0, TAU, 48, Color(0, 0, 0, 0.32 * a), w * 0.7, true)


## One sign: seen, and brighter when it's on. The quiet screen shows them as faint as before.
func _sign(id: String, on: bool, picture := "", lit := false) -> void:
	if not places.there(id):
		return
	var k := places.clear(id) * _shine() * (0.42 if KvPrefs.v("hud_calm") and not on and not lit else 1.0)
	var r := rad(id) * (0.93 if on else 1.0)
	_disc(spot(id), r, k, on or lit)
	KvSigns.draw(self, picture if picture != "" else str(KvButtons.OF[id][2]), spot(id), r * 0.52, Color(GLOW if lit else INK, (1.0 if on or lit else 0.94) * k))
	_label(id)


## Microphone and speaker: struck through when off, a small picture for team or near. A ring shows that
## you are heard. Beside them who speaks now.
func _draw_voices() -> void:
	if voice == null:
		return
	for q: Array in [["mic", voice.mic], ["ear", voice.ear]]:
		var id: String = q[0]
		if not places.there(id):
			continue
		var how: int = q[1]
		var c := spot(id)
		var r := rad(id)
		var k := places.clear(id) * _shine()
		if id == "mic" and how != KvVoice.OFF:
			draw_arc(c, r * (1.06 + 0.16 * voice.level), 0, TAU, 40, Color(GLOW, (0.35 + 0.65 * voice.level) * k), r * (0.06 + 0.10 * voice.level), true)
		_disc(c, r, k, how != KvVoice.OFF and id == "mic")
		KvSigns.draw(self, id if how != KvVoice.OFF else id + "_off", c, r * 0.54, Color(INK, (0.94 if how != KvVoice.OFF else 0.55) * k))
		if how != KvVoice.OFF:
			KvWhoSpoke.reach(self, how, c + Vector2(0.72, 0.72) * r, r * 0.42, k)
		if id == "ear" and how != KvVoice.OFF and voice.cut():
			KvWhoSpoke.cut(self, c + Vector2(-0.72, 0.72) * r, r * 0.42, k)
		_label(id)
	var all := voice.spoke() if voices_open else voice.speaking()
	for i in mini(all.size(), 5):
		var row := voice_row(i)
		var n: int = all[i]
		if voices_open:
			_leather(row, 0.95)
		KvWhoSpoke.one(self, row, str(face_of_num.call(n)) if face_of_num.is_valid() else "", str(name_of_num.call(n)) if voices_open and name_of_num.is_valid() else "", voice.silent.has(n), TYPE)
		if voices_open and voice.tell.is_valid():
			KvWhoSpoke.flag(self, KvWhoSpoke.flag_of(row), voice.reported.has(n))


## Left of both signs, where no other sign lies; on their right when they stand at the left edge.
func voice_row(i: int) -> Rect2:
	var c := spot("mic") if spot("mic").x < spot("ear").x else spot("ear")
	var r := maxf(rad("mic"), rad("ear"))
	var tall := _r(0.062 if voices_open else 0.052)
	var wide := _r(0.38 if voices_open else 0.090)
	var x := c.x - r * 1.35 - wide
	if x < _safe().position.x:
		x = maxf(spot("mic").x, spot("ear").x) + r * 1.35
	return Rect2(x, maxf(c.y - r, _safe().position.y) + i * (tall + _r(0.006)), wide, tall)


func voice_row_at(p: Vector2) -> int:
	var all := voice.spoke()
	for i in mini(all.size(), 5):
		if voice_row(i).has_point(p):
			return all[i]
	return -1


func _shine() -> float:
	return float(KvPrefs.v("hud_shine"))


## The word under a sign, for whoever switched the labels on.
func _label(id: String) -> void:
	if not KvSay.words_on() or not places.there(id):
		return
	var z := int(_r(0.021))
	var at := spot(id) + Vector2(-_r(0.08), rad(id) + z * 0.95)
	draw_string_outline(TYPE, at, KvButtons.word(id), HORIZONTAL_ALIGNMENT_CENTER, _r(0.16), z, 4, Color(0, 0, 0, 0.6))
	draw_string(TYPE, at, KvButtons.word(id), HORIZONTAL_ALIGNMENT_CENTER, _r(0.16), z, Color(INK, 0.9 * _shine()))


func type() -> Font:
	return TYPE


## The line is bad: a broken wire at the top in the middle, glowing slowly. It stays two seconds more, so it doesn't flicker
## (D-2020). Without it one walks on, is set back, and thinks the game is at fault.
const LINE_STAYS_S := 2.0
var line_bad := 0.0                      ## told by the night: KvSurviveLink.bad()
var _line_s := 0.0                       ## s it is still shown
var _line_k := 0.0

func _line(dt: float) -> void:
	_line_s = LINE_STAYS_S if line_bad >= 0.5 else maxf(_line_s - dt, 0.0)
	_line_k = move_toward(_line_k, 1.0 if _line_s > 0.0 else 0.0, dt * 4.0)


func _draw_line() -> void:
	if _line_k <= 0.0:
		return
	var p := Vector2(size.x / 2.0, _safe().position.y + _r(0.075))
	var glow := 1.0 if Settings.reduced_motion() else 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.005)
	_disc(p, _r(0.042), _line_k)
	KvSigns.draw(self, "no_line", p, _r(0.026), Color(Color(0.95, 0.35, 0.25) if line_bad >= 2.0 else GLOW, _line_k * glow))


func _draw() -> void:
	if not enabled:
		return
	if arranging:
		_draw_arranging()
		return
	if _stick >= 0 or fixed() and places.there("stick"):
		var c := _stick_from if _stick >= 0 else spot("stick")
		var k := (1.0 if _stick >= 0 else 0.7) * _shine()
		draw_circle(c, stick_r(), Color(0.04, 0.04, 0.04, 0.22 * k), true, -1.0, true)
		draw_arc(c, stick_r(), 0, TAU, 56, Color(INK, 0.34 * k), maxf(_r(0.0022), 1.5), true)
		for i in 4:                              # which way is which, and that forward can go farther
			var d := Vector2.from_angle(PI / 2.0 * i - PI / 2.0)
			var tip := c + d * stick_r() * 0.86
			var side := d.orthogonal() * stick_r() * 0.09
			draw_colored_polygon(PackedVector2Array([tip, tip - d * stick_r() * 0.10 + side, tip - d * stick_r() * 0.10 - side]), Color(GLOW if sprinting and i == 0 else INK, (0.9 if sprinting and i == 0 else 0.35) * k))
		var at := c + ((_stick_at - c).limit_length(stick_r()) if _stick >= 0 else Vector2.ZERO)
		draw_circle(at, stick_r() * 0.40, Color(GLOW if sprinting else INK, 0.42 * k), true, -1.0, true)
		draw_arc(at, stick_r() * 0.40, 0, TAU, 40, Color(INK, 0.55 * k), 1.5, true)
	if _mark > 0.0:
		KvCross.mark(self, size / 2.0, _r(1.0), _mark, _mark_hard)
	if KvPrefs.v("fps"):
		draw_string_outline(TYPE, _safe().position + Vector2(_r(0.02), _r(0.04)), "FPS %d" % _fps, HORIZONTAL_ALIGNMENT_LEFT, -1, int(_r(0.028)), 4, Color(0, 0, 0, 0.6))
		draw_string(TYPE, _safe().position + Vector2(_r(0.02), _r(0.04)), "FPS %d" % _fps, HORIZONTAL_ALIGNMENT_LEFT, -1, int(_r(0.028)), Color(INK, 0.8))
	_sign("low", _low >= 0, "", sits)
	_sign("lean", _lean >= 0, "", lean != 0)
	_sign("lie", "lie" in _small.values(), "", lies)
	_sign("jump", _jump >= 0)
	_sign("eye", _round >= 0)
	_sign("view", "view" in _small.values())
	_sign("run", "run" in _small.values(), "", runs_on)
	_sign("wheel", "wheel" in _small.values())
	_draw_voices()
	_draw_line()
	_draw_guns()
	if not gun.is_empty():
		_draw_gun()
	if _show > 0.0 and not _shown.is_empty():
		_draw_big()


## The trigger with a small light for every round, the eye over the sights, the drum. A dot where it points.
func _draw_gun() -> void:
	var n := int(gun.holds)
	var ammo := str(KvPrefs.v("ammo"))
	for id: String in ["big", "fire2"]:
		if id == "fire2" and not _left_fire():
			continue
		_sign(id, _fire >= 0, "fire")
		if id == "big" and places.there(id) and ammo != "dots":
			var z := int(rad(id) * 0.36)
			var words := "%d / %d" % [gun.rounds, gun.spare]
			var at := spot(id) + Vector2(-rad(id), rad(id) * 0.80)
			draw_string_outline(TYPE, at, words, HORIZONTAL_ALIGNMENT_CENTER, rad(id) * 2.0, z, int(z * 0.30), Color(0, 0, 0, 0.7))
			draw_string(TYPE, at, words, HORIZONTAL_ALIGNMENT_CENTER, rad(id) * 2.0, z, Color(Color(1.0, 0.42, 0.30) if int(gun.rounds) * 4 <= n else INK, _shine()))
		if id == "big" and places.there(id) and ammo != "count":
			for i in n:
				var q := spot(id) + Vector2.from_angle(-PI / 2.0 + TAU * i / n) * (rad(id) + _r(0.015))
				draw_circle(q, _r(0.0065 if n < 12 else 0.0045 if n <= 45 else 0.0030), Color(GLOW, 0.95) if i < int(gun.rounds) else Color(INK, 0.22))
	_sign("aim", false, "", gun.aim)
	if int(gun.rounds) < n and int(gun.spare) > 0:
		_sign("load", false, "", gun.loading or int(gun.rounds) == 0)
	if float(gun.ads) < 0.5 and not gun.loading and _round < 0 and not no_cross:      # over the sights there are real sights
		KvCross.draw(self, size / 2.0, _r(1.0), float(gun.spread), 0.5 + 0.5 * float(gun.up))


func _draw_big() -> void:
	var p := big_at() + Vector2(sin(_shake * 60.0) * _r(0.01) * signf(_shake), 0)
	var r := big_r() * (0.92 if hand.is_down() else lerpf(0.85, 1.0, _show))
	draw_circle(p, r, Color(0.02, 0.07, 0.08, 0.42 * _show))
	draw_arc(p, r, 0, TAU, 64, Color(INK, 0.55 * _show), 2.0, true)
	if float(_shown.get("hold", 0.0)) > 0.0:
		draw_arc(p, r + _r(0.012), 0, TAU, 64, Color(GLOW, 0.2 * _show), _r(0.007), true)
		if hand.progress() > 0.0:
			draw_arc(p, r + _r(0.012), -PI / 2, -PI / 2 + TAU * hand.progress(), 64, Color(GLOW, 0.95), _r(0.009), true)
	KvSigns.draw(self, _shown.verb, p, r * 0.52, Color(INK, 0.95 * _show))
	if KvSay.words_on():
		var s := int(_r(0.034))
		draw_string(get_theme_default_font(), p + Vector2(-r * 2, -r - _r(0.022)), KvSigns.word(_shown.verb), HORIZONTAL_ALIGNMENT_CENTER, r * 4, s, Color(INK, 0.85 * _show))


func _set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		let_go()
	queue_redraw()


func _on_stick_side(p: Vector2) -> bool:
	var x := p.x / maxf(size.x, 1.0)
	return x > 1.0 - STICK_ZONE if mirrored else x < STICK_ZONE


func _r(share: float) -> float:
	return share * maxf(size.y, 1.0)


func _safe() -> Rect2:
	var k := SafeArea.current(size)
	return Rect2(k.left, k.top, size.x - k.left - k.right, size.y - k.top - k.bottom)


func _at(n: Vector2) -> Vector2:
	var c := _safe()
	return c.position + Vector2(1.0 - n.x if mirrored else n.x, n.y) * c.size
