class_name KvReveal
extends KvPast
## You were right (chapter 44, 23:00, D-1775). The night of the past once more, but now with a face: first only hands in
## candlelight, then they stop, one tick, the head lifts, and it's the one you named. They look at you and say why, in
## signs. The candle goes out. While you hold the seal the world grows silent; a wrong name gives the rain back at once.

signal over

const LASTS := 11.0
const IN_S := 0.7
const STOPS_S := 4.4                      ## the hands rest
const LOOKS_S := 5.2
const SAYS_S := 6.7
const OUT_S := 10.2                       ## the candle
const NO_SKIP_S := 1.2

var night: KvNight
var who := ""
var _cam := Camera3D.new()
var _dark := ColorRect.new()
var _lens := Vector3.ZERO
var _said := false
var _ticked := false
var _held := false                        ## the silence is ours


func _ready() -> void:
	super()
	_cam.near = 0.03
	_cam.far = 200.0
	add_child(_cam)
	_dark.color = Color.BLACK
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.visible = false
	layer.add_child(_dark)
	layer.move_child(_dark, 0)            # the signs are above the dark


## Plays it to its end. `end` is called once, in the dark.
func play(person: String, end: Callable) -> void:
	who = person
	_said = false
	_ticked = false
	var c := night.case
	var board := KvPlaces.at(KvPlaces.ROOM, "c0", night.lane)
	var hand := str(c._watch.get("hand", ""))
	if hand == "":
		for q: Dictionary in KvLanePeople.ALL:
			if q.id == who:
				hand = q.hand
	over.connect(end, CONNECT_ONE_SHOT)
	night.walker.screen.enabled = false
	night.walker.screen.visible = false
	night.walker.unseen = true
	start(c.past if c.past in ["promise", "alone"] else "alone", str(c._watch.get("does", "wax")), hand, board)
	_ring.visible = false
	for n: Node3D in _things.get_children():      # the candle on the lens's side
		if n.position.x > 0.4:
			n.position.x = -0.46
			n.position.z += 0.10
	_cam.make_current()
	_dark.color.a = 1.0
	_dark.visible = true


func _process(dt: float) -> void:
	_quiet_seal()
	if not on:
		return
	_t += dt
	air.ambient_light_color = Color(0.62, 0.55, 0.48)
	air.ambient_light_energy = 0.20
	air.adjustment_saturation = lerpf(0.45, 0.78, smoothstep(LOOKS_S, SAYS_S, _t))      # the face is of today
	moon.light_energy = 0.05
	var lit := 1.0 - smoothstep(OUT_S, OUT_S + 0.12, _t)
	_candle.light_energy = lit * (1.7 + 0.20 * sin(_t * 11.0) + 0.12 * sin(_t * 23.7))
	if _here:
		room.board.visible = false
	if _t < STOPS_S:
		_play(dt, 1.0)
	else:
		if not _ticked:
			_ticked = true
			sound.tick()
			Haptics.buzz(20, 0.5)
		_hum.volume_db = -80.0
		figure.look_at_point = _cam.global_position if _t > LOOKS_S else _board
		figure.move(dt, _spot(_way, REACH), _way, Vector3.ZERO)
		if other:
			other.move(dt, other.steps.pos, _other_way, Vector3.ZERO)
	if _t > SAYS_S and not _said:
		_said = true
		var why := str(night.case.book.truth.get("why", ""))
		var name_ := ""
		for q: Dictionary in KvLanePeople.ALL:
			if q.id == who:
				name_ = q.name
		night.case.say.line(name_, KvTongue.say(why), true, KvPicture.of(why).signs)
	_film()
	if _t >= LASTS:
		finish()


## From the hands up to the eyes, slowly nearer.
func _film() -> void:
	var up := smoothstep(LOOKS_S - 0.5, SAYS_S - 0.1, _t)
	var hands := _board + Vector3.UP * 0.10
	var face := figure.bone_at("head") + Vector3.UP * 0.05
	var k := _t / LASTS
	_cam.global_position = _lens.lerp(Vector3(hands.x, _lens.y, hands.z), 0.10 * k) + Vector3.UP * 0.26 * up
	_cam.look_at(hands.lerp(face, up))
	_cam.fov = lerpf(30.0, 24.0, up) - 2.0 * k
	_dark.color.a = maxf(1.0 - smoothstep(0.1, IN_S, _t), smoothstep(OUT_S + 0.15, OUT_S + 0.5, _t))


func finish() -> void:
	if not on:
		return
	_stop(false)
	_cam.clear_current(false)
	var w := night.walker
	w.eye.make_current()
	w.unseen = false
	w.look.visible = true
	w.screen.enabled = true
	w.screen.visible = true
	create_tween().tween_property(_dark, "color:a", 0.0, 0.8)
	over.emit()


func _input(e: InputEvent) -> void:
	if on and _t > NO_SKIP_S and e is InputEventScreenTouch and e.pressed and _t < OUT_S:
		_t = OUT_S                            # a tap blows the candle out


## The longer you hold the seal, the less there is to hear.
func _quiet_seal() -> void:
	if on or night.moment.on or night.past.on:
		return
	var a := night.case.page as KvAccuse
	if a:
		_held = true
		sound.hush = a.silence()
	elif _held:
		_held = false
		sound.hush = 0.0


## This time it's a real person.
func _person(p: String, at: Vector3, way: float) -> KvBody:
	if p != "javed":                          # the one who wept stays a shade
		return super(p, at, way)
	var b := KvBody.new()
	b.who = who
	b.close_up = true
	b.steps.ground = ground
	add_child(b)
	b.place(at, way)
	b.set_meta("shade", [])
	return b


## Always the board in 3-A: they kneel between it and the door, the lens stands on the free floor by the table.
func _choose_way() -> float:
	_lens = _board + Vector3(-0.72, 0.66, -1.02)
	for way: float in [-PI / 2, -PI / 2 - 0.35, -PI / 2 + 0.35]:
		if _free(_spot(way, REACH + 0.08)):
			return way
	return -PI / 2
