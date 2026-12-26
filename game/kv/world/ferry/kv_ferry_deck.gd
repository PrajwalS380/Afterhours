class_name KvFerryDeck
extends Node3D
## The deck of the last ferry (K-50, chapter 66): a room's people stand here by night, with their own clothes and guns, while
## they choose. When the host starts it casts off, and that is the loading screen.
##   var deck := KvFerryDeck.new(); add_child(deck)
##   body.place(deck.stand(i).origin, deck.facing(i))        # i: 0 … 49; 0 is you, the others stand behind you
##   deck.see("room")                                        # where the lens is: "room", "you", "away"
##   deck.cast_off(); await deck.gone                        # ropes fall, the horn, the quay goes: LEAVES_S seconds
## Its own metres: 0 is the deck in the middle, the bow lies at -z, the quay at +x. The ship never moves: the sea, the city and
## the quay do, so nobody's feet slip. The light is in deck.light (tools/kv/baked/bake.sh ferry).

signal gone

const DIR := "res://game/kv/world/ferry/"
const LAYER := 1 << 10
const HALF := 4.6
const BOW := -13.0
const HOUSE := 6.0                       ## the front of the saloon
const STERN := 21.0
const RAIL := 1.06
const SEA := -2.3
const HOUSE_X := 3.5
const UP := 2.75                         ## the upper deck
const WHEEL := [7.2, 10.4, 1.9]          ## the wheelhouse: from, to, half as wide
const MAST := Vector3(0, 0, -9.4)
const QUAY_X := HALF + 0.75
const LEAVES_S := 7.0
const SPEED := 5.2                       ## m/s in the end
const PIECES := ["deck", "quay"]
const SKY := 58.0                        ## how bright the saloon's windows are, for the stored light
const WHITE := Color(0.86, 0.84, 0.76)
const GREEN := Color(0.18, 0.34, 0.32)
const RUSTY := Color(0.62, 0.36, 0.25)
const TEAK := Color(0.95, 0.88, 0.80)
const IRON := Color(0.30, 0.34, 0.34)
const WARM := Color(1.0, 0.70, 0.40)
## Lamps: at, candela, 1: under a hood
const LAMPS := [[Vector3(-3.2, 2.35, 5.75), 14.0, 1.0], [Vector3(3.2, 2.35, 5.75), 14.0, 1.0], [Vector3(0.0, 2.40, 5.75), 15.0, 1.0]]
const QUAY_LAMPS := [Vector3(HALF + 3.4, 3.4, -7.0), Vector3(HALF + 3.4, 3.4, 5.0), Vector3(HALF + 3.4, 3.4, 17.0)]
## at, looks at, degrees
const EYES := {"room": [Vector3(0.0, 1.62, -8.6), Vector3(0.0, 1.72, 2.0), 47.0], "you": [Vector3(0.55, 1.50, -6.3), Vector3(-0.05, 1.12, -3.6), 40.0], "away": [Vector3(-1.4, 4.6, 6.9), Vector3(3.2, 1.2, -12.0), 62.0]}

var shapes := {}
var outside := Node3D.new()              ## all that isn't the ship: it sways, and it goes
var far: KvFar
var quay := Node3D.new()
var ropes := MeshInstance3D.new()
var way := 0.0                           ## m gone
var left := -1.0                         ## s since it cast off
var lens := Camera3D.new()
var _sea := ShaderMaterial.new()
var _real: Array[OmniLight3D] = []
var _raw := {}
var _job := -1
var _t := 0.0
var _smoke: CPUParticles3D
var _horn := AudioStreamPlayer3D.new()
var _engine := AudioStreamPlayer3D.new()
var _told := false
static var _beat: AudioStreamWAV


func begin() -> void:
	if _job < 0:
		_job = WorkerThreadPool.add_task(func() -> void:
			_raw = make()
			_horn.stream = KvShip.make_horn(), true, "the ferry")


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _job >= 0 and not is_node_ready():
		WorkerThreadPool.wait_for_task_completion(_job)
	if what == NOTIFICATION_PREDELETE:
		for n: Node in [quay, outside, ropes, lens, _horn, _engine]:
			if is_instance_valid(n) and n.get_parent() == null:
				n.free()


func _ready() -> void:
	name = "Ferry"
	begin()
	WorkerThreadPool.wait_for_task_completion(_job)
	outside.name = "outside"
	add_child(outside)
	outside.add_child(quay)
	shapes.deck = KvBakedBuild.stand(_raw.deck.lists, self, "deck", LAYER)
	shapes.quay = KvBakedBuild.stand(_raw.quay.lists, quay, "quay", LAYER)
	shapes.deck.set_instance_shader_parameter("under", Color(0.42, 0.24, 0.16, 0.125))
	_raw = {}
	var b := KvBuild.new()
	_things(b)
	var m := MeshInstance3D.new()
	m.name = "things"
	m.mesh = b.mesh(KvThings.material())
	add_child(m)
	b = KvBuild.new()
	_ropes(b)
	ropes.mesh = b.mesh(KvThings.material())
	add_child(ropes)
	far = KvFar.new()
	far.quarter = true
	far.fine = 0.6 if Graphics.tier == 0 else 1.0
	outside.add_child(far)
	far.position = Vector3(-150.0, SEA - KvFar.SEA, 60.0)
	far.rotation.y = 0.5 + PI                             # the city lies behind: it falls away when she sails
	far.run_out = 0.9                                        # our own water lies above it
	far.sea = far.sea
	_water()
	for i: int in LAMPS.size() + 1:
		var o := OmniLight3D.new()
		o.light_color = WARM
		o.omni_range = 11.0
		o.omni_attenuation = 1.2
		o.light_energy = 2.6
		o.light_cull_mask = 0xFFFFF & ~LAYER
		add_child(o)
		_real.append(o)
		if i < LAMPS.size():
			o.position = LAMPS[i][0] + Vector3(0, -0.1, -0.4)
		else:
			o.position = Vector3(-1.6, 3.9, -8.4)
	_real[-1].light_energy = 5.0                           # the string of bulbs over your head: it lights faces from the front
	_real[-1].omni_range = 12.0
	if Graphics.tier > 0:
		for o in KvBakedBuild.shade(self, LAYER):
			o.position = Vector3(0.0, 4.6, 1.5)
			o.omni_range = 15.0
			o.light_energy = 11.0
			o.visible = true
	_smoke = _make_smoke()
	add_child(_smoke)
	add_child(lens)
	lens.near = 0.05
	lens.far = 9000.0
	see("room")
	var m2 := KvHouseSheet.material(false, "_baked")          # the lamps lie in the wet boards
	var glow := PackedVector4Array()
	for l: Array in LAMPS:
		glow.append(Vector4(l[0].x, l[0].y, l[0].z, 1.0))
	for z: float in [-6.5, -2.5, 2.0]:
		glow.append(Vector4(0.0, 4.4, z, 0.6))
	m2.set_shader_parameter("glints", 6 if Graphics.tier > 0 else 0)
	m2.set_shader_parameter("glint_at", glow)
	for v: Array in [[_horn, null, Vector3(0, 6.5, 12.6), 30.0], [_engine, beat(), Vector3(0, -1.0, 12.0), 9.0]]:
		v[0].bus = KvSound.WORLD
		if v[1]:
			v[0].stream = v[1]
		v[0].position = v[2]
		v[0].unit_size = v[3]
		add_child(v[0])
	_engine.volume_db = -14.0
	_engine.play()


