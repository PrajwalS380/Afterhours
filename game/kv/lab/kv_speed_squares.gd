class_name KvSpeedSquares
extends Node3D
## Squares of the city, 250 × 250 m, loaded from the phone's storage while the camera runs (K-01, question 4).
## Two files with different content are written first. Each load reads one afresh, on another thread, and then hangs
## the houses in the picture a few at a time, so the frame time shows what loading costs.

const DIR := "user://kv_speed"
const HOUSES := 40
const SHAPES := 12
const PER_FRAME := 2                   ## houses hung in the picture in one frame
const KEEP := 2                        ## squares kept at the same time

var loads: Array[Dictionary] = []      ## {ms: from asking to complete, read: of which reading, hang_worst: longest step in one frame, mb}
var _files: PackedStringArray = []
var _asked := ""
var _at := 0
var _read := 0.0
var _worst := 0.0
var _scene: PackedScene
var _square: Node3D
var _waiting: Array[Node] = []
var _count := 0


## Writes the files. Slow, so it's done once, before anything is measured. Returns how many megabytes they take.
func prepare(town: KvSpeedTown, how_many := 2) -> float:
	DirAccess.make_dir_recursive_absolute(DIR)
	var mb := 0.0
	for n in how_many:
		var root := Node3D.new()
		var shapes := []
		for i in SHAPES:
			shapes.append(town._panels(20000 + i * 400 + n * 37, 1 + i % 2 * 2))
		var mats := []
		for i in 3:
			var m := StandardMaterial3D.new()
			m.albedo_texture = town._picture(1024, 0.004 + 0.003 * i, false, 100 * n + i)
			m.normal_enabled = true
			m.normal_texture = town._picture(1024, 0.005 + 0.003 * i, true, 100 * n + i)
			mats.append(m)
		for i in HOUSES:
			var h := Node3D.new()
			h.position = Vector3(i % 8 * 31.0, 0, floorf(i / 8.0) * 50.0)
			root.add_child(h)
			h.owner = root
			for mesh: Mesh in shapes[i % SHAPES]:
				var mi := MeshInstance3D.new()
				mi.mesh = mesh
				mi.material_override = mats[i % 3]
				h.add_child(mi)
				mi.owner = root
		var p := PackedScene.new()
		p.pack(root)
		var path := DIR.path_join("square_%d.scn" % n)
		if ResourceSaver.save(p, path, ResourceSaver.FLAG_COMPRESS) == OK:
			_files.append(path)
			mb += FileAccess.get_file_as_bytes(path).size() / 1048576.0
		root.free()
	return mb


func busy() -> bool:
	return _asked != "" or not _waiting.is_empty()


func ask() -> void:
	if busy() or _files.is_empty():
		return
	_asked = _files[_count % _files.size()]
	_at = Time.get_ticks_usec()
	_worst = 0.0
	if ResourceLoader.load_threaded_request(_asked, "PackedScene", false, ResourceLoader.CACHE_MODE_IGNORE_DEEP) != OK:
		_asked = ""


func _process(_dt: float) -> void:
	var from := Time.get_ticks_usec()
	if _asked != "":
		var state := ResourceLoader.load_threaded_get_status(_asked)
		if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		var path := _asked
		_asked = ""
		if state != ResourceLoader.THREAD_LOAD_LOADED:
			push_warning("Square %s didn't load" % path)
			return
		_read = (from - _at) / 1000.0
		_scene = ResourceLoader.load_threaded_get(path)
		_square = _scene.instantiate()
		_square.position = Vector3(250.0 * (_count % 2), 0, -290)   # beside the lane, partly in view
		for h in _square.get_children():
			_waiting.append(h)
			_square.remove_child(h)
			h.owner = null
		add_child(_square)
		_worst = (Time.get_ticks_usec() - from) / 1000.0
	elif not _waiting.is_empty():
		for i in mini(PER_FRAME, _waiting.size()):
			_square.add_child(_waiting.pop_back())
		_worst = maxf(_worst, (Time.get_ticks_usec() - from) / 1000.0)
		if _waiting.is_empty():
			_count += 1
			loads.append({"ms": (Time.get_ticks_usec() - _at) / 1000.0, "read": _read, "hang_worst": _worst})
			_scene = null
			if get_child_count() > KEEP:
				get_child(0).queue_free()


func clear() -> void:
	for h in _waiting:
		h.free()
	_waiting.clear()
	for c in get_children():
		c.queue_free()


func _exit_tree() -> void:
	for h in _waiting:
		h.free()
	_waiting.clear()


static func delete_files() -> void:
	for f in DirAccess.get_files_at(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray():
		if f.begins_with("square_"):
			DirAccess.remove_absolute(DIR.path_join(f))
