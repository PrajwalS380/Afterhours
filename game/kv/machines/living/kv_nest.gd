class_name KvNest
extends Node3D
## What the fallen leave behind when a Living gun did it (K-51, the power Nest). No box: the gun's own creature made it.
##   var n := KvGunLook.nest("cloudburst")      # shut, it lives by itself
##   n.opens(k)                                  # 0 shut … 1 open: what lies in it is seen
##   n.empty()                                   # it goes in its own way, then frees itself
## It has no collision: whoever puts it down knows where people may stand. It is as wide and deep as the tin trunk (KvTrunks.SIZE).

const TURN := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))      ## the sculptor's front looks to +z, where the hands come from
const FAR_M := 11.0
const GOES_S := 1.5
## scale: the sculptor made it that much smaller. hinge: where the lid turns, right, back, up. wide: how far, degrees. edge: from there to the lid's front edge.
const KINDS := {
	"cloudburst": {"file": "cloudburst_nest", "hinge": Vector3(0, 0, 0.050), "wide": 108.0, "edge": 0.055, "scale": 4.0},
	"tin_tiger": {"file": "tin_tiger_nest", "hinge": Vector3(0, 0.034, 0.046), "wide": 60.0, "edge": 0.118, "scale": 3.4},      # it yawns
	"kite_cutter": {"file": "kite_cutter_nest", "hinge": Vector3(0, 0.0, 0.044), "wide": 24.0, "edge": 0.078, "scale": 3.6, "flies": 2.3},      # the upper one takes off and stands in the air
	"three_seventeen": {"file": "three_seventeen_nest", "hinge": Vector3(0, 0.0440, 0.075), "wide": 108.0, "edge": 0.0880, "scale": 3.5, "hands": 7.0},      # its hands run back that far, then its door opens
	"last_tram": {"file": "last_tram_nest", "hinge": Vector3(0, 0.0720, 0.066), "wide": 104.0, "edge": 0.1460, "scale": 3.5},      # its roof lifts off; empty, its lamp goes out
	"atlas_moth": {"file": "atlas_moth_nest", "hinge": Vector3(0, 0.0560, 0.046), "wide": 108.0, "edge": 0.1300, "scale": 3.5},      # a cocoon on a twig, split along its back
	"stepwell": {"file": "stepwell_nest", "hinge": Vector3(0, 0, 0.052), "wide": 0.0, "sinks": 0.047, "edge": 0.1100, "scale": 3.5},      # it stands full to its rim: the water runs off
	"eelheart": {"file": "eelheart_nest", "hinge": Vector3(0, 0.0560, 0.050), "wide": 112.0, "edge": 0.1200, "scale": 3.5},      # a drift net somebody pulled up
}

static var _made := {}

var kind := ""
var design := 0
var _body := []                                          ## [near, far] of what stands
var _small: Node3D
var _lid := Node3D.new()
var _all: Array[MeshInstance3D] = []
var _s := 0.0
var _k := 0.0
var _flash := 0.0
var soars := false                                       ## only its kite, and somebody else moves it (Soul)
var _u := 0.0
var _gone := -1.0
var _voice: AudioStreamPlayer3D


static func make(kind_: String, design_ := 0) -> KvNest:
	var n := KvNest.new()
	n.kind = kind_
	n.design = design_
	var small := Node3D.new()
	n._small = small
	small.transform = Transform3D(TURN.scaled(Vector3.ONE * float(KINDS[kind_].scale)), Vector3.ZERO)
	n.add_child(small)
	n._lid.position = KINDS[kind_].hinge
	small.add_child(n._lid)
	for level: String in ["middle", "far"]:
		var all: ArrayMesh = load(KvLiving.DIR + "%s_%s.res" % [KINDS[kind_].file, level])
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
				if KINDS[kind_].has("flies"):
					m.material_override = _lid_material(m.material_override)
				m.position = -KINDS[kind_].hinge
				n._lid.add_child(m)
			else:
				small.add_child(m)
			n._all.append(m)
	n._s = 2.0
	n._tell()
	return n


## Only what flies out of it.
func alone() -> void:
	soars = true
	for m in _all:
		if m.get_parent() != _lid:
			m.visible = false
	_lid.position = Vector3.ZERO
	_lid.rotation = Vector3.ZERO


static func material(kind_: String, design_: int, level: String) -> ShaderMaterial:
	var key := "%s %d %s" % [kind_, design_, level]
	if not _made.has(key):
		var m := KvLiving.material(kind_, design_, "middle").duplicate() as ShaderMaterial
		m.set_shader_parameter("shape_tex", KvLiving.picture("%s_%s" % [KINDS[kind_].file, level]))
		m.set_shader_parameter("steps", 6 if level == "middle" else 2)
		m.set_shader_parameter("tank", 1.0)
		KvFog.join(m)
		_made[key] = m
	return _made[key]


static func _lid_material(m: ShaderMaterial) -> ShaderMaterial:
	if not m.has_meta("lid"):
		var l := m.duplicate() as ShaderMaterial
		l.set_shader_parameter("lid", 1.0)
		KvFog.join(l)
		m.set_meta("lid", l)
	return m.get_meta("lid")


