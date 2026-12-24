class_name KvRuin
extends Node3D
## One shelter that can fail (K-29, chapter 58): three signs in 60 seconds, then it breaks, and it stays broken. It hangs in its
## house and counts in metres of that house: x to the right seen from the lane, y up from the floor, z negative into the house.
## Each kind has its own script; this one holds what all need.

signal knock(how_hard: float, at: Vector3)          ## 0…1: something heavy fell there

var house: KvHouse
var middle := Vector3.ZERO                ## where its people stand
var stage := 0                            ## 0 whole, 1 2 3 the signs, 4 broken
var since := 0.0                          ## s since the last stage
var wind := Vector3(0.9, 0, -0.35)        ## blows this way, in metres of the house
var pieces := KvPieces.new()
var voice := AudioStreamPlayer3D.new()
var small := AudioStreamPlayer3D.new()    ## for single blows
var rng := RandomNumberGenerator.new()
var _knocks := 0.0


func setup(house_: KvHouse, middle_: Vector3) -> void:
	house = house_
	middle = middle_
	rng.seed = hash(house.name)


func _ready() -> void:
	pieces.seed_ = hash(house.name)
	add_child(pieces)
	pieces.hit.connect(_landed)
	for v: AudioStreamPlayer3D in [voice, small]:
		v.bus = KvSound.WORLD
		v.unit_size = 6.0
		v.max_distance = 60.0
		v.position = middle + Vector3(0, 1.5, 0)
		add_child(v)
	build()
	set_process(false)


func sign_(n: int) -> void:
	stage = n
	since = 0.0
	set_process(true)
	if n == 1:
		ready_hole()
	signs(n)


func fall() -> void:
	if stage == 4:
		return
	if stage == 0:
		ready_hole()
	stage = 4
	since = 0.0
	set_process(true)
	rng.seed = hash(house.name) + 1      # signs last as long as they last: the break is the same every time
	breaks()


func _process(dt: float) -> void:
	since += dt
	_knocks = maxf(_knocks - dt * 6.0, 0.0)
	move(dt)
	if stage == 4 and since > 14.0 and pieces.resting():
		set_process(false)
		rests()


# ---------------------------------------------------------------- what each kind does

## While the game loads: everything it will need, hidden.
func build() -> void:
	pass


## The first sign: what will move takes the place of what the house had there.
func ready_hole() -> void:
	pass


func signs(_n: int) -> void:
	pass


func breaks() -> void:
	pass


func move(_dt: float) -> void:
	pass


func rests() -> void:
	pass


# ---------------------------------------------------------------- tools

func say(what: String, db := 0.0, pitch := 1.0, at := Vector3.INF) -> void:
	var s := KvRuinSounds.of(what)
	if s == null:
		return
	voice.position = at if at != Vector3.INF else middle + Vector3(0, 1.5, 0)
	voice.stream = s
	voice.volume_db = db
	voice.pitch_scale = pitch
	voice.play()


func tap(what: String, db: float, pitch: float, at: Vector3) -> void:
	var s := KvRuinSounds.of(what)
	if s:
		small.position = at
		small.stream = s
		small.volume_db = db
		small.pitch_scale = pitch
		small.play()


## What a piece sounds like when it lands. The kinds say of what it is.
var lands := "wood"

func _landed(speed: float, at: Vector3) -> void:
	if _knocks < 1.0:                                      # not twenty in one moment
		_knocks += 1.0
		tap(lands, clampf(-22.0 + speed * 4.0, -20.0, 2.0), rng.randf_range(0.8, 1.25), at)
		knock.emit(clampf(speed / 9.0, 0.0, 1.0), at)


## Boxes out of one of the house's own surfaces, as one drawing. `list`: [Transform3D, size]
static func solid(list: Array, surface: String) -> ArrayMesh:
	var b := KvBuild.new()
	for q: Array in list:
		b.box(q[0], q[1], Color(0.8, 0.2, 0.0, 1.0))           # sheltered, a little dirty: see kv_surface.gdshaderinc
	return dressed(b, surface)


