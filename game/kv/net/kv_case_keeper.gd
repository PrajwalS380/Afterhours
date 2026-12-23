class_name KvCaseKeeper
extends RefCounted
## One player's case on the server of a shared night. It alone knows where clues lie and who knows something. The phone
## asks for one thing at a time and gets one answer. The island has checked before that the player stands there.

const NEAR := 0.4                        ## m between the place that's searched and the clue

var practice: RefCounted                 ## KvPractice or, with a brain, KvBrainCase: the same names and replies
var lane: KvLane
var names := {}                          ## resident id → name
var where := {}                          ## clue id → Vector3
var told_by := {}                        ## clue id → who knows it
var carrier := ""
var carried := ""
var _talks := {}                         ## who → how often
var _seen_note := false


func _init(p: RefCounted, l: KvLane, names_: Dictionary) -> void:
	practice = p
	lane = l
	names = names_
	place()


## Everything nobody found yet gets its place, also again after a mistake.
func place() -> void:
	var q: Dictionary = practice.places()
	var suspects: Array = practice.suspects()
	var r := lay(q, suspects, names, lane)
	where = r.where
	told_by = r.told_by
	carrier = r.carrier
	carried = r.carried


## Which clue lies where, or who knows or carries it. The phone does the same alone when there's no server.
static func lay(p: Dictionary, suspects: Array, names_: Dictionary, lane_: KvLane) -> Dictionary:
	var out := {"where": {}, "told_by": {}, "carrier": "", "carried": ""}
	var ids := names_.keys()
	ids.sort()
	var strangers := ids.filter(func(id: String) -> bool: return not suspects.any(func(s: Dictionary) -> bool: return s.id == id))
	var turn := absi(hash(str(suspects)))
	for q: Dictionary in p.places:
		if q.clue_id == p.watch:                 # not in a drawer: in the past
			continue
		var k := int(str(q.clue_id).trim_prefix("c"))
		if q.carried:
			out.carrier = strangers[turn % strangers.size()]
			out.carried = q.clue_id
		elif q.sense == "heard":
			out.told_by[q.clue_id] = strangers[(turn + 1 + k) % strangers.size()]
		else:
			var at := KvPlaces.at(q.place.where, q.clue_id, lane_)
			if at != Vector3.INF:
				out.where[q.clue_id] = at
			else:                                  # an odd habit: it's seen on the person themselves
				for id: String in ids:
					if names_[id] == q.place.where:
						out.told_by[q.clue_id] = id
	return out


## kv_case, kv_case_board, kv_case_accuse, as the phone's case book asks them.
func ask(what: String, payload: Dictionary) -> Dictionary:
	match what:
		"kv_case":
			var next: bool = payload.get("next") == true and practice.state != "open"
			var r: Dictionary = await practice.ask(what, {"next": next})
			if next and r.has("ok"):
				_talks = {}
				_seen_note = false
				place()
			return r
		"kv_case_board":
			if payload.get("cards") is Array and payload.get("threads") is Array:
				return await practice.ask(what, payload)
		"kv_case_accuse":
			if payload.get("who") is String and payload.get("proofs") is Array:
				var r: Dictionary = await practice.ask(what, payload)
				if practice.state == "open":
					place()
				return r
	return {"ok": false, "error": "Unknown"}


## → {clue} or {}
func search(at: Vector3) -> Dictionary:
	for id: String in where:
		if at.distance_to(where[id]) < NEAR:
			return await _give(id)
	return {}


## → {clue}, {carries: true}, {says: line} or {}
func talk(who: String) -> Dictionary:
	var knows := told_by.keys().filter(func(c: String) -> bool: return told_by[c] == who)
	knows.sort()
	if not knows.is_empty():
		return await _give(knows[0])
	if who == carrier and carrier != "":
		_seen_note = true
		return {"carries": true}
	var n := int(_talks.get(who, 0))
	_talks[who] = n + 1
	var says: Dictionary = practice.places().says
	return {"says": says.line} if says.who == who and n == 0 else {}


## The note a stranger carries, after they gave it or it was taken.
func note(who: String) -> Dictionary:
	return await _give(carried) if who == carrier and _seen_note and carried != "" else {}


## The watch at the open board: {past, id, clue, does, hand}, or only {past} in a case without it.
func watch() -> Dictionary:
	if "c0" not in practice.found:
		return {}
	var p: Dictionary = practice.places()
	if p.watch == "":
		return {"past": p.past}
	var c: Dictionary = await practice.find(p.watch)
	if c.has("lost"):
		return c
	return {"past": p.past, "id": p.watch, "clue": {"id": c.id, "sense": c.sense, "text": c.text}, "does": c.watch.does, "hand": c.watch.hand} if c.has("watch") else {"past": p.past}


func _give(id: String) -> Dictionary:
	var c: Dictionary = await practice.find(id)
	if c.is_empty() or c.has("lost"):
		return c
	where.erase(id)
	told_by.erase(id)
	if carried == id:
		carried = ""
		carrier = ""
	return {"clue": {"id": c.id, "sense": c.sense, "text": c.text}}
