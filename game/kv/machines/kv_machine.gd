class_name KvMachine
extends Node3D
## A thing with moving parts (K-23, chapter 50): guns, carts, bicycles.
##   var gun := KvMachine.make("vesper_9", "near")       # near: before your own eye, middle: in a hand, far: from 15 m
##   gun.move("slide", 1.0)                              # 0 at rest … 1 as far as it goes
##   gun.load_with(12, true)                             # rounds in the magazine, one in the chamber
##   gun.grip(0)                                         # Transform3D for a palm, as KvThings.grip
## The muzzle looks along -z. One drawing, or two if it has glass.

const DIR := "res://game/kv/machines/"
static var _table := {}
static var _steel: ShaderMaterial

var told := {}
var parts := {}                                           ## name: number of its bone
var share := {}                                           ## name: how far it is now, 0 to 1
var level_now := ""
var wears: ShaderMaterial                                 ## a gun's look (KvGunLook), null: its normal one
var heat := 0.0                                           ## 1: about 20 shots
var wetness := 0.0
var _steam: KvSteam
var skeleton := Skeleton3D.new()
var look := MeshInstance3D.new()


static func table() -> Dictionary:
	if _table.is_empty():
		_table = (load(DIR + "machines.json") as JSON).data
	return _table


static func make(what: String, level := "middle") -> KvMachine:
	var m := KvMachine.new()
	m.name = what
	m.told = table()[what]
	m.add_child(m.skeleton)
	var skin := Skin.new()
	for i in m.told.parts.size():
		var p: Dictionary = m.told.parts[i]
		m.parts[p.name] = i
		m.share[p.name] = 0.0
		m.skeleton.add_bone(p.name)
		var at := _v(p.at)
		if p.parent >= 0:
			m.skeleton.set_bone_parent(i, int(p.parent))
			at -= _v(m.told.parts[int(p.parent)].at)
		m.skeleton.set_bone_rest(i, Transform3D(Basis(), at))
		m.skeleton.set_bone_pose_position(i, at)
		skin.add_bind(i, Transform3D(Basis(), -_v(p.at)))
	m.look.skin = skin
	m.skeleton.add_child(m.look)
	m.look.skeleton = NodePath("..")
	m.set_level(level)
	m.set_process(false)
	for p: String in m.parts:
		if p.ends_with("_off"):                              # what only shows when something broke: a chain that hangs down
			m.show_part(p, false)
	return m


## Only if it is another one than now.
func set_level_once(level: String) -> void:
	if level != level_now:
		set_level(level)


func set_level(level: String) -> void:
	level_now = level
	var path := DIR + "shapes/%s_%s.res" % [name if told.is_empty() else table().find_key(told), level]
	look.mesh = KvGunLook.with_rest(path) if wears else load(path)
	for i in look.mesh.get_surface_count():
		look.set_surface_override_material(i, KvThings.material(true) if look.mesh.surface_get_name(i) == "glass" else wears if wears else steel() if told.kind in ["gun", "tale", "chest"] else KvThings.material())


## What guns are made of (K-48).
static func steel() -> ShaderMaterial:
	if _steel == null:
		_steel = ShaderMaterial.new()
		_steel.shader = load(DIR + "kv_gun.gdshader")
		_steel.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
		KvFog.join(_steel)
	return _steel


## `to`: 0 at rest … 1 at its end. Values outside that are cut off, except for wheels, which may turn on and on.
func move(part: String, to: float) -> void:
	var i: int = parts[part]
	var p: Dictionary = told.parts[i]
	var round_: bool = not p.slide and p.hi - p.lo >= 360.0
	to = to if round_ else clampf(to, 0.0, 1.0)
	share[part] = to
	var home := skeleton.get_bone_rest(i).origin
	var by := lerpf(p.lo, p.hi, to)
	if p.slide:
		skeleton.set_bone_pose_position(i, home + _v(p.axis) * by)
	else:
		skeleton.set_bone_pose_rotation(i, Quaternion(_v(p.axis).normalized(), deg_to_rad(by)))


## A round that isn't there, a foot rest that fell off.
func show_part(part: String, on: bool) -> void:
	skeleton.set_bone_pose_scale(parts[part], Vector3.ONE if on else Vector3.ONE * 0.0001)


## Guns: how many rounds are left, and is one ready to fire. What isn't there can't be seen.
## `spent`: a revolver keeps the empty cases until you push them out.
func load_with(rounds: int, chamber := true, spent := 0) -> void:
	var most := capacity()
	rounds = clampi(rounds, 0, most)
	for i in range(1, most + 1):
		var own_bullet := parts.has("bullet_%d" % i)
		if own_bullet:
			show_part("bullet_%d" % i, i > most - rounds)
		show_part("round_%d" % i, i > most - rounds - (spent if own_bullet else 0))      # the lowest ones go first: the spring pushes the others up
	if parts.has("follower"):
		move("follower", rounds / float(most))
	if parts.has("chambered"):
		show_part("chambered", chamber)


func capacity() -> int:
	var n := 0
	while parts.has("round_%d" % (n + 1)):
		n += 1
	return n


func wet(much: float) -> void:
	wetness = clampf(much, 0.0, 1.0)
	look.set_instance_shader_parameter("wet", clampf(much, 0.0, 1.0))


## Guns: snow on it, soot from a fire or many shots, how many years it has seen. 0 … 1 each.
func weather(snow := 0.0, soot := 0.0, worn := 0.5) -> void:
	look.set_instance_shader_parameter("snow", snow)
	look.set_instance_shader_parameter("soot", soot)
	look.set_instance_shader_parameter("worn", worn)


## Guns: one shot more. After about 20 in the rain the barrel steams, for as long as it is hot (chapter 50).
func shot() -> void:
	heat = minf(heat + 0.05, 1.5)
	set_process(true)


func _process(dt: float) -> void:
	heat = maxf(heat - dt / 45.0, 0.0)                        # it takes most of a minute to cool down
	var much := smoothstep(0.7, 1.1, heat) * wetness
	if much > 0.0 and _steam == null:
		_steam = _puffs()
		skeleton.add_child(_steam)
	if _steam:
		_steam.emitting = much > 0.0
		_steam.modulate_much(much)
	if heat <= 0.0:
		set_process(false)


func _puffs() -> KvSteam:
	var s := KvSteam.new()
	var to := place("muzzle").origin
	s.along(to + Vector3(0, 0.008, 0.02), to + Vector3(0, 0.012, 0.11))
	return s


func grip(i := 0) -> Transform3D:
	var g: Dictionary = told.hands.grips[i]
	var up := -_v(g.palm)
	var back := -_v(g.along)
	back = (back - up * back.dot(up)).normalized()
	return Transform3D(Basis(up.cross(back), up, back), _v(g.at))


## A marked place (muzzle, sight_front, trigger …) as it is now, with its part moved. -z looks where it looks.
func place(mark: String, i := 0) -> Transform3D:
	var q: Dictionary = told.marks[mark][i]
	var bone: int = parts[q.part]
	var to := _v(q.look)
	var t := Transform3D(Basis.looking_at(to, Vector3.UP if absf(to.y) < 0.95 else Vector3.BACK), _v(q.at) - _v(told.parts[bone].at))
	while bone >= 0:                                          # added up here: outside the tree the skeleton doesn't do it
		t = skeleton.get_bone_pose(bone) * t
		bone = skeleton.get_bone_parent(bone)
	return skeleton.transform * t


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
