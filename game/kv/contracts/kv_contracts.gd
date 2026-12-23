class_name KvContracts
extends RefCounted
## Reads and checks the seven shared contracts (K-03; docs/kaalvansh/contracts, chapter 45). The files beside this script
## are exact copies: docs/ isn't part of the phone build. A unit test fails when a copy is out of date.
## Every check returns a list of plain sentences. An empty list means the data is right.
##   KvContracts.check_mark({"kind": "seat", "id": "N4/seat/1", "height": 0.45, "what": "bed"}) → sentences
## Fields with a default may be left out. All others are needed. A field the contract doesn't know is refused.

const DIR := "res://game/kv/contracts/"
const FILES := {"marks": 1, "surfaces": 2, "weather": 3, "light": 4, "hands": 5, "rooms": 6, "budget": 7}
const TYPES := ["float", "int", "bool", "text", "id", "asset", "degrees", "vec3", "one_of", "list", "list_of_ids"]
static var _files := {}


static func file(contract: String) -> Dictionary:
	if not _files.has(contract):
		if not FILES.has(contract):
			push_error("There is no contract called '%s'." % contract)
			return {}
		var json: JSON = load("%s%d_%s.json" % [DIR, FILES[contract], contract])
		_files[contract] = json.data if json else {}
	return _files[contract]


static func kinds() -> Array:
	return file("marks").kinds.keys()


# ---------------------------------------------------------------- one thing at a time

