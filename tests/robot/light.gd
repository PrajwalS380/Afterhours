extends Node
## Where is the night too dark or too bright? (AD-1, for D-2019) Stands at places all over the night, waits until the eyes are
## used to them, looks two ways, and measures the mean brightness of the picture. Says every picture below 55 or above 150 of
## 255 and keeps it. Needs a screen, about ten seconds a place on a computer without a graphics card:
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 \
##     res://tests/robot/light.tscn -- --out DIR [--level 6] [--only open,town,room,lane,port] [--seed 5] [--part 1/3] [--clock 0.1, share of the night]
##   --at "313.3,12.8,92.5,north;296.7,12.8,89,south" --keep 1   only these places, along the first or the other axis, and every picture is kept

const DARK := 55.0
const BRIGHT := 150.0
const USED_TO := 150                     ## ticks until nothing changes any more (KvSurviveNight.SEES_DARK takes about 3 s)

var n: KvSurviveNight
var _a := {}


func _ready() -> void:
	_a = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(_a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = int(_a.get("level", 6))
	KvGroundPlan.wanted = KvSurviveNight.level >= 6
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	seed(7)
	n = KvSurviveNight.new()
	n.seed_ = int(_a.get("seed", 5))
	add_child(n)
	Graphics.set_process(false)
	n._awake = 20.0
	n.feel.lids = 0.0
	n._others_go(false)
	n.stopped.new_night(0, 0)
	var w := n.walker
	w.screen.enabled = true
	w.hold_eye = false
	w.unseen = false
	w.rest = false
	var clock := float(_a.get("clock", 0.1)) * n.rules.long      # the night's clock stands, else it is over before the last place
	var found := []
	var sums := {}
	var all := places()
	var part := str(_a.get("part", "1/1")).split("/")
	for k in all.size():
		if k % int(part[1]) != int(part[0]) - 1:
			continue
		var p: Array = all[k]
		w.place(p[1] + Vector3(0, 0.05, 0), 0.0)
		for turn in 2:
			w.eye.yaw = (PI * 0.5 if p[2] else 0.0) + PI * turn
			w.eye.pitch = -0.05
			get_viewport().disable_3d = true
			for i in USED_TO:
				n.rules.people.me.life = 100.0
				n.rules.t = clock
				await get_tree().process_frame
			get_viewport().disable_3d = false
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var pic := get_viewport().get_texture().get_image()
			var mean := _mean(pic)
			var at := w.body.global_position
			sums.get_or_add(p[0].get_slice(" ", 0), []).append(mean)
			var line := "%s at (%.1f, %.1f, %.1f), looking %s: %.0f of 255 (lamps %.2f, exposed %.2f)" % [p[0], at.x, at.y, at.z, ["west", "south", "east", "north"][posmod(roundi(w.eye.yaw / (PI * 0.5)) - 1, 4)], mean, n.lane.lights.lit(), n._air.tonemap_exposure]
			print("LIGHT " + line)
			if mean < DARK or mean > BRIGHT:
				found.append(line)
			if mean < DARK or mean > BRIGHT or _a.has("keep"):
				pic.save_png("%s/%s_%d_%d_%d.png" % [_a.get("out", "."), "dark" if mean < DARK else "bright" if mean > BRIGHT else "fine", roundi(at.x), roundi(at.z), turn])
	for s: String in sums:
		var l: Array = sums[s]
		l.sort()
		print("LIGHT ALL %s: %d pictures, darkest %.0f, middle %.0f, brightest %.0f" % [s, l.size(), l[0], l[l.size() / 2], l[-1]])
	print("LIGHT END %d pictures too dark or too bright" % found.size())
	for f: String in found:
		print("LIGHT FOUND " + f)
	OS.kill(OS.get_process_id())


func _mean(pic: Image) -> float:
	var small := pic.duplicate() as Image
	small.resize(32, 16, Image.INTERPOLATE_LANCZOS)
	var sum := 0.0
	for x in 32:
		for y in 16:
			sum += small.get_pixel(x, y).get_luminance()
	return sum / 512.0 * 255.0


## [kind and name, place, does one look along x?]
func places() -> Array:
	var out := []
	if _a.has("at"):
		for one: String in str(_a.at).split(";"):
			var v := one.split(",")
			out.append(["asked", Vector3(float(v[0]), float(v[1]), float(v[2])), v.size() > 3 and v[3] in ["west", "east"]])
		return out
	var only := str(_a.get("only", "lane,port,room,town,open")).split(",")
	var plan := n.lane.plan
	var put := func(what: String, x: float, z: float, along := false) -> void:
		out.append([what, Vector3(x, plan.level(x, z), z), along])
	if "lane" in only:
		for i in 9:
			put.call("lane", 6.0 + 13.0 * i, 0.5, true)
	if "room" in only:
		for p: Array in n.ground.places:
			out.append(["room " + str(p[0]), KvShelters.world(p[5], plan), true])
	if KvSurviveNight.level < 6:
		return out
	var land := KvGroundPlan.the()
	if "port" in only:
		for x in range(-5, 100, 34):
			for z in range(30, 225, 36):
				if KvQuarterPlan.inside(x, z).is_empty() and land.level(x, z) > 0.3:
					put.call("port", x, z)
	if "town" in only:
		for t: Dictionary in KvTowns.all():
			var mid: Vector3 = t.at * (KvTowns.KINDS[t.kind].middle as Vector3)
			var way: Vector3 = (t.at as Transform3D).basis.x
			for d: float in [-22.0, 0.0, 22.0]:
				put.call("town " + str(t.id), mid.x + way.x * d, mid.z + way.z * d, absf(way.x) > 0.5)
	if "open" in only:
		for x in range(-20, 590, 76):
			for z in range(-290, 300, 74):
				if KvGroundPlan.beyond(x, z) and land.is_free(x, z) and land.level(x, z) > 0.5 and not KvTowns.all().any(func(t: Dictionary) -> bool: return (t.rect as Rect2).has_point(Vector2(x, z))):
					put.call("open", x, z)
	return out
