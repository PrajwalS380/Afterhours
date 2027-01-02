extends "res://tests/integration/kv_survive_client.gd"
## Three phones of one team on a bad line, and a voice (LB-6). Stands still: nobody has to walk for this.
## Asha speaks (a tone) from when she is in until 24 s, then touches her microphone: off means off. Bina hears her, reports
## her after 13.5 s of it and hears nothing more. Chand hears her all the time, and speaks from 6 s to 10 s.
## Prints "KV VOICE <name> PASS/FAIL …". Arguments as for kv_survive_client.

const OFF_S := 24.0
const REPORT_S := 13.5                    ## s after the first piece of her voice: whoever came in late would hand in less
const STREAM := 250                      ## packets in 10 s

var _in := -1.0                          ## when the night began here
var _came := {}                          ## num → [packets, the first's number, the last's, packets since "now it's quiet", s of the last, s of the first]
var _quiet_from := INF
var _last_ms := 0
var _begins := 0                         ## more than once: the line was lost, and that is a fault here
var _went := 0                           ## what had gone out when it was switched off


func _ready() -> void:
	KvMatch.together = true
	super()
	night.link.began.connect(func(_e: Dictionary) -> void: _begins += 1)


func _thumbs(_c: InputCommand) -> void:
	pass


func _heard(d: PackedByteArray) -> void:
	if d.size() < 10:
		return
	var n := d[2]
	var seq := VoiceCodec.seq_of(d.slice(3))
	if not _came.has(n):
		_came[n] = [0, seq, seq, 0, 0.0, _t - _in]
	_came[n][0] += 1
	_came[n][1] = mini(_came[n][1], seq)
	_came[n][2] = maxi(_came[n][2], seq)
	_came[n][4] = _t - _in
	if _t > _quiet_from:
		_came[n][3] += 1


func _process(dt: float) -> void:
	_t += dt
	var ms := Time.get_ticks_msec()
	if _last_ms > 0 and ms - _last_ms > 500:
		print("STOOD STILL %.1f s, until %.1f s" % [(ms - _last_ms) / 1000.0, _t])
	_last_ms = ms
	if night == null or night.link == null or not night.link.on or night.voice == null:
		return
	var v := night.voice
	if _in < 0.0:
		_in = _t
		v.ask_phone = false
		night.link.spoken.connect(_heard)
	var t := _t - _in
	var talks := t < OFF_S if _name == "Asha" else t > 6.0 and t < 10.0 if _name == "Chand" else false
	if talks and v.mic == KvVoice.OFF:
		v.set_mic(KvVoice.TEAM)
	elif not talks and v.mic != KvVoice.OFF:
		v.set_mic(KvVoice.OFF)
		_went = v.out
	var tone := PackedFloat32Array()         # the room goes on sounding: only the sign decides
	tone.resize(int(VoiceCodec.RATE * minf(dt, 0.2)))
	for i in tone.size():
		tone[i] = sin(i * 0.2) * 0.3
	if _name != "Bina":
		v._call.push_mic(tone)
	if _name == "Bina" and _quiet_from == INF:
		for n: int in _came:
			if _came[n][0] > STREAM / 2 and t - _came[n][5] > REPORT_S:
				v.report(n)
				_quiet_from = _t + 1.0       # what was on its way
	# Each phone counts from when it came in itself: Chand can't know when Asha switched off, only that she has fallen silent.
	if _name == "Chand" and _quiet_from == INF and t > OFF_S * 0.5 and not _came.is_empty() and _came.values().all(func(c: Array) -> bool: return t - c[4] > 1.5):
		_quiet_from = _t


func _end() -> void:
	var v := night.voice if night else null
	var ok := v != null and _in >= 0.0 and _begins == 1
	var words := ""
	if ok:
		if _name != "Bina":
			ok = v.out > 50 and v.out == _went and v.mic == KvVoice.OFF
			words = "said %d, after off %d; " % [v.out, v.out - _went]
		for n: int in _came:
			var c: Array = _came[n]
			var sent: int = c[2] - c[1] + 1
			var m: KvVoice.Mouth = v._mouths.get(n)
			var whole: float = float(c[0]) / sent
			words += "heard %d of %d (%.0f%%), played %d, too late %d, the last at %.1f s, after quiet %d; " % [c[0], sent, whole * 100.0, m.played if m else 0, m.late if m else 0, c[4], c[3]]
			ok = ok and c[3] == 0
			if sent > STREAM:
				ok = ok and whole > 0.85 and m.played > c[0] * 0.85
		if _name == "Bina":
			ok = ok and _came.size() == 2 and v.reported.size() == 1 and v.silent.size() == 1
		if _name == "Chand":
			ok = ok and _came.size() == 1 and _quiet_from < INF
	print("KV VOICE %s %s: %sreported %s; came in %d times" % [_name, "PASS" if ok else "FAIL", words, v.reported.keys() if v else [], _begins])
	get_tree().quit(0 if ok else 1)
