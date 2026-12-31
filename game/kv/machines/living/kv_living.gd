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
	"cloudburst": {"gun": "kestrel", "core": "kestrel_core",
		"air": {"from": Vector3(0, 0.135, 0.030), "to": Vector3(0, 0.40, 0.022), "wide": 0.037, "mouth": Vector3(0, 0.498, 0.036)}, "designs": [
		{"metal_c": "dfe6ee", "metal_low": "101c26", "enamel_c": "0c9dbb", "enamel_low": "02164a", "storm_c": "4fb3c4", "storm_low": "04161f", "light_c": "b9f4ff"},      # Monsoon
		{"metal_c": "ffc561", "metal_low": "3a1208", "enamel_c": "d3172a", "enamel_low": "3d0418", "storm_c": "e0522c", "storm_low": "1f0409", "light_c": "ffd98a"},      # Red Sky
		{"metal_c": "f3f2fa", "metal_low": "241c4a", "enamel_c": "e9e6ff", "enamel_low": "5a3cc0", "storm_c": "9a7cf0", "storm_low": "120a34", "light_c": "e6d9ff"},      # Moonwater
	]},
	"tin_tiger": {"gun": "breaker", "core": "breaker_core", "who": 1, "air": {"pop": Vector3(0, 0.475, 0.036)}, "designs": [
		{"metal_c": "dfe2e8", "metal_low": "14151a", "enamel_c": "ff7a08", "enamel_low": "140b06", "storm_c": "07973f", "pale_c": "f6dfa6", "paint_c": "d90a22", "light_c": "ffcf6a"},      # as it came out of the box
		{"metal_c": "e6e9f2", "metal_low": "10141f", "enamel_c": "e8ecf2", "enamel_low": "0a1c5a", "storm_c": "e0207a", "pale_c": "ffffff", "paint_c": "0a9fd0", "light_c": "9fe4ff"},      # snow
		{"metal_c": "ffc861", "metal_low": "2a1406", "enamel_c": "3a1478", "enamel_low": "f0b428", "storm_c": "0a9a90", "pale_c": "ffd9e8", "paint_c": "e8246a", "light_c": "ffb060"},      # night
	]},
	"kite_cutter": {"gun": "vesper", "core": "vesper_9", "who": 2, "air": {"paper": Vector3(0, 0.172, 0.033)}, "designs": [
		{"metal_c": "ffcf5a", "metal_low": "2a0d1c", "enamel_c": "ff1f86", "enamel_low": "22040f", "storm_c": "a6e80c", "paint_c": "00b8c4", "pale_c": "e6c88c", "light_c": "ffd9a0"},      # the day of the kites
		{"metal_c": "e4ebf6", "metal_low": "0b1026", "enamel_c": "3a2ad0", "enamel_low": "06041c", "storm_c": "ff8a12", "paint_c": "ff3f5e", "pale_c": "c9b08a", "light_c": "ffc890"},      # dusk
		{"metal_c": "ffcf5a", "metal_low": "2c0a08", "enamel_c": "fff0d8", "enamel_low": "2a0806", "storm_c": "ee1c24", "paint_c": "ff9a0a", "pale_c": "8a5a34", "light_c": "ffe2b0"},      # white, red and marigold
	]},
	"three_seventeen": {"gun": "revolver", "core": "old_six_core", "who": 3, "air": {"dial": Vector3(0, 0.200, 0.044)}, "designs": [
		{"metal_c": "ffc766", "metal_low": "2a1206", "enamel_c": "1440e0", "enamel_low": "030a3a", "storm_c": "ffb347", "paint_c": "e0082c", "pale_c": "f4ead2", "light_c": "ffdf9e"},      # one shape, one dress (D-1931)
	]},
	"last_tram": {"gun": "shotgun", "core": "two_doors_core", "who": 4, "air": {"wire": Vector3(0, 0.470, 0.040)}, "designs": [
		{"metal_c": "f2b552", "metal_low": "15141a", "enamel_c": "c40c16", "enamel_low": "1c0204", "storm_c": "9cc4ff", "paint_c": "5a0a10", "pale_c": "f4e6c0", "light_c": "ffce84"},
	]},
	"eelheart": {"gun": "shikra", "core": "shikra_core", "who": 5, "air": {"wire": Vector3(0, 0.600, 0.034)}, "designs": [
		{"metal_c": "dfe4ee", "metal_low": "0c0e14", "enamel_c": "1c2230", "enamel_low": "05060a", "storm_c": "1f7dff", "paint_c": "ff9a2a", "pale_c": "e9ecd2", "light_c": "a9ecff"},
	]},
	"atlas_moth": {"gun": "longshot", "core": "longshot_core", "who": 6, "air": {"wire": Vector3(0, 0.690, 0.036)}, "designs": [
		{"metal_c": "b9793c", "metal_low": "2c1a10", "enamel_c": "a8481c", "enamel_low": "2a0f0a", "storm_c": "c9808a", "paint_c": "ff9c2a", "pale_c": "efe0c0", "light_c": "ffd98a"},
	]},
	"stepwell": {"gun": "rifle", "core": "ridge_core", "who": 7, "air": {"wire": Vector3(0, 0.640, 0.036)}, "designs": [
		{"metal_c": "d2a452", "metal_low": "3a2612", "enamel_c": "74987c", "enamel_low": "15231d", "storm_c": "12a3a0", "paint_c": "ff8a2c", "pale_c": "cfd8b8", "light_c": "b6fff0"},
	]},
}
const SWINGS := {"three_seventeen": ["cylinder", "crane"], "last_tram": ["barrels", "barrels"]}      ## what its loose part hangs on, and what opens for loading
const TICK := 0.2                                        ## s, 3:17: a watch goes five times a second
const ROUND := TAU * 6.0                                 ## rad after which all its wheels and hands stand as they stood

