class_name KvSleeper
extends Node3D
## Who carries the note comes to the fire and falls asleep (chapter 44, 7:00 and 7:30, D-1768). A corner of paper shows
## in the coat pocket. Listen: while the breath is deep a hand can take it. Between two breaths he stirs, and a hand in
## his pocket then wakes him: the old question with its three answers. Nothing here is said in words.

const SEAT := Vector2(22.95, -13.45)     ## x, z beside the fire
const WAY := [Vector2(13.6, 7.6), Vector2(13.6, 12.7), Vector2(20.8, 14.1), Vector2(22.95, 13.45)]      ## metres uphill, metres north: out of Crab Alley, along the court
const COMES_S := 9.0                     ## after your tea …
const OR_S := 26.0                       ## … or after Farid saw you, tea or not
const NODS_S := 2.6
const DEEP_S := 3.4
const STIRS_S := 1.3
const TAKES_S := 1.6
const LEAVES_S := 5.0
const FRIENDS_S := 4.5                   ## then somebody whistles (KvChase)
const RATE := 22050

static var _bank := {}

var night: KvNight
var state := ""                          ## "", comes, nods, sleeps, awake, leaves
var who := ""
var taken := false
var done := false                        ## tonight
var _called := false                     ## his two friends are
var _t := 0.0
var _paper := MeshInstance3D.new()
var _voice := AudioStreamPlayer3D.new()


func _ready() -> void:
	var b := BoxMesh.new()
	b.size = Vector3(0.075, 0.105, 0.002)
	_paper.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.93, 0.89, 0.78)
	m.emission_enabled = true
	m.emission = Color(0.93, 0.80, 0.55)
	m.emission_energy_multiplier = 0.25
	_paper.material_override = m
	_paper.visible = false
	_paper.top_level = true
	add_child(_paper)
	if _bank.is_empty():
		_bank = {"deep": make_snore()}
	_voice.bus = KvSound.WORLD
	_voice.unit_size = 2.2
	_voice.stream = _bank.deep
	add_child(_voice)


func new_night() -> void:
	_go()
	done = false
	taken = false
	_called = false


func deep() -> bool:
	return state == "sleeps" and fmod(_t, DEEP_S + STIRS_S) < DEEP_S


func options() -> Array:
	if state != "sleeps" or taken or who != night.case.carrier:
		return []
	return [{"id": "sleeper", "at": _pocket(), "verb": "take", "reach": 1.7, "hold": TAKES_S, "first": 1}]


## The hand was slow enough and quick enough.
func take() -> void:
	if state != "sleeps" or taken or who != night.case.carrier:
		return
	taken = true
	_paper.visible = false
	Haptics.buzz(40, 0.5)
	night.case._note(who)


func _process(dt: float) -> void:
	if state == "":
		_might_come()
		return
	if night.moment.on:
		return
	_t += dt
	if not _called and state != "leaves" and (taken or who != night.case.carrier):      # however you got it
		_called = true
		if night.chase.soon < 0.0:
			night.chase.soon = FRIENDS_S
	var r: KvResident = night.folk.people[who]
	var b: KvBody = night.folk.bodies.get(who)
	var f := night.fire
	match state:
		"comes":
			if not r.where(night.minute).walking and (b == null or Vector2(b.global_position.x - SEAT.x, b.global_position.z - SEAT.y).length() < 0.4):
				state = "nods"
				_t = 0.0
		"nods", "sleeps":
			if night.minute > float(r._away.get("until", 0.0)):
				_stay(r)                             # he only answered
			if state == "nods" and _t > NODS_S:
				state = "sleeps"
				_t = 0.0
			elif state == "sleeps":
				_sleep(dt)
		"awake":
			if _t > LEAVES_S and night.case._busy_with == "" and not night.case.holdup.deal_of(KvCaseNight.ME):
				_leave(r)
		"leaves":
			if not r.where(night.minute).walking:
				_go()
				return
	if b:
		var sits := state in ["nods", "sleeps"]
		if b.coat == null:
			b.put_on(Color(0.24, 0.19, 0.14))       # too large, and not his
		b.sit = move_toward(b.sit, 1.0 if sits else 0.0, dt * 1.2)
		b.asleep = move_toward(b.asleep, (1.0 if deep() else 0.45) if state == "sleeps" else 0.0, dt * (1.0 if state == "sleeps" and deep() else 2.4))
		_paper.visible = not taken and who == night.case.carrier and state != "leaves"
		_paper.global_transform = Transform3D(b.global_basis * Basis(Vector3.BACK, 0.35) * Basis(Vector3.UP, 0.5), _pocket())
	else:
		_paper.visible = false
	if state != "leaves" and f._far() > KvFire.LEFT + 2.0:
		_go()


