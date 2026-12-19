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
var _buttons: HFlowContainer
var _poll := 0.0
var _ring: Control
## PHN-005 avatar video (D-1202): at Reveal Level 4 either person can switch it on; you see each other's avatar
## faces only while BOTH have it on. Only face numbers travel (FaceFrame), never camera pictures.
var face_allowed := false               ## the server said we're at Level 4 (voice_join → face)
var face_mine := false
var face_source: FaceSource
var view: AvatarCallView                ## the other person
var self_view: AvatarCallView           ## me, small, so I see what they see
var other_avatar := ""
var face_started_ms := 0
var _face_send := 0.0
var _views: Control
const FACE_HZ := 10.0
const VIEW_SIZE := Vector2i(660, 380)   ## landscape picture of them; mine sits in its corner
const SELF_SIZE := Vector2i(150, 170)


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
	_views = CenterContainer.new()
	_views.custom_minimum_size = Vector2(0, VIEW_SIZE.y)
	_views.visible = false
	col.add_child(_views)
	_title = UiKit.label(other_name, 40, UiKit.TEXT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title)
	_sub = UiKit.label("", 22, UiKit.MUTED)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_sub)
	_buttons = HFlowContainer.new()
	_buttons.alignment = FlowContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("h_separation", 16)
	_buttons.add_theme_constant_override("v_separation", 12)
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
			if face_allowed:
				_add("Avatar video off" if face_mine else "Avatar video", UiKit.NEON if face_mine else UiKit.TEXT, toggle_face)
			if face_live():
				_add("Smile", UiKit.TEXT, func() -> void: face_source.tap("smile"))
				_add("Laugh", UiKit.TEXT, func() -> void: face_source.tap("laugh"))
				_add("Surprise", UiKit.TEXT, func() -> void: face_source.tap("surprise"))
			_add("Hang up", UiKit.BAD, hang_up)
			_add("Report", UiKit.WARN, report)
			_add("Block", UiKit.WARN, block)
		Phase.ENDED:
			_add("Close", UiKit.TEXT, func() -> void: closed.emit())


func _add(text: String, color: Color, fn: Callable) -> void:
	var b := UiKit.button(text, 22, fn)
	b.custom_minimum_size = Vector2(170, 64 if view else 84)
	b.add_theme_color_override("font_color", color)
	_buttons.add_child(b)


func _process(delta: float) -> void:
	if phase == Phase.TALKING:
		var s := (Time.get_ticks_msec() - started_ms) / 1000
		var note := UiKit.t(" · they muted") if voice and voice.other_muted else ""
		if face_allowed and voice and voice.other_face_on and not face_mine:
			note += UiKit.t(" · they turned on avatar video")
		_sub.text = "%d:%02d%s" % [s / 60, s % 60, note]
		if face_live():
			_face_send -= delta
			if _face_send <= 0.0:
				_face_send = 1.0 / FACE_HZ
				var f := face_source.current().duplicate()
				if voice.muted:
					f["talk"] = 0.0
				voice.send_face(f)
				if self_view:
					self_view.apply(f)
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
			face_allowed = bool(j.data.get("face", false))
	add_child(voice)
	face_source = FaceSource.new()
	add_child(face_source)
	voice.level.connect(func(l: float) -> void: face_source.set_mic(0.0 if voice.muted else l))
	voice.face.connect(func(f: Dictionary) -> void:
		if view:
			view.apply(f))
	voice.face_on.connect(func(_on: bool) -> void:
		_update_views()
		_render())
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


## True while both people have avatar video on.
func face_live() -> bool:
	return phase == Phase.TALKING and face_allowed and face_mine and voice != null and voice.other_face_on


## PHN-005: switches my avatar video on or off (either person, any moment).
func toggle_face() -> void:
	if not face_allowed or voice == null:
		return
	face_mine = not face_mine
	voice.set_face_on(face_mine)
	if face_source:
		if face_mine:
			face_source.begin()       # the camera is asked for only now (D-1209)
		else:
			face_source.stop()
	await _update_views()
	_render()


## Shows the two avatars while both have avatar video on, else the ring.
func _update_views() -> void:
	var live := face_live()
	if live and view == null:
		if other_avatar == "":
			var p: Dictionary = await api.profile_get(other_id)
			if p.ok:
				other_avatar = str(p.data.get("avatar_id", ""))
		if not face_live() or view != null:
			return
		var frame := Control.new()
		frame.custom_minimum_size = Vector2(VIEW_SIZE)
		_views.add_child(frame)
		view = AvatarCallView.new(VIEW_SIZE)
		frame.add_child(view)
		view.show_person(other_avatar)
		self_view = AvatarCallView.new(SELF_SIZE)
		self_view.position = Vector2(VIEW_SIZE - SELF_SIZE) - Vector2(14, 14)
		frame.add_child(self_view)
		self_view.show_person(str(Settings.get_value("profile", "avatar")))
		face_started_ms = Time.get_ticks_msec()
	elif not live and view != null:
		_track_face()
		for c in _views.get_children():
			c.queue_free()
		view = null
		self_view = null
	_views.visible = view != null
	_ring.visible = view == null


func _track_face() -> void:
	if face_started_ms > 0:
		LiveOps.track("avatar_call", {"seconds": int((Time.get_ticks_msec() - face_started_ms) / 1000)})
		face_started_ms = 0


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
	_track_face()
	if face_source:
		face_source.stop()
	if is_instance_valid(_views):
		for c in _views.get_children():
			c.queue_free()
		view = null
		self_view = null
		_views.visible = false
		_ring.visible = true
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
