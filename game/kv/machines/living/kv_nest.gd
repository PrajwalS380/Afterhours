class_name KvNest
extends Node3D
## What the fallen leave behind when a Living gun did it (K-51, the power Nest). No box: the gun's own creature made it.
##   var n := KvGunLook.nest("cloudburst")      # shut, it lives by itself
##   n.opens(k)                                  # 0 shut … 1 open: what lies in it is seen
##   n.empty()                                   # it goes in its own way, then frees itself
## It has no collision: whoever puts it down knows where people may stand. It is as wide and deep as the tin trunk (KvTrunks.SIZE).

const SCALE := 4.0                                       ## the sculptor made it a quarter as large
const TURN := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))      ## the sculptor's front looks to +z, where the hands come from
const HINGE := Vector3(0, 0, 0.050)
const WIDE := deg_to_rad(108.0)
const FAR_M := 11.0
const GOES_S := 1.5
const KINDS := {"cloudburst": "cloudburst_nest"}

static var _made := {}

var kind := ""
var design := 0
var _body := []                                          ## [near, far] of what stands
var _lid := Node3D.new()
var _all: Array[MeshInstance3D] = []
var _s := 0.0
var _k := 0.0
var _flash := 0.0
var _gone := -1.0
var _voice: AudioStreamPlayer3D


static func make(kind_: String, design_ := 0) -> KvNest:
	var n := KvNest.new()
	n.kind = kind_
	n.design = design_
	var small := Node3D.new()
	small.transform = Transform3D(TURN.scaled(Vector3.ONE * SCALE), Vector3.ZERO)
	n.add_child(small)
	n._lid.position = HINGE
	small.add_child(n._lid)
	for level: String in ["middle", "far"]:
		var all: ArrayMesh = load(KvLiving.DIR + "%s_%s.res" % [KINDS[kind_], level])
		for i in 2:
			var m := MeshInstance3D.new()
			m.mesh = KvLiving.part(all, i)
			m.material_override = material(kind_, design_, level)
			if level == "middle":
				m.visibility_range_end = FAR_M
			else:
				m.visibility_range_begin = FAR_M
				m.visibility_range_end = 60.0
			if i == 1:
				m.position = -HINGE
				n._lid.add_child(m)
			else:
				small.add_child(m)
			n._all.append(m)
	n._s = 2.0
	n._tell()
	return n


static func material(kind_: String, design_: int, level: String) -> ShaderMaterial:
	var key := "%s %d %s" % [kind_, design_, level]
	if not _made.has(key):
		var m := KvLiving.material(kind_, design_, "middle").duplicate() as ShaderMaterial
		m.set_shader_parameter("shape_tex", load(KvLiving.DIR + "%s_%s_shape.webp" % [KINDS[kind_], level]))
		m.set_shader_parameter("steps", 6 if level == "middle" else 2)
		m.set_shader_parameter("tank", 1.0)
		KvFog.join(m)
		_made[key] = m
	return _made[key]


## The rain stops, a bolt goes down in it, the upper half turns away like an eyelid.
func opens(k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	if k > 0.0 and _k <= 0.0:
		_flash = 1.0
		_say("in")
	_k = k
	var u := smoothstep(0.12, 1.0, k)
	_lid.rotation.x = -WIDE * (u + 0.05 * sin(PI * u))
	_tell()


## Nothing left in it: it rains away.
func empty() -> void:
	if _gone < 0.0:
		_gone = 0.0
		_say("out")


func _process(dt: float) -> void:
	_s = fmod(_s + dt, 600.0)
	_flash = maxf(_flash - dt / 0.35, 0.0)
	if _gone >= 0.0:
		_gone += dt / GOES_S
		if _gone >= 1.0:
			queue_free()
	_tell()


func _tell() -> void:
	var heart := 0.35 + 0.25 * sin(_s * 1.9)
	for m in _all:
		m.set_instance_shader_parameter("life", Vector4(_s, heart, 0.0, _flash))
		m.set_instance_shader_parameter("down", Vector4(0, 0, -1, (1.0 - smoothstep(0.1, 0.7, _k)) * 0.85))
		m.set_instance_shader_parameter("wakes", Vector4(0.0, 0.0, 1.0, clampf(_gone, 0.0, 1.0)))


func _say(what: String) -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if _voice == null:
		_voice = AudioStreamPlayer3D.new()
		_voice.bus = KvSound.GUNS
		_voice.unit_size = 1.8
		_voice.max_distance = 14.0
		_voice.volume_db = -7.0
		add_child(_voice)
	_voice.pitch_scale = 0.8
	_voice.stream = KvLivingVoice.sound(kind, what)
	_voice.play()
