extends Node
## Works out the stored light of a place made with KvBakedBuild (K-50). Use tools/kv/baked/bake.sh NAME [rays].
##   godot --headless --path . res://tests/tools/kv_baked.tscn -- --place armoury --trace PROGRAM --dir FOLDER [--rays 256]

const PLACES := {
	"armoury": ["res://game/kv/world/armoury/kv_armoury.gd", "res://game/kv/world/armoury/"],
	"ferry": ["res://game/kv/world/ferry/kv_ferry_deck.gd", "res://game/kv/world/ferry/"]}
const DEEPER := 1.3                       ## the eye's own way: what's bright stands out more
const BRIGHT := 0.14                    ## what one candela from one metre is on the screen


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var q: Array = PLACES[str(a.place)]
	var place: GDScript = load(q[0])
	var made: Dictionary = place.make(true)
	var names: Array = place.PIECES
	var mean := {}
	for i in KvHouseSheet.LAYERS.size():
		var pic := (load(KvSurfaces.DIR + KvHouseSheet.LAYERS[i] + "_colour.webp") as Texture2D).get_image()
		if pic.is_compressed():
			pic.decompress()
		pic.convert(Image.FORMAT_RGBA8)
		pic.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
		mean[i] = pic.get_pixel(0, 0).srgb_to_linear()
	var f := FileAccess.open(str(a.dir) + "/in.bin", FileAccess.WRITE)
	var corners := 0
	var points := 0
	for n: String in names:
		corners += made[n].build.points.size()
		points += made[n].build.many
	var lamps: Array = place.lamps_to_trace()
	for v: int in [corners, points, lamps.size()]:
		f.store_32(v)
	var base := 0
	for n: String in names:
		var b: KvBakedBuild = made[n].build
		for i in b.points.size():
			var layer := b.layers[i]
			var c := b.tints[i].srgb_to_linear()
			var back := Vector3(c.r, c.g, c.b)
			var own := Vector3.ZERO
			var id := base + b.ids[i]
			if layer == KvSheetBuild.WINDOW:
				own = back * float(place.SKY)
				back = Vector3.ZERO
				id = -1
			elif layer == KvSheetBuild.GLASS:
				id = -1
			elif layer > 0 and layer < 15:
				back *= Vector3(mean[layer].r, mean[layer].g, mean[layer].b)
			for v: Vector3 in [b.points[i], b.outs[i], back.min(Vector3.ONE * 0.85), own]:
				f.store_float(v.x)
				f.store_float(v.y)
				f.store_float(v.z)
			f.store_32(id)
		base += b.many
	for l: Array in lamps:                                    # at, colour × candela, radius, kind
		for v: Vector3 in [l[0], l[1]]:
			f.store_float(v.x)
			f.store_float(v.y)
			f.store_float(v.z)
		f.store_float(l[2])
		f.store_float(l[3])
	f.close()
	print("TRACE %d triangles, %d points, %d lamps" % [corners / 3, points, lamps.size()])
	var out := []
	var at := Time.get_ticks_msec()
	if OS.execute(str(a.trace), [str(a.dir) + "/in.bin", str(a.dir) + "/out.bin", str(a.get("rays", 256))], out, true) != 0:
		print("TRACE FAILED ", out)
		get_tree().quit(1)
		return
	print("TRACED in %.0f s" % ((Time.get_ticks_msec() - at) / 1000.0))
	var got := FileAccess.get_file_as_bytes(str(a.dir) + "/out.bin").to_float32_array()
	base = 0
	for n: String in names:
		var many: int = made[n].build.many
		var bytes := PackedByteArray()
		bytes.resize(many * 3)
		var sum := 0.0
		for i in many * 3:
			var v := pow(got[base * 3 + i] * BRIGHT, DEEPER) / KvBakedBuild.MOST
			sum += v
			bytes[i] = clampi(roundi(pow(v, 1.0 / 2.2) * 255.0), 3, 255)
		var w := FileAccess.open(q[1] + n + ".light", FileAccess.WRITE)
		w.store_32(bytes.size())
		w.store_buffer(bytes.compress(FileAccess.COMPRESSION_ZSTD))
		print("LIGHT %s: %d triangles, %d points, middle %.3f, %d bytes" % [n, made[n].build.points.size() / 3, many, sum / many / 3.0, w.get_length()])
		w.close()
		base += many
	get_tree().quit()