# ---------------------------------------------------------------- what the room asks for

func see(which: String) -> void:
	var e: Array = EYES[which]
	lens.fov = e[2]
	lens.transform = Transform3D(Basis.IDENTITY, e[0]).looking_at(e[1])
	lens.make_current()


## Where the i-th of up to 50 people stands. You are before all others; the rows behind you fill from the middle.
static func stand(i: int) -> Transform3D:
	if i <= 0:
		return Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -3.9))
	var rows: Array[int] = [6, 7, 8, 7, 8, 7, 6]
	var n := i - 1
	var r := 0
	while r < rows.size() - 1 and n >= rows[r]:
		n -= rows[r]
		r += 1
	var side: float = (n + 1) / 2 * (1 if n % 2 else -1) if rows[r] % 2 else (n / 2 + 0.5) * (1 if n % 2 else -1)
	var h := hash(i * 7919)
	var x: float = side * 0.98 + (h % 100 / 100.0 - 0.5) * 0.20
	var z := -2.35 + r * 1.12 + (h / 100 % 100 / 100.0 - 0.5) * 0.24 + absf(side) * 0.10
	return Transform3D(Basis(Vector3.UP, PI + x * -0.06 + (h / 10000 % 100 / 100.0 - 0.5) * 0.5), Vector3(x, 0, z))


## For KvBody.place: it looks along +z at 0.
static func facing(i: int) -> float:
	return stand(i).basis.get_euler().y


func cast_off() -> void:
	if left >= 0.0:
		return
	left = 0.0
	_horn.pitch_scale = 1.35
	_horn.play()


## At the quay again.
func moor() -> void:
	left = -1.0
	way = 0.0
	_told = false
	ropes.visible = true
	ropes.position = Vector3.ZERO


## m gone and m from the quay, `s` seconds after it cast off.
static func gone_by(s: float) -> Vector2:
	var k := maxf(s - 0.9, 0.0)
	var on := SPEED * (k - 3.4 * (1.0 - exp(-k / 3.4)))
	return Vector2(on, 0.42 * k * k / (1.0 + 0.16 * k))


func _process(dt: float) -> void:
	_t += dt
	outside.rotation = Vector3(0.0045 * sin(_t * 0.53), 0.0, 0.011 * sin(_t * 0.71) + 0.004 * sin(_t * 1.13))
	outside.position.y = 0.06 * sin(_t * 0.62)
	var fast := 0.0
	if left >= 0.0:
		left += dt
		var g := gone_by(left)
		way = g.x
		quay.position = Vector3(g.y, 0, g.x)
		far.position = Vector3(-150.0 + g.y, far.position.y, 60.0 + g.x)
		fast = clampf((gone_by(left + 0.1).x - g.x) / 0.1 / SPEED, 0.0, 1.0)
		ropes.position.y = -minf(left * left * 4.0, 6.0)
		ropes.visible = left < 1.1
		if left >= LEAVES_S and not _told:
			_told = true
			gone.emit()
	else:
		quay.position = Vector3.ZERO
	_sea.set_shader_parameter("gone", way)
	_sea.set_shader_parameter("fast", fast)
	_sea.set_shader_parameter("aside", quay.position.x)
	_engine.pitch_scale = 0.75 + 0.45 * fast
	_engine.volume_db = -14.0 + 7.0 * fast
	_smoke.initial_velocity_max = 1.4 + 1.4 * fast
	_smoke.gravity = Vector3(0.15, 0.25, 0.5 + 2.6 * fast)


static func environment() -> Environment:
	var e := KvArmoury.environment()
	e.ambient_light_color = Color(0.50, 0.60, 0.80)
	e.ambient_light_energy = 0.22
	if Graphics.tier > 0:
		e.glow_enabled = true
		e.glow_intensity = 0.45
		e.glow_bloom = 0.0
		e.glow_hdr_threshold = 1.0
	return e


## A diesel far below: the plates hum, seven beats in a second. No tone of it stands alone.
static func beat() -> AudioStreamWAV:
	if _beat == null:
		const RATE := 11025
		var n := RATE * 2
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		var raw := PackedFloat32Array()
		raw.resize(n)
		var a := 0.0
		var b := 0.0
		for pass_ in 2:                                      # the second time round joins its own end
			for i in n:
				var s := fposmod(i / float(RATE) * 7.0, 1.0)
				var k := int(i / float(RATE) * 7.0) % 7
				var hit := exp(-s * 5.5) * (0.75 + 0.25 * ((k * 5) % 7) / 6.0)
				a += (rng.randf_range(-1.0, 1.0) - a) * 0.055
				b += (a - b) * 0.12
				raw[i] = b * (0.8 + 5.0 * hit) + (a - b) * 0.35 * hit
		var d := PackedByteArray()
		d.resize(n * 2)
		for i in n:
			d.encode_s16(i * 2, int(clampf(raw[i] * 2.6, -1.0, 1.0) * 32000.0))
		_beat = AudioStreamWAV.new()
		_beat.format = AudioStreamWAV.FORMAT_16_BITS
		_beat.mix_rate = RATE
		_beat.data = d
		_beat.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_beat.loop_end = n
	return _beat


