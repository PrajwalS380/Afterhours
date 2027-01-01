extends Node3D
## How much a house's outline jumps when its next version comes (K-64): both are drawn before nothing, as large as in the game on a
## picture 1280 wide, and where only one of them covers a pixel is measured: how many pixels such a place is thick at most.
##   xvfb-run -a godot --path . --resolution 1280x576 res://tests/tools/kv_far_swap.tscn -- [--at 25] [--from middle] [--to far] [--lane]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var get_ := func(n: String, d: String) -> String: return args[args.find(n) + 1] if n in args else d
	var at := float(get_.call("--at", "25"))
	var two := [get_.call("--from", "middle"), get_.call("--to", "far")]
	var dir := KvLanePlan.HOUSES if "--lane" in args else KvQuarterLook.HOUSES
	get_viewport().transparent_bg = true
	var cam := Camera3D.new()
	cam.fov = float(get_.call("--fov", "60"))
	add_child(cam)
	cam.make_current()
	for id: String in DirAccess.get_directories_at(dir):
		var h := KvHouse.read(dir + id)
		add_child(h)
		var s: Dictionary = h.told.size
		var line := "SWAP %s" % id
		for side: Array in [["front", Vector3(s.wide / 2.0, 1.7, at)], ["aslant", Vector3(s.wide + at * 0.8, 1.7, at * 0.6)]]:
			var pic := []
			for what: String in two:
				for n: String in h.parts:
					h.parts[n].visible = KvHouse.kind_of(n) == what
					if h.parts[n].visible:
						h._fade(h.parts[n], 1.0)
				cam.position = side[1]
				cam.look_at(Vector3(s.wide / 2.0, 4.0, 0))
				for i in 3:
					await RenderingServer.frame_post_draw
				pic.append(get_viewport().get_texture().get_image())
			var w: int = pic[0].get_width()
			var other := Image.create(w, pic[0].get_height(), false, Image.FORMAT_L8)
			var sum := 0
			for y in other.get_height():
				for x in w:
					if (pic[0].get_pixel(x, y).a > 0.5) != (pic[1].get_pixel(x, y).a > 0.5):
						other.set_pixel(x, y, Color.WHITE)
						sum += 1
			var thick := 0                                 # peel one pixel off all round until nothing is left
			var left := sum
			while left > 0 and thick < 20:
				thick += 1
				var less := other.duplicate()
				left = 0
				for y in range(1, other.get_height() - 1):
					for x in range(1, w - 1):
						if other.get_pixel(x, y).r > 0.5:
							var inside: bool = other.get_pixel(x - 1, y).r > 0.5 and other.get_pixel(x + 1, y).r > 0.5 and other.get_pixel(x, y - 1).r > 0.5 and other.get_pixel(x, y + 1).r > 0.5
							less.set_pixel(x, y, Color.WHITE if inside else Color.BLACK)
							left += int(inside)
				other = less
			line += "  %s: %d px differ, at most %d thick" % [side[0], sum, maxi(0, thick * 2 - 1)]
			if "--out" in args:
				pic[0].save_png("%s/%s_%s_0.png" % [get_.call("--out", "."), id, side[0]])
				pic[1].save_png("%s/%s_%s_1.png" % [get_.call("--out", "."), id, side[0]])
		print(line)
		h.free()
	get_tree().quit()
