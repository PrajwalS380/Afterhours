extends Node
## The robot of chapter 72 (M-2): plays the same 14 s every time and says where the picture isn't smooth.
##   godot --headless --fixed-fps 60 --path . res://tests/tools/kv_silk.tscn -- [--hz 60] [--kind khatmal] [--max 0]
## Start, stop, front to back, zigzag, sprint, stairs of the view, sights on the run, a burst, sights off, crouch.
## For every picture: how much the speed of the camera, the person in the picture, the lens and the gun changed since the last.
## A soft movement has little of that anywhere; a jump in the curve is what the eye calls rough. Exit 1 when over the limits.

## [from s, what the thumb does]
const THUMB := [[0.0, Vector2.ZERO], [0.6, Vector2(0, 1)], [1.8, Vector2(0, -1)], [2.8, Vector2(1, 0)], [3.4, Vector2(-1, 0)], [4.0, Vector2(0.7, 0.7)], [4.6, Vector2.ZERO],
	[5.4, Vector2(0, 1)], [7.2, Vector2(0, 1)], [9.6, Vector2(0.5, 0.8)], [11.2, Vector2.ZERO], [12.0, Vector2(0, 0.6)], [13.2, Vector2.ZERO]]
const RUNS := [5.6, 7.2]
const TURNS := [[0.9, 1.5, 1.2], [4.2, 4.6, -1.8], [6.2, 6.9, 0.9], [8.3, 9.3, -0.6]]      ## from, to, rad together
const SIGHTS := [7.9, 10.6]
const FIRES := [8.8, 9.9]
const CROUCHES := [11.6, 13.4]
## Change between two pictures at 60 a second. camera: cm, as seen from the feet in the way one looks; person: % of the picture's
## height; lens: degrees; gun: cm in the picture; sights: cm of the camera on its 4 m way to the eye, where 17 is the softest there is.
const LIMITS := {"camera": 24.0, "person": 2.2, "lens": 0.9, "gun": 24.0, "sights": 20.0}

var _n := KvSurviveNight.new()
var _was := {}
var _v := {}
var _worst := {}


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(0)
	KvSurviveNight.level = 4
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_n.seed_ = 5
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n._wear("oilskin")
	_n._others_go(false)
	_n.stopped.new_night(0, 0)
	var w := _n.walker
	w.screen.enabled = true
	w.hold_eye = false
	w.unseen = false
	w.rest = false
	w.eye.calm = true
	_n._take_in_hand("me", str(a.get("kind", "khatmal")), 20, 40)
	w.place(Vector3(20.0, _n.lane.plan.level(20.0, 0.0) + 0.05, 0.0), -PI / 2.0)
	for i in 60:
		await get_tree().process_frame
	var hz := float(a.get("hz", 60))
	var g := _n.fists.gun
	var low := false
	for i in int(14.0 * hz):
		var s := i / hz
		_n.rules.people.me.life = 100.0
		for t: Array in THUMB:
			if s >= t[0]:
				w.screen.move = t[1]
		w.screen.sprinting = s > RUNS[0] and s < RUNS[1]
		for t: Array in TURNS:
			if s >= t[0] and s < t[1]:                                       # as a thumb does it: quicker in the middle
				var x: float = (s - t[0]) / (t[1] - t[0])
				w.eye.yaw -= t[2] * (1.0 - cos(TAU * x)) / ((t[1] - t[0]) * hz)
		g.aiming = s > SIGHTS[0] and s < SIGHTS[1]
		g.held = s > FIRES[0] and s < FIRES[1]
		if g.held and g._wait <= 0.0:
			_n._pull()
		if (s > CROUCHES[0] and s < CROUCHES[1]) != low:
			low = not low
			w._crouch = true
		await get_tree().process_frame
		_measure(s, hz)
	var bad := false
	for k: String in LIMITS:
		var top: Array = _worst.get(k, [[0.0, 0.0]])
		top.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
		var far := []                                                        # the worst places, not five pictures of the same one
		for t: Array in top:
			if far.all(func(f: Array) -> bool: return absf(f[1] - t[1]) > 0.25):
				far.append(t)
			if far.size() == 6:
				break
		var over: bool = far[0][0] > LIMITS[k] * pow(60.0 / hz, 2.0)
		bad = bad or over
		print("SILK %-6s %s %s" % [k, "ROUGH " if over else "soft  ", ", ".join(far.map(func(f: Array) -> String: return "%.2f at %.2f s" % f))])
	Engine.set_meta("silk", _worst)
	if a.has("max"):
		OS.kill(OS.get_process_id())
	get_tree().quit(1 if bad else 0)


func _measure(s: float, hz: float) -> void:
	var e := _n.walker.eye
	var inv := e.global_transform.affine_inverse()
	var p: Vector3 = inv * (_n.walker.look.global_position + Vector3.UP * 1.0)
	var see := tan(deg_to_rad(e.fov) / 2.0) * 2.0
	var there: Vector3 = Basis.from_euler(Vector3(e.pitch, e.yaw, 0)).inverse() * (e.global_position - _n.walker._shown) * 100.0
	var now := {"lens": Vector3(e.fov, 0, 0)}
	if e.aim > 0.0 and e.aim < 1.0:
		now["sights"] = there
	else:
		now["camera"] = there
		now["gun"] = inv * _n.walker.look.held_at * 100.0
	if p.z < -1.5 and e.aim <= 0.0:                                          # while one sees the person whole
		now["person"] = Vector3(p.x, p.y, 0) / -p.z / see * 100.0
	for k: String in LIMITS:
		if not now.has(k):
			_was.erase(k)
			_v.erase(k)
			continue
		if _was.has(k):
			var v: Vector3 = now[k] - _was[k]
			if _v.has(k):
				(_worst.get_or_add(k, []) as Array).append([(v - _v[k]).length(), s])
			_v[k] = v
		_was[k] = now[k]
