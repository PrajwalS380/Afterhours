extends Node
## The guns of K-48 in your own hands, in the lane, in the rain:
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_guns_film.tscn -- [--tier 1] [--guns kestrel,winch] [--third 1] [--looks clockmaker,tram_driver]
##   … -- --shots "1.0,a;2.2,b" --out <dir>        pictures at these seconds; every gun has 3.6 seconds
## The bow and the Lamplighter have no rules yet: they borrow hand, aim and shot of another (LIKE), their shape is only laid over it.

const LIKE := {"lamplighter": "revolver", "bow": "rifle"}

var _n := KvSurviveNight.new()
var _guns: PackedStringArray
var _s := 0.0
var _at := -1
var _shape: KvGunShape
var _wait := 0.0
var _shots: Array = []
var _snow := 0.0
var _soot := 0.0
var _third := false
var _both := false                         ## --both 1: a first burst from the hip
var _hip := false                          ## --hip 1: never over the sights
var _seg := 3.6
var _looks: PackedStringArray                             ## K-49: one for each gun; each then lasts 4.6 s and is loaded first


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_guns = str(a.get("guns", "kestrel,winch,breaker,shikra,revolver,khatmal,rifle,vesper,shotgun,bagula,longshot,lamplighter")).split(",")
	_snow = float(a.get("snow", 0.0))
	_soot = float(a.get("soot", 0.0))
	_third = a.has("third")
	_hip = a.has("hip")
	_both = a.has("both")
	_looks = str(a.get("looks", "")).split(",", false)
	if not _looks.is_empty():
		_seg = 4.6
	for q: String in str(a.get("shots", "")).split(";", false):
		_shots.append([float(q.get_slice(",", 0)), str(a.get("out", "user://")).path_join(q.get_slice(",", 1) + ".png")])
	_n.seed_ = 2
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n.walker.hold_eye = false
	_n.walker.unseen = false
	_n.walker.rest = false
	_n.walker.screen.enabled = true
	_n._wear("oilskin")
	_n._others_go(false)
	_n.stopped.new_night(0, 0)
	_n.walker.place(Vector3(20.4, _n.lane.plan.level(20.4, -0.3) + 0.05, -0.3), -1.3)
	_n.walker.eye.first_person = not _third
	process_priority = 100


func _next(i: int) -> void:
	_at = i
	_wait = 0.0
	var like: String = LIKE.get(_guns[i], _guns[i])
	_n._take_in_hand("me", like, KvGuns.KINDS[like].holds, 60)
	_shape = null
	if i < _looks.size():
		_n.fists.gun.rounds = 3
		_n.fists.gun.spare = 60
		_n.fists.gun.reload()


func _physics_process(_dt: float) -> void:
	var i := mini(int(_s / _seg), _guns.size() - 1)
	if i != _at:
		_next(i)
	var t := _s - i * _seg - (_seg - 3.6)
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = 80.0
	var w := _n.walker
	w.eye.first_person = not _third
	var g := _n.fists.gun
	if g == null:
		return
	g.aiming = t > 1.35 and t < 3.3 and not _hip
	g.spare = 60
	var here := w.body.global_position
	var to := Vector3(38.0 + 3.0 * sin(_s * 0.21), _n.lane.plan.level(38.0, 0.0) + 2.2 + 0.5 * sin(_s * 0.6), 0.5 + 0.8 * sin(_s * 0.43))
	var d := to - w.eye.global_position
	w.eye.yaw = lerp_angle(w.eye.yaw, atan2(-d.x, -d.z), 0.08)
	w.eye.pitch = lerpf(w.eye.pitch, atan2(d.y, Vector2(d.x, d.z).length()), 0.08)
	w.screen.move = Vector2(0, 0.45) if t < 1.2 and here.x < 30.0 else Vector2.ZERO
	_wait -= _dt
	if (t > 2.15 and t < 2.9 or _both and t > 0.45 and t < 1.15) and _wait <= 0.0 and g.loading == "":
		_wait = maxf(float(g.numbers().every), 0.05)
		_n._pull()


func _process(dt: float) -> void:
	_s += dt
	_dress()
	if _shots.size() > 0 and _s >= _shots[0][0]:
		var p: Array = _shots.pop_front()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(p[1])
		if _shots.is_empty():
			print("PICTURES DONE")
			get_tree().quit()
	elif _s > _guns.size() * _seg:
		print("FILM DONE")
		get_tree().quit()
		set_process(false)


func _dress() -> void:
	var g := _n.fists.gun
	if g == null or g.look.held == null or _at < 0:
		return
	var held: KvGunShape = g.look.held
	if _at < _looks.size() and held.shape.wears == null:
		if KvLiving.KINDS.has(_looks[_at].get_slice(":", 0)):              # cloudburst:2 = its third design
			KvGunLook.on(held, _looks[_at].get_slice(":", 0), KvLiving.POWERS, int(_looks[_at].get_slice(":", 1)) if ":" in _looks[_at] else 0)
		else:
			KvGunLook.dress(held, _looks[_at])
		KvGunLook.deed(held, 0.7)
	if not LIKE.has(_guns[_at]):
		held.weather(_snow, _soot)
		return
	if _shape == null or not is_instance_valid(_shape) or _shape.get_parent() != held:
		held.shape.visible = false
		_shape = KvGunShape.make(_guns[_at], "near")
		held.add_child(_shape)
		_shape.position.z = float(KvGuns.KINDS[g.kind].sight) - KvGunShape.numbers(_guns[_at]).sight      # its line of sight where the other one's was
		_shape.wet(0.9)
		_shape.weather(_snow, _soot)
	_shape.move_parts(smoothstep(0.0, 1.0, g._swung), g._turned, clampf(g._wait / float(g.numbers().every), 0.0, 1.0), g.kick)
	_shape.load_with(mini(g.rounds, _shape.shape.capacity()), g.rounds > 0)
