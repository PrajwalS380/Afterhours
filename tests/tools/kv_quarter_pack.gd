extends Node
## Packs the houses of the port quarter for the phone (K-37): far slimmer than the lane's, because nobody lives in them.
##   python3 tools/kv/house/quarter.py --out /tmp/quarter
##   godot --headless --path . res://tests/tools/kv_quarter_pack.tscn -- --in /tmp/quarter --out game/kv/world/quarter/houses
## Afterwards press what it wrote (K-61): xvfb-run -a godot --path . res://tests/tools/kv_press.tscn -- --all DIR …
## Each house: near (one material, everything in it), house (only workshops: every surface its own), middle, things, outside,
## wear and house.json. Each row: far, all its houses in one mesh, standing where they stand in the quarter.

const Pack := preload("res://tests/tools/kv_house_pack.gd")
const MOST := 200 * 1024                  ## bytes of a file
const GLASS := 15
const WINDOW := 17                        ## as in tools/kv/house/versions.py
const DARK := 0.4                         ## colours as seen on a screen
const TOLD := ["id", "size", "coats", "front", "lamps"]


var work_ := false
var rooms_: Array[AABB] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var from: String = args[args.find("--in") + 1]
	var to: String = args[args.find("--out") + 1]
	var plan := KvLanePlan.make(true)
	var rows := {}
	var all := [0, 0]
	for id: String in KvQuarterLook.ids():
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		doc.append_from_file(from.path_join(id + ".glb"), state)
		var scene := doc.generate_scene(state)
		var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join(id + ".json")))
		var by := {}
		for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			by[String(m.name)] = m.mesh
		var dir := to.path_join(id)
		DirAccess.make_dir_recursive_absolute(dir)
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(f))
		var work: bool = id in KvQuarterLook.workshops()
		work_ = work
		var lit := _lit(id, told)
		rooms_.clear()
		for r: Dictionary in told.rooms:
			if not (work and r.y == 0.0):
				rooms_.append(AABB(Vector3(r.x[0], r.y, r.z[0]), Vector3(r.x[1] - r.x[0], told.size.storey - 0.02, r.z[1] - r.z[0])).grow(0.02))
		var put := func(n: String, list: Array) -> void:
			for q: Array in _files(n, list):
				var path: String = dir.path_join(q[0] + ".res")
				ResourceSaver.save(q[1], path, ResourceSaver.FLAG_COMPRESS)
				all[0] += 1
				all[1] += FileAccess.get_file_as_bytes(path).size()
		var one := func(prefix: String) -> Array:
			return by.keys().filter(func(n: String) -> bool: return n.begins_with(prefix)).map(func(n: String) -> Array: return [by[n], Transform3D.IDENTITY, lit])
		put.call("near", one.call("plain_"))
		put.call("middle", one.call("middle_"))
		put.call("things", one.call("furniture_0") + one.call("small_0"))
		put.call("outside", one.call("outside"))
		put.call("wear", one.call("wear"))
		if work:
			for q: Array in Pack._pieces(by.house, "house"):
				var path: String = dir.path_join(q[0] + ".res")
				ResourceSaver.save(q[1], path, ResourceSaver.FLAG_COMPRESS)
				all[0] += 1
				all[1] += FileAccess.get_file_as_bytes(path).size()
		var slim := {"marks": [], "blocks": told.blocks if work else []}
		for k: String in TOLD:
			slim[k] = told[k]
		FileAccess.open(dir.path_join("house.json"), FileAccess.WRITE).store_string(JSON.stringify(slim, "", false))
		var row := KvQuarterLook.row_of(id)
		if not rows.has(row):
			rows[row] = []
		rows[row].append([by.far, KvQuarterLook.stands(plan, id), lit])
		scene.free()
	for row: String in rows:
		for q: Array in _files(row, rows[row]):
			var path: String = to.path_join(q[0] + ".res")
			ResourceSaver.save(q[1], path, ResourceSaver.FLAG_COMPRESS)
			all[0] += 1
			all[1] += FileAccess.get_file_as_bytes(path).size()
	print("PACKED %d files, %d KB" % [all[0], all[1] / 1024])
	get_tree().quit()


