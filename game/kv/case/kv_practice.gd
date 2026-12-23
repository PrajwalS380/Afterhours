class_name KvPractice
extends RefCounted
## Plays the server's part without a connection, with ready-made cases (tools/kv/practice_cases.js). Their answers are
## in this app, so nothing can be earned with them. Same names, same rules, same replies as case_calls.ts.

const FILE := "res://game/kv/case/practice.json"
const WRONG_MAX := 3

var cases: Array = []
var n := 0
var state := "open"
var wrong := 0
var moved := 0
var found := []
var board := {"version": 0, "cards": [], "threads": []}
var another := Callable()                ## says which case comes next (none = the following one). Must not hold this object: it would never be freed


func _init(first := 0) -> void:
	cases = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	n = posmod(first, cases.size())


func ask(what: String, payload: Dictionary) -> Dictionary:
	match what:
		"kv_case":
			if payload.get("next", false) and state != "open":
				n = another.call() if another.is_valid() else (n + 1) % cases.size()
				state = "open"
				wrong = 0
				moved = 0
				found = []
				board = {"version": 0, "cards": [], "threads": []}
			return {"ok": true, "data": _view()}
		"kv_case_board":
			board = {"version": int(board.version) + 1, "cards": payload.cards, "threads": payload.threads}
			return {"ok": true, "data": {"version": board.version}}
		"kv_case_accuse":
			return _accuse(str(payload.who), payload.proofs)
	return {"ok": false, "error": "Unknown"}


func suspects() -> Array:
	return cases[n].suspects


## What the island server gets: kv_case_places.
func places() -> Dictionary:
	var c: Dictionary = cases[n]
	var left := []
	for q: Dictionary in c.clues:
		if state == "open" and q.id not in found:
			left.append({"clue_id": q.id, "sense": q.sense, "big": q.big, "carried": q.carried, "place": {"where": KvPlaces.moved(q.where, moved)}})
	return {"board": c.board, "past": c.past, "watch": c.watch, "says": {"who": c.truth.liar, "line": "I've never been upstairs."}, "places": left}


## kv_case_find. {} when there's no such clue or the case has ended.
func find(clue_id: String) -> Dictionary:
	if state != "open":
		return {}
	for q: Dictionary in cases[n].clues:
		if q.id == clue_id:
			if clue_id not in found:
				found.append(clue_id)
			var out := _clue(q)
			if q.has("shows"):
				out.watch = q.shows
			return out
	return {}


func _clue(q: Dictionary) -> Dictionary:
	return {"id": q.id, "sense": q.sense, "text": q.text}


func _view() -> Dictionary:
	var c: Dictionary = cases[n]
	var out := {"level": 1, "state": state, "wrong": wrong, "tries_left": WRONG_MAX - wrong, "suspects": c.suspects, "board": board, "clues": []}
	for id: String in found:
		for q: Dictionary in c.clues:
			if q.id == id:
				out.clues.append(_clue(q))
	if state == "solved":
		out.truth = c.truth
	return out


func _accuse(who: String, proofs: Array) -> Dictionary:
	if state != "open":
		return {"ok": false, "error": "This case has ended."}
	var c: Dictionary = cases[n]
	var cleared := {}
	for q: Dictionary in c.clues:
		if q.id in proofs.slice(0, 2) and q.id in found:
			for w: String in q.clears:
				if w != who:
					cleared[w] = true
	var result := "weak_proof" if cleared.size() < 2 else "right" if who == c.truth.who else "wrong_person"
	if result == "right":
		state = "solved"
	else:
		moved += 1
		if result == "wrong_person":
			wrong += 1
		if wrong >= WRONG_MAX:
			state = "unsolved"
	var d := {"result": result, "state": state, "tries_left": WRONG_MAX - wrong}
	if state == "solved":
		d.truth = c.truth
	return {"ok": true, "data": d}