static var mine: KvLiving                                ## the one in your own hand, see is_mine()
static var stands := false                                ## 3:17, time stands still: only what has a Soul goes on
static var _made := {}

var kind := ""
var powers := []
var gun: KvGunShape
var body := MeshInstance3D.new()
var mag := MeshInstance3D.new()
var air := MeshInstance3D.new()
var level := ""
var _asked := ""
var _waits := false                                      ## its near picture is being unfolded
var _since := 0.0
var _rate := 1.15
var _wait := 0.0
var _air := 0.0                                          ## s: its cloud and bolt move, also without Breath
var _strike := 0.0
var _grown := 0.0
var _out := 0.0                                          ## how far the magazine is out of the gun
var _going := false
var _full := 1.0
var _voice: AudioStreamPlayer3D
var _life := Vector4()
var _wind := 0.0                                         ## rad its key still has to be wound
var _runs := Vector2()                                   ## Tin Tiger: the pump, the key. Kite Cutter: the slide, aiming and running
var _down := Vector4(0, 0, -1, 1)
var _fast := 0.0                                         ## Kite Cutter: how fast it is carried, 0 … 1
var _was := Vector3.INF
var _aims := 0.0
var _key := 0.0                                          ## rad, Tin Tiger: how far its key has turned. 3:17: how far its great wheel has
var _to_key := 0.0                                       ## 3:17: where the wheel is going to stand
var _tick := 0.0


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
	if KINDS[kind_].has("air"):
		l.air.mesh = breath(KINDS[kind_].air)
		l.air.material_override = air_material(kind_, design)
	l.air.visible = false
	l.air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(l.air)
	gun_.add_child(l)
	gun_.shape.told = KvMachine.table()[KINDS[kind_].core]
	gun_.shape.wears = works(design, kind_)
	gun_.shape.set_level(gun_.shape.level_now)
	gun_.shape.look.set_instance_shader_parameter("reach", Vector3(1.0, -1.0, 1.0))      # all of it, the sights too
	if gun_.shape.parts.has("magazine"):
		gun_.shape.show_part("magazine", false)
	gun_.living = l
	gun_.weather()
	if (l.has("voice") or l.has("hands")) and KvLivingVoice.SAYS.has(kind_):
		KvLivingVoice.warm(kind_)
	l.set_level(gun_.shape.level_now)
	return l


## The middle look where the near one isn't made yet.
static func there(kind_: String, level_: String) -> String:
	return "middle" if level_ == "near" and not ResourceLoader.exists(DIR + kind_ + "_near.res") else level_


