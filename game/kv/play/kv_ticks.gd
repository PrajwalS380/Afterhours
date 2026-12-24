class_name KvTicks
extends Node3D
## Sixty clocks you can hear (chapter 44, 18:00, D-1774). From the lane it's a rustle, in the stall every one ticks for
## itself. When you leave your boards for the first time tonight they cry out once: go there. One stands at 3:16. Put
## your ear to it and all the others hold their breath.

const MIDDLE := Vector3(4.0, 1.5, -2.0)        ## in the shop
const CRIES_S := 5.0                           ## after you stood up
const LISTENS_S := 4.4
const ONE_TICK_S := 2.4
const RATE := 22050
const LOOP_S := 6

static var _loop: AudioStreamWAV
static var _task := -1

var night: KvNight
var listening := -1.0                          ## s since your ear is on it, −1 = no
var cried := false
var _up := 0.0
var _duck := 0.0
var _ticked := false
var _voice := AudioStreamPlayer3D.new()


func _ready() -> void:
	_voice.bus = KvSound.WORLD
	_voice.unit_size = 2.6
	_voice.max_distance = 20.0
	add_child(_voice)
	if night.lane.clocks:
		_voice.global_position = night.lane.clocks.position + MIDDLE
	if _task < 0 and _loop == null:
		_task = WorkerThreadPool.add_task(_make, true)
	night.walker.screen.hand.done.connect(func(o: Dictionary) -> void:
		if str(o.id) == "wrong clock":
			listen())


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func _make() -> void:
	var w := make_loop()
	(func() -> void: _loop = w).call_deferred()


func new_night() -> void:
	cried = false
	listening = -1.0


func options() -> Array:
	var c := night.lane.clocks
	if c == null or not c.visible or listening >= 0.0 or night.moment.on:
		return []
	return [{"id": "wrong clock", "at": c.place(c.wrong), "verb": "watch", "reach": 1.7, "hold": 0.7}]


func listen() -> void:
	if listening < 0.0:
		listening = 0.0
		_ticked = false


func _process(dt: float) -> void:
	var c := night.lane.clocks
	if c == null:
		return
	var gone := night.moment.on or night.in_past()
	var near := night.walker.eye.global_position.distance_to(_voice.global_position) < _voice.max_distance
	if _loop and near and not gone and not _voice.playing:
		_voice.stream = _loop
		_voice.play()
	elif _voice.playing and (not near or gone):
		_voice.stop()
	if listening >= 0.0:
		listening += dt
		if gone or listening > LISTENS_S or night.walker.body.global_position.distance_to(c.place(c.wrong)) > 3.2:
			listening = -1.0
			var kale := night.folk.at("kale")
			if not gone and _ticked and kale.distance_to(night.walker.body.global_position) < 5.0 and night.case._busy_with == "":
				night.case.say.line("Baba Kale", tr("A clock doesn't lie. People get tired."), true, ["clocks", "hush"])
		elif listening > ONE_TICK_S and not _ticked:
			_ticked = true
			night.sound.tick()
			Haptics.buzz(18, 0.5)
	var eye := night.walker.eye
	if listening >= 0.0 or _duck > 0.0:                       # and the picture leans in
		eye.closer = move_toward(eye.closer, 1.0 if listening >= 0.0 and not eye.first_person else 0.0, dt * 1.5)
	var want := 0.93 if listening >= 0.0 else 0.0
	if _duck != want:
		_duck = move_toward(_duck, want, dt * 2.2)
		if _duck == 0.0:
			eye.closer = 0.0
		if not gone:
			night.sound.hush = _duck
	_call_out(dt, gone)


func _call_out(dt: float, gone: bool) -> void:
	if cried or gone or night.case.book.cards.is_empty() or night.case.book.state != "open" or night.corner.sitting != "" or night.case.page or night.wake.is_on() or night.chase.state != "":
		_up = 0.0
		return
	_up += dt
	if _up > CRIES_S:
		cried = true
		if "clocks" in night.offers.possible():
			night.offers.offer("clocks")


## Fifty-nine wheels, each with its own beat, pitch and place in time. It loops without a seam.
static func make_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60
	var v := PackedFloat32Array()
	v.resize(RATE * LOOP_S)
	for k in 59:
		var beat: float = [0.2, 0.25, 0.4, 0.5, 0.6, 1.0][rng.randi() % 6]
		var hz := rng.randf_range(1500.0, 4200.0) * (0.45 if beat >= 0.6 else 1.0)
		var loud := rng.randf_range(0.03, 0.11) * (2.0 if beat >= 0.6 else 1.0) * (0.5 if beat < 0.3 else 1.0)
		var first := rng.randf() * beat
		var fade := rng.randf_range(170.0, 420.0) * (0.5 if beat >= 0.6 else 1.0)
		var grain := PackedFloat32Array()
		grain.resize(int(4.0 / fade * RATE))
		for i in grain.size():
			var t := float(i) / RATE
			grain[i] = loud * (sin(TAU * hz * t) * exp(-t * fade) + 0.4 * sin(TAU * hz * 0.37 * t) * exp(-t * fade * 0.6))
		for n in roundi(LOOP_S / beat):
			var start := int((first + n * beat) * RATE)
			var much := 1.0 if n % 2 == 0 else 0.72          # tick, tock
			for i in grain.size():
				v[(start + i) % v.size()] += grain[i] * much
	var w := KvFire._wav(v)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = v.size()
	return w
