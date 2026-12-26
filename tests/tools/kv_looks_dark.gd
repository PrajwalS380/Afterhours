extends Node
## The dark test of chapter 65: no look hides its gun, none shines. Each one at 30 m in the hand's height, by moonlight and under a street
## lamp, against dark stone and against a coat; a lens with a long glass gives enough points to count.
##   xvfb-run -a godot --path . --resolution 960x540 res://tests/tools/kv_looks_dark.tscn -- [--gun kestrel] [--out dir] [--living 1]
## Measured: how bright the gun is on the mean and at its brightest hundredth. Allowed: between the darkest plain gun times 0.6 and the
## brightest plain gun times 1.6. A look outside of that is easier or harder to see than somebody without one.
const FAR := 30.0
const PLAIN := ["kestrel", "rifle", "shikra", "breaker", "longshot", "vesper", "winch", "shotgun"]
const LAMPS := ["moon", "lamp"]

var _eye := Camera3D.new()
var _moon := DirectionalLight3D.new()
var _lamp := OmniLight3D.new()
var _out := ""


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	Graphics.set_process(false)
	_out = a.get("out", "")
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.55, 0.75)
	e.ambient_light_energy = 0.10
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	_moon.rotation = Vector3(-0.9, 0.5, 0)
	_moon.light_color = Color(0.62, 0.74, 1.0)
	_moon.light_energy = 0.35
	add_child(_moon)
	_lamp.position = Vector3(1.5, 3.2, 2.5)
	_lamp.light_color = Color(1.0, 0.72, 0.42)
	_lamp.light_energy = 3.0
	_lamp.omni_range = 9.0
	add_child(_lamp)
	_eye.position = Vector3(0, 0.1, FAR)
	_eye.fov = 2.2
	add_child(_eye)
	_eye.look_at(Vector3(0, 0, 0))
	_eye.make_current()
	var low := {}
	var high := {}
	for lamp: String in LAMPS:
		for k: String in PLAIN:
			var m := await _measure(k, "", lamp)
			for i in 2:
				var key := "%s%d" % [lamp, i]
				low[key] = minf(low.get(key, 9.0), m[i])
				high[key] = maxf(high.get(key, 0.0), m[i])
		print("PLAIN %s: mean %.3f to %.3f, brightest %.3f to %.3f" % [lamp, low[lamp + "0"], high[lamp + "0"], low[lamp + "1"], high[lamp + "1"]])
	var bad := 0
	var n := 0
	var kind := str(a.get("gun", "kestrel"))
	var living := {}                                                       # the Living ones: awake, five parts lit, the heart at its loudest
	for id: String in KvLiving.KINDS:
		for d in 1:                                                         # the one shape people can have; the old colour versions can no longer be chosen (D-1931)
			living["%s:%d" % [id, d]] = {"gun": KvLiving.KINDS[id].gun}
	for t: Dictionary in [living] if a.has("living") else [KvGunLook.PAINTED, KvGunLook.CARVED, KvGunLook.TRADES, KvGunLook.TURNING, living]:
		for id: String in t:
			n += 1
			var line := "%-14s" % id
			var ok := true
			for lamp: String in LAMPS:
				var m := await _measure(t[id].get("gun", kind), id, lamp)
				for i in 2:
					var key := "%s%d" % [lamp, i]
					ok = ok and m[i] > low[key] * 0.6 and m[i] < high[key] * 1.6
				line += "  %s %.3f %.3f" % [lamp, m[0], m[1]]
			bad += int(not ok)
			print(line, "" if ok else "   <-- NOT ALLOWED")
	print("DARK TEST %s: %d looks, %d outside" % ["PASS" if bad == 0 else "FAIL", n, bad])
	OS.kill(OS.get_process_id())


## Mean and brightest hundredth of what the gun covers, as the eye takes it (sRGB). Its shape is known from a second picture in white light.
func _measure(kind: String, id: String, lamp: String) -> Array:
	var g := KvGunShape.make(kind, "far")
	if KvLiving.KINDS.has(id.get_slice(":", 0)):
		var l := KvGunLook.on(g, id.get_slice(":", 0), KvLiving.POWERS, int(id.get_slice(":", 1)))
		l.grown(5)
		l.pose(2.0, 1.0, 0.0, 0.0)
	elif id != "":
		KvGunLook.dress(g, id)
		KvGunLook.deed(g, 1.0)
	add_child(g)
	g.by_itself = false
	g.set_level("far")
	g.rotation.y = PI * 0.5
	g.position.x = -0.25
	_moon.visible = lamp == "moon"
	_lamp.visible = lamp == "lamp"
	var a := await _picture()
	_eye.environment = _white()
	var b := await _picture()
	_eye.environment = null
	if _out != "":
		a.save_png(_out.path_join("%s_%s_%s.png" % [kind, id.replace(":", "_") if id != "" else "plain", lamp]))
	g.queue_free()
	await get_tree().process_frame
	var all := PackedFloat32Array()
	for y in range(0, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			if b.get_pixel(x, y).b < 0.9:                      # the gun stands dark before white
				all.append(a.get_pixel(x, y).get_luminance())
	if all.size() < 200:
		push_error("%s %s covers only %d points" % [kind, id, all.size()])
		return [0.0, 0.0]
	all.sort()
	var sum := 0.0
	for v in all:
		sum += v
	return [sum / all.size(), all[int(all.size() * 0.99)]]


func _white() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.WHITE
	return e


func _picture() -> Image:
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()
