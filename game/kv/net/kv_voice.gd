class_name KvVoice
extends Node
## Voices of a night (S-27, chapter 65). Your microphone is off until you touch its sign: off, team, near. What you hear is
## off, team or everybody near you. It goes through our own server and its encrypted line, and nothing is kept on a phone.
## A near voice comes from the mouth of who speaks: quieter with distance, dull behind a wall, and enemies hear it too.

enum { OFF, TEAM, NEAR }
const KIND := 13                         ## first byte of a packet: phone → [13, how] + codec, server → [13, how, num] + codec
const MOST := 300                        ## bytes of one packet
const A_SECOND := 30                     ## packets of one phone
const NEAR_M := 26.0
const SPEAKS_MS := 450
const DULL_HZ := 700.0

signal changed

var mic := OFF
var ear := NEAR
var open := true                         ## may strangers near you hear you, here?
var mates := true                        ## are there any? Alone the microphone goes from off to near
var send: Callable                       ## PackedByteArray → to the server. Not set: nobody is there, you only see that you are heard
var tell: Callable                       ## Dictionary → to the server
var where: Callable                      ## num → Vector3 of a mouth, INF when nobody is seen there
var walls: Callable                      ## Vector3 → is there a wall between you and it?
var ask_phone := true                    ## tests ask no phone for its microphone
var silent := {}                         ## num → true: you don't want to hear them tonight
var level := 0.0                         ## 0 … 1: how loud you are
var out := 0                             ## packets that went
var _call: VoiceCall
var _mouths := {}                        ## num → Mouth
var _heard := {}                         ## num → ms
var _refused := false


func _ready() -> void:
	_call = VoiceCall.new()
	_call.socket = _Out.new(self)
	_call.muted = true
	_call.level.connect(func(x: float) -> void: level = maxf(level, clampf(x * 9.0, 0.0, 1.0)))
	add_child(_call)
	get_tree().on_request_permissions_result.connect(_answered)


func next_mic() -> void:
	set_mic([TEAM if mates else NEAR if open else OFF, NEAR if open else OFF, OFF][mic])


func next_ear() -> void:
	ear = [NEAR, OFF, TEAM][ear] if mates else (OFF if ear else NEAR)
	if ear == OFF:
		for m: Mouth in _mouths.values():
			m.frames.clear()
	if tell.is_valid():
		tell.call({"do": "ears", "v": ear})
	changed.emit()


## The phone is asked for its microphone here, when you want to speak, and never before.
func set_mic(to: int) -> void:
	mic = to
	if mic != OFF and ask_phone:
		if OS.get_name() == "Android" and "android.permission.RECORD_AUDIO" not in OS.get_granted_permissions():
			OS.request_permission("android.permission.RECORD_AUDIO")
			_call.muted = true
			changed.emit()
			return
		_call.start_mic()
	_call.muted = mic == OFF
	if mic == OFF:
		_call._pending.clear()
		level = 0.0
	changed.emit()


func _answered(what: String, yes: bool) -> void:
	if not what.ends_with("RECORD_AUDIO"):
		return
	_refused = not yes
	set_mic(mic if yes else OFF)


func _said(packet: PackedByteArray) -> void:
	if mic == OFF or not send.is_valid():
		return
	var b := PackedByteArray([KIND, mic])
	b.append_array(packet)
	out += 1
	send.call(b)


## A packet from the server.
func hear(data: PackedByteArray) -> void:
	if data.size() < 4 + VoiceCodec.HEADER or data.size() > MOST + 3 or data[0] != KIND or ear == OFF:
		return
	var how := data[1]
	var num := data[2]
	if silent.has(num) or how == NEAR and ear == TEAM or how not in [TEAM, NEAR]:
		return
	var frame := VoiceCodec.decode(data.slice(3))
	if frame.is_empty():
		return
	if not _mouths.has(num):
		var m := Mouth.new()
		add_child(m)
		_mouths[num] = m
	var m: Mouth = _mouths[num]
	m.near = how == NEAR
	m.take(frame)
	_heard[num] = Time.get_ticks_msec()


## Who speaks now.
func speaking() -> Array:
	var now := Time.get_ticks_msec()
	return _heard.keys().filter(func(n: int) -> bool: return now - int(_heard[n]) < SPEAKS_MS and not silent.has(n))