func _water() -> void:
	_sea.shader = preload("res://game/kv/world/ferry/kv_ferry_sea.gdshader")
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(150, 150)
	p.subdivide_width = 60 if Graphics.tier == 0 else 110
	p.subdivide_depth = p.subdivide_width
	m.mesh = p
	m.material_override = _sea
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, SEA, 0)
	outside.add_child(m)
	var lamps := PackedVector4Array()
	for l: Array in LAMPS:
		lamps.append(Vector4(l[0].x, l[0].y - SEA, l[0].z, 1.0))
	for q: Vector3 in QUAY_LAMPS:
		lamps.append(Vector4(q.x, q.y - SEA, q.z, -1.6))         # below 0: it goes with the quay
	lamps.append(Vector4(0, 4.4 - SEA, -3.0, 1.0))
	lamps.append(Vector4(-HOUSE_X, 1.6 - SEA, 13.0, 1.4))
	_sea.set_shader_parameter("lamps", lamps)
	var noise := FastNoiseLite.new()
	noise.seed = 50
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var img := noise.get_seamless_image(256, 256)
	img.generate_mipmaps()
	_sea.set_shader_parameter("noise", ImageTexture.create_from_image(img))


func _make_smoke() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = Vector3(0, 8.8, 13.2)
	p.amount = 26
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0.15, 0.25, 0.5)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.5
	var grow := Curve.new()
	grow.max_value = 4.0
	grow.add_point(Vector2(0, 0.7))
	grow.add_point(Vector2(1, 4.0))
	p.scale_amount_curve = grow
	var g := Gradient.new()
	g.set_color(0, Color(0.10, 0.09, 0.085, 0.0))
	g.set_color(1, Color(0.06, 0.065, 0.075, 0.0))
	g.add_point(0.08, Color(0.11, 0.095, 0.085, 0.34))
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = KvCove.dot()
	q.material = m
	p.mesh = q
	return p


# ---------------------------------------------------------------- the shapes

## Half the deck's width at z.
static func half(z: float) -> float:
	if z >= BOW + 10.0:
		return HALF
	return HALF * pow(maxf(sin(clampf((z - BOW) / 10.0, 0.0, 1.0) * PI * 0.5), 0.0), 0.72)


static func lamps_to_trace() -> Array:
	var c := KvStoredLight.colour_of(2600.0)
	var warm := Vector3(c.r, c.g, c.b)
	var l := LAMPS.map(func(q: Array) -> Array: return [q[0] - Vector3(0, 0.08, 0), warm * q[1], 0.05, q[2]])
	for q: Vector3 in bulbs():
		l.append([q - Vector3(0, 0.09, 0), warm * 14.0, 0.03, 0.0])
	for q: Vector3 in QUAY_LAMPS:
		l.append([q - Vector3(0, 0.12, 0), Vector3(1.25, 0.62, 0.16) * 190.0, 0.06, 1.0])
	l.append([Vector3(-0.45, 0.80, -0.38).normalized(), Vector3(0.42, 0.62, 1.05) * 2.2, 0.01, 4.0])
	l.append([Vector3.ZERO, Vector3(0.10, 0.14, 0.22) * 2.6, 0.0, 3.0])
	return l


## The string of bulbs from the mast to the wheelhouse, two lines.
static func bulbs() -> Array:
	var out := []
	for s: float in [-1.0, 1.0]:
		var line := _line(s)
		for i in range(1, line.size() - 1):
			if i % 2 == 1:
				out.append(line[i] - Vector3(0, 0.10, 0))
	return out


static func _line(s: float) -> Array:
	return KvBuild.hang(MAST + Vector3(0, 5.6, 0), Vector3(s * 3.3, UP + 1.9, HOUSE + 0.1), 0.85, 20)


static func make(tell := false) -> Dictionary:
	var out := {}
	for n: String in PIECES:
		var b := KvBakedBuild.new(PackedByteArray() if tell else KvBakedBuild.read(DIR + n + ".light"), tell)
		if n == "deck":
			_planks(b)
			_side(b)
			_house(b)
			_top(b)
			_gear(b)
		else:
			_quay(b)
		out[n] = {"build": b}
		if not tell:
			out[n].lists = b.lists()
	return out


static func _planks(b: KvBakedBuild) -> void:
	b.on("boards", 1.0, 0.75)
	var z := BOW + 0.05
	while z < STERN - 0.01:
		var step := 0.42 if z < HOUSE else 1.2
		var z1 := minf(z + step, STERN)
		var n := 20
		for i in n:
			var p := []
			for q: Array in [[i, z1], [i + 1, z1], [i + 1, z], [i, z]]:
				var h := half(q[1])
				p.append(Vector3(clampf((q[0] / float(n) * 2.0 - 1.0) * HALF, -h, h), 0, q[1]))
			if absf(p[0].x - p[1].x) + absf(p[2].x - p[3].x) < 0.01 or (z > HOUSE + 1.0 and maxf(absf(p[0].x), absf(p[1].x)) < HOUSE_X - 0.2):
				continue
			for j: int in [0, 2, 1, 0, 3, 2]:
				b.corner(p[j], Vector3.UP, Color(0.78, 0.74, 0.68), Vector2(p[j].z, p[j].x))
			b.count += 2
		z = z1


