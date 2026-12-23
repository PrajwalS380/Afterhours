class_name KvMarks
extends RefCounted
## All marks of a place, and quick answers to "what is near me?" (K-03; contract 1, chapter 45).
##   var marks := KvMarks.read(lane)                       # every Node3D of the group kv_mark below `lane`
##   for m in marks.near(player_position, 10.0, "spot"):   # nearest first
##       m.data.opens_with · m.at (Transform3D; -Z points out of the wall) · m.away (metres)
## Marks can also come from the house maker's JSON: a list of {"at": [x, y, z], "out": [x, y, z], "mark": {...}}.

const GROUP := "kv_mark"
const META := "kv"
const CELL := 8.0                      ## m, the size of one box of the index

var all: Array[Mark] = []
var problems := PackedStringArray()    ## sentences about marks that were refused
var _cells := {}
var _by_id := {}


class Mark:
	var data: Dictionary
	var at: Transform3D
	var away := 0.0                    ## m from the last question's point


## Collects every mark below `root`. Wrong ones are left out and named in `problems`.
static func read(root: Node) -> KvMarks:
	var out := KvMarks.new()
	out._collect(root, Transform3D.IDENTITY)
	return out


static func from_json(list: Array) -> KvMarks:
	var out := KvMarks.new()
	for i in list.size():
		var e: Variant = list[i]
		if not (e is Dictionary and e.get("mark") is Dictionary and _is_point(e.get("at")) and _is_point(e.get("out", [0, 0, -1]))):
			out.problems.append("Entry %d: it needs 'at' (three numbers in m), 'out' (a direction) and 'mark'." % (i + 1))
			continue
		var o: Array = e.get("out", [0, 0, -1])
		out.add(e.mark, Transform3D(facing(Vector3(o[0], o[1], o[2])), Vector3(e.at[0], e.at[1], e.at[2])))
	return out


## A node that carries a mark, as the contract asks for it.
static func node(data: Dictionary, at: Transform3D) -> Node3D:
	var n := Node3D.new()
	n.name = str(data.get("id", "mark")).replace("/", "_")
	n.transform = at
	n.add_to_group(GROUP, true)
	n.set_meta(META, data)
	return n


## A basis whose -Z points along `out`.
static func facing(out: Vector3) -> Basis:
	if out.length_squared() < 1e-8:
		return Basis.IDENTITY
	return Basis.looking_at(out, Vector3.UP if absf(out.normalized().y) < 0.99 else Vector3.BACK)


func add(data: Dictionary, at: Transform3D) -> bool:
	var why := KvContracts.check_mark(data)
	if _by_id.has(data.get("id")):
		why.append("%s: this id is used twice." % data.id)
	if not at.is_finite():
		why.append("%s: its place isn't a real place." % data.get("id", "Mark without an id"))
	if not why.is_empty():
		problems.append_array(why)
		return false
	var m := Mark.new()
	m.data = data
	m.at = at
	all.append(m)
	_by_id[data.id] = m
	var c := _cell(at.origin)
	if not _cells.has(c):
		_cells[c] = []
	_cells[c].append(m)
	return true


func by_id(id: String) -> Mark:
	return _by_id.get(id)


## All marks within `radius` metres of `point`, nearest first. `kind` = "" gives every kind.
func near(point: Vector3, radius: float, kind := "") -> Array[Mark]:
	var out: Array[Mark] = []
	var a := _cell(point - Vector3.ONE * radius)
	var b := _cell(point + Vector3.ONE * radius)
	if (b.x - a.x + 1) * (b.y - a.y + 1) * (b.z - a.z + 1) > _cells.size():
		for c: Vector3i in _cells:                     # a very wide question: look at every box once
			_pick(_cells[c], point, radius, kind, out)
	else:
		for x in range(a.x, b.x + 1):
			for y in range(a.y, b.y + 1):
				for z in range(a.z, b.z + 1):
					_pick(_cells.get(Vector3i(x, y, z), []), point, radius, kind, out)
	out.sort_custom(func(p: Mark, q: Mark) -> bool:
		return p.away < q.away if p.away != q.away else str(p.data.id) < str(q.data.id))
	return out


func _pick(list: Array, point: Vector3, radius: float, kind: String, out: Array[Mark]) -> void:
	for m: Mark in list:
		if kind != "" and m.data.kind != kind:
			continue
		var d := m.at.origin.distance_to(point)
		if d <= radius:
			m.away = d
			out.append(m)


func _collect(n: Node, above: Transform3D) -> void:
	var at := above
	if n is Node3D:
		at = above * (n as Node3D).transform if not n.is_inside_tree() else (n as Node3D).global_transform
	if n.is_in_group(GROUP):
		if n is Node3D and n.has_meta(META) and n.get_meta(META) is Dictionary:
			add(n.get_meta(META), at)
		else:
			problems.append("%s: it is in the group %s but carries no mark." % [n.name, GROUP])
	for c in n.get_children():
		_collect(c, at)


static func _cell(p: Vector3) -> Vector3i:
	return Vector3i((p / CELL).floor())


static func _is_point(v: Variant) -> bool:
	return v is Array and v.size() == 3 and v.all(func(n: Variant) -> bool: return n is float or n is int)