static func dressed(b: KvBuild, surface: String) -> ArrayMesh:
	b.st.deindex()
	b.st.index()
	b.st.generate_tangents()
	b.st.set_material(KvHouse.surface(surface))
	return b.st.commit()


static func seen(mesh: Mesh, to: Node3D, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m)
	return m


static func turn(axis: Vector3, angle: float, round_: Vector3) -> Transform3D:
	return Transform3D(Basis(axis, angle), round_) * Transform3D(Basis.IDENTITY, -round_)


## Soft puffs: dust, smoke, ash.
static func puffs(n: int, life: float, colour: Color, size: float) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = n
	c.lifetime = life
	c.emitting = false
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.direction = Vector3.UP
	c.spread = 60.0
	c.gravity = Vector3.ZERO
	c.damping_min = 0.6
	c.damping_max = 1.4
	c.angle_max = 360.0
	c.scale_amount_min = 0.6
	c.scale_amount_max = 1.5
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	c.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	c.color_ramp = fade
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/ruin/kv_ruin_dust.gdshader")
	m.set_shader_parameter("colour", colour)
	m.set_shader_parameter("round_tex", _soft())
	KvFog.join(m)
	q.material = m
	c.mesh = q
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return c


static var _round: Texture2D

static func _soft() -> Texture2D:
	if _round == null:
		var n := FastNoiseLite.new()
		n.frequency = 0.06
		var i := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
				i.set_pixel(x, y, Color(1, 1, 1, clampf(smoothstep(1.0, 0.1, d + 0.45 * n.get_noise_2d(x, y)), 0.0, 1.0)))
		i.generate_mipmaps()
		_round = ImageTexture.create_from_image(i)
	return _round


## Water that shoots or falls: a band along `line`, `wide` metres at its start and end. `much` of its material: 0 none … 1 all.
static func water(line: Array, wide: Vector2, turned := false) -> MeshInstance3D:
	var b := KvBuild.new()
	var long := 0.0
	for k in 2:                                            # two bands across each other
		long = 0.0
		for i in line.size() - 1:
			var p: Vector3 = line[i]
			var q: Vector3 = line[i + 1]
			var way := (q - p).normalized()
			var side := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
			if (k == 1) != turned:
				side = way.cross(side)
			var step_ := p.distance_to(q)
			var w0 := lerpf(wide.x, wide.y, float(i) / (line.size() - 1)) * (0.5 if k == 0 else 0.35)
			var w1 := lerpf(wide.x, wide.y, float(i + 1) / (line.size() - 1)) * (0.5 if k == 0 else 0.35)
			var out := way.cross(side).lerp(Vector3.UP, 0.7).normalized()          # so one doesn't see where a piece ends
			for j: Array in [[p, -1, w0, 0.0], [q, 1, w1, 1.0], [q, -1, w1, 1.0], [p, -1, w0, 0.0], [p, 1, w0, 0.0], [q, 1, w1, 1.0]]:
				b.uv2 = Vector2(float(j[1]), (i + float(j[3])) / (line.size() - 1))
				b.corner(j[0] + side * (float(j[1]) * float(j[2])), out, Color.WHITE, Vector2(float(j[1]) * float(j[2]), long + step_ * float(j[3])))
			long += step_
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	var s := ShaderMaterial.new()
	s.shader = load("res://game/kv/world/ruin/kv_ruin_water.gdshader")
	s.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
	KvFog.join(s)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	return m


static func pour(m: MeshInstance3D, much: float) -> void:
	m.visible = much > 0.01
	(m.material_override as ShaderMaterial).set_shader_parameter("much", much)


## A pool on the floor that spreads from `from`. `reach`: metres.
static func pool(size: Vector2, from: Vector2) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = size
	m.mesh = p
	var s := ShaderMaterial.new()
	s.shader = load("res://game/kv/world/ruin/kv_ruin_pool.gdshader")
	s.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
	s.set_shader_parameter("start", from)
	KvFog.join(s)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	return m


static func spread(m: MeshInstance3D, reach: float) -> void:
	m.visible = reach > 0.02
	(m.material_override as ShaderMaterial).set_shader_parameter("reach", reach)
