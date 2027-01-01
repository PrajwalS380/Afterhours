class_name KvSet
extends RefCounted
## Clothes sculpted as one set (K-54, chapter 69): looks that lie over whatever somebody found. They keep out no more rain or cold than
## what is under them, and nothing here says otherwise. All parts are stiff and go with one bone or one point of the shirt, so one sculpture
## fits all six bodies, and a person wears it as one drawing for each part of the body.
## Made by tools/kv/sculpt/rainkeeper.py and bake.py, packed by tests/tools/kv_set_pack.tscn.

const DIR := "res://game/kv/things/clothes/sets/"
const LEVELS := ["near", "middle", "far"]
const REACH := [4.5, 15.0]                                 ## m: up to here the near one, the middle one
const SetShader := preload("res://game/kv/things/clothes/kv_set.gdshader")
const RainShader := preload("res://game/kv/things/clothes/kv_set_rain.gdshader")

## As in KvWardrobe.PIECES, without the five numbers: a look has none. parts: what of the sculpture belongs to it.
const LOOKS := {
	"rain_coat": {"word": "Rainkeeper's coat", "slot": "body", "shape": "coat", "set": "rainkeeper", "parts": ["tile", "collar", "shoulder", "bracer", "buckle"],
		"weave": KvWardrobe.STORM, "dye": Color(0.070, 0.085, 0.165), "second": Color(0.40, 0.45, 0.52), "style": KvWardrobe.FLY, "long": 0.70, "flare": 0.10, "cuff": 0.372, "collar": 0.0, "trim": true, "belt": 2.0},
	"rain_hat": {"word": "Rainkeeper's hat", "slot": "head", "shape": "hat", "set": "rainkeeper", "parts": ["hat"]},
	"rain_boots": {"word": "Rainkeeper's boots", "slot": "feet", "shape": "boots", "set": "rainkeeper", "parts": ["foot", "shin"]},
	"rain_cistern": {"word": "Rainkeeper's cistern", "slot": "back", "shape": "pack", "set": "rainkeeper", "parts": ["cistern"]},
}
## Which bone a part goes with, and between which bones it is measured. A part with a side is mirrored for the other one.
const PLACE := {
	"hat": {"bone": "head"}, "collar": {"bone": "spine01", "from": "neck01"}, "cistern": {"bone": "spine01", "from": "neck01"},
	"buckle": {"bone": "spine05", "from": "upperleg01_L"}, "bracer": {"bone": "lowerarm02", "from": "lowerarm01_L", "to": "wrist_L", "side": true},
	"foot": {"bone": "foot", "from": "foot_L", "side": true}, "shin": {"bone": "lowerleg02", "from": "lowerleg01_L", "to": "foot_L", "side": true},
	"shoulder": {"side": true}, "tile": {"side": true},
}

## A whole set as one thing: "set/rainkeeper" in the purse and behind a hatch of the wreck (D-1963).
const SETS := {"rainkeeper": ["rain_coat", "rain_hat", "rain_boots", "rain_cistern"]}

static var _files := {}                                    ## set and level → {part: [arrays right, arrays left]}
static var _fits := {}                                     ## set → what it was made on
static var _meshes := {}                                   ## who, piece and level → the mesh
static var _mats := {}
static var _work := {}


static func is_set(id: String) -> bool:
	return id.begins_with("set/") and SETS.has(id.get_slice("/", 1))


static func of(kind: String) -> Dictionary:
	return LOOKS.get(kind, {})


## What somebody is drawn in who found `kinds` and wears the looks `over`: a look takes the place of what is on the same part of the body.
static func over(kinds: Array, looks: Array) -> Array:
	var slots := {}
	for k: String in kinds + looks:
		var p := KvWardrobe.of(k)
		if not p.is_empty():
			slots[p.slot] = k
	return slots.values()


