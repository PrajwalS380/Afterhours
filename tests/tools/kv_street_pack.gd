extends Node
## Packs the proof street (K-55): python3 tools/kv/house/fight/bake.py DIR, then
##   godot --headless --path . res://tests/tools/kv_street_pack.tscn -- --in DIR
## One file for each room and side of a house, none over 200 KB.

var OUT := "res://game/kv/world/street/looks/"      ## --to looks2: the second street (K-56)
const MOST := 200 * 1024


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var from: String = args[args.find("--in") + 1]
	if args.has("--to"):
		OUT = "res://game/kv/world/street/%s/" % args[args.find("--to") + 1]
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join("street.json")))
	var raw := FileAccess.get_file_as_bytes(from.path_join("street.bin"))
	var n := int(told.corners)
	var w := int(told.width)
	var f := raw.slice(0, n * w * 4).to_float32_array()
	var tri := raw.slice(n * w * 4).to_int32_array()
	DirAccess.make_dir_recursive_absolute(OUT)
	for old in DirAccess.get_files_at(OUT):
		if old.ends_with(".res"):
			DirAccess.remove_absolute(OUT + old)
	var files := []
	var all := 0
	var makes := []                                          # [name, from, to, coarse]
	var file := func(n: String) -> String: return n.replace(":", "_").replace(" ", "_").replace("/", "-")
	for c: Array in told.chunks:
		if String(c[0]).begins_with("street:yards"):          # nobody comes near: only its coarse version
			continue
		makes.append([file.call(c[0]), c[1], c[2], false])
	for c: Array in told.coarse:
		if c[2] > c[1]:
			makes.append([file.call(c[0]) + "@1", c[1], c[2], true])
	makes.append(["far", told.far[0], told.far[1], true])
	for c: Array in makes:
		for parts in range(1, 40):
			var made := []
			var big := false
			for k in parts:
				var a := int(c[1]) + (int(c[2]) - int(c[1])) * k / parts
				var b := int(c[1]) + (int(c[2]) - int(c[1])) * (k + 1) / parts
				var m := _mesh(f, w, tri, a, b, c[3])
				var name_: String = String(c[0]) + ("~%d" % k if k else "")
				ResourceSaver.save(m, OUT + name_ + ".res")
				var size := FileAccess.get_file_as_bytes(OUT + name_ + ".res").size()
				made.append([name_, size])
				if size > MOST:
					big = true
					break
			if not big:
				for q: Array in made:
					files.append(q[0])
					all += q[1]
				break
			for q: Array in made:
				DirAccess.remove_absolute(OUT + q[0] + ".res")
	var slim := {"files": files, "lamps": told.lamps, "top": told.top, "sun": told.sun, "seen": told.seen, "near": told.near}
	FileAccess.open(OUT + "street.json", FileAccess.WRITE).store_string(JSON.stringify(slim))
	ResourceSaver.save(KvStreetLight.make(FileAccess.get_file_as_bytes(from.path_join("light.webp"))), OUT + "light.res")
	print("LIGHT %d KB" % (FileAccess.get_file_as_bytes(OUT + "light.res").size() / 1024))
	print("PACKED %d files, %d KB" % [files.size(), all / 1024])
	get_tree().quit()


func _mesh(f: PackedFloat32Array, w: int, tri: PackedInt32Array, a: int, b: int, coarse: bool) -> KvPressedMesh:
	var of := {}
	var index := PackedInt32Array()
	var take := PackedInt32Array()
	for i in range(a * 3, b * 3):
		var v := tri[i]
		if not of.has(v):
			of[v] = take.size()
			take.append(v)
		index.append(of[v])
	for i in range(0, index.size(), 3):                       # the engine's front goes the other way round
		var t := index[i + 1]
		index[i + 1] = index[i + 2]
		index[i + 2] = t
	var n := take.size()
	var P := PackedVector3Array()
	var N := PackedVector3Array()
	var T := PackedFloat32Array()
	var U := PackedVector2Array()
	var U2 := PackedVector2Array()
	var C := PackedColorArray()
	var K0 := PackedByteArray()
	var K1 := PackedByteArray()
	var B := func(x: float) -> int: return clampi(roundi(x * 255.0), 0, 255)
	var steps := 64.0 if "--calm" in OS.get_cmdline_user_args() else 127.5      # --calm: half as many, where space is short (the tram shed)
	var L := func(x: float) -> int: return mini(roundi(roundf(clampf(x, 0.0, 1.0) * steps) * 255.0 / steps), 255)      # light in 128 steps of its fourth root: nobody sees them, and half the noise needs no space
	for v in take:
		var o := v * w
		var from := o + 26 if coarse else o
		P.append(Vector3(f[from], f[from + 1], f[from + 2]))
		var nn := Vector3(f[o + 3], f[o + 4], f[o + 5])
		var t := Vector3(f[o + 6], f[o + 7], f[o + 8])
		N.append(nn)
		T.append_array([t.x, t.y, t.z, 1.0])
		U.append(Vector2(f[o + 9], f[o + 10]))
		U2.append(Vector2(f[o + 11], f[o + 12]))
		C.append(Color(f[o + 13], f[o + 14], f[o + 15], f[o + 16]))
		K0.append_array([int(f[o + 17]), int(f[o + 18]), B.call(f[o + 19]), B.call(f[o + 20])])
		var metal := f[o + 21]
		var glow := f[o + 22]
		K1.append_array([L.call(f[o + 23]), L.call(f[o + 24]), L.call(f[o + 25]), B.call(0.502 + glow / 6.0) if glow > 0.0 else B.call(metal * 0.49)])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = P
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_TANGENT] = T
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_TEX_UV2] = U2
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_CUSTOM0] = K0
	arr[Mesh.ARRAY_CUSTOM1] = K1
	arr[Mesh.ARRAY_INDEX] = index
	KvPressedMesh.packing = true
	var m := KvPressedMesh.new()
	m.pressed = [KvPressed.press(arr, KvPressed.HOUSE)]
	return m
