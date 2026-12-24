class_name KvFire
extends Node3D
## The fire under the tarpaulin behind your house (chapter 44, 5:30, D-1767). It burns every night and warms whoever stands
## near. After your escape Farid sits there: he waves you over, pours, and the second glass is yours. Tea warms at once.
## Sit down and your hands go to the flames. Nobody is made to stay.

const AT := Vector2(23.9, -13.05)        ## x, z in the world
const FARID := Vector2(24.75, -12.55)
const GLASS := Vector2(23.35, -12.72)
## Storm lanterns from the wing's roof down to the fire: [x, z, m above the floor there, which floor, towards the wall].
## They glow without lighting anything: a phone lights a mesh with 8 lamps, and the house has them.
const LANTERNS := [[22.45, -5.60, 1.75, "wing", Vector3(0, 0, 1)], [16.42, -5.60, 1.72, "second", Vector3(0, 0, 1)], [16.42, -5.60, 1.80, "court", Vector3(0, 0, 1)], [22.10, -10.72, 1.80, "court", Vector3(0, 0, 1)]]
## And up again, over the roofs to the edge of the city: they stand where the next move begins. [x, z, whose roof]
const ROOFS := [[37.15, -10.98, "court"], [35.62, -2.45, "N5"], [36.05, 5.0, "S4"], [46.3, 5.9, "S5"], [57.6, 3.0, "S6"]]
const MEET := 4.6
const NEAR := 2.4
const LEFT := 16.0                       ## m: he goes back to his stall
const POURS_S := 1.7
const READY_S := 3.8
const TELLS_S := 3.2                     ## after your first sip
const TEA := 15.0                        ## warmth
const REST := 5.0                        ## this much faster you dry and warm up while sitting
const RATE := 22050

static var _bank := {}

var night: KvNight
var here := false                        ## Farid is
var met := false
var drunk := false
var sitting := false
var _told := false
var _t := 0.0
var _sat := 0.0
var _n := 0
var _light := OmniLight3D.new()
var _embers: StandardMaterial3D
var _steam := KvSteam.new()
var _glass: MeshInstance3D
var _crackle := AudioStreamPlayer3D.new()
var _voice := AudioStreamPlayer3D.new()


## Where fires burn that belong to the place. The server warms by the same.
static func fires() -> Array:
	return [Vector3(AT.x, KvLanePlan.COURT, AT.y)]


func _ready() -> void:
	position = fires()[0]
	add_to_group("kv_fire")
	if _bank.is_empty():
		_bank = {"crackle": make_crackle(), "pour": make_pour(), "clink": make_clink()}
	_build()
	for v: AudioStreamPlayer3D in [_crackle, _voice]:
		v.bus = KvSound.WORLD
		v.unit_size = 2.6
		v.position.y = 0.3
		add_child(v)
	_crackle.stream = _bank.crackle
	_crackle.max_distance = 26.0
	_crackle.play()
	night.escape.ended.connect(func(_how: String) -> void: come())
	night.walker.screen.hand.done.connect(_chosen)


func _chosen(o: Dictionary) -> void:
	if str(o.id) == "fire/tea":
		drink()
	elif str(o.id) == "fire/sit":
		sit()
	elif str(o.id) == "sleeper":
		night.sleeper.take()


func new_night() -> void:
	stand()
	here = false
	met = false
	drunk = false
	_told = false
	_t = 0.0
	night.folk.face.erase("farid")
	_glass.visible = false


## Farid carries his kettle out of the rain. In a shared night he keeps to his timetable, the same on every phone.
func come() -> void:
	if here or night.link != null or night.minute > 20.0:
		return
	here = true
	_t = 0.0
	_hold_him()
	night.folk.face["farid"] = atan2(AT.x - FARID.x, AT.y - FARID.y)
	night.folk.again("farid")


func options() -> Array:
	if sitting:
		return [_tea()] if _pours() else []
	if _far() > NEAR:
		return []
	return [_tea()] if _pours() else [{"id": "fire/sit", "at": global_position + Vector3(0, 0.5, 0), "verb": "sit", "reach": NEAR + 0.6}]


func _tea() -> Dictionary:
	return {"id": "fire/tea", "at": _glass.global_position + Vector3(0, 0.1, 0), "verb": "drink", "reach": NEAR + 0.8, "hold": 0.5}


func _pours() -> bool:
	return here and met and not drunk and _t > READY_S and not _hurt()