## Who spoke tonight, the last one first: for "silent".
func spoke() -> Array:
	var all := _heard.keys()
	all.sort_custom(func(a: int, b: int) -> bool: return _heard[a] > _heard[b])
	return all


func hush(num: int, yes: bool) -> void:
	if yes:
		silent[num] = true
		if _mouths.has(num):
			_mouths[num].frames.clear()
	else:
		silent.erase(num)
	changed.emit()


func _process(dt: float) -> void:
	level = move_toward(level, 0.0, dt * 2.5)
	for n: int in _mouths:
		var m: Mouth = _mouths[n]
		if m.near:
			var at: Vector3 = where.call(n) if where.is_valid() else Vector3.INF
			m.at(at, walls.is_valid() and at.is_finite() and bool(walls.call(at)))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and mic != OFF:      # a call comes in, or the game is put away
		set_mic(OFF)


func _exit_tree() -> void:
	if _call:
		_call.stop()


# ---------------------------------------------------------------- the server's part

## May this packet go on, and as what does `to` get it? 0: not at all. No voice is opened or kept here.
static func passes(how: int, mates_: bool, far: float, ears: int, up: bool) -> int:
	if ears == OFF:
		return 0
	if mates_:
		return TEAM
	return NEAR if how == NEAR and up and ears == NEAR and far <= NEAR_M else 0


## One second of one phone. → may it speak?
static func counts(c: Array, tick: int) -> bool:
	if c.is_empty() or tick - int(c[0]) >= 30:
		c.assign([tick, 0])
	c[1] += 1
	return int(c[1]) <= A_SECOND


class _Out:
	extends RefCounted
	var of: WeakRef
	func _init(v: KvVoice) -> void:
		of = weakref(v)
	func send_data(op: int, bytes: PackedByteArray) -> void:
		var v: KvVoice = of.get_ref()
		if v and op == VoiceCall.OP_AUDIO:
			v._said(bytes)


## One voice: at the ear when it's your team's, in the world when it's near.
class Mouth:
	extends Node3D
	const FIRST := 3                     ## 40 ms pieces before it begins
	const LATE := 10
	var near := false
	var frames: Array = []
	var played := 0
	var _flat := AudioStreamPlayer.new()
	var _here := AudioStreamPlayer3D.new()
	var _on := false
	var _seen := false

	func _init() -> void:
		for p: Node in [_flat, _here]:
			var g := AudioStreamGenerator.new()
			g.mix_rate = VoiceCodec.RATE
			g.buffer_length = 0.4
			p.set("stream", g)
			add_child(p)
		_here.unit_size = 5.0
		_here.max_distance = KvVoice.NEAR_M + 4.0
		_here.attenuation_filter_db = -30.0

	func take(f: PackedFloat32Array) -> void:
		frames.append(f)
		while frames.size() > LATE:      # a line that stood still: what is old isn't said any more
			frames.pop_front()

	func at(p: Vector3, wall: bool) -> void:
		_seen = p.is_finite()
		if _seen:
			_here.global_position = p
		_here.attenuation_filter_cutoff_hz = KvVoice.DULL_HZ if wall else 9000.0
		_here.volume_db = (-6.0 if wall else 0.0) + KvVoice.db()

	func _process(_dt: float) -> void:
		_flat.volume_db = KvVoice.db()
		if not _on and frames.size() >= FIRST:
			_on = true
		if frames.is_empty():
			_on = false
		if not _on:
			return
		var p: Node = _here if near else _flat
		if not p.playing:
			p.play()
		var to := p.get_stream_playback() as AudioStreamGeneratorPlayback
		while to and not frames.is_empty() and to.get_frames_available() >= VoiceCodec.FRAME:
			var f: PackedFloat32Array = frames.pop_front()
			if near and not _seen:
				continue
			var two := PackedVector2Array()
			two.resize(f.size())
			for i in f.size():
				two[i] = Vector2(f[i], f[i])
			to.push_buffer(two)
			played += 1


static func db() -> float:
	return linear_to_db(maxf(float(KvPrefs.v("db_voice")), 0.0001))
