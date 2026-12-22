class_name ShotFx
extends Node3D
## What a gunshot looks like (CBT-017, D-1059): a muzzle flash that briefly lights the rain, tracers on some shots,
## dust and sparks where bullets hit the world, and a short mist where they hit a person. Never gore, never decals
## or dismemberment, on any setting. Spent cases fly out of the right of the gun, bounce and lie on the ground a
## few seconds (D-1269): brass for the pistol, SMG and rifles, a red hull for the shotgun, none for the taser. "Reduced blood" (Settings → Accessibility) turns the mist grey; Normal is the
## default. Pure looks: built on phones only, never on servers or headless runs, and it changes no gameplay.

const FLASH_TIME := 0.05          ## s a muzzle flash is lit
const TRACER_EVERY := 2           ## one shot in N leaves a visible tracer
const TRACER_SPEED := 420.0       ## m/s on screen (slower than the bullet, so the eye can catch it)
const TRACER_MAX := 160.0         ## m
const LIGHTS := 3
const TRACERS := 12
const PUFFS := 12

const CASINGS := 24               ## spent cases in flight or on the ground at once (oldest reused)
const CASE_REST := 5.0            ## s a case lies on the ground
## Per weapon: [kind (0 brass, 1 shotgun hull), size against the rifle case (diameter, length)].
const CASE_OF := {"vesper9": [0, Vector2(1.0, 0.42)], "mamba": [0, Vector2(1.0, 0.42)],
	"kestrel_ar": [0, Vector2(1.0, 1.0)], "longshot": [0, Vector2(1.25, 1.45)], "breaker": [1, Vector2(1.0, 1.0)]}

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
var _chips: Array[CPUParticles3D] = []
var _next := {"light": 0, "tracer": 0, "puff": 0}
var _count := {}                  ## body → shots, for every-Nth tracers
var _low := false
var _case_mm: Array[MultiMeshInstance3D] = []   ## [brass, hulls]
var _cases: Array[Dictionary] = []             ## each: kind, pos, vel, axis, ang, spin, life, ground, size, rest, yaw
var _next_case := 0
var flash_time := FLASH_TIME      ## the render tool holds effects still for a picture
var tracer_speed := TRACER_SPEED


func _ready() -> void:
	_low = Graphics.tier == Graphics.Tier.LOW
	var flash_mat := ShaderMaterial.new()   # a shaped flash: petals along the shot, a tongue from the side (D-1269)
	flash_mat.shader = preload("res://game/art/shaders/muzzle_flash.gdshader")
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
		qm.size = Vector2(0.36, 0.36)
		q.mesh = qm
		q.material_override = flash_mat
		q.visible = false
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
		# Two tongues of flame crossed along the shot (local −Z after look_at), so it reads from any side.
		for turn in 2:
			var tq := MeshInstance3D.new()
			var tm := QuadMesh.new()
			tm.size = Vector2(0.6, 0.2)
			tq.mesh = tm
			tq.material_override = flash_mat
			tq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tq.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5 * turn) * Basis(Vector3.UP, PI * 0.5), Vector3(0, 0, -0.3))
			tq.set_instance_shader_parameter("mode", 1.0)
			q.add_child(tq)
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
		var chip := _puff(DUST, n / 2, 0.7, 3.2, 0.008, false)   # flung chips and splinters (D-1270)
		chip.gravity = Vector3(0, -9.8, 0)
		chip.damping_min = 0.5
		chip.damping_max = 1.0
		_chips.append(chip)
	if not _low:
		_build_cases()


## Hooks up every player body in the scene (call after spawning them).
func watch(bodies: Array) -> void:
	for b in bodies:
		var body := b as PlayerBody
		body.fired.connect(func(origin: Vector3, dir: Vector3, w: String) -> void:
			_on_fired(body, origin, dir)
			if not body.puppet:
				eject(w, muzzle_of(body, dir), dir))
		body.shot_fired.connect(func(r: Dictionary) -> void: _on_landed(body, r))


func _process(dt: float) -> void:
	for i in _lights.size():
		if _light_left[i] > 0.0:
			_light_left[i] -= dt
			if _light_left[i] <= 0.0:
				_lights[i].visible = false
				_flash_quads[i].visible = false
	_step_cases(dt)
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
		eject(str(r.get("weapon", "")), muzzle, dir)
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
		var kind := surface_of(r)
		var look: Array = IMPACTS[kind]
		var normal: Vector3 = r.get("normal", Vector3.UP)
		var d := _dust[i]
		d.color = look[0]
		_aim(d, normal, 50.0)
		_burst(d, at + normal * 0.02)
		if look[2] != null:
			var ch := _chips[i]
			ch.color = look[2]
			_aim(ch, normal, 35.0)
			_burst(ch, at + normal * 0.02)
		if look[1]:
			_aim(_sparks[i], normal, 60.0)
			_burst(_sparks[i], at + normal * 0.01)