## You named him, and it wasn't him: no anger, and no tea tonight.
func _hurt() -> bool:
	return night.folk.people.farid.memory.any(func(m: Dictionary) -> bool: return m.deed == "accused_wrongly" and m.who == KvCaseNight.ME)


func drink() -> void:
	if not _pours():
		return
	drunk = true
	_t = 0.0
	_glass.visible = false
	night.walker.needs.warm_up(TEA)
	Haptics.buzz(30, 0.4)
	_play("clink", 0.0)
	night.folk.people.farid.remember("talked", KvCaseNight.ME, night.minute)


func sit() -> void:
	if sitting or _far() > NEAR + 0.8:
		return
	sitting = true
	_sat = 0.0
	var p := night.walker.body.global_position
	night.walker.rest = true
	night.walker.needs_speed = REST if night.link == null else 1.0
	night.walker.facing = atan2(global_position.x - p.x, global_position.z - p.z)


func stand() -> void:
	if not sitting:
		return
	sitting = false
	night.walker.rest = false
	night.walker.needs_speed = 1.0


func _far() -> float:
	return night.walker.body.global_position.distance_to(global_position)


## Whistles: he looks up at the roof, one finger on his lips. That's all he says.
func warn() -> void:
	stand()
	var b: KvBody = night.folk.bodies.get("farid")
	if not here or b == null:
		return
	b.gesture("hush")
	night.folk.look["farid"] = Vector3(36.5, float(night.lane.plan.data.heights.N5) + 1.0, -10.0)
	get_tree().create_timer(9.0, false).timeout.connect(func() -> void: night.folk.look.erase("farid"))
	night.case.say.line("Farid", tr("Not here."), true, ["hush", "up"])


func _hold_him() -> void:
	var r: KvResident = night.folk.people.farid
	var to := Vector2(FARID.x, -FARID.y)
	r._away = {"from": night.minute, "until": night.minute + 60.0, "to": to, "doing": "tea", "start": to}


func _process(dt: float) -> void:
	var far := _far()
	_burn(far)
	if sitting:
		_sat += dt
		if _sat > 0.6 and night.walker.screen.move.length() > 0.3 or night.moment.on:
			stand()
	if not here:
		return
	if met:
		_t += dt
	var r: KvResident = night.folk.people.farid
	if night.minute < float(r._away.get("until", 0.0)) and r._away.get("doing", "") == "tea" or night.moment.on:
		pass
	elif night.minute > float(r._away.get("until", 0.0)):
		_hold_him()                              # he was only talking
	var b: KvBody = night.folk.bodies.get("farid")
	if b:
		b.sit = 1.0
	if not met:
		if far < MEET:
			_meet(b)
		return
	if not drunk:
		if _n == 1 and _t > POURS_S:
			_n = 2
			_play("pour", 0.0)
			_steam.emitting = true
		elif _n == 2 and _t > READY_S:
			_n = 3
			_glass.visible = true
			_play("clink", -4.0)
			night.case.say.line("Farid", tr("The first cup's mine. The second's yours."), true, ["drink"])
	elif not _told and _t > TELLS_S and far < MEET:
		_told = true
		night.case.say.line("Farid", tr("That week I couldn't even hold a cup."), true, ["bandage", "no", "drink"])
	if far > LEFT and not night.moment.on:
		_go_home()


func _meet(b: KvBody) -> void:
	met = true
	_t = 0.0
	_n = 1
	if b:
		b.gesture("come")
	night.case.say.line("Farid", tr("Sit."), true, ["sit"])


func _go_home() -> void:
	here = false
	_steam.emitting = false
	_glass.visible = false
	night.folk.face.erase("farid")
	night.folk.people.farid._away = {}
	night.folk.again("farid")


func _burn(far: float) -> void:
	var s := Time.get_ticks_msec() * 0.001
	var k := 1.0 + 0.10 * sin(s * 11.3) * sin(s * 3.1) + 0.07 * sin(s * 23.7)
	if _of_court():
		return
	_light.visible = far < 34.0 and not night.doorway.in_room()      # a phone lights a mesh with 8 lamps; your room needs them
	_light.light_energy = 3.0 * k
	_light.position = Vector3(0.03 * sin(s * 7.1), 0.62 + 0.03 * sin(s * 9.7), 0.03 * sin(s * 5.3))
	_embers.emission_energy_multiplier = 1.5 + 0.5 * sin(s * 2.1) * sin(s * 0.9)


func _play(what: String, db: float) -> void:
	_voice.stream = _bank[what]
	_voice.volume_db = db
	_voice.play()


# ---------------------------------------------------------------- how it's built