func _sleep(_dt: float) -> void:
	var k := fmod(_t, DEEP_S + STIRS_S)
	if k < DEEP_S and not _voice.playing and k < 0.4:
		_voice.global_position = _pocket() + Vector3.UP * 0.6
		_voice.play()
	var hand := night.walker.screen.hand
	if k > DEEP_S + 0.35 and not taken and hand.is_down() and str(hand._locked.get("id", "")) == "sleeper":
		wake()
	elif who != night.case.carrier and not taken:
		wake()                                       # he told you himself


## A hand in his pocket. Now you have to say something.
func wake() -> void:
	if state != "sleeps" and state != "nods":
		return
	state = "awake"
	_t = 0.0
	Haptics.buzz(60, 0.8)
	if who == night.case.carrier:
		night.case.talk(who)


func _might_come() -> void:
	var f := night.fire
	var c := night.case
	if done or not f.here or not f.met or night.link != null or c.carrier in ["", "farid"] or not night.folk.people.has(c.carrier) or night.chase.state != "":
		return
	if not (f.drunk and f._t > COMES_S) and not (not f.drunk and f._t > OR_S):
		return
	if night.folk.at(c.carrier).distance_to(night.walker.body.global_position) < 9.0:
		return                                       # nobody vanishes before your eyes
	done = true
	who = c.carrier
	state = "comes"
	_t = 0.0
	var r: KvResident = night.folk.people[who]
	r._away = {"from": night.minute, "until": night.minute + 60.0, "to": WAY[-1], "doing": "sleep", "start": WAY[0], "way": PackedVector2Array(WAY)}
	night.folk.face[who] = atan2(KvFire.AT.x - SEAT.x, KvFire.AT.y - SEAT.y)
	night.folk.again(who)


func _stay(r: KvResident) -> void:
	r._away = {"from": night.minute, "until": night.minute + 60.0, "to": WAY[-1], "doing": "sleep", "start": WAY[-1]}


func _leave(r: KvResident) -> void:
	state = "leaves"
	var back := PackedVector2Array(WAY)
	back.reverse()
	r._away = {"from": night.minute, "until": night.minute + 60.0, "to": back[-1], "doing": "wait", "start": back[0], "way": back}


## Back into the timetable, out of sight.
func _go() -> void:
	if who != "":
		night.folk.face.erase(who)
		night.folk.people[who]._away = {}
		night.folk.again(who)
	who = ""
	state = ""
	_paper.visible = false


## The right side of the coat, a little out of it.
func _pocket() -> Vector3:
	var b: KvBody = night.folk.bodies.get(who)
	if b == null:
		return Vector3(SEAT.x, KvLanePlan.COURT + 0.4, SEAT.y)
	return b.bone_at("spine05") + b.global_basis * Vector3(-0.235, 0.085, 0.03)


## In, a stop, out: deep and a little rough.
static func make_snore() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var v := PackedFloat32Array()
	v.resize(int(RATE * 2.9))
	var low := 0.0
	var mid := 0.0
	for i in v.size():
		var t := float(i) / RATE
		var s := rng.randf_range(-1, 1)
		low += (s - low) * 0.09
		mid += (s - mid) * 0.22
		var into := smoothstep(0.0, 0.5, t) * smoothstep(1.25, 0.95, t)
		var out := smoothstep(1.5, 1.8, t) * smoothstep(2.9, 2.0, t)
		var rough := 0.55 + 0.45 * pow(absf(sin(PI * 27.0 * t + 0.6 * sin(TAU * 3.0 * t))), 3.0)
		v[i] = low * 1.5 * into * rough + (mid - low) * 0.5 * out
	return KvFire._wav(v)