# ---------------------------------------------------------------- spent cases (D-1269)

## The two case meshes (a bottlenecked rifle case, a shotgun hull), each one MultiMesh for every case in the air.
func _build_cases() -> void:
	for kind in 2:
		var k := PartKit.new(false)
		if kind == 0:   # 45 mm rifle case along +Y: rim, extractor groove, tapered body, shoulder, neck; the primer
			k.lathe("metal", Color(0.78, 0.6, 0.3), Vector3.ZERO, Vector3.UP, PackedVector2Array([
				Vector2(0.0, 0.0), Vector2(0.0048, 0.0), Vector2(0.0048, 0.0012), Vector2(0.004, 0.0014),
				Vector2(0.004, 0.0024), Vector2(0.0048, 0.0028), Vector2(0.0045, 0.036), Vector2(0.0031, 0.0395),
				Vector2(0.0029, 0.045), Vector2(0.0025, 0.045)]), 10, 0.0, false)
			k.annulus("metal", Color(0.72, 0.45, 0.3), Vector3(0, -0.0002, 0), Vector3.UP, 0.0, 0.0019, 0.0004, 10)
		else:            # 70 mm shotgun hull: a brass head, a ribbed red plastic tube opened at the crimp
			k.lathe("metal", Color(0.75, 0.58, 0.32), Vector3.ZERO, Vector3.UP, PackedVector2Array([
				Vector2(0.0, 0.0), Vector2(0.0112, 0.0), Vector2(0.0112, 0.0015), Vector2(0.0104, 0.002),
				Vector2(0.0104, 0.013), Vector2(0.0102, 0.013)]), 14, 0.0, false)
			k.lathe("polymer", Color(0.62, 0.08, 0.07), Vector3(0, 0.013, 0), Vector3.UP, PackedVector2Array([
				Vector2(0.0102, 0.0), Vector2(0.0102, 0.05), Vector2(0.0108, 0.056), Vector2(0.0096, 0.057)]), 14, 0.0, false)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = k.mesh()
		mm.instance_count = CASINGS
		for i in CASINGS:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		var mi := MultiMeshInstance3D.new()
		mi.name = "Brass" if kind == 0 else "Hulls"
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # moved every frame, not per physics tick
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		mi.top_level = true
		add_child(mi)
		_case_mm.append(mi)


## A spent case leaves the gun's ejection port (a little behind and right of the muzzle), thrown right and up,
## tumbling. The ground under it is found once; it bounces twice at most and then lies there.
func eject(weapon: String, muzzle: Vector3, dir: Vector3) -> void:
	if _case_mm.is_empty() or not CASE_OF.has(weapon):
		return
	var spec: Array = CASE_OF[weapon]
	var flat := Vector3(dir.x, 0.0, dir.z)
	flat = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	var right := flat.cross(Vector3.UP)
	var port := muzzle - dir * (0.5 if spec[0] == 0 else 0.35) + right * 0.05 + Vector3.UP * 0.03
	var shotgun: bool = spec[0] == 1
	var vel := right * randf_range(1.6, 2.2) + Vector3.UP * randf_range(0.8, 1.3) if shotgun \
		else right * randf_range(2.2, 3.4) + Vector3.UP * randf_range(1.2, 2.2) - flat * randf_range(0.2, 0.8)
	var ground := port.y - 1.4
	if is_inside_tree():
		var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(port, port + Vector3.DOWN * 3.0, 1))
		if hit:
			ground = (hit.position as Vector3).y
	var axis := Vector3(randf_range(-1, 1), randf_range(-0.3, 0.3), randf_range(-1, 1))
	var c := {"kind": spec[0], "pos": port, "vel": vel, "axis": axis.normalized() if axis.length() > 0.01 else Vector3.RIGHT,
		"ang": 0.0, "spin": randf_range(14.0, 28.0), "life": CASE_REST, "ground": ground, "size": spec[1],
		"rest": false, "bounces": 0, "yaw": randf() * TAU}
	if _cases.size() < CASINGS:
		_cases.append(c)
	else:
		_cases[_next_case] = c
		_next_case = (_next_case + 1) % CASINGS