## The level this phone shows at this distance (0 near … 2 far).
static func level_at(metres: float, tier: int) -> int:
	return 0 if metres < REACH[0] and tier > 0 else 1 if metres < REACH[1] * (0.6 if tier == 0 else 1.0) else 2


## True when that level can be drawn now. Else its file is being read or helpers cut it, and somebody asks again.
## Only the main thread opens files and touches meshes; helpers get plain numbers and give plain numbers back. A helper that asks the
## graphics server for something waits for the main thread, and if that waits for the helper the game stands still for ever.
static func ready(b: KvBody, kind: String, level: int, wait := false) -> bool:
	var key := "%s %s %d" % [b.who, kind, level]
	var picture := _picture(kind, level)
	if not _meshes.has(key):
		if not _work.has(key):
			if not wait and not _read(of(kind).set, level):
				return false
			var about := _about(b)
			about.file = _file(of(kind).set, level)
			about.fit = _fits[of(kind).set]
			if wait:
				_meshes[key] = _made(_cut(about, kind, level))
			else:
				var out := []
				_work[key] = [WorkerThreadPool.add_task(func() -> void: out.append(_cut(about, kind, level)), true), out]
				return false
		if _work.has(key):
			if not wait and not WorkerThreadPool.is_task_completed(_work[key][0]):
				return false
			WorkerThreadPool.wait_for_task_completion(_work[key][0])
			_meshes[key] = _made(_work[key][1][0])
			_work.erase(key)
	if wait:
		KvLiving.picture(picture)
		return true
	return KvLiving.unfolds(picture)


static func _made(out: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	return m


static func mesh(b: KvBody, kind: String, level: int) -> ArrayMesh:
	return _meshes["%s %s %d" % [b.who, kind, level]]


static func material(kind: String, level: int) -> ShaderMaterial:
	var key := "%s %d" % [of(kind).set, level]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = SetShader
		m.set_shader_parameter("shape_tex", KvLiving.picture(_picture(kind, level)))
		m.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
		m.set_shader_parameter("steps", [6, 4, 0][level])
		KvFog.join(m)
		_mats[key] = m
	return _mats[key]


static var _drops := {}


static func drops_material() -> ShaderMaterial:
	if not _mats.has("drops"):
		var m := ShaderMaterial.new()
		m.shader = RainShader
		KvFog.join(m)
		_mats["drops"] = m
	return _mats["drops"]


## Cards for what runs off the hat, in the resting body's metres: drops round its edge but not before the eyes, and the stream behind.
static func drops(b: KvBody) -> ArrayMesh:
	if _drops.has(b.who):
		return _drops[b.who]
	var h: KvHead = b.worn.head()
	_file("rainkeeper", 2)
	var fit: Dictionary = _fits["rainkeeper"]
	var size: float = (h.front - h.back) / (fit.head.front - fit.head.back)
	var to := Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(0, h.eyes, h.mid) - Vector3(0, fit.head.eyes, fit.head.mid) * size)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 54
	var rim: Array = fit.rim
	for i in rim.size():
		var p := to * _v(rim[i])
		_card(st, p, p, Vector2(rng.randf(), 0.75 * size))
	var s: Array = fit.stream
	for i in s.size() - 1:
		_card(st, to * _v(s[i]), to * _v(s[i + 1]), Vector2(0.3, 0.0))
	_drops[b.who] = st.commit()
	return _drops[b.who]


static func _card(st: SurfaceTool, top: Vector3, foot: Vector3, told: Vector2) -> void:
	for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_uv(k)
		st.set_uv2(told)
		st.set_normal(Vector3.BACK)
		st.add_vertex(top if k.y == 0.0 else foot)


static func _picture(kind: String, level: int) -> String:
	return DIR + "%s/%s_%s" % [of(kind).set, of(kind).set, LEVELS[level]]


## How long their arm is, against the one it was made on: there the sleeve ends in the cuff.
static func arm(b: KvBody) -> float:
	return (b.bone_rest("upperarm01_L").distance_to(b.bone_rest("lowerarm01_L")) + b.bone_rest("lowerarm01_L").distance_to(b.bone_rest("wrist_L"))) / 0.520


