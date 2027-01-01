class_name KvPressedMesh
extends ArrayMesh
## A mesh whose file holds its surfaces pressed (K-61): load(path) gives an ArrayMesh, as from any other file. Unpacking takes
## three times as long as reading the engine's own kind, so it's for what is loaded while nobody plays yet: houses, streets,
## what stands far away. tests/tools/kv_press.tscn writes them.
##   var got := KvPressedMesh.all(paths)     # path → mesh, in the same order, unpacked on all cores. Any mesh may be among them.
## The main core reads the files and makes the meshes; the others only turn bytes into numbers, they never touch a resource file.

static var packing := false                ## while a file is written: nothing is unpacked
static var _later := false                 ## while all() reads: it unpacks them together

var sides := {}                            ## "front", "back" → ArrayMesh: what of it is seen from one side only

@export var pressed: Array[KvPressed]:
	set(v):
		if packing or _later:
			pressed = v
			return
		clear_surfaces()
		sides.clear()
		for q in v:
			q.add_to(self)


func side(what: String) -> ArrayMesh:
	if not sides.has(what):
		sides[what] = ArrayMesh.new()
	return sides[what]


static func all(paths: Array) -> Dictionary:
	var out := {}
	var todo: Array[KvPressed] = []
	_later = true
	for path: String in paths:
		var m: ArrayMesh = load(path)
		out[path] = m
		if m is KvPressedMesh:
			todo.append_array((m as KvPressedMesh).pressed)
	_later = false
	var got := []
	got.resize(todo.size())
	if not todo.is_empty():
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(
			func(i: int) -> void: got[i] = todo[i].arrays(), todo.size(), -1, true, "pressed shapes"))
	var at := 0
	for m: ArrayMesh in out.values():
		if m is KvPressedMesh:
			for q in (m as KvPressedMesh).pressed:
				q.add_to(m, got[at])
				at += 1
			(m as KvPressedMesh)._forget()
	return out


## The bytes aren't needed any more.
func _forget() -> void:
	_later = true
	pressed = []
	_later = false