## Bulwark, rails and the ship's side down to the water.
static func _side(b: KvBakedBuild) -> void:
	for s: float in [-1.0, 1.0]:
		var line := []
		var z := BOW
		while z <= STERN + 0.01:
			line.append(Vector3(s * maxf(half(z), 0.0), 0, z))
			z += 0.35 if z < BOW + 4.0 else 0.75
		for i in line.size() - 1:
			var a: Vector3 = line[i]
			var e: Vector3 = line[i + 1]
			var along := (e - a).normalized()
			var out := along.cross(Vector3.UP) * s * -1.0
			out = out if out.x * s >= 0.0 else -out
			var gate := s > 0.0 and a.z > -1.2 and a.z < 0.4      # the gap people came through, a chain across it
			if not gate:
				b.on("lime_wash", 1.0, 0.25)                    # paint, thick from thirty coats
				b.quad([a, e, e + Vector3(0, 0.62, 0), a + Vector3(0, 0.62, 0)], -out, WHITE)
				b.quad([a + out * 0.03, e + out * 0.03, e + out * 0.03 + Vector3(0, 0.62, 0), a + out * 0.03 + Vector3(0, 0.62, 0)], out, WHITE)
				b.on("teak_door", 1.0, 0.4)
				b.bar(a + Vector3(0, RAIL, 0), e + Vector3(0, RAIL, 0), Vector2(0.11, 0.05), TEAK)
				b.on("enamel", 1.0, 0.2)
				b.bar(a + Vector3(0, 0.64, 0), e + Vector3(0, 0.64, 0), Vector2(0.09, 0.03), WHITE)
				b.bar(a + Vector3(0, 0.84, 0), e + Vector3(0, 0.84, 0), Vector2(0.03, 0.03), WHITE)
			if i % 2 == 0 or gate:
				b.on("enamel", 1.0, 0.2)
				b.bar(a, a + Vector3(0, RAIL, 0), Vector2(0.05, 0.05), WHITE)
				if not gate:
					b.bar(a - out * 0.30, a + Vector3(0, 0.60, 0), Vector2(0.03, 0.05), WHITE)
			b.on("painted_steel", 1.0, 0.1)
			var low := a - out * 0.35 * clampf(1.0 - half(a.z) / HALF, 0.0, 1.0) * 2.0
			var low1 := e - out * 0.35 * clampf(1.0 - half(e.z) / HALF, 0.0, 1.0) * 2.0
			b.quad([low + Vector3(0, SEA - 0.4, 0), low1 + Vector3(0, SEA - 0.4, 0), e + out * 0.03, a + out * 0.03], out, Color(0.16, 0.24, 0.25))
			b.bar(a + out * 0.09 - Vector3(0, 0.18, 0), e + out * 0.09 - Vector3(0, 0.18, 0), Vector2(0.14, 0.16), Color(0.30, 0.22, 0.16))
			if i % 4 == 0 and a.z > BOW + 3.0:               # where water runs off
				b.on("cast_iron", 1.0, 0.1)
				b.span(Vector3(minf(a.x, a.x - s * 0.12), 0.0, a.z), Vector3(maxf(a.x, a.x - s * 0.12), 0.012, a.z + 0.25), IRON)
	b.on("cast_iron")
	for q: Vector3 in KvBuild.hang(Vector3(HALF, 0.95, -1.2), Vector3(HALF, 0.95, 0.4), 0.13, 16):
		b.box(Transform3D(Basis(Vector3.RIGHT, 0.6 + q.z * 40.0), q), Vector3(0.03, 0.05, 0.10), IRON)


static func _pane(b: KvBakedBuild, a: Vector3, u: Vector3, high: float, out: Vector3, c: Color) -> void:
	b.on(KvSheetBuild.WINDOW)
	var p := a - out * 0.05
	b.quad([p, p + u, p + u + Vector3(0, high, 0), p + Vector3(0, high, 0)], out, [c.darkened(0.45), c.darkened(0.35), c, c.darkened(0.08)])


## The saloon: varnished doors, a row of lit windows with round corners, benches along its front.
static func _house(b: KvBakedBuild) -> void:
	var glow := Color(1.0, 0.62, 0.27)
	var front := Vector3(HOUSE_X, 0, HOUSE)
	var holes := [[2.75, 4.25, 0.05, 2.05], [0.45, 1.25, 1.0, 1.95], [1.50, 2.30, 1.0, 1.95], [4.70, 5.50, 1.0, 1.95], [5.75, 6.55, 1.0, 1.95]]
	b.on("lime_wash", 1.0, 0.3)
	b.face(front, Vector3(-2 * HOUSE_X, 0, 0), UP, Vector3(0, 0, -1), holes, WHITE, 0.4)
	b.on("lime_wash", 1.0, 0.3)
	for h: Array in holes:
		b.reveal(front, Vector3(-1, 0, 0), Vector3(0, 0, -1), h, 0.08, WHITE)
	for h: Array in holes.slice(1):
		var a := front + Vector3(-h[0], h[2], 0)
		_pane(b, a, Vector3(-(h[1] - h[0]), 0, 0), h[3] - h[2], Vector3(0, 0, -1), glow)
		_trim(b, a, Vector3(-1, 0, 0), h[1] - h[0], h[3] - h[2], Vector3(0, 0, -1))
	# two doors with round windows, brass at the hands
	for k in 2:
		var x := 0.75 - 0.75 * k
		b.on("teak_door", 1.0, 0.5)
		b.turn = true
		b.sheet(Vector3(x - 0.005, 0.05, HOUSE + 0.06), Vector3(-0.74, 0, 0), Vector3(0, 2.0, 0), Vector3(0, 0, -1), TEAK, 0.5)
		b.turn = false
		var c := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(x - 0.375, 1.52, HOUSE + 0.05))
		b.on("brass", 1.0, 0.4)
		b.turned(c, [[0.145, 0.0], [0.15, 0.03], [0.20, 0.03], [0.21, 0.0]], Color.WHITE, 20)
		b.span(Vector3(x - 0.70 + 0.62 * k, 0.86, HOUSE + 0.02), Vector3(x - 0.64 + 0.62 * k, 1.16, HOUSE + 0.06), Color.WHITE)
		b.on(KvSheetBuild.WINDOW)
		b.turned(c, [[0.0, 0.012], [0.15, 0.012]], glow, 20)
	for s: float in [-1.0, 1.0]:                              # its long sides
		var out := Vector3(s, 0, 0)
		var u := Vector3.UP.cross(out)
		var a := Vector3(s * HOUSE_X, 0, HOUSE if u.z > 0 else STERN)
		var side := []
		for i in 9:
			side.append([0.6 + i * 1.6, 1.6 + i * 1.6, 1.0, 1.95])
		b.on("lime_wash", 1.0, 0.3)
		b.face(a, u * (STERN - HOUSE), UP, out, side, WHITE, 0.8)
		for h: Array in side:
			var p: Vector3 = a + u * h[0] + Vector3(0, h[2], 0)
			_pane(b, p, u * (h[1] - h[0]), h[3] - h[2], out, glow.darkened(0.1))
			_trim(b, p, u, h[1] - h[0], h[3] - h[2], out)
	# below the upper deck: boards, and a lamp over each way in
	b.on("boards", 1.0, 0.1)
	b.sheet(Vector3(-HALF, UP, HOUSE - 0.75), Vector3(2 * HALF, 0, 0), Vector3(0, 0, STERN - HOUSE + 0.75), Vector3.DOWN, WHITE, 0.7)
	b.on("painted_steel", 1.0, 0.2)
	b.span(Vector3(-HALF - 0.05, UP, HOUSE - 0.80), Vector3(HALF + 0.05, UP + 0.16, HOUSE - 0.72), GREEN)
	for s: float in [-1.0, 1.0]:
		b.span(Vector3(minf(s * HALF, s * HALF + s * 0.05), UP, HOUSE - 0.75), Vector3(maxf(s * HALF, s * HALF + s * 0.05), UP + 0.16, STERN), GREEN)
		for i in 6:
			var p := Vector3(s * (HALF - 0.08), 0, HOUSE - 0.6 + i * 3.0)
			b.turned(KvBuild.at(p), [[0.05, UP], [0.045, UP - 0.1], [0.045, 0.1], [0.08, 0.04], [0.08, 0.0]], WHITE, 8)
			for k: float in [-1.0, 1.0]:
				b.bar(p + Vector3(0, UP - 0.55, 0), p + Vector3(0, UP - 0.03, k * 0.5), Vector2(0.03, 0.05), WHITE)
	for l: Array in LAMPS:
		var at: Vector3 = l[0]
		b.on("painted_steel", 1.0, 0.2)
		b.rod([Vector3(at.x, UP, at.z), at + Vector3(0, 0.12, 0)], 0.012, IRON, 5)
		b.on("enamel", 1.0, 0.3)
		b.turned(KvBuild.at(at), [[0.02, 0.15], [0.08, 0.10], [0.20, 0.01], [0.21, -0.01]], GREEN, 14)
		b.turned(KvBuild.at(at), [[0.20, -0.01], [0.07, 0.08], [0.02, 0.12]], Color.WHITE, 14)
		b.on(KvSheetBuild.GLASS)
		b.turned(KvBuild.at(at), [[0.02, 0.04], [0.045, 0.0], [0.045, -0.04], [0.0, -0.08]], Color.WHITE, 8)


