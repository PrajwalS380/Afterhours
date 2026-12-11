class_name VoiceCall
extends Node
## The sound of a call (PHN-004, D-1199): the microphone → 40 ms ADPCM packets → the server's voice room → the other
## phone, which plays them through a small jitter buffer. Only sends while someone speaks (a quiet room costs
## almost no data). Muting stops sending at once. Nothing is recorded.

signal level(mic: float)                ## for the speaking ring on the call screen
signal face(frame: Dictionary)          ## PHN-005: the other person's avatar face (FaceFrame keys)
signal face_on(on: bool)                ## PHN-005: the other person switched avatar video on/off

const OP_AUDIO := 1
const OP_MUTE := 2
const OP_FACE := 3                      ## PHN-005: one FaceFrame (11 bytes; the server drops anything over 16)
const OP_FACE_ON := 4                   ## PHN-005: 1 = my avatar video is on
const GATE := 0.012                     ## RMS below this is silence (not sent)
const HANG_FRAMES := 8                  ## keep sending 320 ms after speech, so words don't clip
const START_AFTER := 3                  ## start playing once 120 ms are queued
const MAX_QUEUE := 10                   ## never more than 400 ms behind
const MIC_BUS := "VoiceMic"

var socket                              ## NakamaSocket (or a test double with send_data and a `data` signal)
var muted := false
var other_muted := false
var other_face_on := false
var sent_faces := 0
var sent_packets := 0
var played_packets := 0
var queue: Array = []                   ## decoded frames waiting to play

var _codec := VoiceCodec.new()
var _seq := 0
var _hang := 0
var _pending := PackedFloat32Array()
var _resample := {}
var _capture: AudioEffectCapture
var _mic: AudioStreamPlayer
var _out: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _playing := false


func _ready() -> void:
	if socket and socket.has_signal("data"):
		socket.data.connect(_on_data)
	_out = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = VoiceCodec.RATE
	gen.buffer_length = 0.6
	_out.stream = gen
	add_child(_out)
	_out.play()
	_playback = _out.get_stream_playback() as AudioStreamGeneratorPlayback


## Starts the microphone (Android asks for permission the first time).
func start_mic() -> void:
	if _mic:
		return
	var bus := AudioServer.get_bus_index(MIC_BUS)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, MIC_BUS)
		AudioServer.add_bus_effect(bus, AudioEffectCapture.new())
		AudioServer.set_bus_mute(bus, true)   # never hear yourself
	_capture = AudioServer.get_bus_effect(bus, 0) as AudioEffectCapture
	_mic = AudioStreamPlayer.new()
	_mic.stream = AudioStreamMicrophone.new()
	_mic.bus = MIC_BUS
	add_child(_mic)
	_mic.play()


func set_muted(on: bool) -> void:
	muted = on
	_pending.clear()
	if socket:
		socket.send_data(OP_MUTE, PackedByteArray([1 if on else 0]))


func _process(_delta: float) -> void:
	if _capture and _capture.get_frames_available() > 0:
		push_mic(VoiceCodec.to_mono_12k(_capture.get_buffer(_capture.get_frames_available()), AudioServer.get_mix_rate(), _resample))
	_feed_speaker()


## Microphone samples at 12 kHz (the capture above, or tests).
func push_mic(samples: PackedFloat32Array) -> void:
	if muted:
		return
	_pending.append_array(samples)
	while _pending.size() >= VoiceCodec.FRAME:
		var frame := _pending.slice(0, VoiceCodec.FRAME)
		_pending = _pending.slice(VoiceCodec.FRAME)
		var loud := VoiceCodec.rms(frame)
		level.emit(loud)
		if loud >= GATE:
			_hang = HANG_FRAMES
		elif _hang > 0:
			_hang -= 1
		else:
			continue
		var packet := _codec.encode(frame, _seq)
		_seq = (_seq + 1) & 0xffff
		if socket:
			socket.send_data(OP_AUDIO, packet)
		sent_packets += 1


## PHN-005: tells the other phone my avatar video is on or off.
func set_face_on(on: bool) -> void:
	if socket:
		socket.send_data(OP_FACE_ON, PackedByteArray([1 if on else 0]))


## PHN-005: sends one face moment — FaceFrame numbers only, never a picture.
func send_face(f: Dictionary) -> void:
	var bytes := FaceFrame.encode(f)
	if socket:
		socket.send_data(OP_FACE, bytes)
	sent_faces += 1


func _on_data(op: int, bytes: PackedByteArray, _sender: String) -> void:
	if op == OP_MUTE:
		other_muted = bytes.size() > 0 and bytes[0] == 1
		return
	if op == OP_FACE_ON:
		other_face_on = bytes.size() > 0 and bytes[0] == 1
		face_on.emit(other_face_on)
		return
	if op == OP_FACE:
		var f := FaceFrame.decode(bytes)
		if not f.is_empty():
			face.emit(f)
		return
	if op != OP_AUDIO:
		return
	var frame := VoiceCodec.decode(bytes)
	if frame.is_empty():
		return
	queue.append(frame)
	while queue.size() > MAX_QUEUE:
		queue.pop_front()   # fell behind (a network stall): drop the oldest to stay live


func _feed_speaker() -> void:
	if not _playing:
		if queue.size() < START_AFTER:
			return
		_playing = true
	if queue.is_empty():
		_playing = false   # ran dry: wait for a little buffer again
		return
	while not queue.is_empty() and _playback and _playback.get_frames_available() >= VoiceCodec.FRAME:
		var frame: PackedFloat32Array = queue.pop_front()
		var st := PackedVector2Array()
		st.resize(frame.size())
		for i in frame.size():
			st[i] = Vector2(frame[i], frame[i])
		_playback.push_buffer(st)
		played_packets += 1


func stop() -> void:
	if _mic:
		_mic.stop()
	if _out:
		_out.stop()
	set_process(false)
