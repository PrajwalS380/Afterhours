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
