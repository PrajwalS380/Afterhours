class_name KvShip
extends Node3D
## Level 7, the first minute (chapter 63, K-39): a ship without a crew comes out of the fog, breaks through the quay and stays.
## Everything follows from the clock of the night (KvShipPlan), so server and phones see the same without a word between them.
## While it moves it is only a picture. Its walls, its deck, its ladders and the broken stones are there from LIES_S on.
##   ship.setup(lane, rules); ship.struck → what it does to people is the night's business

signal struck(at: Vector3)
signal quakes(hard: float, at: Vector3)  ## some times a second while it grinds along the quay
signal lies

const FAR := 220.0                       ## m from where it will lie: farther out it isn't drawn
const STONES := 56
const BURSTS := 1.6                      ## s before it lies still its side tears open
const BURNT := 41.0                      ## s of the night: its last lamp goes out
const RATE := 22050

static var _bank := {}

var lane: KvLane
var rules: KvSurvive
var there := false                       ## it lies
var hit := false
var look: KvShipLook                     ## null on a server
var _bodies := {}                        ## StaticBody3D → its layer
var _climbs := []                        ## its two ladders, sunk until it lies
var _sunk := 80.0
var _glows := ShaderMaterial.new()
var _lamps: MeshInstance3D
var _lamp := OmniLight3D.new()
var _horn := AudioStreamPlayer3D.new()
var _grind := AudioStreamPlayer3D.new()
var _crash := AudioStreamPlayer3D.new()
var _spray: Array[CPUParticles3D] = []
var _dust: CPUParticles3D
var _sparks: CPUParticles3D
var _glow: MeshInstance3D
var _puff: CPUParticles3D                 ## where its side bursts
var _stones := MultiMeshInstance3D.new()
var _horns := 0
var _shake_in := 0.0


func setup(lane_: KvLane, rules_: KvSurvive) -> void:
	lane = lane_
	rules = rules_
	for n: String in ["ship", "ship rubble"]:
		var b := lane.get_node_or_null(n) as StaticBody3D
		if b:
			_bodies[b] = b.collision_layer
			b.collision_layer = 0
	for l: Array in lane.plan.climbs:
		if l[0].z in [KvShipPlan.LADDER, KvShipPlan.WAY_DOWN.y] and l[0].x < -17.0:
			_climbs.append(l)
			l[0].y -= _sunk
			l[1].y -= _sunk
	if lane.quarter_look:
		look = lane.quarter_look.ship


