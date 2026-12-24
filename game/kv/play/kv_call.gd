class_name KvCall
extends Node3D
## The telephone in the stair hall (chapter 44, 18:00, D-1774). Once your first clue hangs on the boards it rings when you
## pass. Lift it: a far sea, and somebody whistles the story's melody with its flat note. A click. Then something falls
## where a clue lies. Nobody speaks, nothing is written. In her ten minutes Mrs D'Souza holds the handset herself.

const BOX := Vector3(17.67, 1.55, -2.95)       ## y above the hall's floor
const HEARS := 15.0                            ## m: near enough to go and look
const RINGS_S := 24.0                          ## eight times
const AGAIN_S := 70.0
const TIMES := 3                               ## a night
const LONG_S := 12.0
const LETS_GO := 1.9                           ## m from the box
const RATE := 22050

static var _bank := {}
static var _task := -1

var night: KvNight
var state := ""                                ## "", rings, talks
var rung := 0
var answered := false
var _t := 0.0
var _duck := 0.0
var _after := -1.0
var _bell := AudioStreamPlayer3D.new()
var _ear := AudioStreamPlayer.new()
var _handset := MeshInstance3D.new()
var _holder: KvBody                            ## whose hand it is in


func _ready() -> void:
	_bell.bus = KvSound.WORLD
	_bell.unit_size = 5.0
	_bell.max_distance = 60.0
	add_child(_bell)
	add_child(_ear)
	_bell.global_position = at()
	_handset.mesh = KvTelephone.handset_mesh()
	_handset.material_override = KvThings.material()
	_handset.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_handset.top_level = true
	_handset.visible = false
	add_child(_handset)
	if _task < 0 and _bank.is_empty():
		_task = WorkerThreadPool.add_task(_make_all)
	night.walker.screen.hand.done.connect(func(o: Dictionary) -> void:
		if str(o.id) == "telephone":
			answer())


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func _make_all() -> void:
	var all := {"bell": make_bell(), "line": make_line()}
	(func() -> void: _bank = all).call_deferred()


func new_night() -> void:
	hang_up()
	rung = 0
	answered = false
	_t = 0.0
	_after = -1.0


func at() -> Vector3:
	return Vector3(BOX.x, night.lane.plan.plot("N3").floor + BOX.y, BOX.z)


func options() -> Array:
	return [{"id": "telephone", "at": at(), "verb": "telephone", "reach": 1.5, "first": 1}] if state == "rings" else []


func _process(dt: float) -> void:
	_t += dt
	var phone := night.lane.telephone
	if phone == null:
		return
	if _after > 0.0:
		_after -= dt
		if _after <= 0.0 and "clatter" in night.offers.possible():
			night.offers.offer("clatter")
	var gone := night.moment.on or night.in_past()
	match state:
		"":
			if not gone and _would_ring():
				state = "rings"
				_t = 0.0
				rung += 1
				phone.ring(RINGS_S)
				_bell.stream = _bank.bell
				_bell.play()
				night.heard.hear("telephone", at(), 0.8)
		"rings":
			if gone or _t > RINGS_S:
				_quiet()
		"talks":
			if gone or _t > LONG_S or night.walker.body.global_position.distance_to(at() - Vector3.UP * BOX.y) > LETS_GO:
				hang_up()
				if not gone:
					_after = 1.6
	var want := 0.7 if state == "talks" else 0.0
	if _duck != want:
		_duck = move_toward(_duck, want, dt * 1.4)
		if not gone:
			night.sound.hush = _duck
	_hold(dt, phone)


## You have hung up something, you go your way, and nobody stands before it.
func _would_ring() -> bool:
	if answered or rung >= TIMES or _bank.is_empty() or night.case.book.cards.is_empty() or (rung > 0 and _t < AGAIN_S):
		return false
	if night.corner.sitting != "" or night.fire.sitting or night.chase.state != "" or night.edge.on or night.case.page != null or night.wake.is_on():
		return false
	var me := night.walker.body.global_position
	var far := _flat(me)
	return far < HEARS and far > 3.0 and me.y < at().y + 1.6 and night.folk.people.keys().all(func(id: String) -> bool: return _flat(night.folk.at(id)) > 1.6)      # Farid serves 1.9 m from it, behind the wall