func _step_cases(dt: float) -> void:
	if _case_mm.is_empty():
		return
	var used := [0, 0]
	for i in _cases.size():
		var c := _cases[i]
		if c.life <= 0.0:
			continue
		var size: Vector2 = c.size
		var radius := 0.0048 * size.x * (2.3 if c.kind == 1 else 1.0)
		if c.rest:
			c.life -= dt
		else:
			c.vel += Vector3.DOWN * 9.8 * dt
			c.pos += c.vel * dt
			c.ang += c.spin * dt
			if c.pos.y <= c.ground + radius and c.vel.y < 0.0:
				if c.bounces < 2 and absf(c.vel.y) > 0.7:   # brass rings off the ground: up a little, slower
					c.vel = Vector3(c.vel.x * 0.45, -c.vel.y * 0.3, c.vel.z * 0.45)
					c.spin *= 0.5
					c.bounces += 1
					c.pos.y = c.ground + radius
				else:
					c.rest = true
					c.pos.y = c.ground + radius
	# Write the transforms: one MultiMesh per kind, unused slots squashed to nothing.
	for kind in 2:
		var mm := _case_mm[kind].multimesh
		var n := 0
		for c: Dictionary in _cases:
			if c.kind != kind or c.life <= 0.0:
				continue
			mm.set_instance_transform(n, case_transform(c))
			n += 1
		used[kind] = n
		for j in range(n, CASINGS):
			mm.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		_case_mm[kind].visible = n > 0


## Where a case is drawn: tumbling about its own axis in the air, lying on its side once it rests.
static func case_transform(c: Dictionary) -> Transform3D:
	var size: Vector2 = c.size
	var scale := Basis.from_scale(Vector3(size.x, size.y, size.x))
	var basis: Basis
	if c.rest:
		basis = Basis(Vector3.UP, c.yaw) * Basis(Vector3.BACK, PI * 0.5)
	else:
		basis = Basis(c.axis, c.ang)
	var half := 0.0225 * size.y if c.kind == 0 else 0.035   # the case turns about its middle, not its base
	return Transform3D(basis * scale, (c.pos as Vector3) - basis * Vector3(0, half, 0))


## What a bullet strikes (D-1270), from the shape it hit: "metal", "wood", "soft" (earth, sandbags, canvas), "glass",
## "water", "plaster" or "concrete" (everything else). Vehicles are metal.
static func surface_of(r: Dictionary) -> String:
	var col: Object = r.get("collider")
	if col is Vehicle:
		return "metal"
	var mat := ""
	if col is CollisionObject3D and r.has("shape"):
		var co := col as CollisionObject3D
		var owner_id := co.shape_find_owner(int(r.shape))
		if owner_id >= 0:
			var node := co.shape_owner_get_owner(owner_id) as Node
			if node:
				mat = str(node.get_meta("mat", ""))
	if mat.begins_with("container") or mat in ["crane", "iron", "safe", "rail", "train", "car", "boat"]:
		return "metal"
	if mat in ["crate", "stall", "pier", "timber"]:
		return "wood"
	if mat in ["sandbag", "earth", "fight_mat", "rope", "awning"]:
		return "soft"
	if mat in ["glass", "water"]:
		return mat
	if mat in ["plaster", "tile", "prison_paint", "club"]:
		return "plaster"
	return "concrete"


## Per surface: [dust colour, sparks?, chips colour or null].
const IMPACTS := {
	"concrete": [Color(0.52, 0.5, 0.46, 0.75), false, Color(0.4, 0.39, 0.36)],
	"plaster": [Color(0.72, 0.7, 0.64, 0.75), false, Color(0.8, 0.78, 0.72)],
	"metal": [Color(0.3, 0.28, 0.26, 0.45), true, null],
	"wood": [Color(0.45, 0.33, 0.2, 0.7), false, Color(0.55, 0.4, 0.22)],
	"soft": [Color(0.38, 0.3, 0.22, 0.8), false, Color(0.3, 0.24, 0.17)],
	"glass": [Color(0.8, 0.85, 0.88, 0.5), false, Color(0.85, 0.92, 0.95)],
	"water": [Color(0.75, 0.8, 0.85, 0.7), false, null],
}


## Points a burst out of the surface it came from, spread `deg` around the normal.
static func _aim(p: CPUParticles3D, normal: Vector3, deg: float) -> void:
	p.direction = normal if normal.length() > 0.1 else Vector3.UP
	p.spread = deg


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
	var seed := randf() * 100.0
	q.set_instance_shader_parameter("seed", seed)
	for tq in q.get_children():
		(tq as GeometryInstance3D).set_instance_shader_parameter("seed", seed + 1.7)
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
