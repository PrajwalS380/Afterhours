class_name KvCaseBook
extends RefCounted
## The player's own case as the phone knows it (pieces 19 and 20): what was found, the wall, the tries.
## The answer isn't here. It comes from the server after a right accusation.
##
## Works without a connection: the last case is kept on the phone, and the wall can be arranged. It's sent
## when the connection is back. Accusing needs the server: it's never sent twice by itself.

signal changed

const FILE := "user://kv_case.json"
const SEND_AFTER := 1.5                      ## s without a change before the wall is sent

## Asks the server: (name, payload) → {ok, data} or {ok, error}. Tests put a fake here.
var ask := func(name_: String, payload: Dictionary) -> Dictionary:
	return await BackendService.call_rpc_ex(name_, payload)
var file := FILE

var level := 1
var state := ""                              ## "" nothing yet · open · solved · unsolved
var tries_left := 3
var suspects: Array = []                     ## [{id, name}]
var clues: Array = []                        ## [{id, sense, text}] in the order they were found
var cards := {}                              ## clue id → Vector2 (0..1 on the wall)
var threads: Array = []                      ## [[clue id, clue or suspect id]]
var truth := {}
var said := ""                               ## one line for the player, "" = nothing to say
var _version := 0
var _unsent := false
var _still := 0.0
var _busy := false


## Shows the kept case at once, then asks the server.
func open(next := false) -> bool:
	if state == "" and not next:
		_read(_load(), true)
	var r: Dictionary = await ask.call("kv_case", {"next": true} if next else {})
	if not r.get("ok", false):
		said = str(r.get("error", ""))
		changed.emit()
		return false
	said = ""
	_read(r.data, next or not _unsent)
	_save()
	changed.emit()
	return true


## A clue has just been earned (the island server says so).
func add_clue(clue: Dictionary) -> void:
	if clues.any(func(c: Dictionary) -> bool: return c.id == clue.id):
		return
	clues.append(clue)
	_save()
	changed.emit()


func clue(id: String) -> Dictionary:
	for c: Dictionary in clues:
		if c.id == id:
			return c
	return {}


func has_clue(id: String) -> bool:
	return clues.any(func(c: Dictionary) -> bool: return c.id == id)


func suspect_name(id: String) -> String:
	for s: Dictionary in suspects:
		if s.id == id:
			return s.name
	return ""


# ---------------------------------------------------------------- the wall

func pin(clue_id: String, at: Vector2) -> void:
	if clue(clue_id).is_empty() or state != "open":
		return
	cards[clue_id] = at.clamp(Vector2.ZERO, Vector2.ONE)
	_touched()


func unpin(clue_id: String) -> void:
	cards.erase(clue_id)
	threads = threads.filter(func(t: Array) -> bool: return clue_id not in t)
	_touched()


## Ties a thread, or takes it off when it's already there. Clue to clue has no direction.
func tie(a: String, b: String) -> void:
	if not cards.has(a) or a == b or (not cards.has(b) and suspect_name(b) == "") or state != "open":
		return
	for t: Array in threads:
		if (t[0] == a and t[1] == b) or (t[0] == b and t[1] == a):
			threads.erase(t)
			_touched()
			return
	threads.append([a, b])
	_touched()


## A thread sags when it plainly can't be right: the clue names somebody, and it isn't this person.
## It looks only at words the player has read, so it gives nothing away.
func sags(t: Array) -> bool:
	var who := suspect_name(t[1])
	if who == "":
		return false
	var text := str(clue(t[0]).get("text", ""))
	if who in text:
		return false
	return suspects.any(func(s: Dictionary) -> bool: return str(s.name) in text)


# ---------------------------------------------------------------- accusing

func can_accuse(who: String, proofs: Array) -> bool:
	return state == "open" and not _busy and suspect_name(who) != "" and proofs.size() == 2 \
		and proofs[0] != proofs[1] and proofs.all(func(p: String) -> bool: return not clue(p).is_empty())


## → "right", "wrong_person", "weak_proof", or "" when it didn't reach the server (nothing is lost then).
func accuse(who: String, proofs: Array) -> String:
	if not can_accuse(who, proofs):
		return ""
	_busy = true
	var r: Dictionary = await ask.call("kv_case_accuse", {"who": who, "proofs": proofs})
	_busy = false
	if not r.get("ok", false):
		# Did it arrive or not? The server knows. Ask it instead of accusing again.
		said = str(r.get("error", ""))
		var why := said
		await open()
		if said == "":
			said = why if state == "open" else ""
		changed.emit()
		return "right" if state == "solved" else ""
	state = r.data.state
	tries_left = int(r.data.tries_left)
	truth = r.data.get("truth", {})
	said = ""
	_save()
	changed.emit()
	return r.data.result


# ---------------------------------------------------------------- sending and keeping

## Call every frame or tick. The wall is sent when the player stops moving things.
func tick(delta: float) -> void:
	if not _unsent or _busy:
		return
	_still += delta
	if _still >= SEND_AFTER:
		await send_wall()


func send_wall() -> void:
	if not _unsent or _busy or state != "open":
		return
	_busy = true
	_still = 0.0
	_unsent = false                              # a change during the call sets it again
	var r: Dictionary = await ask.call("kv_case_board", {"version": _version,
		"cards": cards.keys().map(func(id: String) -> Dictionary: return {"clue": id, "x": cards[id].x, "y": cards[id].y}),
		"threads": threads.map(func(t: Array) -> Dictionary: return {"a": t[0], "b": t[1]})})
	_busy = false
	if r.get("ok", false):
		_version = int(r.data.version)
	elif "another phone" in str(r.get("error", "")):
		_unsent = false                          # the other phone was later: its wall counts
		await open()
		return
	else:
		_unsent = true                           # no connection: try again after the next pause
		_still = -8.0
	_save()


func _touched() -> void:
	_unsent = true
	_still = 0.0
	_save()
	changed.emit()


func _read(d: Dictionary, wall_too: bool) -> void:
	if not (d.get("suspects") is Array and d.get("clues") is Array):
		return
	level = int(d.get("level", 1))
	state = str(d.get("state", "open"))
	tries_left = int(d.get("tries_left", 3))
	suspects = d.suspects
	clues = d.clues.filter(func(c: Variant) -> bool: return c is Dictionary and c.has_all(["id", "sense", "text"]))
	truth = d.get("truth", {})
	var b: Dictionary = d.get("board", {})
	var newer := int(b.get("version", 0)) != _version      # another phone was here meanwhile: its wall counts
	_version = int(b.get("version", 0))
	if not wall_too and not newer:
		return
	_unsent = bool(d.get("unsent", false))
	cards = {}
	for c: Dictionary in b.get("cards", []):
		if not clue(str(c.get("clue", ""))).is_empty():
			cards[c.clue] = Vector2(float(c.get("x", .5)), float(c.get("y", .5)))
	threads = b.get("threads", []).map(func(t: Dictionary) -> Array: return [t.a, t.b])


func _save() -> void:
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"level": level, "state": state, "tries_left": tries_left, "suspects": suspects, "clues": clues, "truth": truth, "unsent": _unsent,
			"board": {"version": _version, "cards": cards.keys().map(func(id: String) -> Dictionary: return {"clue": id, "x": cards[id].x, "y": cards[id].y}),
				"threads": threads.map(func(t: Array) -> Dictionary: return {"a": t[0], "b": t[1]})}}))


func _load() -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var j := JSON.new()                          # a damaged file isn't an error: the server has everything
	return j.data if j.parse(FileAccess.get_file_as_string(file)) == OK and j.data is Dictionary else {}