## One for all who wear it. Each distance has its own picture.
static func material(kind_: String, design: int, at_: String) -> ShaderMaterial:
	design = mini(design, KINDS[kind_].designs.size() - 1)
	var at := there(kind_, at_)
	var key := "%s %d %s" % [kind_, design, at]
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(DIR + "kv_living.gdshader")
		m.set_shader_parameter("shape_tex", picture("%s_%s" % [kind_, at]))
		m.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
		m.set_shader_parameter("steps", {"near": 8, "middle": 4, "far": 2}[at])
		var d: Dictionary = KINDS[kind_].designs[design]
		m.set_shader_parameter("who", int(KINDS[kind_].get("who", 0)))
		for c: String in d:
			m.set_shader_parameter(c, Color(str(d[c])))
		m.set_meta("design", design)
		KvFog.join(m)
		_made[key] = m
	return _made[key]


static var _pictures := {}


## The maker's four pictures (slope right, slope up, hollow, light), unfolded from the one grey file the app carries.
static func picture(name_: String) -> Texture2DArray:
	if not _pictures.has(name_):
		var t := Texture2DArray.new()
		t.create_from_images(_greys(name_))
		_pictures[name_] = t
	return _pictures[name_]


static func _greys(name_: String) -> Array[Image]:
	var all := Image.new()
	all.load_webp_from_buffer(FileAccess.get_file_as_bytes((name_ if name_.begins_with("res://") else DIR + name_) + "_shape.webp"))
	all.convert(Image.FORMAT_L8)
	var wide := all.get_width() / 2
	var four: Array[Image] = []
	for c in 4:
		var one := all.get_region(Rect2i(Vector2i(c % 2, c / 2) * wide, Vector2i(wide, wide)))
		one.generate_mipmaps()
		four.append(one)
	return four


static func air_material(kind_: String, design: int) -> ShaderMaterial:
	var key := "%s %d air" % [kind_, design]
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(DIR + "kv_living_air.gdshader")
		m.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
		m.set_shader_parameter("who", int(KINDS[kind_].get("who", 0)))
		for c: String in ["storm_c", "light_c", "enamel_c", "paint_c"]:
			if KINDS[kind_].designs[design].has(c):
				m.set_shader_parameter(c, Color(str(KINDS[kind_].designs[design][c])))
		_made[key] = m
	return _made[key]


## Cards: twelve puffs along the guard's sides, never over the line of sight, and four bolts out of the mouth.
static func breath(d: Dictionary) -> ArrayMesh:
	if d.has("paper"):                                                        # Kite Cutter: a paper windmill
		return cards([[d.paper, Vector3.UP, 0.34, 3.0]], AABB(Vector3(-0.3, -0.1, -0.3), Vector3(0.6, 0.6, 0.6)))
	if d.has("wire"):                                                         # Last Tram: sparks of the wire over the street
		return cards([[d.wire, Vector3.UP, 0.42, 3.0]], AABB(Vector3(-0.4, 0.0, -0.4), Vector3(0.8, 0.9, 0.8)))
	if d.has("dial"):                                                         # 3:17: a clock's hands
		return cards([[d.dial, Vector3.UP, 0.30, 3.0]], AABB(Vector3(-0.3, -0.1, -0.3), Vector3(0.6, 0.6, 0.6)))
	if d.has("pop"):                                                          # Tin Tiger: one star before its jaws
		return cards([[d.pop, Vector3.UP, 0.46, 3.0]], AABB(Vector3(-0.35, 0.1, -0.35), Vector3(0.7, 0.7, 0.7)))
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var all := []
	for i in 16:
		var bolt := i >= 12
		var side := -1.0 if i % 2 else 1.0
		var at: Vector3 = d.mouth if bolt else (d.from as Vector3).lerp(d.to, (i + 0.5) / 12.0) + Vector3(side * d.wide, 0, -0.004 * (i % 3))
		var way := Vector3(dice.randf_range(-0.5, 0.5), 1.0, dice.randf_range(-0.5, 0.25)).normalized() if bolt and i > 12 else Vector3(0, 1, 0) if bolt else Vector3(side, 0.0, 0.15).normalized()
		all.append([at, way, (0.34 if i == 12 else dice.randf_range(0.12, 0.20)) if bolt else dice.randf_range(0.050, 0.080), 1.0 if bolt else 0.0])
	return cards(all, AABB(Vector3(-0.2, -0.1, -0.2), Vector3(0.4, 1.0, 0.4)))