static func _trim(b: KvBakedBuild, a: Vector3, u: Vector3, wide: float, high: float, out: Vector3) -> void:
	b.on("teak_door", 1.0, 0.4)
	var p := a + out * 0.012
	b.bar(p, p + u * wide, Vector2(0.07, 0.05), TEAK)
	b.bar(p + Vector3(0, high, 0), p + u * wide + Vector3(0, high, 0), Vector2(0.07, 0.05), TEAK)
	b.bar(p, p + Vector3(0, high, 0), Vector2(0.05, 0.07), TEAK)
	b.bar(p + u * wide, p + u * wide + Vector3(0, high, 0), Vector2(0.05, 0.07), TEAK)
	b.bar(p - out * 0.04 + u * wide * 0.5, p - out * 0.04 + u * wide * 0.5 + Vector3(0, high, 0), Vector2(0.03, 0.03), TEAK)


## The upper deck: rails, the wheelhouse, the funnel, two boats on their davits.
static func _top(b: KvBakedBuild) -> void:
	var y := UP + 0.16
	b.on("boards", 1.0, 0.4)
	b.sheet(Vector3(-HALF, y, STERN), Vector3(2 * HALF, 0, 0), Vector3(0, 0, HOUSE - 0.75 - STERN), Vector3.UP, Color(0.7, 0.66, 0.6), 1.2)
	b.on("enamel", 1.0, 0.2)
	for k: float in [0.42, 0.72, 1.02]:
		b.bar(Vector3(-HALF, y + k, HOUSE - 0.7), Vector3(HALF, y + k, HOUSE - 0.7), Vector2(0.035 if k < 1.0 else 0.06, 0.035), WHITE)
		for s: float in [-1.0, 1.0]:
			b.bar(Vector3(s * HALF, y + k, HOUSE - 0.7), Vector3(s * HALF, y + k, STERN), Vector2(0.035, 0.035), WHITE)
	for i in 13:
		b.bar(Vector3(-HALF + i * HALF / 6.0, y, HOUSE - 0.7), Vector3(-HALF + i * HALF / 6.0, y + 1.02, HOUSE - 0.7), Vector2(0.04, 0.04), WHITE)
	# wheelhouse
	var w: float = WHEEL[2]
	var z0: float = WHEEL[0]
	var z1: float = WHEEL[1]
	var dim := Color(0.62, 0.42, 0.18)
	for q: Array in [[Vector3(w, y, z0), Vector3(-2 * w, 0, 0), Vector3(0, 0, -1), 5], [Vector3(-w, y, z0), Vector3(0, 0, z1 - z0), Vector3(-1, 0, 0), 4], [Vector3(w, y, z1), Vector3(0, 0, z0 - z1), Vector3(1, 0, 0), 4]]:
		var u: Vector3 = q[1].normalized()
		var long: float = q[1].length()
		var each: float = (long - 0.12) / q[3]
		var holes := []
		for i in q[3]:
			holes.append([0.06 + each * i + 0.05, 0.06 + each * (i + 1) - 0.05, 1.05, 1.98])
		b.on("teak_door", 1.0, 0.45)
		b.face(q[0], q[1], 2.35, q[2], holes, TEAK.darkened(0.08), 0.5)
		for h: Array in holes:
			_pane(b, q[0] + u * h[0] + Vector3(0, h[2], 0), u * (h[1] - h[0]), h[3] - h[2], q[2], dim)
	b.on("enamel", 1.0, 0.2)
	b.span(Vector3(-w - 0.3, y + 2.35, z0 - 0.35), Vector3(w + 0.3, y + 2.47, z1 + 0.2), WHITE)
	b.span(Vector3(-w - 0.32, y + 2.33, z0 - 0.37), Vector3(w + 0.32, y + 2.37, z1 + 0.22), GREEN)
	# a lamp that searches, a bell
	b.on("brass", 1.0, 0.4)
	b.turned(Transform3D(Basis(Vector3.RIGHT, -PI / 2 + 0.1), Vector3(0.9, y + 2.85, z0 + 0.3)), [[0.17, 0.16], [0.19, 0.14], [0.17, -0.05], [0.09, -0.16], [0.0, -0.18]], Color.WHITE, 14)
	b.rod([Vector3(0.9, y + 2.45, z0 + 0.3), Vector3(0.9, y + 2.72, z0 + 0.3)], 0.03, Color.WHITE, 6)
	b.turned(KvBuild.at(Vector3(-0.9, y + 2.50, z0 - 0.1)), [[0.0, 0.22], [0.06, 0.20], [0.08, 0.10], [0.12, 0.0], [0.13, -0.02]], Color.WHITE, 12)
	# funnel: buff, a green band, black above
	var f := Vector3(0, y, 13.2)
	b.on("painted_steel", 1.0, 0.25)
	b.turned(KvBuild.at(f), [[0.86, 4.4], [0.86, 3.2], [0.86, 1.7], [0.86, 0.9], [0.90, 0.0]], Color(0.92, 0.62, 0.28), 24)
	b.turned(KvBuild.at(f), [[0.872, 4.5], [0.872, 3.95]], GREEN, 24)
	b.turned(KvBuild.at(f), [[0.70, 5.82], [0.90, 5.82], [0.90, 5.7], [0.862, 5.65], [0.86, 4.5]], Color(0.10, 0.10, 0.10), 24)
	b.on("brass", 1.0, 0.4)
	b.rod([f + Vector3(0, 0.2, -0.95), f + Vector3(0, 5.2, -0.95)], 0.045, Color.WHITE, 7)
	b.turned(KvBuild.at(f + Vector3(0, 5.2, -0.95)), [[0.03, 0.34], [0.085, 0.30], [0.085, 0.05], [0.05, 0.0]], Color.WHITE, 10)
	for s: float in [-1.0, 1.0]:
		b.on("cast_iron")
		b.rod([f + Vector3(0, 3.6, 0), Vector3(s * (HALF - 0.1), y, 9.8)], 0.010, IRON, 3)
		b.rod([f + Vector3(0, 3.6, 0), Vector3(s * (HALF - 0.1), y, 17.0)], 0.010, IRON, 3)
		_boat(b, Vector3(s * (HALF - 0.95), y + 0.45, 13.5), s)
		_cowl(b, Vector3(s * 2.75, y, 8.2), 1.25)