## In which rooms somebody left the light on: boxes in the house's own metres.
func _lit(id: String, told: Dictionary) -> Array[AABB]:
	var out: Array[AABB] = []
	for r: Dictionary in told.rooms:
		if hash(id + r.id) % 100 < KvQuarterLook.LIT_ROOMS and not (r.y == 0.0 and id in KvQuarterLook.workshops()):
			out.append(AABB(Vector3(r.x[0], r.y, r.z[0]), Vector3(r.x[1] - r.x[0], told.size.storey, r.z[1] - r.z[0])).grow(0.35))
	return out


## Several meshes in one, cut into files of at most 200 KB.
func _files(n: String, list: Array) -> Array:
	if list.is_empty():
		return []
	for parts in range(1, 9):
		var out := []
		for k in parts:
			out.append([n + ("~%d" % k if k > 0 else ""), _melt(n, list, k, parts)])
		var big := false
		for q: Array in out:
			ResourceSaver.save(q[1], "user://size.res", ResourceSaver.FLAG_COMPRESS)
			big = big or FileAccess.get_file_as_bytes("user://size.res").size() > MOST
		if not big:
			return out
	return []


func _melt(n: String, list: Array, k: int, parts: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	var total := 0
	for q: Array in list:
		for i in (q[0] as ArrayMesh).get_surface_count():
			total += (q[0] as ArrayMesh).surface_get_array_index_len(i)
	var from := total / 3 * k / parts * 3
	var to := total / 3 * (k + 1) / parts * 3
	var at := 0
	var kind := ""
	for q: Array in list:
		var m: ArrayMesh = q[0]
		for i in m.get_surface_count():
			var many := m.surface_get_array_index_len(i)
			var a := maxi(from - at, 0)
			var b := mini(to - at, many)
			at += many
			if b <= a:
				continue
			var arrays := m.surface_get_arrays(i)
			arrays[Mesh.ARRAY_INDEX] = (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).slice(a, b)
			if n == "things":
				_in_the_dark(arrays, q[2])
			elif arrays[Mesh.ARRAY_TEX_UV2] != null and n not in ["outside", "wear"]:
				_darken(arrays, q[2], n == "near")
			var one := ArrayMesh.new()
			one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			kind = m.surface_get_material(i).resource_name
			st.append_from(one, 0, q[1])
	st.deindex()
	st.index()
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, null, kind, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	if n in ["things", "outside"]:
		im = Pack._thinner(im)
	elif n.length() == 2:                                  # a row far away
		im.generate_lods(25.0, 60.0, [])
	var out: ArrayMesh = im.get_mesh()
	out.resource_name = n
	return out


## What stands in a dark room is dark too, except in the workshops: there one has a lamp in the hand.
func _in_the_dark(arrays: Array, lit: Array[AABB]) -> void:
	if work_:
		return
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colour: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var more: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var dark := pow(DARK, 1.0 / 2.2)                       # these colours are bent, those of the walls are not
	for i in at.size():
		if lit.any(func(b: AABB) -> bool: return b.has_point(at[i])):
			more[i].y += 16.0                              # it shines with its room
		else:
			colour[i] = Color(colour[i].r * dark, colour[i].g * dark, colour[i].b * dark, colour[i].a)
	arrays[Mesh.ARRAY_COLOR] = colour
	arrays[Mesh.ARRAY_TEX_UV2] = more


## Rooms where nobody left the light on don't shine.
func _darken(arrays: Array, lit: Array[AABB], real_rooms: bool) -> void:
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var more: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var colour: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in at.size():
		var room := more[i].y > 15.99
		var window := roundi(more[i].x) == WINDOW
		var glass := roundi(more[i].x) == GLASS
		if real_rooms and not room and not glass and rooms_.any(func(b: AABB) -> bool: return b.has_point(at[i])):
			room = true                                    # the near version has true rooms, only nobody told it that they are some
			more[i].y += 16.0
		if (room or window or glass) and not lit.any(func(b: AABB) -> bool: return b.has_point(at[i])):
			if room:                                       # only what comes in from the street
				more[i].y -= 16.0
				colour[i] = Color(colour[i].r * DARK, colour[i].g * DARK, colour[i].b * DARK, 0.0)
			if glass:                                      # a bulb that is off is grey glass
				more[i].x = 11.0
				colour[i] = Color(0.35, 0.35, 0.33, 0.0)
			if window:
				colour[i] = Color(0.05, 0.05, 0.055, colour[i].a)
	arrays[Mesh.ARRAY_TEX_UV2] = more
	arrays[Mesh.ARRAY_COLOR] = colour
