extends Node3D
## Fog in the first lane (K-17).
##   … kv_fog_render.tscn -- --out <dir> [--views lane,lamp,roof] [--fog 12,40,200] [--level 0|1|2] [--rain 0.0]
##   … kv_fog_render.tscn -- --check [--weathers 0,1,2,3,4,5,6,7]
## --check is the fairness test of chapter 49: one person at 12 distances in 8 kinds of weather, on the three settings.
## Two pictures each, with and without the person. What differs is their contrast to the background.

const VIEWS := {
	"lane": [Vector3(20.0, 4.6, 0.1), Vector3(40.0, 4.75, 0.0), 58.0],
	"lamp": [Vector3(39.5, 4.9, 0.9), Vector3(46.0, 5.6, -1.0), 62.0],
	"roof": [Vector3(83.0, 15.6, -3.0), Vector3(40.0, 8.0, 0.0), 62.0],
}
const WEATHERS := [
	{"fog": 2000.0, "rain": 0.0}, {"fog": 166.0, "rain": 0.0}, {"fog": 166.0, "rain": 0.35}, {"fog": 110.0, "rain": 0.95},
	{"fog": 70.0, "rain": 0.0}, {"fog": 40.0, "rain": 0.0}, {"fog": 40.0, "rain": 0.7}, {"fog": 20.0, "rain": 0.0}]
const FAR := [3.0, 5.0, 8.0, 12.0, 16.0, 20.0, 26.0, 32.0, 40.0, 50.0, 62.0, 75.0]
const EYE := Vector3(20.0, 4.55, 0.1)

var lane := KvLane.new()
var fog := KvFog.new()
var cam := Camera3D.new()
var env := Environment.new()
var body := KvBody.new()
var rain: KvRain
var wet: KvWet
var far := KvFar.new()


func _ready() -> void:
	Graphics.set_process(false)
	RenderingServer.render_loop_enabled = false
	KvSurfaces.unpack = true
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().use_debanding = false
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.current = true
	cam.far = 6000.0
	var we := WorldEnvironment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.030, 0.045, 0.062)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.56, 0.72)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	we.environment = env
	add_child(we)
	lane.solid = false
	lane.dressed = true
	add_child(lane)
	add_child(body)
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if "--check" in OS.get_cmdline_user_args():
		await _check()
	else:
		await _pictures()
	get_tree().quit()


func _arg(n: String, d: String) -> String:
	var a := OS.get_cmdline_user_args()
	var i := a.find(n)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else d


func _set_up(level: int) -> void:
	for n: Node in [rain, wet, fog]:
		if n:
			n.free()
	rain = KvRain.new()
	rain.level = level as KvRain.Level
	rain.setup(lane.plan)
	add_child(rain)
	rain.set_process(false)
	wet = KvWet.new()
	wet.setup(lane.plan, rain.lamps)
	wet.over(lane)
	add_child(wet)
	wet.set_process(false)
	fog = KvFog.new()
	fog.setup(rain.lamps, env, far if far.is_inside_tree() else null)
	add_child(fog)


func _weather(w: Dictionary) -> void:
	rain.weather({"wind": 2.0, "wind_dir": 75.0, "rain": w.rain, "fog": w.fog})
	fog.weather(w)
	wet.weather(w)
	wet.filled = 0.5 if w.rain > 0.0 else 0.0
	wet.film = 0.8 if w.rain > 0.0 else 0.0
	wet.running = w.rain
	wet.step(0.0)
	lane.dress.rain(wet.film)


func _shoot() -> Image:
	rain._process(0.0)
	fog._process(0.0)
	wet.look_from(cam.global_position)
	for i in 2:
		await get_tree().process_frame
	RenderingServer.force_draw()
	return get_viewport().get_texture().get_image()


func _pictures() -> void:
	var dir := _arg("--out", "user://fog")
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().msaa_3d = Viewport.MSAA_2X
	add_child(far)
	_set_up(int(_arg("--level", "1")))
	var folk := [body]
	for d: float in [12.0, 24.0, 40.0]:
		var b := KvBody.new() if d != 12.0 else body
		if b != body:
			add_child(b)
			b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			folk.append(b)
		b.position = Vector3(EYE.x + d, lane.plan.street(EYE.x + d), [-0.5, 0.45, -0.2][folk.size() - 1])
		b.rotation.y = -PI / 2
	for m: String in _arg("--fog", "12,40,200").split(","):
		_weather({"fog": float(m), "rain": float(_arg("--rain", "0.0"))})
		rain._process(0.21)
		for v: String in _arg("--views", "lane,lamp,roof").split(","):
			cam.position = VIEWS[v][0]
			cam.look_at(VIEWS[v][1])
			cam.fov = VIEWS[v][2]
			(await _shoot()).save_png(dir.path_join("%s_%s.png" % [v, m]))
			print("FOG %s %s m" % [v, m])


func _check() -> void:
	get_window().size = Vector2i(160, 160)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	var worst := 0.0
	var bad := 0
	for n: String in _arg("--weathers", "0,1,2,3,4,5,6,7").split(","):
		var w: Dictionary = WEATHERS[int(n)]
		var got := []
		for level in 3:
			_set_up(level)
			_weather(w)
			for i in 40:
				rain._process(0.05)
			var line := []
			for d: float in FAR:
				line.append(await _contrast(d))
			got.append(line)
		for i in FAR.size():
			var c := [got[0][i], got[1][i], got[2][i]]
			var gap: float = (c.max() - c.min()) / maxf(c.max(), 0.0001)
			var seen: bool = c.max() > 0.0040                       # one step of 255: nobody sees less
			if seen:
				worst = maxf(worst, gap)
				bad += 1 if gap > 0.10 else 0
			print("FOG fog %4d rain %.2f  %2d m  low %.4f middle %.4f high %.4f  gap %4.1f%%%s" % [w.fog, w.rain, FAR[i], c[0], c[1], c[2], gap * 100.0, "" if seen else "  (nobody sees it)"])
	print("FOG CHECK %s: worst %.1f%%, %d over 10%%" % ["PASS" if bad == 0 else "FAIL", worst * 100.0, bad])


## Linear light, as the eye gets it: the mean over the dots where the person is.
func _contrast(d: float) -> float:
	var at := Vector3(EYE.x + d, lane.plan.street(EYE.x + d), 0.0)
	cam.position = EYE
	cam.look_at(at + Vector3.UP * 0.85)
	cam.fov = rad_to_deg(2.0 * atan(1.0 / d))
	body.position = at
	body.rotation.y = -PI / 2
	body.visible = false
	var without := await _shoot()
	body.visible = true
	var with_ := await _shoot()
	var sum := 0.0
	var n := 0
	for y in range(8, 152):
		for x in range(50, 110):
			var a := without.get_pixel(x, y).srgb_to_linear()
			var b := with_.get_pixel(x, y).srgb_to_linear()
			var gap := absf(a.r - b.r) * 0.2126 + absf(a.g - b.g) * 0.7152 + absf(a.b - b.b) * 0.0722
			if x > 68 and x < 92:                       # where the person is: chest, head, legs
				sum += gap
				n += 1
	return sum / n