## What the cutting needs to know of a person, so that a helper never touches their nodes.
static func _about(b: KvBody) -> Dictionary:
	var binds := {}
	var skin := b.part("body").skin
	for k in skin.get_bind_count():
		var n := String(skin.get_bind_name(k))
		binds[n if n != "" else b.skeleton.get_bone_name(skin.get_bind_bone(k))] = k
	var bones := {}
	for n: String in ["neck01", "upperarm01_L", "upperleg01_L", "lowerarm01_L", "wrist_L", "foot_L", "lowerleg01_L"]:
		bones[n] = b.bone_rest(n)
	return {"name": b.who, "binds": binds, "bones": bones, "head": b.worn.head(), "shirt": b.mesh_of("cloth").surface_get_arrays(0)}


static var _lock := Mutex.new()


static func _path(set_: String, level: int) -> String:
	return DIR + "%s/%s_%s.res" % [set_, set_, LEVELS[level]]


## The engine reads the file beside the game; true when it's there.
static func _read(set_: String, level: int) -> bool:
	if _files.has("%s %d" % [set_, level]):
		return true
	if ResourceLoader.load_threaded_get_status(_path(set_, level)) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(_path(set_, level))
	return ResourceLoader.load_threaded_get_status(_path(set_, level)) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


static func _file(set_: String, level: int) -> Dictionary:
	var key := "%s %d" % [set_, level]
	if not _files.has(key):
		var path := _path(set_, level)
		var there := ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		var m: ArrayMesh = ResourceLoader.load_threaded_get(path) if there else load(path)
		_fits[set_] = m.get_meta("fit")
		var out := {}
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			out[m.surface_get_name(i)] = [a, _flipped(a)]
		_files[key] = out
	return _files[key]


static func _flipped(a: Array) -> Array:
	var out := a.duplicate()
	var flip := Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
	out[Mesh.ARRAY_VERTEX] = flip * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	out[Mesh.ARRAY_NORMAL] = flip * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	var t: PackedFloat32Array = (a[Mesh.ARRAY_TANGENT] as PackedFloat32Array).duplicate()
	for k in range(0, t.size(), 4):
		t[k] = -t[k]
		t[k + 3] = -t[k + 3]
	out[Mesh.ARRAY_TANGENT] = t
	var ix: PackedInt32Array = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
	ix.reverse()
	out[Mesh.ARRAY_INDEX] = ix
	return out