## A mark: {kind, id, ...the fields of that kind}. Four kinds (seat, spot, water, way) have a field that
## is itself called "kind" in the contract. It is written as "what", because a mark can have only one "kind" (question 27).
static func check_mark(mark: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var kind := str(mark.get("kind", ""))
	var known: Dictionary = file("marks").kinds
	if not known.has(kind):
		out.append("%s: '%s' is not a kind of mark. The kinds are: %s." % [_name(mark), kind, ", ".join(known.keys())])
		return out
	if not is_mark_id(str(mark.get("id", ""))):
		out.append("%s: the id must be house/kind/number, for example N4/%s/1." % [_name(mark), kind])
	elif str(mark.id).get_slice("/", 1) != kind:
		out.append("%s: the id says '%s', but the mark is a %s." % [_name(mark), str(mark.id).get_slice("/", 1), kind])
	var rest := mark.duplicate()
	rest.erase("kind")
	rest.erase("id")
	var fields: Dictionary = known[kind].duplicate()
	if fields.has("kind"):
		fields["what"] = fields.kind
		fields.erase("kind")
	out.append_array(_check(_name(mark), rest, fields))
	return out


static func check_lamp(lamp: Dictionary) -> PackedStringArray:
	return _check("Lamp %s" % lamp.get("id", "without an id"), lamp, file("light").lamp, ["meter"])


static func check_thing(name: String, thing: Dictionary) -> PackedStringArray:
	var out := _check(name, thing, file("hands").thing)
	if thing.get("grips") is Array:
		var n: int = thing.grips.size()
		if n > 2 or (n == 0 and thing.get("form") != "none"):
			out.append("%s: it has %d grips. A thing has 1 or 2, or none with the form 'none'." % [name, n])
	return out


static func check_room(name: String, room: Dictionary) -> PackedStringArray:
	var out := _check(name, room, file("rooms").room)
	if room.get("openings") is Array:
		for i in room.openings.size():
			var o: Variant = room.openings[i]
			if not (o is Dictionary and o.has_all(["width", "height", "to", "shut"])):
				out.append("%s: opening %d needs width, height, to and shut." % [name, i + 1])
	return out


static func check_weather(state: Dictionary) -> PackedStringArray:
	return _check("Weather", state, file("weather").state)


static func is_mark_id(id: String) -> bool:
	var p := id.split("/")
	return p.size() == 3 and p[0] != "" and p[1] != "" and p[2].is_valid_int() and int(p[2]) > 0


# ---------------------------------------------------------------- many marks together

## Every mark alone, then: no id twice, and what each house must hold. `houses` = {"N4": "enter", "N5": "front"}.
static func check_marks(marks: Array, houses := {}) -> PackedStringArray:
	var out := PackedStringArray()
	var seen := {}
	var count := {}
	for m: Dictionary in marks:
		out.append_array(check_mark(m))
		var id := str(m.get("id", ""))
		if seen.has(id):
			out.append("%s: this id is used twice." % id)
		seen[id] = true
		var key := "%s/%s" % [id.get_slice("/", 0), m.get("kind", "")]
		count[key] = int(count.get(key, 0)) + 1
	var rules: Dictionary = file("marks").per_house
	for h: String in houses:
		if not rules.has(houses[h]):
			out.append("%s: a house is 'enter' or 'front', not '%s'." % [h, houses[h]])
			continue
		for need: String in rules[houses[h]]:
			var kind := "way" if need in ["ways_out", "way_past"] else need
			var has := int(count.get("%s/%s" % [h, kind], 0))
			if has < int(rules[houses[h]][need]):
				out.append("%s: it has %d of '%s' and needs at least %d." % [h, has, need, int(rules[houses[h]][need])])
	return out


# ---------------------------------------------------------------- the files themselves

## Is a contract file well formed? Every field has a known type, and every number says its unit. Only three numbers may go
## without: a whole number (a count), a share between 0 and 1, and degrees.
static func check_file(contract: String, data: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if data.get("contract") != contract:
		out.append("The file says it is the contract '%s', not '%s'." % [data.get("contract", ""), contract])
	_walk(contract, data, out)
	return out


static func _walk(path: String, node: Variant, out: PackedStringArray) -> void:
	if not node is Dictionary:
		return
	if not node.get("type") is String:
		for k: String in node:
			_walk("%s.%s" % [path, k], node[k], out)
		return
	var type: String = node.type
	if type not in TYPES:
		out.append("%s: '%s' is not a known type." % [path, type])
	elif type == "one_of" and (not node.get("values") is Array or node.values.is_empty()):
		out.append("%s: it has no list of values." % path)
	elif type == "float":
		if not (node.has("min") and node.has("max")):
			out.append("%s: a number needs a lowest and a highest value." % path)
		elif not node.has("unit") and not (node.min >= 0 and node.max <= 1):
			out.append("%s: the unit is missing." % path)


# ---------------------------------------------------------------- fields

static func _name(mark: Dictionary) -> String:
	var id := str(mark.get("id", ""))
	return id if id != "" else "Mark without an id"


static func _check(who: String, data: Dictionary, fields: Dictionary, may_be_empty: Array = []) -> PackedStringArray:
	var out := PackedStringArray()
	for k: Variant in data:
		if not fields.has(k):
			out.append("%s: there is no field '%s'. The fields are: %s." % [who, k, ", ".join(fields.keys())])
	for k: String in fields:
		var f: Dictionary = fields[k]
		if not data.has(k):
			if not f.has("default"):
				out.append("%s: '%s' is missing%s." % [who, k, _unit(f, " (in %s)")])
			continue
		var why := _wrong(data[k], f, k in may_be_empty)
		if why != "":
			out.append("%s: '%s' %s." % [who, k, why])
	return out


static func _unit(f: Dictionary, form: String) -> String:
	return form % f.unit if f.has("unit") and not "," in f.unit else ""   # "0 open, 1 closed" explains, it isn't a unit


## 2.0 is written as 2.
static func _n(v: float) -> String:
	return str(int(v)) if v == floorf(v) and absf(v) < 1e9 else str(v)


## "" when the value fits the field, else the end of a sentence.
static func _wrong(v: Variant, f: Dictionary, may_be_empty: bool) -> String:
	match f.type:
		"float", "int", "degrees":
			if not (v is float or v is int):
				return "must be a number%s, not '%s'" % [_unit(f, " in %s"), v]
			if not is_finite(v):
				return "must be a real number, not %s" % v
			if f.type == "int" and not is_equal_approx(v, roundf(v)):
				return "must be a whole number, not %s" % v
			if (f.has("min") and v < f.min) or (f.has("max") and v > f.max):
				return "is %s%s. Allowed is %s to %s" % [_n(v), _unit(f, " %s"), _n(f.min), _n(f.max)]
		"bool":
			if not v is bool:
				return "must be true or false, not '%s'" % v
		"text", "id", "asset":
			if not (v is String or v is StringName):
				return "must be text, not '%s'" % v
			if str(v).strip_edges() == "" and not may_be_empty:
				return "is empty"
		"one_of":
			if v not in f["values"]:
				return "is '%s'. Allowed are: %s" % [v, ", ".join(f["values"])]
		"vec3":
			var s: Variant = v
			if v is Array and v.size() == 3 and v.all(func(n: Variant) -> bool: return n is float or n is int):
				s = Vector3(v[0], v[1], v[2])
			if not s is Vector3:
				return "must be three numbers%s" % _unit(f, " in %s")
			if s.x <= 0.0 or s.y <= 0.0 or s.z <= 0.0:
				return "must be larger than 0 in all three directions"
		"list":
			if not v is Array:
				return "must be a list"
		"list_of_ids":
			if not v is Array:
				return "must be a list of ids"
			for id: Variant in v:
				if not (id is String or id is StringName) or str(id) == "":
					return "holds something that isn't an id: '%s'" % id
	return ""