## all: [root, which way, how large, 0 a puff, 1 a bolt, 2 a long thin one, 3 a star]
static func cards(all: Array, box: AABB) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var size := PackedFloat32Array()
	var ix := PackedInt32Array()
	for i in all.size():
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			p.append(all[i][0])
			n.append(all[i][1])
			uv.append(c)
			uv2.append(Vector2(all[i][3], float(i) / all.size()))
			size.append(all[i][2])
		ix.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_CUSTOM0] = size
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.custom_aabb = box
	return m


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


## Which look for whom (the Lead, K-51): the near one only for the gun in your own hand and never on Low; other people's guns are the far one.
## Until somebody says which gun is yours, all of them are as fine as they are near.
static func look_for(to: String, is_mine: bool, tier: int) -> String:
	if not is_instance_valid(mine):
		return to
	if not is_mine:
		return "far"
	return "middle" if to == "near" and tier == Graphics.Tier.LOW else to


func set_level(to: String) -> void:
	_asked = to
	to = there(kind, look_for(to, mine == self, Graphics.tier))
	_waits = false
	if to == "near" and is_inside_tree() and not KvSurfaces.unpack and not unfolds("%s_near" % kind):
		_waits = true                                                         # the middle one until the near one is unfolded, so nothing stops
		to = "middle"
	if to == level:
		return
	level = to
	if to == "near":
		_one_near(kind)
	var all: ArrayMesh = load(DIR + "%s_%s.res" % [kind, to])
	body.mesh = part(all, 0)
	mag.mesh = part(all, 1) if all.get_surface_count() > 1 else null
	var m := material(kind, int(body.material_override.get_meta("design")), to)
	body.material_override = m
	mag.material_override = m
	gun.shape.visible = to != "far"


## The gun in your own hand. null: the night is over, and what the near look took is given back.
static func is_mine(l: KvLiving) -> void:
	mine = l
	if l:
		l.set_level(l._asked)
	else:
		_one_near("")


static var _work := {}                                    ## name: [task, the images]


## True when its picture is there (a gun's name and distance, or the beginning of a path: clothes, KvSet). Else a helper unfolds it (about 50 ms), and somebody asks again.
static func unfolds(name_: String) -> bool:
	if _pictures.has(name_):
		return true
	if not _work.has(name_):
		var out: Array[Image] = []
		_work[name_] = [WorkerThreadPool.add_task(func() -> void: out.assign(_greys(name_)), true), out]
		return false
	if not WorkerThreadPool.is_task_completed(_work[name_][0]):
		return false
	WorkerThreadPool.wait_for_task_completion(_work[name_][0])
	var t := Texture2DArray.new()
	t.create_from_images(_work[name_][1])
	_pictures[name_] = t
	_work.erase(name_)
	return true


## Never more than one near look in the memory (5.6 MB each).
static func _one_near(kind_: String) -> void:
	for d: Dictionary in [_pictures, _made, _parts]:
		for key: String in d.keys():
			if "near" in key and not key.begins_with("res://") and not (kind_ != "" and kind_ in key):
				d.erase(key)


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
	_air = seconds
	_life = Vector4(seconds, heart, open, fire)
	_down.w = full
	_tell()


func weather(snow: float) -> void:
	for m: MeshInstance3D in [body, mag]:
		m.set_instance_shader_parameter("snow", snow)


func design() -> int:
	return int(body.material_override.get_meta("design"))


func has(power: String) -> bool:
	return power in powers