static func _cut(who: Dictionary, kind: String, level: int) -> Array:
	var look := of(kind)
	var file: Dictionary = who.file
	var fit: Dictionary = who.fit
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
		out[k] = PackedVector3Array()
	for k: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_CUSTOM1]:
		out[k] = PackedFloat32Array()
	for k: int in [Mesh.ARRAY_BONES, Mesh.ARRAY_INDEX]:
		out[k] = PackedInt32Array()
	out[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
	out[Mesh.ARRAY_CUSTOM0] = PackedByteArray()
	var shirt: PackedVector3Array = who.shirt[Mesh.ARRAY_VERTEX]
	for full: String in file:
		var part := full.get_slice("_", 0)
		if not part in look.parts:
			continue
		var place: Dictionary = PLACE[part]
		if part == "tile":
			var wide := _wide(who, fit)
			var seats: Array = _seats(who, fit)
			for k in fit.tiles.size():
				var row: Array = fit.tiles[k]
				var turn := _lies(row)
				for side in 2:
					var flip := Basis.from_scale(Vector3(-1, 1, 1))
					var seat: Array = seats[k * 2 + side]
					for half in 2:
						_add(out, file[full][half], turn if side == 0 else flip * turn * flip, float(row[9]) * wide, seat[0], _of_shirt(who, seat[1]))
			continue
		var mid := Transform3D()
		var size := 1.0
		if part == "hat":
			var h: KvHead = who.head
			size = (h.front - h.back) / (fit.head.front - fit.head.back)
			mid.origin = Vector3(0, h.eyes, h.mid) - Vector3(0, fit.head.eyes, fit.head.mid) * size
		elif part == "shoulder":
			size = _wide(who, fit)
			for side in 2:
				var seat := _seat(who, fit, _v(fit.shoulder), _v(fit.shoulder.slice(3)), 0.0, side)
				_add(out, file[full][side], Basis(), size, seat[0] - _v(fit.shoulder) * (Vector3(-1, 1, 1) if side else Vector3.ONE) * size, _of_shirt(who, seat[1]))
			continue
		else:
			var a: Vector3 = who.bones[place.from]
			var was := _v(fit.bones[place.from])
			if place.has("to"):
				size = a.distance_to(who.bones[place.to]) / was.distance_to(_v(fit.bones[place.to]))
				var d := (_v(fit.bones[place.to]) - was).normalized()
				var turn := Basis(Quaternion(d, (who.bones[place.to] - a).normalized()))
				var ring := _ring(who.shirt[Mesh.ARRAY_VERTEX], a, who.bones[place.to])
				var wide := maxf((ring[1] + (0.009 if part == "bracer" else 0.0)) / float(fit.ring[part][3]) / size, 1.0)
				mid.basis = turn * Basis(Vector3.RIGHT * wide + d * d.x * (1.0 - wide), Vector3.UP * wide + d * d.y * (1.0 - wide), Vector3.BACK * wide + d * d.z * (1.0 - wide))      # wider, not longer
				a += ring[0]                                             # clothes don't hang round the bone's middle
				was += _v(fit.ring[part])
			elif place.get("side", false):
				size = a.y / was.y
			else:
				size = _wide(who, fit)
				a.x = 0.0
				was.x = 0.0
			mid.origin = a - mid.basis * was * size
		if place.get("side", false):
			for side in 2:
				var at := mid.origin * (Vector3(-1, 1, 1) if side else Vector3.ONE)
				var turn := mid.basis if side == 0 else Basis.from_scale(Vector3(-1, 1, 1)) * mid.basis * Basis.from_scale(Vector3(-1, 1, 1))
				_add(out, file[full][side], turn, size, at, [who.binds[place.bone + ("_R" if side else "_L")]])
		else:
			for side in 2:
				_add(out, file[full][side], Basis(), size, mid.origin, [who.binds[place.bone]])
	return out


## One piece more. bones: one bind for all of it, or four binds and four weights.
static func _add(out: Array, a: Array, turn: Basis, size: float, at: Vector3, bones: Array) -> void:
	var first: int = out[Mesh.ARRAY_VERTEX].size()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	out[Mesh.ARRAY_VERTEX].append_array(Transform3D(turn * Basis.from_scale(Vector3.ONE * size), at) * v)
	out[Mesh.ARRAY_NORMAL].append_array(Transform3D(turn, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	if turn != Basis():
		t = t.duplicate()
		for k in range(0, t.size(), 4):
			var way := turn * Vector3(t[k], t[k + 1], t[k + 2])
			t[k] = way.x
			t[k + 1] = way.y
			t[k + 2] = way.z
	out[Mesh.ARRAY_TANGENT].append_array(t)
	out[Mesh.ARRAY_TEX_UV].append_array(a[Mesh.ARRAY_TEX_UV])
	out[Mesh.ARRAY_CUSTOM0].append_array(a[Mesh.ARRAY_CUSTOM0])
	out[Mesh.ARRAY_CUSTOM1].append_array(v.to_byte_array().to_float32_array())      # where it was sculpted: patterns stay on it when it moves
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	b.resize(v.size() * 4)
	w.resize(v.size() * 4)
	if bones.size() == 1:
		b.fill(bones[0])
		w.fill(0.25)
	else:
		for k in b.size():
			b[k] = bones[k % 4]
			w[k] = bones[4 + k % 4]
	out[Mesh.ARRAY_BONES].append_array(b)
	out[Mesh.ARRAY_WEIGHTS].append_array(w)
	var ix: PackedInt32Array = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
	for k in ix.size():
		ix[k] += first
	out[Mesh.ARRAY_INDEX].append_array(ix)


static func _of_shirt(who: Dictionary, i: int) -> Array:
	var b: PackedInt32Array = who.shirt[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = who.shirt[Mesh.ARRAY_WEIGHTS]
	return [b[i * 4], b[i * 4 + 1], b[i * 4 + 2], b[i * 4 + 3], w[i * 4], w[i * 4 + 1], w[i * 4 + 2], w[i * 4 + 3]]


## The clothes round a limb where a cuff goes: [their middle, m from the line between the joints; how far they reach from there, but for
## a few points]. Also in rainkeeper.py.
static func _ring(cloth: PackedVector3Array, a: Vector3, b: Vector3) -> Array:
	var d := (b - a).normalized()
	var all := PackedVector3Array()
	var low := Vector3.INF
	var high := -Vector3.INF
	for v in cloth:
		var t := (v - a).dot(d)
		var way := v - a - d * t
		if t > 0.45 * a.distance_to(b) and t < 0.95 * a.distance_to(b) and way.length() < 0.13:
			all.append(way)
			low = low.min(way)
			high = high.max(way)
	var mid := (low + high) * 0.5
	mid -= d * mid.dot(d)
	var far := PackedFloat32Array()
	for way in all:
		far.append(way.distance_to(mid))
	far.sort()
	return [mid, far[int(far.size() * 0.95)]]


static func _lies(row: Array) -> Basis:
	var up := Vector3(row[6], row[7], row[8])
	var tall := -Vector3(row[3], row[4], row[5])
	return Basis(tall.cross(up), tall, up)


static var _found := {}


## Where every tile lies on this person, left and right: [the place, the point of the shirt it hangs on].
static func _seats(who: Dictionary, fit: Dictionary) -> Array:
	var all := _known(who.name)
	if all.is_empty():
		for row: Array in fit.tiles:
			for side in 2:
				all.append(_seat(who, fit, _v(row), Vector3(row[6], row[7], row[8]), float(row[10]), side))
		_keep(who.name, all)
	return all


## The lock is held for a look into the drawer only, never while somebody calculates.
static func _known(key: String) -> Array:
	_lock.lock()
	var all: Array = _found.get(key, [])
	_lock.unlock()
	return all


static func _keep(key: String, all: Array) -> void:
	_lock.lock()
	_found[key] = all
	_lock.unlock()


## The same place on somebody else: as far from the neck for their size, and `off` metres outside their own shirt.
static func _seat(who: Dictionary, fit: Dictionary, p: Vector3, up: Vector3, off: float, side: int) -> Array:
	var wide := _wide(who, fit)
	var flip := Vector3(-1, 1, 1) if side else Vector3.ONE
	var neck: Vector3 = who.bones.neck01
	var at := neck + (p - _v(fit.bones.neck01)) * flip * wide
	up *= flip
	var shirt: PackedVector3Array = who.shirt[Mesh.ARRAY_VERTEX]
	var best := 0
	var near := INF
	for i in shirt.size():
		if shirt[i].y < neck.y - 0.40:
			continue
		var way := shirt[i] - at
		var over := way.dot(up)
		var d := way.length_squared() - over * over * 0.6                 # it lies under the tile, not beside it
		if d < near:
			near = d
			best = i
	return [at + up * (off * wide - (at - shirt[best]).dot(up)), best]


## How broad their shoulders are, against the one it was made on.
static func _wide(who: Dictionary, fit: Dictionary) -> float:
	return lerpf(who.bones.upperarm01_L.x / float(fit.bones.upperarm01_L[0]), who.bones.neck01.y / float(fit.bones.neck01[1]), 0.4)


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
