class_name SquadVoice
extends Node
## In-match voice with my squad (FUT-009, D-1203). The game server passes my voice only to teammates who may hear
## it (same party, or both chose "voice with strangers" — off by default, AC3). Uses the call codec (VoiceCodec) and
## the call's mic and jitter buffer (VoiceCall): one VoiceCall sends, one per teammate plays.
## Push-to-talk by default (hold the mic button); "open mic" sends whenever I speak. Muting a player (SAF-002
## mute list) drops their voice on my phone at once (AC2). Nothing is recorded anywhere.

signal speaking_changed(names: Array)

const PREFS_EVERY := 1.0              ## re-read the three settings once a second and tell the server if they changed
const SPEAKING_HOLD_MS := 400

var name_of: Callable                 ## seat → display name (for mute and the speaking list)
var send_packet: Callable             ## PackedByteArray → (to the game server); default NetService.send_packet(1, …)
var send_prefs: Callable              ## Dictionary → (to the game server); default NetService.send_event_to_server
var connect_mic := true               ## tests switch the real microphone off
var holding := false                  ## push-to-talk button held
var mic: VoiceCall
var mic_button: Button                ## the HUD button (build_hud)
var speaking_label: Label
var players := {}                     ## seat → VoiceCall (playback only)
var dropped_muted := 0
var _last_heard := {}                 ## seat → ms
var _prefs := {}
var _prefs_t := 0.0
var _speaking: Array = []


func _ready() -> void:
	if not send_packet.is_valid():
		send_packet = func(b: PackedByteArray) -> void: NetService.send_packet(1, b)
	if not send_prefs.is_valid():
		send_prefs = func(p: Dictionary) -> void: NetService.send_event_to_server(p)
	mic = VoiceCall.new()
	mic.socket = _Out.new(self)
	add_child(mic)
	if connect_mic and enabled():
		mic.start_mic()
	_update_mic()
	_sync_prefs(true)


## Makes the squad voice for a match screen: listens to the client's voice packets, names come from the bodies,
## and the HUD button goes on `layer` (offset from the top-right corner, left of CHAT by default).
static func attach(host: Node, layer: CanvasLayer, client: ClientMatch, bodies_of: Callable, test_mode := false,
		at := Vector2(-444, 152)) -> SquadVoice:
	var v := SquadVoice.new()
	v.connect_mic = not test_mode
	v.name_of = func(seat: int) -> String:
		var list: Array = bodies_of.call()
		return (list[seat] as PlayerBody).display_name if seat >= 0 and seat < list.size() and list[seat] is PlayerBody else ""
	if test_mode:
		v.send_packet = func(_b: PackedByteArray) -> void: pass
		v.send_prefs = func(_p: Dictionary) -> void: pass
	host.add_child(v)
	if client:
		client.voice_packet.connect(v.on_packet)
	if layer:
		v.build_hud(layer, at)
	host.tree_exiting.connect(v.stop)
	return v


## A round HUD button matching the touch buttons, and the "Speaking: …" line under it.
func build_hud(layer: CanvasLayer, at: Vector2) -> void:
	mic_button = Button.new()
	mic_button.name = "MicButton"
	mic_button.anchor_left = 1.0
	mic_button.anchor_right = 1.0
	mic_button.offset_left = at.x
	mic_button.offset_right = at.x + 68
	mic_button.offset_top = at.y
	mic_button.offset_bottom = at.y + 68
	mic_button.add_theme_font_size_override("font_size", 13)
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.1, 0.12, 0.55) if state != "pressed" else Color(1.0, 0.24, 0.5, 0.45)
		sb.set_corner_radius_all(34)
		sb.set_border_width_all(2)
		sb.border_color = Color(0.85, 0.85, 0.9, 0.8)
		mic_button.add_theme_stylebox_override(state, sb)
	mic_button.button_down.connect(func() -> void:
		if push_to_talk():
			set_holding(true)
		update_button())
	mic_button.button_up.connect(func() -> void:
		if not push_to_talk():
			Settings.set_value("audio", "squad_voice", not enabled())
		set_holding(false)
		update_button())
	layer.add_child(mic_button)
	speaking_label = Label.new()
	speaking_label.anchor_left = 1.0
	speaking_label.anchor_right = 1.0
	speaking_label.offset_left = at.x - 196
	speaking_label.offset_right = at.x + 68
	speaking_label.offset_top = at.y + 72
	speaking_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speaking_label.add_theme_font_size_override("font_size", 18)
	speaking_label.add_theme_color_override("font_color", UiKit.CYAN)
	layer.add_child(speaking_label)
	speaking_changed.connect(func(names: Array) -> void:
		speaking_label.text = (UiKit.t("Speaking: %s") % ", ".join(names)) if not names.is_empty() else "")
	update_button()