## KvCourt draws hearth, wood, embers, flames and kettle, and lamp 21 of KvLamps shines (K-20). Without them this fire has its own.
func _of_court() -> bool:
	return night.lane.court != null


func _build() -> void:
	if _of_court():
		_light.free()
	else:
		_own_look()
	add_child(_sparks())
	_lanterns()
	_glass = KvThings.make("glass")
	_glass.position = Vector3(GLASS.x - AT.x, 0.02, GLASS.y - AT.y)
	_glass.visible = false
	add_child(_glass)
	_steam.position = KvCourt.SPOUT if _of_court() else Vector3(0.62, 0.52, -0.12)
	_steam.modulate_much(2.5)
	add_child(_steam)


func _own_look() -> void:
	_light.light_color = Color(1.0, 0.56, 0.22)
	_light.omni_range = 7.5
	_light.shadow_enabled = false
	_light.add_to_group("kv_scene_light")
	add_child(_light)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 9:                                # old bricks, laid in a ring by hand
		var a := TAU * i / 9.0 + rng.randf_range(-0.05, 0.05)
		var b := _box(Vector3(0.215, 0.075, 0.105), "brick", Color(0.62, 0.55, 0.52))
		b.position = Vector3(sin(a) * 0.36, 0.036, cos(a) * 0.36)
		b.rotation = Vector3(rng.randf_range(-0.05, 0.05), a + rng.randf_range(-0.12, 0.12), rng.randf_range(-0.04, 0.04))
	for i in 5:                                # broken crate wood, leaning on each other
		var a := TAU * i / 5.0 + 0.3
		var w := _box(Vector3(0.045, 0.46, 0.028), "boards", Color(0.22, 0.17, 0.14))
		w.position = Vector3(sin(a) * 0.12, 0.17, cos(a) * 0.12)
		w.basis = Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.75)
	_embers = StandardMaterial3D.new()
	_embers.albedo_color = Color(0.05, 0.04, 0.04)
	_embers.emission_enabled = true
	_embers.emission = Color(1.0, 0.26, 0.05)
	var n := FastNoiseLite.new()
	n.frequency = 0.035
	n.seed = 3
	var glow := NoiseTexture2D.new()
	glow.width = 64
	glow.height = 64
	glow.noise = n
	glow.color_ramp = Gradient.new()
	glow.color_ramp.set_color(0, Color.BLACK)
	glow.color_ramp.set_color(1, Color.WHITE)
	glow.color_ramp.add_point(0.45, Color.BLACK)
	_embers.emission_texture = glow
	_embers.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	for i in 16:
		var c := MeshInstance3D.new()
		var q := SphereMesh.new()
		q.radius = rng.randf_range(0.025, 0.05)
		q.height = q.radius * 1.4
		q.radial_segments = 7
		q.rings = 4
		c.mesh = q
		c.material_override = _embers
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.25
		c.position = Vector3(sin(a) * r, 0.02, cos(a) * r)
		c.rotation = Vector3(rng.randf() * 3.0, rng.randf() * 3.0, 0)
		add_child(c)
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/play/kv_fire.gdshader")
	var f := FastNoiseLite.new()
	f.frequency = 0.03
	var noise := NoiseTexture2D.new()
	noise.width = 128
	noise.height = 128
	noise.seamless = true
	noise.noise = f
	m.set_shader_parameter("noise", noise)
	var card := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.62, 0.78)
	quad.center_offset = Vector3(0, 0.39, 0)
	card.mesh = quad
	card.material_override = m
	card.position.y = 0.03
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.extra_cull_margin = 0.5
	add_child(card)
	for q: Array in [["crate", Vector3(0.62, 0, -0.12), 0.4], ["kettle", Vector3(0.62, 0.27, -0.12), 2.3], ["cup_stand", Vector3(1.25, 0, 0.05), 0.2]]:
		var t := KvThings.make(q[0])
		t.position = q[1]
		t.rotation.y = q[2]
		add_child(t)


static func lantern_places(plan: KvLanePlan) -> Array:
	var h: Dictionary = plan.plot("N3")
	var of := {"wing": float(plan.data.heights.wing), "second": float(h.floor) + 2.0 * float(plan.data.storey), "court": KvLanePlan.COURT}
	return LANTERNS.map(func(l: Array) -> Vector3: return Vector3(l[0], of[l[3]] + l[2], l[1]))


