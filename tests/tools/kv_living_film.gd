extends "res://tests/tools/kv_guns_film.gd"
## A Living gun in the lane (K-51, gate 4): loaded, carried, aimed and fired from the own eye; its owner from 3 m; its nest; its creature.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_living_film.tscn -- [--tier 1] [--look cloudburst:0]
##   … -- --shots "1.0,a;6.2,b" --out <dir>
## STAGED here, not yet in the night: the plain flame is put out, aiming opens it, line, touch, nest and creature are called by this file.

const OWN := 4.6
const NEAR := 8.0
const NEST := 12.4
const SOUL := 15.6

var _cam := Camera3D.new()
var _nest: KvNest
var _soul: Node3D
var _shows := []
var _look := "cloudburst:0"
var _clothes: Array = []                     ## --wear rain_coat,rain_hat: over what the night gave (K-54)


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	_look = str(a.get("look", _look))
	_clothes = Array(str(a.get("wear", "")).split(",", false))
	super()
	_guns = [KvLiving.KINDS[_look.get_slice(":", 0)].gun]
	_looks = [_look]
	_seg = 99.0
	_cam.fov = 50
	add_child(_cam)
	_n.fired.connect(func(_who: String, _kind: String, from: Vector3, _way: Vector3, hits: Array) -> void:
		var kind := _look.get_slice(":", 0)
		var g := _n.fists.gun
		add_child(KvGunLook.line(kind, g.muzzle() if g.muzzle().is_finite() else from, hits[0].at, int(_look.get_slice(":", 1))))
		add_child(KvGunLook.touch(kind, hits[0].at, hits[0].get("normal", Vector3.UP), int(_look.get_slice(":", 1)))))


func _physics_process(dt: float) -> void:
	if _at < 0:
		_next(0)
	var g := _n.fists.gun
	if g == null:
		return
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = 80.0
	var w := _n.walker
	var here := w.body.global_position
	g.spare = 60
	if not _clothes.is_empty():
		w.look.wear(_clothes)
		w.look.worn.wet = 0.7
	var own := _s < NEAR
	w.eye.first_person = own
	g.aiming = _s > 3.4 and _s < 6.9 or _s > 9.6 and _s < 11.6
	var to := Vector3(38.0, _n.lane.plan.level(38.0, 0.0) + 1.6 + 0.3 * sin(_s * 0.7), 0.3 + 0.7 * sin(_s * 0.5))
	var d := to - w.eye.global_position if own else to - here - Vector3.UP * 1.5
	w.eye.yaw = lerp_angle(w.eye.yaw, atan2(-d.x, -d.z), 0.08)
	w.eye.pitch = lerpf(w.eye.pitch, atan2(d.y, Vector2(d.x, d.z).length()), 0.08)
	w.screen.move = Vector2(0, 0.45) if _s > 1.6 and _s < 3.2 else Vector2.ZERO
	_wait -= dt
	if (_s > 4.8 and _s < 5.6 or _s > 6.1 and _s < 6.5 or _s > 10.2 and _s < 10.9) and _wait <= 0.0 and g.loading == "":
		_wait = maxf(float(g.numbers().every), 0.05)
		_n._pull()


func _process(dt: float) -> void:
	super(dt)
	var g := _n.fists.gun
	if g and g.look.held and g.look.held.living:
		g.look.held.living.rises(g.ads if _s < NEAR else smoothstep(9.6, 10.0, _s) * smoothstep(11.8, 11.4, _s))
		g.look.held.living.grown(int(_s / 2.2))
	for f: Dictionary in _n.guns.shots._flames:
		f.flame.visible = false
		f.light.light_color = Color(str(KvLiving.KINDS[_look.get_slice(":", 0)].designs[int(_look.get_slice(":", 1))].light_c))
	var here := _n.walker.body.global_position
	var level := _n.lane.plan.level(here.x + 2.6, 0.0) + 0.05
	if _s > NEAR:
		_n.walker.screen.visible = false
		_cam.make_current()
	if _s > NEAR and _s < NEST:
		var u := (_s - NEAR) / (NEST - NEAR)
		_cam.global_position = here + Vector3(1.75 - 0.35 * u, 1.50, -1.35 + 0.35 * u)
		_cam.look_at(here + Vector3(0.35, 1.22, 0.0))
	elif _s >= NEST:
		var at := Vector3(here.x + 2.6, level, -0.2)
		if _nest == null:
			_nest = KvGunLook.nest(_look.get_slice(":", 0), int(_look.get_slice(":", 1)))
			add_child(_nest)
			_nest.global_position = at
			_nest.rotation.y = PI / 2.0
			_n.trunks.clothes.put("oilskin", at + Vector3(0.02, 0.10, 0.10), PI / 2.0, true)
			var wrap := KvThings.make("bandage")
			add_child(wrap)
			wrap.global_position = at + Vector3(0.02, 0.11, -0.22)
			_shows = [wrap]
		if _s < SOUL:
			_nest.opens(clampf((_s - NEST - 0.9) / 0.9, 0.0, 1.0))
			var u := (_s - NEST) / (SOUL - NEST)
			_cam.global_position = at + Vector3(1.55 - 0.45 * u, 0.80 + 0.55 * u, 0.55 - 0.3 * u)
			_cam.look_at(at + Vector3(0, 0.22, 0))
		else:
			if _soul == null:
				_soul = KvGunLook.soul(_look.get_slice(":", 0), Vector3(here.x + 5.0, level, 0.0), 1.0, int(_look.get_slice(":", 1)))
				add_child(_soul)
			_cam.global_position = Vector3(here.x - 2.2, level + 1.5, 0.3)
			_cam.look_at(Vector3(here.x + 5.0, level + 2.9, 0.0))
	if _s > SOUL + 2.3 and _shots.is_empty():
		print("FILM DONE")
		get_tree().quit()
		set_process(false)