func _ready() -> void:
	name = "ShipComes"
	if look == null:
		return
	if _bank.is_empty():
		_bank = {"horn": make_horn(), "grind": make_grind()}
	for v: AudioStreamPlayer3D in [_horn, _grind, _crash]:
		v.bus = KvSound.REST
		v.unit_size = 24.0
		v.max_distance = 260.0
		add_child(v)
	_horn.stream = _bank.horn
	_grind.stream = _bank.grind
	_crash.stream = KvBoatHall.sound("shut")
	_burning()
	for side in 2:
		_spray.append(_cloud(46, 1.5, Color(0.70, 0.76, 0.80, 0.30), Vector2(0.5, 1.9)))
		_spray[side].gravity = Vector3(0, -7.0, 0)
		_spray[side].initial_velocity_min = 2.0
		_spray[side].initial_velocity_max = 6.0
	look.torn = false
	_sparks = _cloud(150, 0.9, Color(1.0, 0.62, 0.20), Vector2(0.035, 0.08))
	_hot(_sparks.mesh.material)
	_sparks.scale_amount_curve = null
	_sparks.gravity = Vector3(0, -9.8, 0)
	_sparks.particle_flag_align_y = true
	var streak := BoxMesh.new()                  # lies along its way, so no billboard
	streak.size = Vector3(0.4, 5.0, 0.4)
	streak.material = _sparks.mesh.material
	_sparks.mesh = streak
	(streak.material as StandardMaterial3D).albedo_texture = null
	(streak.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	_sparks.direction = Vector3(1.0, 0.9, -0.5)
	_sparks.initial_velocity_min = 3.0
	_sparks.initial_velocity_max = 10.0
	_sparks.emission_box_extents = Vector3(0.3, 0.1, 1.6)
	_glow = MeshInstance3D.new()                 # the light of so many sparks in the fog
	_glow.mesh = QuadMesh.new()
	(_glow.mesh as QuadMesh).size = Vector2(12, 8)
	_glow.material_override = (_sparks.mesh.material as StandardMaterial3D).duplicate()
	var soft := _dust_texture()
	(_glow.material_override as StandardMaterial3D).albedo_texture = soft
	(_glow.material_override as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	_puff = _cloud(26, 2.2, Color(0.50, 0.46, 0.40, 0.55), Vector2(1.0, 2.6))
	_puff.one_shot = true
	_puff.explosiveness = 0.9
	_puff.gravity = Vector3(0.3, -0.5, 0)
	_puff.direction = Vector3(1, 0.3, 0)
	_puff.initial_velocity_min = 1.0
	_puff.initial_velocity_max = 4.0
	_puff.position = Vector3(-17.8, lane.plan.data.foot + 1.4, 161.5)
	_puff.emission_box_extents = Vector3(0.3, 1.2, 1.8)
	_dust = _cloud(80, 3.4, Color(0.62, 0.60, 0.55, 0.55), Vector2(1.4, 4.4))
	_dust.gravity = Vector3(0.5, -0.35, 0)
	_dust.initial_velocity_min = 0.8
	_dust.initial_velocity_max = 3.6
	_dust.position = Vector3(-16.5, lane.plan.data.foot + 0.6, KvShipPlan.BITE.get_center().y - 2.0)
	_dust.emission_box_extents = Vector3(1.4, 0.3, 5.5)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.MATT, 0)
	b.box(Transform3D(Basis(Vector3(1, 1, 0.4).normalized(), 0.5), Vector3.ZERO), Vector3(1.0, 0.7, 0.8), Color(0.26, 0.255, 0.24, 0.9))
	mm.mesh = b.mesh(KvThings.material())
	mm.instance_count = STONES
	_stones.multimesh = mm
	_stones.visible = false
	add_child(_stones)
	_stand(rules.t)


## Sparks add their light to what is behind them, and shine through the fog.
static func _hot(m: StandardMaterial3D) -> void:
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.albedo_color = Color(1.0, 0.56, 0.16)


## Lamps as every ship has them: white on the mast, green to the right, red to the left. They burn until it strikes.
func _burning() -> void:
	_glows.shader = preload("res://game/kv/world/hall/kv_hall_light.gdshader")
	var b := KvBuild.new()
	var d := KvShipPlan.DECK
	var m := -KvShipPlan.HALF
	KvBoatHall._card(b, Vector3(m, d + 13.0, 83.2), 100, Color(1.0, 0.88, 0.66), 1.5)
	KvBoatHall._card(b, Vector3(m, d + 9.6, 152.2 - 120.0), 100, Color(1.0, 0.88, 0.66), 1.3)
	KvBoatHall._card(b, Vector3(m + 5.4, d + 5.6, 81.0), 100, Color(0.10, 1.0, 0.42), 1.0)
	KvBoatHall._card(b, Vector3(m - 5.4, d + 5.6, 81.0), 100, Color(1.0, 0.10, 0.05), 1.0)
	KvBoatHall._card(b, Vector3(m, d + 3.6, 3.0), 100, Color(1.0, 0.84, 0.60), 1.0)
	_lamps = MeshInstance3D.new()
	_lamps.mesh = b.mesh(_glows)
	_lamps.custom_aabb = AABB(Vector3(-20, -6, -6), Vector3(28, 30, 104))
	_lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lamps)
	_lamp.light_color = Color(1.0, 0.84, 0.60)              # an ordinary lamp, as D-1831 wants it: over the raised front
	_lamp.omni_range = 17.0
	_lamp.shadow_enabled = false
	add_child(_lamp)


static func _dust_texture() -> GradientTexture2D:
	var g := GradientTexture2D.new()
	g.width = 64
	g.height = 64
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1, 1, 1, 1))
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	return g


func _cloud(n: int, life: float, c: Color, size: Vector2) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.5, 0.2, 2.5)
	p.direction = Vector3.UP
	p.spread = 48.0
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	var grows := Curve.new()
	grows.add_point(Vector2(0, 0.35))
	grows.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grows
	var fades := Gradient.new()
	fades.set_color(0, Color(1, 1, 1, 1))
	fades.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fades
	var q := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _dust_texture()
	mat.albedo_color = c * Color(0.62, 0.62, 0.62, 1.0)
	q.material = mat
	p.mesh = q
	add_child(p)
	return p


func _physics_process(dt: float) -> void:
	var t := rules.t
	if there:
		return
	if not hit and t >= KvShipPlan.STRIKES_S:
		hit = true
		if t < KvShipPlan.STRIKES_S + 1.0:
			struck.emit(_where())
	_shake_in -= dt
	var hard := KvShipPlan.grinds(t)
	if hard > 0.0 and _shake_in <= 0.0:
		_shake_in = 0.28
		quakes.emit(hard, _where())
	if t >= KvShipPlan.LIES_S:
		there = true
		for b: StaticBody3D in _bodies:
			b.collision_layer = _bodies[b]
		_ramp()
		for l: Array in _climbs:
			l[0].y += _sunk
			l[1].y += _sunk
		lies.emit()


