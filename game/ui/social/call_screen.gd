class_name CallScreen
extends Control
## A voice call (PHN-004, D-1199). Calling, ringing, talking, ended. On screen while talking: Mute, Speaker,
## Hang up, Report and Block (AC2). The audio goes through our server (no phone sees the other's address) and is
## never recorded. Hanging up always works at once. Emits `closed`.

signal closed

enum Phase { CALLING, RINGING, TALKING, ENDED }

const ENDED_TEXT := {"no_answer": "No answer.", "ended": "Call ended.", "blocked": "Call ended."}

var api = SocialApi.new()
var other_id := ""
var other_name := ""
var call_id := ""
var phase := Phase.CALLING
var started_ms := 0
var voice: VoiceCall
var socket: Node                        ## NakamaSocket (tests leave it null)
var connect_audio := true               ## tests switch the real socket and microphone off
var speaker := true
var _title: Label
var _sub: Label
var _buttons: HBoxContainer
var _poll := 0.0
var _ring: Control


## Starts an outgoing call to `id`.
static func calling(id: String, name: String, with_api = null) -> CallScreen:
	var c := CallScreen.new()
	c.other_id = id
	c.other_name = name
	if with_api:
		c.api = with_api
	return c


## Shows a call someone is making to us.
static func incoming(cid: String, id: String, name: String, with_api = null) -> CallScreen:
	var c := calling(id, name, with_api)
	c.call_id = cid
	c.phase = Phase.RINGING
	return c


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.06, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	add_child(col)
	_ring = _Ring.new()
	_ring.custom_minimum_size = Vector2(0, 220)
	col.add_child(_ring)
	_title = UiKit.label(other_name, 40, UiKit.TEXT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title)
	_sub = UiKit.label("", 22, UiKit.MUTED)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_sub)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 16)
	col.add_child(_buttons)
	if phase == Phase.CALLING and call_id == "":
		await start()
	_render()


func start() -> void:
	var r: Dictionary = await api.call_start(other_id)
	if not r.ok:
		_end(r.error)
		return
	call_id = str(r.data.get("call_id", ""))


func _render() -> void:
	if not is_instance_valid(_buttons):
		return
	for c in _buttons.get_children():
		c.queue_free()
	match phase:
		Phase.CALLING:
			_sub.text = UiKit.t("Calling…")
			_add("Cancel", UiKit.BAD, hang_up)
		Phase.RINGING:
			_sub.text = UiKit.t("is calling you")
			_add("Decline", UiKit.BAD, decline)
			_add("Answer", UiKit.OK, answer)
		Phase.TALKING:
			_add("Unmute" if voice and voice.muted else "Mute", UiKit.TEXT, toggle_mute)
			_add("Speaker on" if speaker else "Speaker off", UiKit.TEXT, toggle_speaker)
			_add("Hang up", UiKit.BAD, hang_up)
			_add("Report", UiKit.WARN, report)
			_add("Block", UiKit.WARN, block)
		Phase.ENDED:
			_add("Close", UiKit.TEXT, func() -> void: closed.emit())


func _add(text: String, color: Color, fn: Callable) -> void:
	var b := UiKit.button(text, 22, fn)
	b.custom_minimum_size = Vector2(170, 84)
	b.add_theme_color_override("font_color", color)
	_buttons.add_child(b)


func _process(delta: float) -> void:
	if phase == Phase.TALKING:
		var s := (Time.get_ticks_msec() - started_ms) / 1000
		_sub.text = "%d:%02d%s" % [s / 60, s % 60, UiKit.t(" · they muted") if voice and voice.other_muted else ""]
	if phase == Phase.ENDED or call_id == "":
		return
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = 1.0
	await poll()


## Checks the call once (every second while it lives).
func poll() -> void:
	var r: Dictionary = await api.call_get(call_id)
	if not r.ok or phase == Phase.ENDED:
		return
	var state := str(r.data.get("state", ""))
	if state == "ended":
		_end(ENDED_TEXT.get(str(r.data.get("ended_reason", "ended")), "Call ended."))
	elif state == "active" and phase == Phase.CALLING:
		await _talk()


func answer() -> void:
	var r: Dictionary = await api.call_answer(call_id)
	if not r.ok:
		_end(r.error)
		return
	await _talk()


func _talk() -> void:
	phase = Phase.TALKING
	started_ms = Time.get_ticks_msec()
	voice = VoiceCall.new()
	if connect_audio:
		var j: Dictionary = await api.voice_join(call_id)
		if not j.ok:
			_sub.text = j.error
		else:
			socket = NakamaSocket.new()
			add_child(socket)
			socket.open(BackendService.base_url, BackendService.session_token)
			socket.join(str(j.data.get("match_id", "")))
			voice.socket = socket
	add_child(voice)
	if connect_audio:
		voice.start_mic()
	voice.level.connect(func(l: float) -> void: (_ring as _Ring).level = l)
	_render()


func decline() -> void:
	await api.call_decline(call_id)
	_end("")
	closed.emit()


func hang_up() -> void:
	if call_id != "":
		await api.call_hangup(call_id)
	_end("Call ended.")


func toggle_mute() -> void:
	if voice:
		voice.set_muted(not voice.muted)
	_render()


## Loudspeaker or earpiece. On Android this uses the phone's own audio settings through Godot's Android bridge.
func toggle_speaker() -> void:
	speaker = not speaker
	_set_android_speaker(speaker)
	_render()


static func _set_android_speaker(on: bool) -> void:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return
	var activity: Object = Engine.get_singleton("AndroidRuntime").call("getActivity")
	var audio: Object = activity.call("getSystemService", "audio") if activity else null
	if audio:
		audio.call("setMode", 3)                 # MODE_IN_COMMUNICATION: echo control for calls
		audio.call("setSpeakerphoneOn", on)


func report() -> void:
	var d := ReportDialog.new()
	d.api = api
	d.target_id = other_id
	d.target_name = other_name
	add_child(d)
	d.closed.connect(d.queue_free)
	d.done.connect(func(blocked: bool) -> void:
		d.queue_free()
		if blocked:
			await hang_up())


func block() -> void:
	var d := ReportDialog.new()
	d.api = api
	d.target_id = other_id
	d.target_name = other_name
	d.block_only = true
	add_child(d)
	d.closed.connect(d.queue_free)
	d.done.connect(func(_b: bool) -> void:
		d.queue_free()
		await hang_up())


func _end(text: String) -> void:
	if phase == Phase.ENDED:
		return
	phase = Phase.ENDED
	if voice:
		voice.stop()
	if socket:
		socket.close()
	_set_android_speaker(false)
	if is_instance_valid(_sub):
		_sub.text = UiKit.t(text) if text != "" else ""
	_render()


func _exit_tree() -> void:
	if phase != Phase.ENDED and call_id != "":
		api.call_hangup(call_id)   # leaving the screen always ends the call


## The avatar ring: a soft pulse while ringing, a level ring while talking.
class _Ring:
	extends Control
	var level := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.32
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		draw_circle(c, r + 18.0 + 24.0 * clampf(level * 12.0, 0.0, 1.0), Color(UiKit.CYAN, 0.10 + 0.08 * pulse))
		draw_circle(c, r, Color("1a2030"))
		draw_arc(c, r, 0.0, TAU, 96, Color(UiKit.CYAN, 0.8), 3.0, true)
		draw_circle(c + Vector2(0, -r * 0.22), r * 0.28, Color("3a4458"))
		draw_circle(c + Vector2(0, r * 0.46), r * 0.40, Color("3a4458"))
