class_name KvEdge
extends Node
## The first look over the edge (chapter 44, 13:00): you come to the edge of the godown's roof and the whole city lies
## there. Lightning over the sea, the title for three seconds, thunder when it's due, and the city plays Rudra's melody.
## Your thumbs stay yours: the view only turns by itself while you don't turn it.

const NEAR := 1.7                        ## m from an edge
const LOOK := 0.72                       ## rad: north-west, city to the right, sea to the left
const DRIFT := 0.42                      ## it wanders on toward the sea
const LONG_S := 11.0
const BOLT_S := 1.5
const KM := 1.6
const SOUND_S := 3.0                     ## s for each km

signal seen

var night: KvNight
var on := false
var done := false                        ## tonight
var title := KvTitle.new()
var _t := 0.0
var _yaw_mine := INF
var _yours := false                      ## you turned the view: it's yours
var _did := {}
var _voice := AudioStreamPlayer.new()
var _thunder := AudioStreamPlayer.new()
var _task := -1
static var _bank := {}


func _ready() -> void:
	night.case.layer.add_child(title)
	for v in [_voice, _thunder]:
		v.bus = KvSound.WORLD
		add_child(v)
	if _bank.is_empty():
		_task = WorkerThreadPool.add_task(func() -> void:
			var all := {"city": make_city(), "thunder": make_thunder()}
			(func() -> void: _bank = all).call_deferred(), false, "edge")


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func new_night() -> void:
	done = false


## On the godown's roof, at one of the sides from which you see far.
func at_edge() -> bool:
	var p := night.walker.body.global_position
	var top: float = night.lane.plan.data.heights.godown
	if absf(p.y - top) > 0.3 or p.x < 78.0 or p.x > 96.0 or p.z < KvLanePlan.HALF or p.z > KvLanePlan.HALF + 14.0:
		return false
	return minf(p.x - 78.0, p.z - KvLanePlan.HALF) < NEAR and night.walker.body.is_on_floor()


func _process(dt: float) -> void:
	if not on:
		if not done and at_edge() and not night.moment.on and not night.in_past() and (night.chase.state == "" or night.chase.shaken()) and night.corner.sitting == "" and night.case.page == null:
			start()
		return
	if night.moment.on or night.in_past():
		_end()
		return
	_t += dt
	var eye := night.walker.eye
	if _yaw_mine != INF and absf(angle_difference(eye.yaw, _yaw_mine)) > 0.004:
		_yours = true
	if not _yours:
		var to := LOOK + DRIFT * smoothstep(1.0, 9.0, _t)
		eye.yaw = lerp_angle(eye.yaw, to, 1.0 - exp(-1.5 * smoothstep(0.0, 1.2, _t) * dt))
		eye.pitch = lerpf(eye.pitch, 0.05, 1.0 - exp(-1.5 * dt))
		_yaw_mine = eye.yaw
	eye.closer = move_toward(eye.closer, 1.0 if _t < LONG_S - 2.0 and not _yours and not eye.first_person else 0.0, dt * 0.5)
	if _once("bolt", BOLT_S):
		night.far.lightning(Vector3(-1, 0, -0.38), KM, Settings.reduced_motion())
		title.play()
	if _once("city", BOLT_S + 0.8) and _bank.has("city"):
		_voice.stream = _bank.city
		_voice.volume_db = -7.0
		_voice.play()
	if _once("thunder", BOLT_S + KM * SOUND_S) and _bank.has("thunder"):
		night.heard.hear("thunder", night.walker.eye.global_position + Vector3(-1, 0, -0.38) * 500.0)
		_thunder.stream = _bank.thunder
		_thunder.volume_db = -5.0
		_thunder.play()
	if _t > LONG_S:
		_end()


func start() -> void:
	on = true
	done = true
	_t = 0.0
	_yours = false
	_yaw_mine = INF
	_did = {}


func _end() -> void:
	on = false
	night.walker.eye.closer = 0.0
	seen.emit()
	night.corner.beckon(night.walker.body.global_position)


func _once(what: String, at: float) -> bool:
	if _did.has(what) or _t < at:
		return false
	_did[what] = true
	return true


# ---------------------------------------------------------------- the sounds, made here

static func _wav(buf: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i] * minf((buf.size() - i) / 3000.0, 1.0), -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


## The melody, but a ship's horn, wires in the wind and a far bell play it. The fourth note is flat here too.
static func make_city() -> AudioStreamWAV:
	var rate := 16000
	var buf := PackedFloat32Array()
	buf.resize(int(9.2 * rate))
	var tune := [[784.0, 0.0, 1.2], [880.0, 1.2, 0.7], [932.3, 1.9, 1.4], [858.0, 3.3, 0.8], [698.5, 4.1, 1.3], [784.0, 5.4, 2.2]]
	for k in tune.size():
		var n: Array = tune[k]
		var from := int(n[1] * rate)
		var much := mini(int((n[2] + 1.6) * rate), buf.size() - from)
		var horn: float = n[0] / 8.0
		var wire: float = n[0] / 2.0
		for i in much:
			var t := float(i) / rate
			var held := smoothstep(0.0, 0.16, t) * exp(-maxf(t - n[2], 0.0) * 2.6)
			var v := 0.0
			for o in range(1, 6):
				v += sin(TAU * horn * o * t * (1.0 + 0.0007 * o)) * [0.0, 0.5, 0.62, 0.34, 0.22, 0.10][o]
			v = v * 0.20 * held
			v += sin(TAU * wire * t + 1.6 * sin(TAU * 0.9 * t)) * 0.10 * held
			if k in [0, 2, 5]:
				v += (sin(TAU * wire * 1.0 * t) + 0.5 * sin(TAU * wire * 2.76 * t) * exp(-t * 2.0)) * 0.16 * exp(-t * 1.5) * minf(t * 400.0, 1.0)
			buf[from + i] += v
	var back := int(0.31 * rate)                # from house walls
	for i in range(back, buf.size()):
		buf[i] += buf[i - back] * 0.34
	return _wav(buf, rate)


## Two hits and a long roll that walks away over the water.
static func make_thunder() -> AudioStreamWAV:
	var rate := 16000
	var buf := PackedFloat32Array()
	buf.resize(int(7.0 * rate))
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var low := 0.0
	var lower := 0.0
	var slow := 0.0
	for i in buf.size():
		var t := float(i) / rate
		var cut := lerpf(0.085, 0.018, minf(t / 3.0, 1.0))
		low += (rng.randf_range(-1, 1) - low) * cut
		lower += (low - lower) * cut * 1.6
		slow += (rng.randf_range(-1, 1) - slow) * 0.0009
		var loud := smoothstep(0.0, 0.05, t) * (exp(-t * 1.9) + 0.75 * smoothstep(0.75, 0.95, t) * exp(-(t - 0.8) * 1.1) + 0.30 * exp(-t * 0.42) * (1.0 + 26.0 * absf(slow)))
		buf[i] = tanh(lower * loud * 7.5) * 0.85
	return _wav(buf, rate)