static func _cowl(b: KvBakedBuild, at: Vector3, high: float) -> void:
	b.on("enamel", 1.0, 0.25)
	b.turned(KvBuild.at(at), [[0.17, high], [0.17, high * 0.5], [0.17, 0.1], [0.21, 0.0]], WHITE, 12)
	var mid := at + Vector3(0, high, -0.0)
	var last := []
	for k in 7:                                              # it bends to the front and opens like a horn
		var a := k / 6.0 * PI * 0.5
		var c := mid + Vector3(0, 0.26 * sin(a), -0.26 * (1.0 - cos(a)))
		var r := 0.17 + 0.13 * pow(k / 6.0, 2.0)
		var ring := []
		for i in 12:
			var t := TAU * i / 12.0
			ring.append(c + Vector3(cos(t) * r, 0, 0) + Vector3(0, sin(a), cos(a)) * sin(t) * r)
		if last:
			for i in 12:
				var j := (i + 1) % 12
				b.quad([last[i], last[j], ring[j], ring[i]], ((last[i] + ring[j]) * 0.5 - c).normalized(), WHITE)
				if k > 4:
					b.quad([last[i], last[j], ring[j], ring[i]], (c - (last[i] + ring[j]) * 0.5).normalized(), Color(0.75, 0.20, 0.13))
		last = ring


## A boat under its cover, on two davits.
static func _boat(b: KvBakedBuild, at: Vector3, s: float) -> void:
	const L := 2.7
	b.on("teak_door", 1.0, 0.3)
	var rings := []
	for i in 13:
		var k := i / 12.0 * 2.0 - 1.0
		var w := 0.78 * pow(maxf(1.0 - k * k * k * k, 0.0), 0.6) * (1.0 - 0.25 * k * k) + 0.02
		var up := 0.18 * k * k
		var ring := []
		for j in 7:
			var a := PI * j / 6.0
			ring.append(at + Vector3(-cos(a) * w, 0.62 + up - sin(a) * (0.62 - 0.2 * k * k), k * L))
		rings.append(ring)
	for i in 12:
		for j in 6:
			var m: Vector3 = (rings[i][j] + rings[i + 1][j + 1]) * 0.5
			b.quad([rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1]], (m - (at + Vector3(0, 0.55, m.z - at.z))).normalized(), WHITE if j in [0, 5] else TEAK)
	b.on("lime_wash", 1.0)                                   # canvas over a ridge
	for i in 12:
		for q: Array in [[0, -1.0], [6, 1.0]]:
			var r0: Vector3 = (rings[i][0] + rings[i][6]) * 0.5 + Vector3(0, 0.24, 0)
			var r1: Vector3 = (rings[i + 1][0] + rings[i + 1][6]) * 0.5 + Vector3(0, 0.24, 0)
			b.quad([rings[i][q[0]], rings[i + 1][q[0]], r1, r0], Vector3(q[1] * 0.4, 0.9, 0).normalized(), Color(0.42, 0.44, 0.38, 0.0))
	b.on("painted_steel", 1.0, 0.2)
	for z: float in [-1.9, 1.9]:
		var l := []
		for k in 7:
			var a := PI * 0.5 * k / 6.0
			l.append(Vector3(at.x + s * 0.98 - s * 0.9 * (1.0 - cos(a)), at.y + 1.15 + 0.65 * sin(a), at.z + z))
		b.rod([Vector3(at.x + s * 0.98, at.y - 0.45, at.z + z)] + l, 0.045, WHITE, 6)
		b.rod([l[-1], Vector3(l[-1].x, at.y + 0.85, at.z + z)], 0.012, TEAK, 4)