static func roof_places(plan: KvLanePlan) -> Array:
	return ROOFS.map(func(l: Array) -> Vector3: return Vector3(l[0], KvLanePlan.COURT if l[2] == "court" else plan.roof_at(l[2], l[0], l[1]), l[1]))


## A glow that lights nothing.
static func halo(size: float) -> QuadMesh:
	var g := GradientTexture2D.new()
	g.width = 64
	g.height = 64
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1.0, 0.72, 0.36))
	g.gradient.set_color(1, Color.BLACK)
	g.gradient.add_point(0.12, Color(0.55, 0.30, 0.11))
	g.gradient.add_point(0.45, Color(0.10, 0.05, 0.02))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = g
	m.disable_fog = true
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = m
	return q


func _lanterns() -> void:
	var places := lantern_places(night.lane.plan)
	var q := halo(1.5)
	places.append_array(roof_places(night.lane.plan))
	for i in places.size():
		var to: Vector3 = LANTERNS[i][4] if i < LANTERNS.size() else Vector3.ZERO
		var l := KvThings.make("lantern")
		l.rotation.y = 0.7 * i
		l.top_level = true
		add_child(l)
		l.global_position = places[i]
		var shine := MeshInstance3D.new()
		shine.mesh = q
		shine.position.y = 0.15
		shine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.add_child(shine)
		if to != Vector3.ZERO:                     # an iron arm out of the wall
			var arm := _box(Vector3(0.02, 0.02, 0.26), "tin", Color(0.3, 0.3, 0.3))
			arm.top_level = true
			arm.global_position = places[i] + Vector3(0, 0.345, 0) + to * 0.10


func _box(size: Vector3, surface: String, tint: Color) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	i.mesh = b
	i.material_override = night.lane.dress.material([surface, tint])
	add_child(i)
	return i


func _sparks() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 1.7
	p.position.y = 0.3
	p.direction = Vector3.UP
	p.spread = 22.0
	p.gravity = Vector3(0.12, 0.5, 0.0)
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.1
	p.scale_amount_min = 0.4
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.72, 0.30))
	g.set_color(1, Color(0.8, 0.10, 0.0, 0.0))
	p.color_ramp = g
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var q := QuadMesh.new()
	q.size = Vector2(0.009, 0.009)
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


# ---------------------------------------------------------------- the sounds, made here

## Five seconds that begin again: a low breath, and wood that snaps now and then.
static func make_crackle() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var n := RATE * 5
	var v := PackedFloat32Array()
	v.resize(n)
	var low := 0.0
	for i in n:
		low += (rng.randf_range(-1, 1) - low) * 0.05
		v[i] = low * 0.55 * (1.0 + 0.4 * sin(TAU * 2.0 * i / n) * sin(TAU * 7.0 * i / n))
	for k in 60:
		var at := rng.randi_range(0, n - 1)
		var loud := pow(rng.randf(), 3.0) * 0.8 + 0.06
		var dies := rng.randf_range(150.0, 700.0)
		for j in int(RATE * 0.03):
			v[(at + j) % n] += rng.randf_range(-1, 1) * loud * exp(-float(j) / RATE * dies)
	for i in 600:                                # the end runs into the beginning
		v[n - 600 + i] = lerpf(v[n - 600 + i], v[0], i / 600.0)
	var w := _wav(v)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w


## Tea from high up: the glass fills, so its note climbs.
static func make_pour() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var v := PackedFloat32Array()
	v.resize(int(RATE * 1.9))
	var a := 0.0
	var b := 0.0
	for i in v.size():
		var t := float(i) / v.size()
		var f := TAU * lerpf(620.0, 1750.0, t * t) / RATE
		var s := rng.randf_range(-1, 1) * (0.5 + 0.5 * rng.randf()) + 2.0 * 0.985 * cos(f) * a - 0.985 * 0.985 * b
		b = a
		a = s
		v[i] = s * 0.035 * smoothstep(0.0, 0.05, t) * smoothstep(1.0, 0.93, t)
	return _wav(v)


static func make_clink() -> AudioStreamWAV:
	var v := PackedFloat32Array()
	v.resize(int(RATE * 0.5))
	for i in v.size():
		var t := float(i) / RATE
		for q: Array in [[2480.0, 17.0, 0.30], [4110.0, 24.0, 0.18], [6370.0, 34.0, 0.10]]:
			v[i] += q[2] * sin(TAU * q[0] * t) * exp(-t * q[1])
	return _wav(v)


static func _wav(v: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(v.size() * 2)
	for i in v.size():
		data.encode_s16(i * 2, int(clampf(v[i], -1.0, 1.0) * 31000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
