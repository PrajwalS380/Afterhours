class_name KvSet
extends RefCounted
## Clothes sculpted as one set (K-54, chapter 69): looks that lie over whatever somebody found. They keep out no more rain or cold than
## what is under them, and nothing here says otherwise. All parts are stiff and go with one bone or one point of the shirt, so one sculpture
## fits all six bodies, and a person wears it as one drawing for each part of the body.
## Made by tools/kv/sculpt/rainkeeper.py and bake.py, packed by tests/tools/kv_set_pack.tscn. The five pieces of the Gold Chest are sets of
## one: copper_helmet.py, tiffin_rack.py, tyre_boots.py, band_coat.py, net_cape.py.

const DIR := "res://game/kv/things/clothes/sets/"
const LEVELS := ["near", "middle", "far"]
const REACH := [4.5, 15.0]                                 ## m: up to here the near one, the middle one
const SetShader := preload("res://game/kv/things/clothes/kv_set.gdshader")
const StuffShader := preload("res://game/kv/things/clothes/kv_stuff.gdshader")
const RainShader := preload("res://game/kv/things/clothes/kv_set_rain.gdshader")

## As in KvWardrobe.PIECES, without the five numbers: a look has none. parts: what of the sculpture belongs to it.
const LOOKS := {
	"rain_coat": {"word": "Rainkeeper's coat", "slot": "body", "shape": "coat", "set": "rainkeeper", "parts": ["tile", "collar", "shoulder", "bracer", "buckle"],
		"weave": KvWardrobe.STORM, "dye": Color(0.070, 0.085, 0.165), "second": Color(0.40, 0.45, 0.52), "style": KvWardrobe.FLY, "long": 0.70, "flare": 0.10, "cuff": 0.372, "collar": 0.0, "trim": true, "belt": 2.0},
	"rain_hat": {"word": "Rainkeeper's hat", "slot": "head", "shape": "hat", "set": "rainkeeper", "parts": ["hat"]},
	"rain_boots": {"word": "Rainkeeper's boots", "slot": "feet", "shape": "boots", "set": "rainkeeper", "parts": ["foot", "shin"]},
	"rain_cistern": {"word": "Rainkeeper's cistern", "slot": "back", "shape": "pack", "set": "rainkeeper", "parts": ["cistern"]},
	"copper_helmet": {"word": "Diver's helmet", "slot": "head", "shape": "hat", "set": "copper_helmet", "parts": ["helmet", "gorget"], "grade": "storied", "beside_a_set": "copper_helmet_alone"},
	"copper_helmet_alone": {"word": "Diver's helmet", "slot": "head", "shape": "hat", "set": "copper_helmet", "parts": ["helmet"], "hidden": true},      # over a sculpted coat there's no room for its breast plate
	"tiffin_rack": {"word": "Lunch carrier's rack", "slot": "back", "shape": "pack", "set": "tiffin_rack", "parts": ["rack"], "grade": "storied", "straps": true, "over_a_cape": "tiffin_rack_out", "weave": KvWardrobe.COTTON, "dye": Color(0.30, 0.22, 0.12), "second": Color(0.14, 0.08, 0.04)},
	"tiffin_rack_out": {"word": "Lunch carrier's rack", "slot": "back", "shape": "pack", "set": "tiffin_rack", "parts": ["rack"], "hidden": true, "out": 0.060},      # a cape hangs loose: it stands behind it, and its straps lie under it
	"tyre_boots": {"word": "Tyre boots", "slot": "feet", "shape": "boots", "set": "tyre_boots", "parts": ["foot", "shin"], "grade": "storied"},
	"band_coat": {"word": "Bandmaster's coat", "slot": "body", "shape": "coat", "set": "band_coat", "parts": ["frog", "collar", "shoulder", "bracer"], "grade": "storied", "rope": Color(0.80, 0.58, 0.22), "rope_metal": 0.75,
		"weave": KvWardrobe.WOOL, "dye": Color(0.225, 0.022, 0.036), "second": Color(0.72, 0.50, 0.16), "style": KvWardrobe.PLAIN, "long": 0.46, "flare": 0.12, "cuff": 0.372, "collar": 0.0, "trim": true},
	"net_cape": {"word": "Net-mender's cape", "slot": "body", "shape": "cape", "set": "net_cape", "parts": ["collar", "cork", "ball", "net"], "grade": "storied",
		"weave": KvWardrobe.WAXED, "dye": Color(0.040, 0.115, 0.125), "second": Color(0.40, 0.34, 0.22), "style": KvWardrobe.PLAIN, "long": 0.58, "flare": 0.16, "open": 0.06},
}
## Which bone a part goes with, and between which bones it is measured. A part with a side is mirrored for the other one.
const PLACE := {
	"hat": {"bone": "head"}, "collar": {"bone": "spine01", "from": "neck01"}, "cistern": {"bone": "spine01", "from": "neck01"},
	"buckle": {"bone": "spine05", "from": "upperleg01_L"}, "bracer": {"bone": "lowerarm02", "from": "lowerarm01_L", "to": "wrist_L", "side": true},
	"foot": {"bone": "foot", "from": "foot_L", "side": true}, "shin": {"bone": "lowerleg02", "from": "lowerleg01_L", "to": "foot_L", "side": true},
	"shoulder": {"side": true}, "tile": {"side": true, "seat": true}, "frog": {"side": true, "seat": true}, "cork": {"side": true, "seat": true}, "ball": {"side": true, "seat": true},
	"helmet": {"bone": "head"}, "gorget": {"bone": "spine01", "from": "neck01", "deep": true}, "rack": {"bone": "spine01", "from": "neck01", "deep": true},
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


## A sculpted piece that is worn by itself, out of the Gold Chest (D-1975): "wear/band_coat" in the purse.
static func is_single(kind: String) -> bool:
	return of(kind).has("grade")


static func singles(slot := "") -> Array:
	return LOOKS.keys().filter(func(k: String) -> bool: return is_single(k) and (slot == "" or LOOKS[k].slot == slot))


## Everything somebody wears as a look is one word, "rainkeeper,tyre_boots": a set, and pieces over it. What nobody knows is left out.
static func clean(word: String) -> String:
	if word.length() > 160:
		return ""
	var out := []
	for id: String in word.split(",", false):
		if (SETS.has(id) or is_single(id)) and not id in out:
			out.append(id)
	return ",".join(out)


static func kinds(word: String) -> Array:
	var out := []
	for id: String in word.split(",", false):
		out.append_array(SETS[id] if SETS.has(id) else [id] if is_single(id) else [])
	return out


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


## One piece that nobody wears, as it lies in a chest: what it is cut for is `b`. A coat is folded, its collar and its braid on top.
static func alone(b: KvBody, kind: String) -> Node3D:
	var out := Node3D.new()
	ready(b, kind, 0, true)
	var n := MeshInstance3D.new()
	n.mesh = mesh(b, kind, 0)
	n.material_override = material(kind, 0)
	out.add_child(n)
	var size := n.mesh.get_aabb()
	var slot: String = of(kind).slot
	if slot == "body":
		out.add_child(KvPieceShapes.thing(kind, "folded"))
	if slot in ["body", "back"]:                                         # on its back, its front up
		n.basis = Basis(Vector3.RIGHT, -PI / 2) if slot == "body" else Basis(Vector3.RIGHT, PI / 2)
	n.basis = n.basis.scaled(Vector3.ONE * (0.62 if slot == "body" else 1.0))
	size = Transform3D(n.basis) * size
	n.position = Vector3(-size.get_center().x, (0.085 if slot == "body" else 0.0) - size.position.y, -size.get_center().z)
	return out


static func material(kind: String, level: int) -> ShaderMaterial:
	var key := "%s %d" % [of(kind).set, level]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = StuffShader if of(kind).has("grade") or of(kind).has("hidden") else SetShader
		for name: String in ["rope", "rope_metal"]:
			if of(kind).has(name):
				m.set_shader_parameter("rope_c" if name == "rope" else name, of(kind)[name])
		m.set_shader_parameter("shape_tex", KvLiving.picture(_picture(kind, level)))
		m.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
		if m.shader == SetShader:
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
	var h: KvHead = KvWorn.head_of(b)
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
	return {"name": b.who, "binds": binds, "bones": bones, "head": KvWorn.head_of(b), "shirt": b.mesh_of("cloth").surface_get_arrays(0)}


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
		if place.has("seat"):                                              # laid down many times, on everybody's own shirt
			var wide := _wide(who, fit)
			var rows: Array = fit.tiles if part == "tile" else fit.seats[part]
			var seats: Array = _seats(who, fit, look.set, part, rows)
			for k in rows.size():
				var row: Array = rows[k]
				var turn := _lies(row)
				for side in 2:
					var flip := Basis.from_scale(Vector3(-1, 1, 1))
					var seat: Array = seats[k * 2 + side]
					var way := turn if side == 0 else flip * turn * flip
					var from: Vector3 = way * _v(fit.get("stood", {}).get(part, [0, 0, 0])) * float(row[9]) * wide      # where it was baked
					for half in (2 if part == "tile" else 1):                   # a tile is its own mirror, half of it is kept
						_add(out, file[full][half if part == "tile" else side], way, float(row[9]) * wide, seat[0] - from, _of_shirt(who, seat[1]))
			continue
		var mid := Transform3D()
		var size := 1.0
		if part in ["hat", "helmet"]:
			var h: KvHead = who.head
			size = (h.front - h.back) / (fit.head.front - fit.head.back)
			mid.origin = Vector3(0, h.eyes, h.mid) - Vector3(0, fit.head.eyes, fit.head.mid) * size
		elif part == "shoulder":
			size = _wide(who, fit)
			if fit.get("over", {}).has(part):
				_lay(out, who, fit, look.set, part, file[full], size)
				continue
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
			if (place.get("deep", false) or part in fit.get("whole", [])) and fit.has("depth"):                 # as deep as their chest and back are
				var d := _deeper(who, fit, size)
				if part == "rack":
					a.z -= d.y + look.get("out", 0.0)
				else:
					var k := 1.0 + (d.x + d.y) / ((float(fit.depth[1][0]) - float(fit.depth[1][1])) * size)
					mid.basis = Basis.from_scale(Vector3(1, 1, k))
					a.z += d.x - float(fit.depth[1][0]) * size * (k - 1.0)
			mid.origin = a - mid.basis * was * size
		if place.get("side", false):
			for side in 2:
				var at := mid.origin * (Vector3(-1, 1, 1) if side else Vector3.ONE)
				var turn := mid.basis if side == 0 else Basis.from_scale(Vector3(-1, 1, 1)) * mid.basis * Basis.from_scale(Vector3(-1, 1, 1))
				_add(out, file[full][side], turn, size, at, [who.binds[place.bone + ("_R" if side else "_L")]])
		else:
			for side in (1 if part in fit.get("whole", []) else 2):
				_add(out, file[full][side], mid.basis, size, mid.origin, [who.binds[place.bone]])
	if "net" in look.parts:
		_net(out, who, fit, look.set, level)
	return out


## A piece that lies over a place where the body bends: on a row of points, from the neck outward, it keeps its distance from this
## person's own shirt and goes with it. Between two points it does half of each. Stiff, its inner end stood off when the arm hung.
static func _lay(out: Array, who: Dictionary, fit: Dictionary, set_: String, part: String, both: Array, size: float) -> void:
	var line: Array = fit.over[part]
	var key := "%s %s %s" % [who.name, set_, part]
	var on := _known(key)
	if on.is_empty():
		for row: Array in line:
			for side in 2:
				on.append(_seat(who, fit, _v(row), _v(row.slice(3)), 0.0, side))
		_keep(key, on)
	for side in 2:
		var flip := Vector3(-1, 1, 1) if side else Vector3.ONE
		var moved: Array[Vector3] = []
		var bones := []
		for k in line.size():
			moved.append(on[k * 2 + side][0] - _v(line[k]) * flip * size)
			bones.append(_of_shirt(who, on[k * 2 + side][1]))
		var v: PackedVector3Array = both[side][Mesh.ARRAY_VERTEX]
		var first: int = out[Mesh.ARRAY_VERTEX].size()
		var w0: int = out[Mesh.ARRAY_WEIGHTS].size()
		_add(out, both[side], Basis(), size, Vector3.ZERO, bones[0])
		for i in v.size():
			var x := absf(v[i].x)
			var k := 0
			while k < line.size() - 2 and x > float(line[k + 1][0]):
				k += 1
			var t := clampf((x - float(line[k][0])) / maxf(float(line[k + 1][0]) - float(line[k][0]), 0.001), 0.0, 1.0)
			out[Mesh.ARRAY_VERTEX][first + i] += moved[k].lerp(moved[k + 1], t)
			var b := _between(bones[k], bones[k + 1], t)
			for c in 4:
				out[Mesh.ARRAY_BONES][w0 + i * 4 + c] = b[c]
				out[Mesh.ARRAY_WEIGHTS][w0 + i * 4 + c] = b[4 + c]


## Four bones with their weights between two others': the strongest four, together 1.
static func _between(a: Array, b: Array, t: float) -> Array:
	var all := {}
	for c in 4:
		all[a[c]] = all.get(a[c], 0.0) + a[4 + c] * (1.0 - t)
		all[b[c]] = all.get(b[c], 0.0) + b[4 + c] * t
	var names := all.keys()
	names.sort_custom(func(p: int, q: int) -> bool: return all[p] > all[q])
	var out := [0, 0, 0, 0, 0.0, 0.0, 0.0, 0.0]
	var sum := 0.0
	for c in mini(4, names.size()):
		out[c] = names[c]
		out[4 + c] = all[names[c]]
		sum += all[names[c]]
	for c in 4:
		out[4 + c] /= sum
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


## How far their chest (x) and their back (y) reach out over those it was made on, m. Also in storied.py.
static func _deeper(who: Dictionary, fit: Dictionary, size: float) -> Vector2:
	var out := Vector2(-1, -1)
	var neck: Vector3 = who.bones.neck01
	for h in fit.depth.size():
		var here := Vector2.ZERO
		for v: Vector3 in who.shirt[Mesh.ARRAY_VERTEX]:
			if absf(v.x) < 0.12 * size and absf(neck.y - v.y - (0.05 + 0.04 * h) * size) < 0.02 * size:
				here = Vector2(maxf(here.x, v.z - neck.z), minf(here.y, v.z - neck.z))
		out = Vector2(maxf(out.x, here.x - float(fit.depth[h][0]) * size), maxf(out.y, float(fit.depth[h][1]) * size - here.y))
	return out


static func _lies(row: Array) -> Basis:
	var up := Vector3(row[6], row[7], row[8])
	var tall := -Vector3(row[3], row[4], row[5])
	return Basis(tall.cross(up), tall, up)


static var _found := {}


## Where every tile (or cork, or braid) lies on this person, left and right: [the place, the point of the shirt it hangs on].
static func _seats(who: Dictionary, fit: Dictionary, set_: String, part: String, rows: Array) -> Array:
	var key := "%s %s %s" % [who.name, set_, part]
	var all: Array = _known(key)
	if all.is_empty():
		for row: Array in rows:
			for side in 2:
				all.append(_seat(who, fit, _v(row), Vector3(row[6], row[7], row[8]), float(row[10]), side))
		_keep(key, all)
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


const NET := 255                                           ## kv_stuff.gdshader's thirteenth stuff
const CORD := 0.0034                                       ## m, half as thick as the net's cords

## A net thrown over the shoulders: every cord lies on this person's own shirt and bends with it.
static func _net(out: Array, who: Dictionary, fit: Dictionary, set_: String, level: int) -> void:
	var key := "%s %s net" % [who.name, set_]
	var lines := _known(key)
	if lines.is_empty():
		for line: Array in fit.net:
			for side in 2:
				var on := []
				for row: Array in line:
					on.append(_seat(who, fit, _v(row), _v(row.slice(3)), float(row[6]), side) + [_v(row.slice(3)) * (Vector3(-1, 1, 1) if side else Vector3.ONE)])
				lines.append(on)
		_keep(key, lines)
	var round_: int = [3, 2, 2][level]                                      # corners round a cord; far away it is a ribbon
	var step: int = [1, 2, 4][level]
	for k in lines.size():
		if level == 2 and k % 4 > 1:                                         # from 15 m half the cords are enough
			continue
		var on: Array = lines[k]
		var gone := 0.0
		var first: int = out[Mesh.ARRAY_VERTEX].size()
		var rings := 0
		for i in range(0, on.size(), step):
			var p: Vector3 = on[i][0]
			var way: Vector3 = (on[mini(i + 1, on.size() - 1)][0] - on[maxi(i - 1, 0)][0]).normalized()
			var up: Vector3 = (on[i][2] - way * way.dot(on[i][2])).normalized()
			var side := way.cross(up)
			if i > 0:
				gone += p.distance_to(on[i - step][0])
			for c in round_ + 1:
				var turn := TAU * c / round_ if round_ > 2 else PI * c / 2.0
				var n := side * cos(turn) + up * sin(turn)
				out[Mesh.ARRAY_VERTEX].append(p + n * CORD * (1.0 if round_ > 2 else 1.3))
				out[Mesh.ARRAY_NORMAL].append(n)
				out[Mesh.ARRAY_TANGENT].append_array([way.x, way.y, way.z, 1.0])
				out[Mesh.ARRAY_TEX_UV].append(Vector2.ZERO)
				out[Mesh.ARRAY_CUSTOM0].append_array([NET, 0, 0, 0])
				out[Mesh.ARRAY_CUSTOM1].append_array([gone, float(c) / round_, 0.0])
				var b := _of_shirt(who, on[i][1])
				out[Mesh.ARRAY_BONES].append_array(b.slice(0, 4))
				out[Mesh.ARRAY_WEIGHTS].append_array(b.slice(4))
			rings += 1
		for r in rings - 1:
			for c in round_:
				var a := first + r * (round_ + 1) + c
				var e := a + round_ + 1
				out[Mesh.ARRAY_INDEX].append_array([a, a + 1, e, a + 1, e + 1, e])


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