## What stands on the open deck. The middle stays free.
static func _gear(b: KvBakedBuild) -> void:
	# the mast, its light and the two lines of bulbs
	b.on("teak_door", 1.0, 0.3)
	b.turned(KvBuild.at(MAST), [[0.0, 8.0], [0.055, 7.95], [0.07, 6.0], [0.10, 3.0], [0.12, 0.5], [0.12, 0.0]], TEAK, 12)
	b.on("painted_steel", 1.0, 0.2)
	b.turned(KvBuild.at(MAST), [[0.13, 0.5], [0.17, 0.42], [0.17, 0.06], [0.24, 0.0]], GREEN, 12)
	b.on("teak_door", 1.0, 0.2)
	b.bar(MAST + Vector3(-1.3, 5.7, 0), MAST + Vector3(1.3, 5.7, 0), Vector2(0.07, 0.07), TEAK)
	b.on("cast_iron")
	for s: float in [-1.0, 1.0]:
		b.rod([MAST + Vector3(0, 7.0, 0), Vector3(s * half(-6.0), RAIL, -6.0)], 0.010, IRON, 3)
		b.rod([MAST + Vector3(0, 7.0, 0), Vector3(s * half(-10.6), RAIL, -10.6)], 0.010, IRON, 3)
		b.on("bakelite")
		b.rod(_line(s), 0.007, Color(0.35, 0.35, 0.35), 3)
		b.on("cast_iron")
	for q: Vector3 in bulbs():
		b.on("bakelite")
		b.turned(KvBuild.at(q), [[0.012, 0.10], [0.02, 0.06], [0.02, 0.0]], Color(0.4, 0.4, 0.4), 6)
		b.on(KvSheetBuild.GLASS)
		b.turned(KvBuild.at(q), [[0.018, 0.0], [0.035, -0.03], [0.035, -0.06], [0.0, -0.085]], Color.WHITE, 8)
	# winch and anchor chain at the bow
	b.on("cast_iron", 1.0, 0.2)
	var w := Vector3(0, 0, -11.1)
	b.span(w + Vector3(-0.55, 0, -0.35), w + Vector3(0.55, 0.12, 0.35), IRON)
	for s: float in [-1.0, 1.0]:
		b.span(w + Vector3(s * 0.42 - 0.04, 0.1, -0.22), w + Vector3(s * 0.42 + 0.04, 0.62, 0.22), IRON)
		b.turned(Transform3D(Basis(Vector3.BACK, PI / 2 * s), w + Vector3(-s * 0.46, 0.48, 0)), [[0.0, 0.26], [0.15, 0.25], [0.15, 0.20], [0.09, 0.14], [0.14, 0.02], [0.14, 0.0]], IRON, 12)
	b.turned(Transform3D(Basis(Vector3.BACK, PI / 2), w + Vector3(0.40, 0.48, 0)), [[0.16, 0.80], [0.16, 0.0]], RUSTY, 14)
	for i in 9:
		b.box(Transform3D(Basis(Vector3.BACK, i * 1.57) * Basis(Vector3.RIGHT, 0.2), w + Vector3(0.12, 0.62 - 0.055 * i, -0.18 - 0.09 * i)), Vector3(0.06, 0.03, 0.12), RUSTY)
	for q: Vector3 in [Vector3(-3.9, 0, -5.0), Vector3(3.9, 0, -5.0), Vector3(-1.9, 0, -11.2), Vector3(1.9, 0, -11.2), Vector3(4.1, 0, 4.4), Vector3(-4.1, 0, 4.4)]:
		for d: float in [-0.17, 0.17]:                          # bollards in pairs
			b.turned(KvBuild.at(q + Vector3(0, 0, d)), [[0.0, 0.40], [0.10, 0.39], [0.115, 0.35], [0.085, 0.29], [0.085, 0.04]], IRON, 10)
		b.span(q + Vector3(-0.13, 0, -0.32), q + Vector3(0.13, 0.05, 0.32), IRON)
	# benches with their backs to the sea
	for s: float in [-1.0, 1.0]:
		for z: float in [-2.6 if s < 0.0 else -3.1, 2.4]:
			_bench(b, Vector3(s * (HALF - 0.42), 0, z), s)
	for s: float in [-1.0, 1.0]:                              # life rings on the rail of the upper deck
		_life_ring(b, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(s * 2.6, UP + 0.72, HOUSE - 0.78)))
		_cowl(b, Vector3(s * 4.05, 0, 5.3), 1.0)


static func _bench(b: KvBakedBuild, at: Vector3, s: float) -> void:
	const L := 1.05
	b.on("painted_steel", 1.0, 0.1)
	for z: float in [-L + 0.1, 0.0, L - 0.1]:
		b.bar(at + Vector3(-s * 0.2, 0, z), at + Vector3(-s * 0.2, 0.42, z), Vector2(0.05, 0.03), IRON)
		b.bar(at + Vector3(s * 0.2, 0, z), at + Vector3(s * 0.30, 0.86, z), Vector2(0.05, 0.03), IRON)
		b.bar(at + Vector3(-s * 0.22, 0.42, z), at + Vector3(s * 0.24, 0.42, z), Vector2(0.03, 0.05), IRON)
	b.on("teak_door", 1.0, 0.5)
	for k in 5:
		b.span(at + Vector3(-0.23 + 0.092 * k, 0.44, -L), at + Vector3(-0.155 + 0.092 * k, 0.47, L), TEAK)
	for k in 3:
		var y := 0.56 + 0.11 * k
		b.box(Transform3D(Basis(Vector3.BACK, -s * 0.2), at + Vector3(s * (0.215 + 0.02 * k), y, 0)), Vector3(0.022, 0.09, 2 * L), TEAK)


static func _life_ring(b: KvBakedBuild, where: Transform3D) -> void:
	b.on("lime_wash", 1.0, 0.2)
	for i in 24:
		var c := Color(0.80, 0.22, 0.09, 0.0) if i % 6 < 3 else Color(0.88, 0.86, 0.78, 0.0)
		for j in 8:
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a0: float = TAU * e[0] / 24.0
				var t0: float = TAU * e[1] / 8.0
				q.append(where * Vector3(cos(a0) * (0.27 + 0.065 * cos(t0)), 0.05 * sin(t0), sin(a0) * (0.27 + 0.065 * cos(t0))))
			var a := TAU * (i + 0.5) / 24.0
			var t := TAU * (j + 0.5) / 8.0
			b.quad(q, (where.basis * Vector3(cos(a) * cos(t), sin(t), sin(a) * cos(t))).normalized(), c)