func lives(dt: float, heart: float, tilt: Vector3) -> void:
	_air = fmod(_air + dt, 600.0)
	_life.w = maxf(_life.w - dt / FIRE, 0.0)
	_strike = maxf(_strike - dt / 0.30, 0.0)
	var winds := minf(_wind, dt * TAU)
	_wind -= winds
	if kind == "three_seventeen":
		_clock(dt)
	elif kind == "last_tram":
		_key = fposmod(_key + dt * ((0.5 if has("breath") else 0.0) + 5.0 * _aims) + 6.0 * _life.w * dt, TAU)      # its wheels want to go
		_runs = Vector2(_key, floorf(_aims * 100.0) + 0.9 * smoothstep(0.0, 0.30, _swung()) * (1.0 if has("hands") else 0.0))
	elif kind in ["eelheart", "atlas_moth", "stepwell"]:
		_runs.y = floorf(_aims * 100.0)
	elif kind == "kite_cutter":
		_runs.y = floorf(_aims * 100.0) + 0.9 * _fast * (1.0 if has("breath") else 0.0)
	else:
		_key = fposmod(_key - winds + (dt * 0.7 if has("breath") and _wind <= 0.0 else 0.0), TAU)      # it runs down slowly, hands wind it up again
		_runs.y = _key + 10.0 * floorf(_aims * 100.0)
	if has("breath"):
		_life.x = fmod(_life.x + dt, 600.0)
		_life.y = heart
		var to := Vector3(_down.x, _down.y, _down.z).lerp(tilt.normalized(), 1.0 - exp(-dt * 5.0)).normalized()      # water needs a moment
		_down = Vector4(to.x, to.y, to.z, _down.w)
	_tell()


## By itself it lives with a calm heart. Whoever knows the real one calls beats() with it.
func _process(dt: float) -> void:
	if _waits and unfolds("%s_near" % kind):
		set_level(_asked)
	if stands and not has("soul"):
		return
	_since += dt * _rate
	var beat := fposmod(_since, 1.0)
	var heart := exp(-beat * 9.0) + 0.6 * exp(-absf(beat - 0.28) * 14.0)      # lub-dub
	lives(dt, clampf(heart, 0.0, 1.0), global_basis.inverse() * Vector3.DOWN)
	if kind == "kite_cutter":                                                 # its paper feels the wind of your running
		var go := 0.0 if _was == Vector3.INF else clampf(_was.distance_to(global_position) / maxf(dt, 0.001) / 5.0, 0.0, 1.0)
		_was = global_position
		_fast = lerpf(_fast, go, 1.0 - exp(-dt * 6.0))
		_runs.x = _slide()
	if SWINGS.has(kind):                                                      # its drum, its barrels are the gun's own
		var sk := gun.shape.skeleton
		var b: int = gun.shape.parts[SWINGS[kind][0]]
		var x := Transform3D(KvGunShape.TURN, Vector3.ZERO)
		mag.transform = x * sk.get_bone_global_pose(b) * sk.get_bone_global_rest(b).affine_inverse() * x.affine_inverse()
		loads(_swung())
	if gun.shape.parts.has("magazine"):                                       # it hangs on the gun's own magazine, so hands can take it out
		var b: int = gun.shape.parts.magazine
		var from := gun.shape.skeleton.get_bone_pose_position(b) - gun.shape.skeleton.get_bone_rest(b).origin
		mag.position = KvGunShape.TURN * from
		loads(clampf(from.length() / float(gun.shape.told.parts[b].hi), 0.0, 1.0))


## 3:17. It ticks five times a second and runs backwards; aiming makes the hands run, a shot throws them on, loading winds it up again.
## After the sixth shot all of it stands still.
func _clock(dt: float) -> void:
	if has("breath") and _full > 0.0:
		_tick += dt
		while _tick >= TICK:
			_tick -= TICK
			_to_key += TAU / 150.0
		_to_key += dt * 2.4 * _aims
	_key = lerpf(_key, _to_key, 1.0 - exp(-dt * 32.0))
	if _key > ROUND and _to_key > ROUND:
		_key -= ROUND
		_to_key -= ROUND
	elif _key < 0.0 and _to_key < 0.0:
		_key += ROUND
		_to_key += ROUND
	_runs = Vector2(_key, floorf(_aims * 100.0) + 0.9 * smoothstep(0.0, 0.25, _swung()))


## How far the drum is out of the revolver, how far the barrels have fallen open, 0 … 1.
func _swung() -> float:
	var sk := gun.shape.skeleton
	var b: int = gun.shape.parts[SWINGS[kind][1]]
	return clampf(rad_to_deg(sk.get_bone_pose_rotation(b).angle_to(sk.get_bone_rest(b).basis.get_rotation_quaternion())) / float(gun.shape.told.parts[b].hi), 0.0, 1.0)


