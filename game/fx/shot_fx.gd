class_name ShotFx
extends Node3D
## What a gunshot looks like (CBT-017, D-1059): a muzzle flash that briefly lights the rain, tracers on some shots,
## dust and sparks where bullets hit the world, and a short mist where they hit a person. Never gore, never decals
## or dismemberment, on any setting. "Reduced blood" (Settings → Accessibility) turns the mist grey; Normal is the
## default. Pure looks: built on phones only, never on servers or headless runs, and it changes no gameplay.

const FLASH_TIME := 0.05          ## s a muzzle flash is lit
const TRACER_EVERY := 2           ## one shot in N leaves a visible tracer
const TRACER_SPEED := 420.0       ## m/s on screen (slower than the bullet, so the eye can catch it)
const TRACER_MAX := 160.0         ## m
const LIGHTS := 3
const TRACERS := 12
const PUFFS := 12

const DUST := Color(0.5, 0.48, 0.44, 0.75)
const SPARK := Color(1.0, 0.72, 0.35, 1.0)
const MIST := Color(0.42, 0.02, 0.03, 0.85)
const MIST_REDUCED := Color(0.62, 0.62, 0.6, 0.55)

var _lights: Array[OmniLight3D] = []
var _light_left: Array[float] = []
var _flash_quads: Array[MeshInstance3D] = []
var _tracers: Array[MeshInstance3D] = []
var _tracer_state: Array = []     ## per tracer: [from, dir, length, travelled]
var _dust: Array[CPUParticles3D] = []
var _sparks: Array[CPUParticles3D] = []
var _mist: Array[CPUParticles3D] = []
var _next := {"light": 0, "tracer": 0, "puff": 0}
var _count := {}                  ## body → shots, for every-Nth tracers
var _low := false
var flash_time := FLASH_TIME      ## the render tool holds effects still for a picture
var tracer_speed := TRACER_SPEED


func _ready() -> void:
	_low = Graphics.tier == Graphics.Tier.LOW
	var flash_mat := _glow(Color(1.0, 0.78, 0.45), 12.0)
	for i in LIGHTS:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.4)
		l.omni_range = 7.0
		l.light_energy = 0.0
		l.visible = false
		l.set_meta("flash", true)   # Graphics.apply leaves it alone
		add_child(l)
		_lights.append(l)
		_light_left.append(0.0)
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.55, 0.55)
		q.mesh = qm
		q.material_override = flash_mat
		q.visible = false
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
		_flash_quads.append(q)
	var tracer_mat := _glow(Color(1.0, 0.85, 0.55), 10.0)
	for i in TRACERS:
		var t := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.045, 0.045, 3.5)
		t.mesh = bm
		t.material_override = tracer_mat
		t.visible = false
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(t)
		_tracers.append(t)
		_tracer_state.append([])
	var n := 6 if _low else 12
	for i in PUFFS:
		_dust.append(_puff(DUST, n, 0.45, 1.6, 0.05, false))
		_sparks.append(_puff(SPARK, n / 2, 0.18, 5.0, 0.02, true))
		_mist.append(_puff(MIST, n, 0.3, 1.2, 0.06, false))


## Hooks up every player body in the scene (call after spawning them).
func watch(bodies: Array) -> void:
	for b in bodies:
		var body := b as PlayerBody
		body.fired.connect(func(origin: Vector3, dir: Vector3, _w: String) -> void: _on_fired(body, origin, dir))
		body.shot_fired.connect(func(r: Dictionary) -> void: _on_landed(body, r))


func _process(dt: float) -> void:
	for i in _lights.size():
		if _light_left[i] > 0.0:
			_light_left[i] -= dt
			if _light_left[i] <= 0.0:
				_lights[i].visible = false
				_flash_quads[i].visible = false
	for i in _tracers.size():
		var st: Array = _tracer_state[i]
		if st.is_empty():
			continue
		st[3] += tracer_speed * dt
		if st[3] >= st[2]:
			_tracers[i].visible = false
			_tracer_state[i] = []
			continue
		_tracers[i].global_position = (st[0] as Vector3) + (st[1] as Vector3) * st[3]


## A shot leaves the muzzle (own body and bots; online puppets come through _on_landed).
func _on_fired(body: PlayerBody, origin: Vector3, dir: Vector3) -> void:
	if body.puppet:
		return
	var muzzle := muzzle_of(body, dir)
	_flash(muzzle, dir)
	if _tracer_due(body):
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * TRACER_MAX, 1, [body.get_rid()])
		var hit := space.intersect_ray(q)
		var end: Vector3 = hit.position if hit else origin + dir * TRACER_MAX
		_tracer(muzzle, end)


## A bullet lands: dust and sparks on the world, mist on a person.
func _on_landed(body: PlayerBody, r: Dictionary) -> void:
	if not r.get("hit", false) or not r.has("position"):
		return
	var at: Vector3 = r.position
	if body.puppet:   # online: other players' shots only reach us when they land
		var dir := (at - body.eye_position()).normalized()
		var muzzle := muzzle_of(body, dir)
		_flash(muzzle, dir)
		if _tracer_due(body):
			_tracer(muzzle, at)
	var on_person := float(r.get("damage", 0.0)) > 0.0 or r.get("collider") is Hitbox
	var i: int = _next.puff
	_next.puff = (i + 1) % PUFFS
	if on_person:
		var m := _mist[i]
		m.color = MIST_REDUCED if reduced_blood() else MIST
		_burst(m, at)
	else:
		_burst(_dust[i], at)
		_burst(_sparks[i], at)


static func reduced_blood() -> bool:
	return bool(Settings.get_value("accessibility", "reduced_blood"))


## Roughly where the gun's muzzle is: in front of the chest, a little to the right.
static func muzzle_of(body: PlayerBody, dir: Vector3) -> Vector3:
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	var right := flat.cross(Vector3.UP)
	return body.global_position + Vector3(0, body.eye_height() * 0.82, 0) + dir * 0.75 + right * 0.18


func _tracer_due(body: PlayerBody) -> bool:
	_count[body] = int(_count.get(body, 0)) + 1
	return int(_count[body]) % TRACER_EVERY == 0


func _flash(at: Vector3, dir: Vector3) -> void:
	var i: int = _next.light
	_next.light = (i + 1) % LIGHTS
	var l := _lights[i]
	l.global_position = at
	l.light_energy = 1.5 if Settings.reduced_motion() else 4.0   # softer flashes with reduced motion (L-10)
	l.visible = not _low
	var q := _flash_quads[i]
	q.global_position = at
	if absf(dir.y) < 0.99:
		q.look_at(at + dir, Vector3.UP)   # the star faces along the shot, seen from the side as a flare
	q.rotate_object_local(Vector3.FORWARD, randf() * TAU)
	q.visible = true
	_light_left[i] = flash_time


func _tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 4.0:
		return
	var i: int = _next.tracer
	_next.tracer = (i + 1) % TRACERS
	var dir := (to - from) / length
	var t := _tracers[i]
	t.global_position = from
	if absf(dir.y) < 0.99:
		t.look_at(from + dir, Vector3.UP)
	t.visible = true
	_tracer_state[i] = [from, dir, length, 0.0]


func _burst(p: CPUParticles3D, at: Vector3) -> void:
	p.global_position = at
	p.restart()
	p.emitting = true


func _puff(color: Color, amount: int, life: float, speed: float, size: float, glow: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = maxi(amount, 2)
	p.lifetime = life
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -6.0 if glow else -1.5, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	var q := QuadMesh.new()
	q.size = Vector2(size, size) * 4.0
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 4.0
	p.material_override = m
	p.color = color
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


static func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