## The quay it lies at: old stone with an iron edge, lamp posts, sheds without a light.
static func _quay(b: KvBakedBuild) -> void:
	const Y := 0.15
	const Z0 := -70.0
	const Z1 := 40.0
	b.on("slab", 1.0, 0.7)
	b.sheet(Vector3(QUAY_X, Y, Z1), Vector3(10.0, 0, 0), Vector3(0, 0, Z0 - Z1), Vector3.UP, Color(0.80, 0.78, 0.74), 1.3)
	b.on("grindstone")
	b.sheet(Vector3(QUAY_X, SEA - 0.6, Z0), Vector3(0, 0, Z1 - Z0), Vector3(0, Y - SEA + 0.6, 0), Vector3(-1, 0, 0), Color(0.62, 0.62, 0.56), 2.0)
	b.on("cast_iron", 1.0, 0.2)
	b.span(Vector3(QUAY_X - 0.05, Y - 0.12, Z0), Vector3(QUAY_X + 0.22, Y + 0.02, Z1), IRON)
	for i in 11:
		var p := Vector3(QUAY_X + 0.75, Y, -66.0 + i * 10.0)
		b.turned(KvBuild.at(p), [[0.0, 0.52], [0.16, 0.50], [0.19, 0.44], [0.12, 0.34], [0.13, 0.06], [0.22, 0.0]], IRON, 12)
		for s: float in [-1.0, 1.0]:                          # tyres that hang before the stone
			var c := Vector3(QUAY_X - 0.12, -0.75, p.z + s * 2.6)
			b.turned(Transform3D(Basis(Vector3.BACK, PI / 2), c), [[0.20, 0.09], [0.36, 0.10], [0.40, 0.05], [0.40, -0.05], [0.36, -0.10], [0.20, -0.09]], Color(0.12, 0.12, 0.12), 14)
	for i in 9:
		var at := Vector3(QUAY_LAMPS[0].x, Y, -67.0 + i * 12.0)
		b.on("cast_iron", 1.0, 0.2)
		b.turned(KvBuild.at(at), [[0.035, 3.7], [0.05, 2.0], [0.06, 0.7], [0.11, 0.6], [0.12, 0.1], [0.17, 0.0]], GREEN, 10)
		b.turned(KvBuild.at(Vector3(at.x, 3.4, at.z)), [[0.03, 0.34], [0.10, 0.27], [0.30, 0.08], [0.31, 0.05]], GREEN, 14)
		b.on("enamel", 1.0, 0.3)
		b.turned(KvBuild.at(Vector3(at.x, 3.4, at.z)), [[0.30, 0.05], [0.09, 0.22], [0.02, 0.30]], Color.WHITE, 14)
		b.on(KvSheetBuild.GLASS)
		b.turned(KvBuild.at(Vector3(at.x, 3.4, at.z)), [[0.03, 0.12], [0.07, 0.04], [0.07, -0.02], [0.0, -0.09]], Color.WHITE, 10)
	for i in 6:                                              # sheds: brick, iron doors, a tin roof
		var z := -66.0 + i * 18.0
		var x := QUAY_X + 8.0
		b.on("brick")
		b.face(Vector3(x, Y, z), Vector3(0, 0, 15.0), 5.2, Vector3(-1, 0, 0), [[5.6, 9.4, 0.0, 3.4], [1.6, 3.0, 2.4, 3.6], [12.0, 13.4, 2.4, 3.6]], Color(0.82, 0.74, 0.66), 1.7)
		for e: Array in [[z, -1.0], [z + 15.0, 1.0]]:
			b.sheet(Vector3(x if e[1] > 0.0 else x + 8.0, Y, e[0]), Vector3(8.0 * e[1], 0, 0), Vector3(0, 5.2 - Y, 0), Vector3(0, 0, e[1]), Color(0.82, 0.74, 0.66), 2.0)
			b.tri(Vector3(x, 5.2, e[0]), Vector3(x + 8.0, 5.2, e[0]), Vector3(x + 4.0, 7.2, e[0]), Vector3(0, 0, e[1]), Color(0.82, 0.74, 0.66))
		b.on("rusted_tin")
		b.sheet(Vector3(x + 0.25, Y, z + 5.6), Vector3(0, 0, 3.8), Vector3(0, 3.4, 0), Vector3(-1, 0, 0), Color(0.6, 0.7, 0.68), 1.7)
		b.sheet(Vector3(x - 0.5, 5.2, z - 0.4), Vector3(0, 0, 15.8), Vector3(4.0, 1.9, 0), Vector3(-1.9, 4.0, 0).normalized(), Color(0.7, 0.66, 0.62), 2.2)
		b.on(KvSheetBuild.WINDOW)
		for u: float in [1.6, 12.0]:
			b.quad([Vector3(x + 0.2, Y + 2.4, z + u), Vector3(x + 0.2, Y + 2.4, z + u + 1.4), Vector3(x + 0.2, Y + 3.6, z + u + 1.4), Vector3(x + 0.2, Y + 3.6, z + u)], Vector3(-1, 0, 0), Color(1.0, 0.7, 0.4).darkened(0.25) if i == 3 and u > 5.0 else Color(0.02, 0.03, 0.045))


static func _things(b: KvBuild) -> void:
	for q: Array in [["rope_coil", Vector3(-3.25, 0, -5.6), 0.3, 1.3], ["rope_coil", Vector3(3.3, 0, -6.1), 1.3, 1.1], ["crate", Vector3(-4.0, 0, 0.0), 0.2, 1.1], ["crate", Vector3(-4.0, 0.3, 0.02), 0.5, 1.0], ["sack", Vector3(-3.9, 0, 0.75), 0.9, 1.6], ["trunk", Vector3(3.75, 0, 0.95), 1.5, 1.0],
		["bucket", Vector3(1.6, 0, 5.6), 0.0, 1.0], ["fish_crate", Vector3(-1.9, 0, 5.5), 0.1, 1.0], ["bag", Vector3(4.0, 0.47, 2.0), 1.3, 1.0], ["umbrella", Vector3(-4.05, 0.50, 2.9), 0.1, 1.0]]:
		b.thing(q[0], Transform3D(Basis(Vector3.UP, q[2]).scaled(Vector3.ONE * q[3]), q[1]), 900)


## The two ropes to the quay.
static func _ropes(b: KvBuild) -> void:
	b.uv2 = Vector2(KvBuild.WOVEN, 0)
	for q: Array in [[Vector3(3.9, 0.30, -5.0), Vector3(QUAY_X + 0.75, 0.42, -6.0)], [Vector3(4.1, 0.30, 4.4), Vector3(QUAY_X + 0.75, 0.42, 4.0)]]:
		var mid: Vector3 = Vector3(HALF + 0.02, 0.63, lerpf(q[0].z, q[1].z, 0.35))
		b.rod([q[0], mid], 0.022, Color(0.36, 0.30, 0.20, 0.9), 6)
		b.rod(KvBuild.hang(mid, q[1], 0.12, 7), 0.022, Color(0.36, 0.30, 0.20, 0.9), 6)