## How far the gun's own slide is back, 0 … 1: string and paper on it go with it.
func _slide() -> float:
	var b: int = gun.shape.parts.slide
	return clampf(gun.shape.skeleton.get_bone_pose_position(b).distance_to(gun.shape.skeleton.get_bone_rest(b).origin) / float(gun.shape.told.parts[b].hi), 0.0, 1.0)


## Loading, 0 in the gun … 1 out: its water runs out while it leaves, the new one comes dark, a bolt inside fills it as it clicks home.
func loads(out_: float) -> void:
	if not has("hands"):
		return
	if out_ > 0.05 and _out <= 0.05:
		_going = true
		_say("out")
	if _going and out_ < _out - 0.001:
		_going = false
	if out_ <= 0.05 and _out > 0.05:
		_strike = 1.0
		_going = false
		_say("in")
	_out = out_
	_down.w = _full * (1.0 - smoothstep(0.05, 0.75, out_)) if _going else _full * smoothstep(0.35, 0.0, out_)
	_tell()


func beats(per_minute: float) -> void:
	_rate = per_minute / 60.0


func left(share: float) -> void:
	if kind == "tin_tiger" and share > _full + 0.01 and has("hands"):         # a shell went in: one more turn of the key
		_wind += PI
		_say("in")
	if kind == "three_seventeen":
		if share > _full + 0.01 and has("hands"):                             # wound up: the hands run forward to where they were
			_to_key -= TAU * (share - _full)
		elif share < _full and has("voice"):
			_to_key += TAU / 12.0
	_full = share
	_down.w = share


func gun_moved(_open: float, wait: float, _kick: float) -> void:
	if wait > _wait + 0.25:                                                   # it jumps up with every shot
		fired()
	_wait = wait
	if kind == "tin_tiger":
		var was := _runs.x
		_runs.x = KvGuns.bolt(wait)                                           # its drum goes with the gun's own pump
		if was < 0.8 and _runs.x >= 0.8 and has("breath"):                    # the jaws snap
			_say("out")


func rises(k: float) -> void:
	_life.z = clampf(k, 0.0, 1.0) if has("rising") else 0.0
	if kind == "kite_cutter" and has("breath"):                               # its string is pulled tight, and is heard
		if k > 0.5 and _aims <= 0.5:
			_say("aim")
	_aims = clampf(k, 0.0, 1.0)
	_tell()


## Takedowns of this night: each lights one more part of it, up to five. 0 in the morning.
func grown(takedowns: int) -> void:
	_grown = clampf(takedowns / 5.0, 0.0, 1.0) if has("rising") else 0.0
	_tell()


func fired() -> void:
	if not has("voice"):
		return
	_life.w = 1.0
	_say("fire")
	_tell()


func _say(what: String) -> void:
	if not KvLivingVoice.SAYS.has(kind) or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if _voice == null:
		_voice = AudioStreamPlayer3D.new()
		_voice.bus = KvSound.GUNS
		_voice.max_polyphony = 3
		add_child(_voice)
	_voice.unit_size = 14.0 if what == "fire" else 1.6
	_voice.max_distance = KvGuns.HEARD if what == "fire" else 12.0
	_voice.volume_db = -3.0 if what == "fire" else -8.0
	_voice.stream = KvLivingVoice.sound(kind, what)
	_voice.pitch_scale = randf_range(0.95, 1.06)
	_voice.play()


func _tell() -> void:
	for m: MeshInstance3D in [body, mag]:
		m.set_instance_shader_parameter("life", _life)
		m.set_instance_shader_parameter("down", _down)
		m.set_instance_shader_parameter("runs", _runs)
		m.set_instance_shader_parameter("wakes", Vector4(_grown, _strike, 1.0 if has("breath") else 0.0, 0.0))
	air.visible = air.mesh != null and (_life.z > 0.02 or _life.w > 0.02)
	if air.visible:
		air.set_instance_shader_parameter("life", Vector4(_air, _life.y, _life.z, _life.w))
