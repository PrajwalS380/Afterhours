extends Node
## Found clothes on film (K-32): somebody walks up the lane and wears something else every second step; then real play:
## a coat from the hook, a crate, and the others in what they found.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_clothes_film.tscn

const OUTFITS := ["", "oilskin+boots+gloves", "wool+cap", "poncho+boots", "padded+lungi+headcloth", "tarp+strawhat", "ferry+hardhat+gloves", "shawl+woolcap", "porter+headcloth+bundle", "cape+boots",
	"vest+cap+rucksack", "apron+scarf", "cotton+strawhat+scarf", "waders+woolcap", "oilskin+boots+gloves+rucksack"]
const EACH := 0.86

var _n := KvSurviveNight.new()
var _cam := Camera3D.new()
var _star: KvBody
var _s := 0.0
var _x := 14.0
var _k := -1
var _part := 0
var _got := false


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	_n.seed_ = 4
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n.walker.hold_eye = false
	_n.walker.unseen = false
	_n.walker.rest = false
	_n.walker.screen.enabled = true
	_star = KvBody.new()
	_star.who = "arjun"
	_star.steps.ground = func(p: Vector3) -> Dictionary: return {"y": _n.lane.plan.level(p.x, p.z), "n": Vector3.UP}
	add_child(_star)
	_star.place(Vector3(_x, _n.lane.plan.level(_x, 0.0), 0.0), -PI / 2)
	KvWorn.prepare(_star, KvWardrobe.PIECES.keys())
	add_child(_cam)
	_cam.fov = 38.0
	_n.walker.look.visible = false
	var i := 0
	for o: KvSurvivor in _n.others.values():            # they stand about in what they found
		o.wear = KvClothes.KEEPS.keys()[1 + i % 12]
		o.look.wear([o.wear])
		if i < 5:
			o.place(Vector3(20.0 + i * 5.0, _n.lane.plan.level(20.0 + i * 5.0, 0.0), -1.0 if i % 2 else 1.0), PI / 2)
		i += 1


func _process(dt: float) -> void:
	_s += dt
	if _part == 0:
		var k := int(_s / EACH)
		if k != _k and k < OUTFITS.size():
			_k = k
			_star.wear(Array(OUTFITS[k].split("+", false)))
			_star.set_wet(0.55)
			if k > 0:
				_n.feel.sound("whoosh", -6.0)
		_x += 1.35 * dt
		var at := Vector3(_x, _n.lane.plan.level(_x, 0.0), 0.10)
		_star.move(dt, at, PI / 2, Vector3(1.35, 0, 0))
		var turn := 0.45 + 0.75 * sin(_s * 0.42)
		_cam.global_position = at + Vector3(cos(turn) * 4.1, 1.45, sin(turn) * 1.35)
		_cam.look_at(at + Vector3(0, 1.02, 0))
		_cam.make_current()
		if _s > EACH * OUTFITS.size():
			_star.visible = false
			_part = 1
			_s = 0.0
			_n.walker.look.visible = true
			_n.walker.eye.make_current()
			_n.walker.look.wear([])
			_n.wear = ""
			_put(0)
	elif _s > (12.0 if _part == 1 else 8.0):
		print("FILM DONE")
		get_tree().quit()


func _put(i: int) -> void:
	var d: Dictionary = _n.clothes.hang[i]
	var side := signf(d.at.z)
	var p := Vector3(d.at.x - 1.9, 0, d.at.z - side * 0.9)
	_n.walker.place(Vector3(p.x, _n.lane.plan.level(p.x, p.z) + 0.05, p.z), atan2(-(d.at.x - p.x), -(d.at.z - p.z)))


func _physics_process(_dt: float) -> void:
	if _part != 1:
		return
	_n.rules.people.me.life = 100.0
	var w := _n.walker
	var d: Dictionary = _n.clothes.hang[0]
	var here := w.body.global_position
	var to := Vector2(d.at.x - here.x, d.at.z - here.z)
	if not _got and _s > 2.0:
		if to.length() > 1.2:
			w.screen.move = Vector2(0, 0.6)
		else:
			w.screen.move = Vector2.ZERO
			_got = true
			_s = 3.4
			_n._wear(_n.clothes.take(d, "me"))
			_n.feel.sound("whoosh", -4.0)
	elif _got and _s > 5.2 and _goal == 0:                 # and out among the others
		_goal = 1
		w.place(Vector3(17.5, _n.lane.plan.level(17.5, 0.2) + 0.05, 0.2), -PI / 2)
	elif _goal == 1:
		w.eye.yaw = -PI / 2
		w.screen.move = Vector2(0, 0.75)


var _goal := 0