func _flat(p: Vector3) -> float:
	return Vector2(p.x - BOX.x, p.z - BOX.z).length()


func answer() -> void:
	if state != "rings":
		return
	_quiet()
	state = "talks"
	_t = 0.0
	answered = true
	Haptics.buzz(25, 0.5)
	_ear.stream = _bank.line
	_ear.play()


func hang_up() -> void:
	if state == "rings":
		_quiet()
	elif state == "talks":
		state = ""
		_t = 0.0
		_ear.stop()


func _quiet() -> void:
	state = ""
	_t = 0.0
	_bell.stop()
	night.lane.telephone.ring(0.0)


## The handset in somebody's hand, at the ear. The cradle is empty then.
func _hold(dt: float, phone: KvTelephone) -> void:
	var mine := night.walker.look
	mine.phone = move_toward(mine.phone, 1.0 if state == "talks" else 0.0, dt * 3.0)
	var her: KvBody = night.folk.bodies.get("dsouza")
	if her:
		var w: Dictionary = night.folk.people.dsouza.where(night.minute)
		var talks: bool = not w.walking and w.doing == "telephone" and state == ""
		her.phone = move_toward(her.phone, 1.0 if talks else 0.0, dt * 2.0)
	_holder = mine if mine.phone > 0.5 else her if her and her.phone > 0.5 else null
	phone.lift(_holder != null)
	_handset.visible = _holder != null and not (_holder == mine and night.walker.eye.first_person)
	if _holder:
		_handset.global_transform = _holder.at_ear()


# ---------------------------------------------------------------- the sounds, made here

## Two short ones at the end of each three seconds, as KvTelephone.ring trembles.
static func make_bell() -> AudioStreamWAV:
	var v := PackedFloat32Array()
	v.resize(RATE * 3)
	for from: float in [2.0, 2.6]:
		for i in 8:
			var start := int((from + i * 0.05) * RATE)
			var hz := 1420.0 if i % 2 else 1130.0
			for k in mini(int(0.5 * RATE), v.size() * 2):
				var t := float(k) / RATE
				v[(start + k) % v.size()] += 0.20 * exp(-t * 9.0) * minf(t * 1500.0, 1.0) * (sin(TAU * hz * t) + 0.35 * sin(TAU * hz * 2.76 * t) * exp(-t * 7.0))
	var w := KvFire._wav(v)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = v.size()
	return w


## A far sea in an old wire, the melody, a breath, a click.
static func make_line() -> AudioStreamWAV:
	var tune := KvOffers.make("whistle").data
	var rng := RandomNumberGenerator.new()
	rng.seed = 316
	var v := PackedFloat32Array()
	v.resize(int(RATE * LONG_S))
	var low := 0.0
	var mid := 0.0
	var thin := 0.0
	var before := 0.0
	for i in v.size():
		var t := float(i) / RATE
		var s := rng.randf_range(-1, 1)
		low += (s - low) * 0.05
		mid += (s - mid) * 0.25
		var x := low * (0.9 + 0.7 * sin(TAU * t / 5.3)) + 0.035 * s
		x += (mid - low) * 0.55 * smoothstep(9.2, 9.6, t) * smoothstep(10.5, 9.9, t)
		var j := i - int(2.6 * RATE)
		if j >= 0 and j * 2 < tune.size() - 1:
			x += tune.decode_s16(j * 2) / 32768.0 * 0.55
		thin = 0.93 * (thin + x - before)              # a small speaker has no low notes
		before = x
		v[i] = thin * smoothstep(0.0, 0.25, t) * (1.0 if t < 10.9 else 0.0)
		for c: float in [0.05, 10.9, 10.96]:
			if t >= c:
				v[i] += 0.5 * sin(TAU * 900.0 * (t - c)) * exp(-(t - c) * 160.0)
	return KvFire._wav(v)
