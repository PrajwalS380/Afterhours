class_name FightBracket
extends RefCounted
## A single-elimination bracket of 8 or 16 (DR-019 AC3, D-1115), seeded by rating: seed 1 meets the last seed in the
## first round, 1 and 2 can only meet in the final. With fewer fighters than places, the top seeds get byes.
## Pure data: FightClubMatch plays the bouts and reports the winners here.

var size := 8
var seeds: Array = []        ## fighter ids, best rating first (seed 1 = index 0)
var rounds: Array = []       ## rounds[r] = [{"a": id|"", "b": id|"", "winner": id|"", "how": ""}]
var _seed_of := {}


## entries: [{"id": String, "rating": float}]. size 8 or 16 (rounded up to fit everyone, at most 16).
func setup(entries: Array, bracket_size := 0) -> void:
	var list := entries.duplicate()
	list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return float(x.rating) > float(y.rating) if float(x.rating) != float(y.rating) else str(x.id) < str(y.id))
	size = bracket_size if bracket_size in FightClubConfig.BRACKET_SIZES else (8 if list.size() <= 8 else 16)
	if list.size() > size:
		list.resize(size)
	seeds = list.map(func(e: Dictionary) -> String: return str(e.id))
	_seed_of.clear()
	for i in seeds.size():
		_seed_of[seeds[i]] = i + 1
	rounds.clear()
	var first := []
	var order := seed_order(size)
	for i in range(0, size, 2):
		first.append({"a": _at(order[i]), "b": _at(order[i + 1]), "winner": "", "how": ""})
	rounds.append(first)
	var n := size / 2
	while n > 1:
		n /= 2
		var r := []
		for i in n:
			r.append({"a": "", "b": "", "winner": "", "how": ""})
		rounds.append(r)
	# Byes: a first-round place with nobody in it sends the other fighter straight through.
	for i in first.size():
		var m: Dictionary = first[i]
		if m.a == "" or m.b == "":
			_decide(0, i, m.a if m.a != "" else m.b, "bye")


func _at(seed_no: int) -> String:
	return seeds[seed_no - 1] if seed_no <= seeds.size() else ""


## The classic order: [1, 16, 8, 9, 4, 13, 5, 12, 2, 15, 7, 10, 3, 14, 6, 11] for 16, so the best two meet last.
static func seed_order(n: int) -> Array:
	var order := [1, 2]
	while order.size() < n:
		var m := order.size() * 2
		var next := []
		for s in order:
			next.append(s)
			next.append(m + 1 - s)
		order = next
	return order


func seed_of(id: String) -> int:
	return int(_seed_of.get(id, 0))


## The next bout to fight: {"round": r, "index": i, "a": id, "b": id}, or {} when the bracket is over.
func next_bout() -> Dictionary:
	for r in rounds.size():
		for i in rounds[r].size():
			var m: Dictionary = rounds[r][i]
			if m.winner == "" and m.a != "" and m.b != "":
				return {"round": r, "index": i, "a": m.a, "b": m.b}
	return {}


func report(r: int, i: int, winner: String, how: String) -> void:
	var m: Dictionary = rounds[r][i]
	if m.winner != "" or not (winner == m.a or winner == m.b):
		return
	_decide(r, i, winner, how)


func _decide(r: int, i: int, winner: String, how: String) -> void:
	var m: Dictionary = rounds[r][i]
	m.winner = winner
	m.how = how
	if r + 1 >= rounds.size() or winner == "":
		return
	var nxt: Dictionary = rounds[r + 1][i / 2]
	if i % 2 == 0:
		nxt.a = winner
	else:
		nxt.b = winner
	# Both feeders were empty places: nothing to fight further up either.
	if nxt.a != "" and nxt.b == "" and _feeder_empty(r, i + 1):
		_decide(r + 1, i / 2, nxt.a, "bye")
	elif nxt.b != "" and nxt.a == "" and _feeder_empty(r, i - 1):
		_decide(r + 1, i / 2, nxt.b, "bye")


func _feeder_empty(r: int, i: int) -> bool:
	var m: Dictionary = rounds[r][i]
	return m.a == "" and m.b == "" and m.winner == ""


## A fighter who left or was thrown out loses their next bout (AC9: rewards already earned stay).
func forfeit(id: String) -> void:
	for r in rounds.size():
		for i in rounds[r].size():
			var m: Dictionary = rounds[r][i]
			if m.winner != "":
				continue
			if m.a == id and m.b != "":
				_decide(r, i, m.b, "forfeit")
				return
			if m.b == id and m.a != "":
				_decide(r, i, m.a, "forfeit")
				return


func done() -> bool:
	return champion() != ""


func champion() -> String:
	return str(rounds[-1][0].winner) if not rounds.is_empty() else ""


## 1 champion, 2 runner-up, 3 semi-finals, 5 quarter-finals, 9 first round of 16; 0 = not in the bracket.
func placing(id: String) -> int:
	if not _seed_of.has(id):
		return 0
	if champion() == id:
		return 1
	for r in range(rounds.size() - 1, -1, -1):
		for m in rounds[r]:
			if (m.a == id or m.b == id) and m.winner != "" and m.winner != id:
				return (1 << (rounds.size() - 1 - r)) + 1
	return 0


## "Final", "Semi-final", "Quarter-final", "Round of 16".
func round_name(r: int) -> String:
	match rounds.size() - 1 - r:
		0: return "Final"
		1: return "Semi-final"
		2: return "Quarter-final"
	return "Round of %d" % (2 << (rounds.size() - 1 - r))


## Bouts in the whole bracket: everyone but the champion loses once (a bye is not a bout).
func bouts_total() -> int:
	return maxi(0, seeds.size() - 1)
