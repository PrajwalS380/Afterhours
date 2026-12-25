extends Node
## The guns of K-48 in your own hands, in the lane, in the rain:
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_guns_film.tscn -- [--tier 1] [--guns kestrel,winch] [--third 1] [--old 1]
##   … -- --shots "1.0,a;2.2,b" --out <dir>        pictures at these seconds; every gun has SEG seconds
## Staged: S-23 has no rules for the new ones yet, so each borrows hand, aim and shot of the nearest old one (LIKE), and this tool
## puts its shape in the place of the old shape. Walking, rain, light, arms and spread are the game's.

const SEG := 3.6
const LIKE := {"vesper": "revolver", "lamplighter": "revolver", "khatmal": "bagula", "kestrel": "bagula", "shikra": "bagula", "winch": "bagula", "longshot": "rifle", "longeye": "rifle", "breaker": "shotgun"}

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
var _old := false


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
	_old = a.has("old")                                       # as it was before K-48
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


func _physics_process(_dt: float) -> void:
	var i := mini(int(_s / SEG), _guns.size() - 1)
	if i != _at:
		_next(i)
	var t := _s - i * SEG
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = 80.0
	var w := _n.walker
	w.eye.first_person = not _third
	var g := _n.fists.gun
	if g == null:
		return
	g.aiming = t > 1.35 and t < 3.3
	g.spare = 60
	var here := w.body.global_position
	var to := Vector3(38.0 + 3.0 * sin(_s * 0.21), _n.lane.plan.level(38.0, 0.0) + 2.2 + 0.5 * sin(_s * 0.6), 0.5 + 0.8 * sin(_s * 0.43))
	var d := to - w.eye.global_position
	w.eye.yaw = lerp_angle(w.eye.yaw, atan2(-d.x, -d.z), 0.08)
	w.eye.pitch = lerpf(w.eye.pitch, atan2(d.y, Vector2(d.x, d.z).length()), 0.08)
	w.screen.move = Vector2(0, 0.45) if t < 1.2 and here.x < 30.0 else Vector2.ZERO
	_wait -= _dt
	if t > 2.15 and t < 2.9 and _wait <= 0.0 and g.loading == "":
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
	elif _s > _guns.size() * SEG:
		print("FILM DONE")
		get_tree().quit()
		set_process(false)


func _dress() -> void:
	var g := _n.fists.gun
	if g == null or g.look.held == null or _at < 0 or _old:
		return
	var held: Node3D = g.look.held
	if _shape == null or not is_instance_valid(_shape) or _shape.get_parent() != held:
		for c in held.find_children("*", "GeometryInstance3D", true, false):
			(c as GeometryInstance3D).transparency = 1.0
			(c as Node3D).scale = Vector3.ONE * 0.0001
		if held is MeshInstance3D:
			(held as MeshInstance3D).mesh = null
		_shape = KvGunShape.make(_guns[_at], KvGunShape.level_for(true, 0.0))
		held.add_child(_shape)
		_shape.position.z = float(KvGuns.KINDS[g.kind].sight) - KvGunShape.numbers(_guns[_at]).sight      # its line of sight where the old one's was
		_shape.wet(0.9)
		_shape.weather(_snow, _soot)
	var k := g.numbers()
	_shape.move_parts(smoothstep(0.0, 1.0, g._swung), g._turned, clampf(g._wait / float(k.every), 0.0, 1.0), g.kick)
	_shape.load_with(mini(g.rounds, _shape.shape.capacity()), g.rounds > 0)
