class_name KvBrainCase
extends RefCounted
## One player's real case, as the island server holds it: the brain's replies, asked with the player's signed ticket.
## Same names as KvPractice, so KvCaseKeeper doesn't care which of the two it has.

var line: Callable                        ## (what, payload) → reply, KvBrain.ask
var state := "open"
var found := []
var _who := {}                            ## {ticket, token}
var _view := {}
var _places := {}


func _init(brain: Callable, ticket: String, token: String) -> void:
	line = brain
	_who = {"ticket": ticket, "token": token}


## The first question. false: no such player, or nobody answers.
func open() -> bool:
	return await _load(false) and await _look()


func suspects() -> Array:
	return _view.suspects


func places() -> Dictionary:
	return _places


func ask(what: String, payload: Dictionary) -> Dictionary:
	match what:
		"kv_case":
			if payload.get("next", false) and state != "open":
				if not (await _load(true) and await _look()):
					return {"lost": true}
			return {"ok": true, "data": _view}
		"kv_case_board":
			var r := await _call(what, {"version": payload.get("version"), "cards": payload.cards, "threads": payload.threads})
			if r.has("version"):
				_view.board = {"version": r.version, "cards": payload.cards, "threads": payload.threads}
			return _answer(r)
		"kv_case_accuse":
			var r := await _call(what, {"who": payload.who, "proofs": payload.proofs})
			if r.has("lost"):                     # did it count? The brain knows
				await _load(false)
			elif r.has("state"):
				state = r.state
				_view.state = r.state
				_view.tries_left = r.tries_left
				if r.has("truth"):
					_view.truth = r.truth
			if state == "open":
				await _look()                       # what nobody found lies somewhere else now
			return _answer(r)
	return {"ok": false, "error": "Unknown"}


## {id, sense, text} and maybe watch, {} = no such clue, {"lost": true} = try again.
func find(clue_id: String) -> Dictionary:
	var r := await _call("kv_case_find", {"clue_id": clue_id})
	if r.has("lost"):
		return r
	if not r.get("clue") is Dictionary:
		return {}
	var c: Dictionary = r.clue.duplicate()
	if clue_id not in found:
		found.append(clue_id)
		_view.clues.append(r.clue)
	_places.places = _places.places.filter(func(q: Dictionary) -> bool: return q.clue_id != clue_id)
	if r.has("watch"):
		c.watch = r.watch
	return c


func _load(next: bool) -> bool:
	var r := await _call("kv_case", {"next": true} if next else {})
	if not r.get("suspects") is Array:
		return false
	_view = r
	state = r.state
	found = r.clues.map(func(c: Dictionary) -> String: return c.id)
	return true


func _look() -> bool:
	var r := await _call("kv_case_places", {})
	if not r.get("places") is Array:
		return false
	_places = r
	return true


func _call(what: String, payload: Dictionary) -> Dictionary:
	return await line.call(what, payload.merged(_who))


static func _answer(r: Dictionary) -> Dictionary:
	return r if r.has("lost") else {"ok": false, "error": r.error} if r.has("error") else {"ok": true, "data": r}
