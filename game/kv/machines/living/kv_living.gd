class_name KvLiving
extends Node3D
## A Living gun's sculpted body (K-51, chapter 67): a shape over the shape. KvGunShape stays below with its hands, sights and numbers.
##   var look := KvLiving.on(gun, "cloudburst", KvLiving.POWERS, 0)
##   look.lives(dt, heart, tilt)      # breath: heart 0 … 1, tilt = where down is, in the gun's own frame
##   look.rises(k)                    # 0 shut … 1 open
##   look.fired()                     # its fire

const DIR := "res://game/kv/machines/living/"
const POWERS := ["flame", "nest", "breath", "voice", "touch", "hands", "rising", "soul"]
const FIRE := 0.12                                       ## s
## gun: what it is made for. core: what is left of that gun below it. designs: colours only.
const KINDS := {
	"cloudburst": {"gun": "kestrel", "core": "kestrel_core", "designs": [
		{"metal_c": "dfe6ee", "metal_low": "101c26", "enamel_c": "0c9dbb", "enamel_low": "02164a", "storm_c": "4fb3c4", "storm_low": "04161f", "light_c": "b9f4ff"},      # Monsoon
		{"metal_c": "ffc561", "metal_low": "3a1208", "enamel_c": "d3172a", "enamel_low": "3d0418", "storm_c": "e0522c", "storm_low": "1f0409", "light_c": "ffd98a"},      # Red Sky
		{"metal_c": "f3f2fa", "metal_low": "241c4a", "enamel_c": "e9e6ff", "enamel_low": "5a3cc0", "storm_c": "9a7cf0", "storm_low": "120a34", "light_c": "e6d9ff"},      # Moonwater
	]},
}

static var _made := {}

var kind := ""
var powers := []
var gun: KvGunShape
var body := MeshInstance3D.new()
var mag := MeshInstance3D.new()
var level := ""
var _since := 0.0
var _rate := 1.15
var _wait := 0.0
var _life := Vector4()
var _down := Vector4(0, 0, -1, 1)


static func on(gun_: KvGunShape, kind_: String, powers_ := POWERS, design := 0) -> KvLiving:
	var l := KvLiving.new()
	l.kind = kind_
	l.name = kind_
	l.powers = powers_
	l.gun = gun_
	l.body.material_override = material(kind_, design, "near")
	l.add_child(l.body)
	l.mag.material_override = l.body.material_override
	l.add_child(l.mag)
	gun_.add_child(l)
	gun_.shape.told = KvMachine.table()[KINDS[kind_].core]
	gun_.shape.wears = works(design, kind_)
	gun_.shape.set_level(gun_.shape.level_now)
	gun_.shape.look.set_instance_shader_parameter("reach", Vector3(1.0, -1.0, 1.0))      # all of it, the sights too
	gun_.shape.show_part("magazine", false)
	gun_.living = l
	l.set_level(gun_.shape.level_now)
	return l


## One for all who wear it. Each distance has its own picture.
static func material(kind_: String, design: int, at: String) -> ShaderMaterial:
	var key := "%s %d %s" % [kind_, design, at]
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(DIR + "kv_living.gdshader")
		m.set_shader_parameter("shape_tex", load(DIR + "%s_%s_shape.webp" % [kind_, at]))
		m.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
		m.set_shader_parameter("steps", {"near": 8, "middle": 4, "far": 2}[at])
		var d: Dictionary = KINDS[kind_].designs[design]
		for c: String in d:
			m.set_shader_parameter(c, Color(str(d[c])))
		m.set_meta("design", design)
		KvFog.join(m)
		_made[key] = m
	return _made[key]


## What is left of the gun itself: dark, blued and clean.
static func works(design: int, kind_: String) -> ShaderMaterial:
	var key := "%s %d works" % [kind_, design]
	if not _made.has(key):
		var m := KvMachine.steel().duplicate() as ShaderMaterial
		m.shader = KvShaders.with(m.shader, "#define KV_LOOK")
		KvFog.join(m)
		m.set_shader_parameter("look_grade", 2)
		m.set_shader_parameter("look_pattern", 0)
		m.set_shader_parameter("look_a", Color(str(KINDS[kind_].designs[design].metal_low)))
		m.set_shader_parameter("look_rough", 0.95)
		m.set_shader_parameter("look_on", Vector3.ONE)
		_made[key] = m
	return _made[key]


func set_level(to: String) -> void:
	if to == level:
		return
	level = to
	var all: ArrayMesh = load(DIR + "%s_%s.res" % [kind, to])
	body.mesh = part(all, 0)
	mag.mesh = part(all, 1)
	var m := material(kind, int(body.material_override.get_meta("design")), to)
	body.material_override = m
	mag.material_override = m
	gun.shape.visible = to != "far"


static var _parts := {}


static func part(all: ArrayMesh, i: int) -> ArrayMesh:
	var key := "%s %d" % [all.resource_path, i]
	if not _parts.has(key):
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all.surface_get_arrays(i), [], {}, all.surface_get_format(i))
		_parts[key] = m
	return _parts[key]


func clay(yes: bool) -> void:
	body.material_override = body.material_override.duplicate()
	(body.material_override as ShaderMaterial).set_shader_parameter("grey", 1.0 if yes else 0.0)
	mag.material_override = body.material_override


func pose(seconds: float, heart: float, open: float, fire: float, full := 1.0) -> void:
	set_process(false)
	_life = Vector4(seconds, heart, open, fire)
	_down.w = full
	_tell()


func weather(snow: float) -> void:
	for m: MeshInstance3D in [body, mag]:
		m.set_instance_shader_parameter("snow", snow)


func lives(dt: float, heart: float, tilt: Vector3) -> void:
	_life.x = fmod(_life.x + dt, 600.0)
	_life.y = heart
	_life.w = maxf(_life.w - dt / FIRE, 0.0)
	var to := Vector3(_down.x, _down.y, _down.z).lerp(tilt.normalized(), 1.0 - exp(-dt * 5.0)).normalized()      # water needs a moment
	_down = Vector4(to.x, to.y, to.z, _down.w)
	_tell()


## By itself it lives with a calm heart. Whoever knows the real one calls beats() with it.
func _process(dt: float) -> void:
	_since += dt * _rate
	var beat := fposmod(_since, 1.0)
	var heart := exp(-beat * 9.0) + 0.6 * exp(-absf(beat - 0.28) * 14.0)      # lub-dub
	lives(dt, clampf(heart, 0.0, 1.0), global_basis.inverse() * Vector3.DOWN)
	if gun.shape.parts.has("magazine"):                                       # it hangs on the gun's own magazine, so hands can take it out
		var b: int = gun.shape.parts.magazine
		var from := gun.shape.skeleton.get_bone_pose_position(b) - gun.shape.skeleton.get_bone_rest(b).origin
		mag.position = KvGunShape.TURN * from


func beats(per_minute: float) -> void:
	_rate = per_minute / 60.0


func left(share: float) -> void:
	_down.w = share


func gun_moved(_open: float, wait: float, _kick: float) -> void:
	if wait > _wait + 0.25:                                                   # it jumps up with every shot
		fired()
	_wait = wait


func rises(k: float) -> void:
	_life.z = clampf(k, 0.0, 1.0)
	_tell()


func fired() -> void:
	_life.w = 1.0
	_tell()


func _tell() -> void:
	for m: MeshInstance3D in [body, mag]:
		m.set_instance_shader_parameter("life", _life)
		m.set_instance_shader_parameter("down", _down)
