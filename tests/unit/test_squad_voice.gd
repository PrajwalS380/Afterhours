extends "res://tests/test_case.gd"
## Squad voice (FUT-009, D-1203): the game server passes voice only to teammates who may hear it; strangers only
## when both chose it; muted players are dropped on my phone; push-to-talk sends only while held.


func _match() -> ServerMatch:
	var sm := ServerMatch.new()
	sm.match_seed = 5
	add_child(sm)
	sm._start()
	sm.voice_out = func(peer: int, _b: PackedByteArray) -> void: sm.set_meta("last_to", peer)
	for seat in 3:
		sm._peer_of[seat] = 100 + seat
		sm._seat_of[100 + seat] = seat
	return sm


func _restore_hello(saved: Dictionary) -> void:
	NetService.peer_hello = saved


func test_voice_goes_only_to_teammates_who_may_hear_it() -> void:
	var saved: Dictionary = NetService.peer_hello.duplicate()
	var sm := _match()
	var pkt := NetProtocol.encode_voice(PackedByteArray([1, 0, 0, 0, 0, 0, 9, 9, 9]))
	assert_eq((sm.game.bodies[0] as PlayerBody).team, (sm.game.bodies[1] as PlayerBody).team, "seats 0 and 1 are a duo")
	assert_true((sm.game.bodies[0] as PlayerBody).team != (sm.game.bodies[2] as PlayerBody).team)
	NetService.peer_hello = {100: {"duo": ""}, 101: {"duo": ""}, 102: {"duo": ""}}
	for s in 3:
		sm._voice_prefs[s] = {"on": true, "strangers": false}
	assert_eq(sm.relay_voice(0, pkt, 1000), 0, "off until the owner switches it on")
	sm.squad_voice = true
	assert_eq(sm.relay_voice(0, pkt, 1000), 0, "AC3: strangers can't hear each other by default")
	sm._voice_prefs[0] = {"on": true, "strangers": true}
	assert_eq(sm.relay_voice(0, pkt, 1000), 0, "both must choose it")
	sm._voice_prefs[1] = {"on": true, "strangers": true}
	sm._voice_prefs[2] = {"on": true, "strangers": true}
	assert_eq(sm.relay_voice(0, pkt, 1000), 1, "my partner only, never the other team")
	assert_eq(sm.get_meta("last_to"), 101)
	assert_true((sm._voice_heard.get(1, {}) as Dictionary).has(0), "remembered for a report (nothing recorded)")
	for s in 3:
		sm._voice_prefs[s] = {"on": true, "strangers": false}
	NetService.peer_hello = {100: {"duo": "k1"}, 101: {"duo": "k1"}, 102: {"duo": ""}}
	assert_eq(sm.relay_voice(0, pkt, 1000), 1, "a party partner hears me without the strangers switch")
	sm._voice_prefs[1] = {"on": false, "strangers": false}
	assert_eq(sm.relay_voice(0, pkt, 1000), 0, "their voice is off: nothing goes to them")
	sm._voice_prefs[1] = {"on": true, "strangers": false}
	var big := PackedByteArray()
	big.resize(NetProtocol.VOICE_MAX + 50)
	big[0] = NetProtocol.VOICE
	assert_eq(sm.relay_voice(0, big, 2000), 0, "too big: dropped")
	var through := 0
	for i in 45:
		through += sm.relay_voice(0, pkt, 3000 + i)
	assert_eq(through, ServerMatch.VOICE_PER_SECOND, "at most 30 packets a second")
	assert_eq(NetProtocol.decode_voice(NetProtocol.voice_from(7, pkt)).seat, 7)
	assert_eq(NetProtocol.decode_voice(NetProtocol.voice_from(7, pkt)).packet, pkt.slice(1))
	sm.free()
	_restore_hello(saved)


func test_my_phone_drops_muted_players_and_sends_only_while_held() -> void:
	var saved := {}
	for k in ["squad_voice", "voice_ptt", "voice_strangers"]:
		saved[k] = Settings.get_value("audio", k)
	Settings.set_value("audio", "squad_voice", true)
	Settings.set_value("audio", "voice_ptt", true)
	var sent: Array = []
	var prefs: Array = []
	var v := SquadVoice.new()
	v.connect_mic = false
	v.name_of = func(seat: int) -> String: return ["me", "nova", "moth"][seat]
	v.send_packet = func(b: PackedByteArray) -> void: sent.append(b)
	v.send_prefs = func(p: Dictionary) -> void: prefs.append(p)
	add_child(v)
	assert_eq(prefs[0], {"type": "voice_prefs", "on": true, "strangers": false}, "tells the server; strangers off")
	var speech := PackedFloat32Array()
	speech.resize(VoiceCodec.FRAME * 3)
	for i in speech.size():
		speech[i] = 0.3 * sin(TAU * 300.0 * i / VoiceCodec.RATE)
	v.mic.push_mic(speech)
	assert_eq(sent.size(), 0, "push-to-talk: nothing while the button is up")
	v.set_holding(true)
	v.mic.push_mic(speech)
	assert_eq(sent.size(), 3)
	assert_eq(sent[0][0], NetProtocol.VOICE)
	v.set_holding(false)
	v.mic.push_mic(speech)
	assert_eq(sent.size(), 3, "released: stops at once")
	var codec := VoiceCodec.new()
	var from_nova := NetProtocol.voice_from(1, NetProtocol.encode_voice(codec.encode(speech.slice(0, VoiceCodec.FRAME), 0)))
	v.on_packet(from_nova)
	assert_true(v.players.has(1), "nova's voice plays")
	MuteList._remember("", "moth", true)
	v.on_packet(NetProtocol.voice_from(2, NetProtocol.encode_voice(codec.encode(speech.slice(0, VoiceCodec.FRAME), 1))))
	assert_false(v.players.has(2), "AC2: a muted player is never played")
	assert_eq(v.dropped_muted, 1)
	MuteList._remember("", "moth", false)
	Settings.set_value("audio", "voice_strangers", true)
	v._sync_prefs(false)
	assert_eq(prefs[-1].strangers, true, "changing the setting tells the server")
	v.stop()
	v.queue_free()
	for k in saved:
		Settings.set_value("audio", k, saved[k])


func test_the_hud_button_holds_to_talk_in_any_mode() -> void:
	var saved_ptt = Settings.get_value("audio", "voice_ptt")
	var saved_on = Settings.get_value("audio", "squad_voice")
	Settings.set_value("audio", "voice_ptt", true)
	Settings.set_value("audio", "squad_voice", true)
	var host := Node.new()
	var layer := CanvasLayer.new()
	host.add_child(layer)
	add_child(host)
	var v := SquadVoice.attach(host, layer, null, func() -> Array: return [], true)
	assert_true(v.mic_button != null and v.mic_button.get_parent() == layer)
	assert_eq(v.mic_button.text, "HOLD\nMIC")
	v.mic_button.button_down.emit()
	assert_true(v.live(), "held: talking")
	assert_eq(v.mic_button.text, "TALK")
	v.mic_button.button_up.emit()
	assert_false(v.live(), "released: quiet")
	Settings.set_value("audio", "voice_ptt", false)
	v.update_button()
	assert_eq(v.mic_button.text, "MIC\nON", "open mic")
	v.mic_button.button_up.emit()
	assert_false(SquadVoice.enabled(), "a tap switches open mic off")
	host.queue_free()
	Settings.set_value("audio", "voice_ptt", saved_ptt)
	Settings.set_value("audio", "squad_voice", saved_on)