## Its kite: up out of the hands' way, then it stands over the bundle and swings on its string.
func _fly() -> void:
	var one := 1.0 / float(KINDS[kind].scale)
	var up := float(KINDS[kind].flies) * one * (_u + 3.0 * maxf(_gone, 0.0))
	_lid.position = (KINDS[kind].hinge as Vector3) + Vector3(0.10 * one * _u * sin(_s * 1.3), 0.30 * one * _u, up)
	_lid.rotation = Vector3(-deg_to_rad(KINDS[kind].wide) * _u, 0.10 * _u * sin(_s * 1.3 + 0.8), 0.14 * _u * sin(_s * 0.9))


## Cloudburst: the rain stops, a bolt goes down in it, the upper half turns away like an eyelid. Tin Tiger: it yawns.
func opens(k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	if k > 0.0 and _k <= 0.0:
		_flash = 1.0
		_say("in")
	_k = k
	var u := smoothstep(0.55 if KINDS[kind].has("hands") else 0.12, 1.0, k)
	_u = u
	if KINDS[kind].has("sinks"):
		_lid.position = (KINDS[kind].hinge as Vector3) - Vector3(0, 0, float(KINDS[kind].sinks) * u)
	_lid.rotation.x = -deg_to_rad(KINDS[kind].wide) * (u + 0.05 * sin(PI * u))
	_tell()


## Nothing left in it. Cloudburst rains away; the Tin Tiger rolls over, and is flat tin before it is nothing.
func empty() -> void:
	if _gone < 0.0:
		_gone = 0.0
		_say("out")


func _process(dt: float) -> void:
	_s = fmod(_s + dt, 600.0)
	_flash = maxf(_flash - dt / 0.35, 0.0)
	if _gone >= 0.0:
		_gone += dt / GOES_S
		if kind == "tin_tiger":
			var over := smoothstep(0.0, 0.62, _gone)
			var flat := smoothstep(0.66, 1.0, _gone)
			_small.transform = Transform3D((Basis(Vector3.BACK, PI * over) * TURN).scaled(Vector3(1.0, 1.0 - 0.97 * flat, 1.0) * float(KINDS[kind].scale)), Vector3(0, 0.42 * over * (1.0 - flat) + 0.10 * sin(PI * over), 0))
		if KINDS[kind].has("hands"):                                          # it gets up, and is gone with the hour
			var foot := Vector3(0.110 * float(KINDS[kind].scale), 0, 0)
			var up := Basis(Vector3.BACK, -PI / 2.0 * smoothstep(0.0, 0.55, _gone))
			var thin := 1.0 - 0.98 * smoothstep(0.66, 1.0, _gone)
			_small.transform = Transform3D(up, foot - up * foot) * Transform3D(TURN.scaled(Vector3(1.0, 1.0, thin) * float(KINDS[kind].scale)), Vector3.ZERO)
			opens(1.0 - smoothstep(0.0, 0.4, _gone))
		if kind == "last_tram":                                               # its lamp goes out, its roof shuts, and the stones close over it
			opens(1.0 - smoothstep(0.0, 0.45, _gone))
			_small.position.y = -0.46 * smoothstep(0.50, 1.0, _gone)
		elif kind == "eelheart":                                              # the net falls flat, and something pulls it away
			var flat := smoothstep(0.10, 0.60, _gone)
			_small.transform = Transform3D(TURN.scaled(Vector3(1.0 + 0.10 * flat, 1.0 - 0.94 * flat, 1.0 + 0.10 * flat) * float(KINDS[kind].scale) * (1.0 - 0.9 * smoothstep(0.70, 1.0, _gone))), Vector3.ZERO)
			opens(1.0 - 0.8 * flat)
		elif kind == "stepwell":                                              # the street closes over it, step after step
			_small.position.y = -0.42 * (floorf(_gone * 5.0) + smoothstep(0.35, 0.9, fmod(_gone * 5.0, 1.0))) / 5.0
		elif kind == "atlas_moth":                                            # nobody is left in it: the light goes out, it dries and falls together
			var thin := smoothstep(0.15, 0.85, _gone)
			_small.transform = Transform3D((Basis(Vector3.UP, 0.5 * thin) * TURN).scaled(Vector3(1.0 - 0.35 * thin, 1.0 - 0.90 * thin, 1.0 - 0.35 * thin) * float(KINDS[kind].scale)), Vector3.ZERO)
			opens(1.0 - 0.6 * thin)
		if _gone >= 1.0:
			queue_free()
		if KINDS[kind].has("flies"):                                          # the sheets fold up, the kite is gone over the roofs
			_small.transform = Transform3D(TURN.scaled(Vector3.ONE * float(KINDS[kind].scale) * (1.0 - 0.98 * smoothstep(0.45, 1.0, _gone))), Vector3.ZERO)
	_tell()


func _tell() -> void:
	if KINDS[kind].has("flies") and not soars:
		_fly()
	var heart := 0.35 + 0.25 * sin(_s * 1.9)
	for m in _all:
		m.set_instance_shader_parameter("life", Vector4(_s, heart, 0.0, _flash))
		m.set_instance_shader_parameter("down", Vector4(0, 0, -1, (1.0 - smoothstep(0.1, 0.7, _k)) * 0.85))
		if KINDS[kind].has("hands"):
			m.set_instance_shader_parameter("runs", Vector2(float(KINDS[kind].hands) * (1.0 - smoothstep(0.0, 0.5, _k)) + 0.03 * (floorf(_s * 5.0) if _k <= 0.0 else 0.0), 0.0))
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