func update_button() -> void:
	if not mic_button:
		return
	if not enabled():
		mic_button.text = UiKit.t("MIC\nOFF")
	elif push_to_talk():
		mic_button.text = UiKit.t("TALK") if holding else UiKit.t("HOLD\nMIC")
	else:
		mic_button.text = UiKit.t("MIC\nON")
	mic_button.add_theme_color_override("font_color", UiKit.NEON if live() else UiKit.TEXT)


static func enabled() -> bool:
	return Settings.get_value("audio", "squad_voice") != false


static func with_strangers() -> bool:
	return Settings.get_value("audio", "voice_strangers") == true


static func push_to_talk() -> bool:
	return Settings.get_value("audio", "voice_ptt") != false


## Is my microphone sending right now?
func live() -> bool:
	return enabled() and (holding or not push_to_talk())


func set_holding(on: bool) -> void:
	holding = on
	_update_mic()


func _update_mic() -> void:
	if mic:
		mic.muted = not live()
		if connect_mic and live():
			mic.start_mic()


## One voice packet from the game server: [VOICE, seat] + codec packet.
func on_packet(data: PackedByteArray) -> void:
	var v := NetProtocol.decode_voice(data)
	if v.is_empty() or not enabled():
		return
	var seat: int = v.seat
	var who := str(name_of.call(seat)) if name_of.is_valid() else ""
	if who != "" and MuteList.has_name(who):
		dropped_muted += 1
		return
	if not players.has(seat):
		var p := VoiceCall.new()
		add_child(p)
		players[seat] = p
	(players[seat] as VoiceCall)._on_data(VoiceCall.OP_AUDIO, v.packet, "")
	_last_heard[seat] = Time.get_ticks_msec()


func _process(delta: float) -> void:
	_prefs_t -= delta
	if _prefs_t <= 0.0:
		_prefs_t = PREFS_EVERY
		_sync_prefs(false)
		_update_mic()
		update_button()
	var now := Time.get_ticks_msec()
	var names: Array = []
	for seat in _last_heard:
		if now - int(_last_heard[seat]) < SPEAKING_HOLD_MS:
			names.append(str(name_of.call(seat)) if name_of.is_valid() else str(seat))
	names.sort()
	if names != _speaking:
		_speaking = names
		speaking_changed.emit(names)


func _sync_prefs(force: bool) -> void:
	var p := {"type": "voice_prefs", "on": enabled(), "strangers": with_strangers()}
	if force or p != _prefs:
		_prefs = p
		send_prefs.call(p)


func stop() -> void:
	if mic:
		mic.stop()
	for s in players:
		(players[s] as VoiceCall).stop()
	set_process(false)


## The mic VoiceCall's "socket": audio packets go to the game server; mute notices aren't needed in a match.
class _Out:
	extends RefCounted
	var owner_voice: SquadVoice
	func _init(o: SquadVoice) -> void:
		owner_voice = o
	func send_data(op: int, bytes: PackedByteArray) -> void:
		if op == VoiceCall.OP_AUDIO and owner_voice.live():
			owner_voice.send_packet.call(NetProtocol.encode_voice(bytes))
