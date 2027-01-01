class_name KvVoiceBook
extends RefCounted
## What the server knows about voices (LB-6): who doesn't want to hear whom, for good, and the last 60 s of what was said,
## with who heard it. Those seconds lie in memory only and run out by themselves. When a player reports a voice, what that
## player really heard of it goes to the brain as evidence; nothing else is ever written down.

const KEEP_MS := 60000
const PART := 90000                      ## bytes of one call
const AGAIN_S := 5.0
const WAITS_MOST := 200                  ## calls that wait for a line to the brain

var ask := Callable()                    ## KvBrain.ask. None: silent only until the island ends, and nothing can be reported
var silent := {}                         ## ticket → {ticket: true}: the first doesn't hear the second
var _kept := {}                          ## ticket of who spoke → [[ms, codec, {ticket: true}]]
var _waits: Array = []                   ## [what, payload]
var _busy := false
var _next := 0.0


func hears(by: String, of: String) -> bool:
	return by == "" or of == "" or not silent.get(by, {}).has(of)


## A player has come: what their lists and those of the others say. `others`: tickets of who is here already.
func came(ticket: String, others: Array, token: String) -> void:
	others = others.filter(func(t: String) -> bool: return t != "" and t != ticket)
	if not ask.is_valid() or ticket == "" or others.is_empty():
		return
	var r: Dictionary = await ask.call("kv_voice_lists", {"token": token, "ticket": ticket, "others": others})
	for q: Array in [["mine", true], ["theirs", false]]:
		if not r.get(q[0]) is Array:
			continue
		for i: Variant in r[q[0]]:
			if (i is float or i is int) and int(i) >= 0 and int(i) < others.size():
				var o: String = others[int(i)]
				_shut(ticket if q[1] else o, o if q[1] else ticket, true)


func _shut(by: String, of: String, yes: bool) -> void:
	if not silent.has(by):
		silent[by] = {}
	if yes:
		silent[by][of] = true
	else:
		silent[by].erase(of)


## Gone: their own list is read anew when they come back. What the others want stays.
func left(ticket: String) -> void:
	silent.erase(ticket)


func hush(by: String, of: String, yes: bool, token: String) -> void:
	if by == "" or of == "" or by == of:
		return
	_shut(by, of, yes)
	_later("kv_voice_hush", {"token": token, "by": by, "of": of, "on": yes})


# ---------------------------------------------------------------- the last 60 s

func passed(of: String, codec: PackedByteArray, to: Dictionary, ms := Time.get_ticks_msec()) -> void:
	if not ask.is_valid() or of == "" or to.is_empty():
		return                               # nobody could ever report it: not even kept for a second
	if not _kept.has(of):
		_kept[of] = []
	_kept[of].append([ms, codec, to])


func _forget(ms: int) -> void:
	for of: String in _kept.keys():
		var l: Array = _kept[of]
		var n := 0
		while n < l.size() and ms - int(l[n][0]) > KEEP_MS:
			n += 1
		if n == l.size():
			_kept.erase(of)
		elif n > 0:
			_kept[of] = l.slice(n)


## What `by` heard of `of`, as one run of bytes: [u32 ms since the first][u16 size][codec] …
func heard(by: String, of: String, ms := Time.get_ticks_msec()) -> PackedByteArray:
	_forget(ms)
	var out := PackedByteArray()
	var from := -1
	for e: Array in _kept.get(of, []):
		if not e[2].has(by):
			continue
		from = int(e[0]) if from < 0 else from
		var head := PackedByteArray()
		head.resize(6)
		head.encode_u32(0, int(e[0]) - from)
		head.encode_u16(4, e[1].size())
		out.append_array(head)
		out.append_array(e[1])
	return out


## → was there anything to report? Who never heard them can't report their voice.
func report(by: String, of: String, token: String, ms := Time.get_ticks_msec()) -> bool:
	if by == "" or of == "" or by == of or not ask.is_valid():
		return false
	var all := heard(by, of, ms)
	if all.is_empty():
		return false
	var parts := ceili(all.size() / float(PART))
	for i in parts:
		_later("kv_voice_report", {"token": token, "by": by, "of": of, "part": i, "parts": parts, "data": Marshalls.raw_to_base64(all.slice(i * PART, (i + 1) * PART))})
	_shut(by, of, true)                      # the brain writes that down too
	return true


# ---------------------------------------------------------------- to the brain, one after the other, until it answers

func _later(what: String, p: Dictionary) -> void:
	if ask.is_valid() and _waits.size() < WAITS_MOST:
		_waits.append([what, p])


func step(dt: float) -> void:
	_next -= dt
	if _next > 0.0 or _busy:
		return
	_next = 0.2
	_forget(Time.get_ticks_msec())
	if _waits.is_empty():
		return
	_busy = true
	var r: Dictionary = await ask.call(_waits[0][0], _waits[0][1])
	_busy = false
	if r.get("lost", false):
		_next = AGAIN_S
		return
	if r.has("error"):
		print("VOICE the brain says no to %s" % _waits[0][0])      # no names, no words of anybody
	_waits.pop_front()


func waiting() -> int:
	return _waits.size()
