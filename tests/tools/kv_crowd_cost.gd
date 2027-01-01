extends Node
## What many walking people cost a picture, and where (D-1981).
##   godot --headless --path . res://tests/tools/kv_crowd_cost.tscn [-- --many 30]

func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var t := Time.get_ticks_usec()
	KvMotion.ready()
	print("library read in %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	var cam := Camera3D.new()
	add_child(cam)
	var all: Array[KvBody] = []
	for i in int(a.get("many", 30)):
		var b := KvBody.new()
		b.who = "arjun"
		add_child(b)
		all.append(b)
		b.place(Vector3((i % 6) * 2.0 - 5.0, 0, -4.0 - 2.0 * (i / 6) * 2.0), 0.0)
	for whole: bool in [false, true]:
		var worst := 0
		var sum := 0
		var most := 0
		for f in 240:
			await get_tree().process_frame
			var s := Time.get_ticks_usec()
			var n := 0
			for i in all.size():
				var b := all[i]
				b.whole = whole
				var w := f / 60.0 * 2.0 + i
				var v := Vector3(sin(w), 0, cos(w)) * 3.4
				b.move(1.0 / 60.0, b.global_position + v / 60.0, w, v)
				n += int(b.steps.motion != null)
			s = Time.get_ticks_usec() - s
			if f > 60:
				sum += s
				worst = maxi(worst, s)
				most = maxi(most, n)
		print("%s: %.1f ms a picture, worst %.1f ms, recorded at once %d" % ["now   " if whole else "before", sum / 179.0 / 1000.0, worst / 1000.0, most])
	# one of them alone: the steps, the looking
	var m := KvMotion.new()
	m.begin(Vector3.ZERO, 0.0, Vector3(0, 0, 3), Vector3(0.1, 0, 0), Vector3(-0.1, 0, 0), 0.0, 0.0)
	for who: String in ["with looking", "without"]:
		KvMotion.SEARCH = 0.12 if who == "with looking" else 1e9
		var s := Time.get_ticks_usec()
		for f in 600:
			m.step(1.0 / 60.0, Vector3(0, 0, f * 0.05), 0.0, Vector3(0, 0, 3))
		print("%s: %d us a picture" % [who, (Time.get_ticks_usec() - s) / 600])
	get_tree().quit()