func _where() -> Vector3:
	return Vector3(-17.0, lane.plan.data.foot, KvShipPlan.BITE.get_center().y - 2.0)


## The smooth way over the steps at its torn side, which the lane left out.
func _ramp() -> void:
	var body := StaticBody3D.new()
	body.name = "ship ramp"
	for points in KvRamps.of(lane.plan):
		if points[0].x > -19.0 and points[0].x < -16.0 and points[0].z > 158.0 and points[0].z < 165.0:
			var s := CollisionShape3D.new()
			var form := ConvexPolygonShape3D.new()
			form.points = points
			s.shape = form
			body.add_child(s)
	add_child(body)


## Lamps, sounds and stones that a server never put into the world go with it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n: Node in [_lamp, _horn, _grind, _crash, _stones]:
			if is_instance_valid(n) and n.get_parent() == null:
				n.free()


func _process(_dt: float) -> void:
	if look:
		_stand(rules.t)


## Everything one sees and hears, for this second of the night.
func _stand(t: float) -> void:
	var at := KvShipPlan.pose(lane.plan, t)
	look.hull.transform = at
	look.hull.visible = at.origin.distance_to(KvShipPlan.foot(lane.plan)) < FAR
	look.hold.visible = look.hold.visible and there
	var stones := smoothstep(KvShipPlan.STRIKES_S, KvShipPlan.STRIKES_S + 7.0, t)          # the quay rises where the bow goes through
	var foot: float = lane.plan.data.foot
	var broken := look.things[2]
	broken.visible = broken.visible and stones > 0.0
	broken.transform = Transform3D(Basis.from_scale(Vector3(1, maxf(stones, 0.01), 1)), Vector3(0, foot * (1.0 - maxf(stones, 0.01)), 0))
	_glows.set_shader_parameter("t", t)
	var power := 1.0 if t < KvShipPlan.STRIKES_S else 0.0 if t > BURNT else 1.0 if sin(t * 23.0) + sin(t * 9.7) > (t - KvShipPlan.STRIKES_S) * 0.36 - 1.6 else 0.0
	look.burns(power)
	_lamps.visible = power > 0.0 and look.hull.visible
	_lamps.transform = at
	_lamp.visible = _lamps.visible
	_lamp.light_energy = 5.0
	_lamp.position = at * Vector3(-KvShipPlan.HALF, KvShipPlan.DECK + 6.5, 7.0)
	_sounds(t, at)
	var wave := t > KvShipPlan.STRIKES_S - 9.0 and t < KvShipPlan.STRIKES_S + 8.0
	for side in 2:
		_spray[side].emitting = wave
		var z := 5.0 if t < KvShipPlan.STRIKES_S else 9.0
		_spray[side].global_position = at * (KvShipPlan.side(z, -1.0, 1.0 if side == 0 else -1.0, 0.3))
	var hard := KvShipPlan.grinds(t)
	var burns := hard > 0.12 and sin(t * 5.3) + sin(t * 13.7) + sin(t * 2.1) > -0.6 - hard
	_sparks.emitting = burns
	_glow.visible = burns
	if hard > 0.0:
		_sparks.position = touches(at)
		_glow.position = _sparks.position + Vector3(0.5, 0.6, 0)
		(_glow.material_override as StandardMaterial3D).albedo_color = Color(0.46, 0.22, 0.07) * hard * (0.55 + 0.45 * sin(t * 47.0) * sin(t * 31.0))
	if not look.torn and t > KvShipPlan.LIES_S - BURSTS:
		look.torn = true
		_puff.emitting = t < KvShipPlan.LIES_S + 1.0
	_dust.emitting = hit and t < KvShipPlan.STRIKES_S + 9.0
	_fly(t - KvShipPlan.STRIKES_S)


## Where its side rubs hardest on the quay's edge.
func touches(at: Transform3D) -> Vector3:
	var best := Vector3(-INF, 0, 0)
	for i in 26:
		var p := at * KvShipPlan.side(2.0 + i * 3.0, 0.1, 1.0)
		if p.x > best.x:
			best = p
	return Vector3(best.x + 0.1, lane.plan.data.foot + 0.15, best.z)


