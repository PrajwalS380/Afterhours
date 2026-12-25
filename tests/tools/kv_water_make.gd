extends Node
## Works out the water of the first lane again (K-15). Run it when the ground of the plan changes:
##   godot --headless --path . res://tests/tools/kv_water_make.tscn [-- --look <dir>]

func _ready() -> void:
	var t := Time.get_ticks_msec()
	var quarter := "--quarter" in OS.get_cmdline_user_args()      # the port quarter's instead
	var file := KvWet.QUARTER_PICTURE if quarter else KvWet.PICTURE
	var g := KvGroundWater.of(KvLanePlan.make(quarter), quarter)
	var m2 := g.cell * g.cell
	var p := g.picture()
	var map := KvWaterMap.new()
	map.packed = p.save_webp_to_buffer(false)
	ResourceSaver.save(map, file)
	var wet := 0
	var laid := 0
	var by := PackedInt32Array()
	by.resize(11)
	for k in g.ground.size():
		laid += 0 if is_nan(g.ground[k]) else 1
		if g.when[k] < INF:
			wet += 1
			for m in range(ceili(g.when[k]), 11):
				by[m] += 1
	print("WATER: %d ms, %s points, %d KB, corner %s" % [Time.get_ticks_msec() - t, g.size, FileAccess.get_file_as_bytes(file).size() / 1024, g.from])
	print("WATER: under water after 0 to 10 minutes, m²: %s of %d" % [Array(by).map(func(c: int) -> float: return snappedf(c * m2, 0.1)), int(laid * m2)])
	for x: float in [0.0, 40.0, 80.0, 100.0]:
		print("WATER: drain at %d m: %s" % [int(x), KvGroundWater.drain(x, 1.0)])
	var args := OS.get_cmdline_user_args()
	if "--look" in args:
		p.convert(Image.FORMAT_RGB8)
		p.save_png(args[args.find("--look") + 1].path_join("water.png"))
	get_tree().quit()