func _sounds(t: float, at: Transform3D) -> void:
	for p: AudioStreamPlayer3D in [_horn, _grind, _crash]:
		p.position = at * Vector3(-KvShipPlan.HALF, 6.0, 12.0)
	for i in 3:
		var when: float = KvShipPlan.HORN_S + [0.0, 6.5, 14.5][i]
		if _horns == i and t >= when:
			_horns = i + 1
			if t < when + 1.0:
				_horn.volume_db = [-2.0, 1.0, 5.0][i]
				_horn.play()
	if hit and t < KvShipPlan.STRIKES_S + 1.0 and not _crash.playing and not _grind.playing:
		_crash.pitch_scale = 0.42
		_crash.volume_db = 14.0
		_crash.play()
		_grind.play()
	if _grind.playing:
		_grind.volume_db = lerpf(-30.0, 9.0, KvShipPlan.grinds(t))
		_grind.pitch_scale = lerpf(0.7, 1.0, KvShipPlan.grinds(t))
		if t > KvShipPlan.LIES_S:
			_grind.stop()


## Stones out of the kerb: thrown up in the first seconds, then they lie. Looks only.
func _fly(s: float) -> void:
	_stones.visible = s > 0.0
	if s <= 0.0 or s > 14.0:
		return
	var foot: float = lane.plan.data.foot
	var bite := KvShipPlan.BITE
	for i in STONES:
		var r := RandomNumberGenerator.new()
		r.seed = 77 + i * 13
		var from := Vector3(r.randf_range(-17.8, -16.0), foot, r.randf_range(bite.position.y + 2.0, bite.end.y - 1.0))
		var v := Vector3(r.randf_range(0.6, 5.2), r.randf_range(2.6, 7.6), r.randf_range(-3.0, 1.5))
		var size := pow(r.randf(), 2.0) * 0.85 + 0.12
		var up := s - i * 0.09
		var air := 2.0 * v.y / 9.81
		var u := clampf(up, 0.0, air)
		var p := from + v * u - Vector3(0, 4.905 * u * u, 0)
		p.y = maxf(p.y, foot + size * 0.2) if up > 0.0 else foot - 1.0
		_stones.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3(r.randf() - 0.5, r.randf() - 0.5, 1).normalized(), u * r.randf_range(2.0, 9.0)).scaled(Vector3.ONE * size), p))


# ---------------------------------------------------------------- sounds

## A steam horn, two pipes a little out of tune.
static func make_horn() -> AudioStreamWAV:
	const LONG := 3.4
	var r := RandomNumberGenerator.new()
	r.seed = 40
	var n := int(RATE * LONG)
	var raw := PackedFloat32Array()
	raw.resize(n)
	for p: Array in [[87.0, 0.5], [104.0, 0.4], [174.0, 0.2]]:   # three reeds. No two of their beats are equally long: steam, no organ (D-1869)
		var t := 0.0
		while t < LONG:
			var from := int(t * RATE)
			var one := (1.0 + r.randf_range(-0.12, 0.12)) / float(p[0])
			var much: float = p[1] * r.randf_range(0.7, 1.1)
			for i in mini(int(one * RATE * 1.6), n - from):
				var k := i / (one * RATE)
				var e := (k - 0.8) / 0.25
				var up := sin(PI * minf(k * 1.6, 1.0))
				raw[from + i] += much * (up * up * exp(-k * 1.5) - 0.35 * exp(-e * e))
			t += one
	var a := exp(-PI * 300.0 / RATE)
	var c := 2.0 * a * cos(TAU * 420.0 / RATE)
	var y1 := 0.0
	var y2 := 0.0
	for i in n:                                              # and the air that rushes through them
		var y := r.randf_range(-1.0, 1.0) * (1.0 - a) + c * y1 - a * a * y2
		y2 = y1
		y1 = y
		raw[i] += y * 0.9 - 0.12
	return KvShelters._wav(n, func(i: int) -> float:
		var s := i / float(RATE)
		return raw[i] * smoothstep(0.0, 0.25, s) * smoothstep(LONG, LONG - 0.7, s) * 0.62)


## Steel over stone: a groan that slides, and a rattle of plates.
static func make_grind() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 39
	var low := [0.0, 0.0, 0.0]
	return KvShelters._wav(RATE * 6, func(i: int) -> float:
		var s := i / float(RATE)
		var n := r.randf_range(-1.0, 1.0)
		low[0] += (n - low[0]) * 0.05
		low[1] += (low[0] - low[1]) * 0.09
		low[2] = low[2] * 0.985 + n * 0.12
		var slides := 62.0 + 20.0 * sin(TAU * s / 6.0) + 9.0 * sin(TAU * s / 2.0)
		var groan := sin(TAU * slides * s + 3.0 * sin(TAU * 31.0 * s)) * (0.5 + 0.5 * sin(TAU * s * 1.5))
		var rattle: float = low[2] * maxf(0.0, sin(TAU * s * 5.0 + 2.0 * sin(TAU * s))) * 0.35
		return low[1] * 2.6 + groan * 0.30 + rattle, true)
