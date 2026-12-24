class_name KvCover
extends Node3D
## Cover that breaks (K-33): wood splinters along its grain, tin is torn open, plaster falls off in plates, bricks break out,
## panes crack and come down, cloth gets holes. Holes stay, pieces fall with weight and stay where they land.
##   var cover := KvCover.new(); cover.setup(lane, storm); add_child(cover)
##   cover.shot(from, way, hit, 1.0)         # hit: as KvGuns.trace() gives it. 1 a revolver, 2 a rifle, 0.35 one ball of a shotgun
##   KvCover.stops(kind, thick)              # how much of a bullet is left behind something. Nobody asks it yet: that's a rule
## One draw for all holes, one for each shape of piece, one for the panes. It only looks and sounds: nothing here has a body
## and nothing decides anything. What breaks comes from the shots alone, in their order, so whoever saw the same shots sees the same holes.

signal broke(kind: String, at: Vector3)

const MOST := [160, 256, 320]            ## holes at once: weak, middle, strong phone. The oldest small one goes first
## kind → [the hole, how wide m, the broken place, how wide m, weight of shots within `near` m until it breaks, near]
const WAYS := {
	"wood": [0, 0.13, 1, 0.34, 3.0, 0.17],
	"tin": [2, 0.12, 3, 0.24, 4.0, 0.13],
	"plaster": [4, 0.13, 5, 0.46, 2.0, 0.26],
	"brick": [6, 0.09, 7, 0.40, 4.0, 0.18],
	"stone": [8, 0.10, -1, 0.0, 0.0, 0.0],
	"cloth": [9, 0.05, -1, 0.0, 0.0, 0.0],
	"glazed": [10, 0.04, -1, 0.0, 0.0, 0.0],
}
const GROWS := 1.32                      ## a broken place gets that much wider, twice
## [dust, its colour, bits, their colour, sparks]
const FLIES := {
	"wood": [5, Color(0.50, 0.40, 0.28, 0.22), 12, Color(0.52, 0.36, 0.20), 0],
	"tin": [2, Color(0.45, 0.42, 0.40, 0.14), 3, Color(0.45, 0.44, 0.43), 12],
	"plaster": [12, Color(0.66, 0.62, 0.55, 0.40), 10, Color(0.62, 0.57, 0.48), 0],
	"brick": [11, Color(0.52, 0.27, 0.18, 0.40), 11, Color(0.46, 0.17, 0.09), 0],
	"stone": [8, Color(0.52, 0.52, 0.50, 0.32), 8, Color(0.36, 0.36, 0.35), 5],
	"cloth": [3, Color(0.60, 0.58, 0.54, 0.16), 4, Color(0.55, 0.52, 0.47), 0],
	"glazed": [2, Color(0.60, 0.60, 0.58, 0.16), 9, Color(0.66, 0.64, 0.58), 0],
	"glass": [0, Color.WHITE, 12, Color(0.55, 0.66, 0.64), 0],
}
const SOUNDS := {"wood": ["wood", 1.5], "tin": ["clang", 1.2], "plaster": ["thud", 1.3], "brick": ["brick", 1.2], "stone": ["ping", 0.8], "cloth": ["cloth", 1.9], "glazed": ["ping", 1.4], "glass": ["glass", 1.5]}
const PIECES := {"plaster": 18, "brick": 12, "wood": 12, "glass": 24}
## Of a bullet's force, what 1 cm of it takes away.
const TAKES := {"cloth": 0.0, "glass": 0.10, "tin": 1.4, "wood": 0.11, "plaster": 0.05, "brick": 0.09, "stone": 0.14, "glazed": 0.2}

class Spot:
	var kind := ""
	var at := Vector3.ZERO
	var normal := Vector3.UP
	var weight := 0.0
	var small: Array[int] = []           ## places of its holes
	var broken := -1                     ## place of the broken piece
	var stage := 0

var skins: KvSkins
var panes: KvPanes                       ## these come with setup(): a night that is only calculated has none
var pieces: KvPieces
var holes := 0                           ## shots that left something, since the night began
var marks: MultiMeshInstance3D
var plates: MultiMeshInstance3D          ## where plaster fell off: the same places, solid
var skin: ShaderMaterial
var plate_skin: ShaderMaterial
var _storm: KvStorm
var _spots: Array[Spot] = []
var _next := 0
var _busy: Spot                          ## the place that is being hit right now
var _places: Array[Transform3D] = []
var _who: Array = []                     ## for each place: whose hole lies there, or null
var _solid := {}                         ## place → is it one of the plates?
var _moves := {}                         ## place → [what it sits on, where on it]
var _pool := {}                          ## kind → [piece numbers], and how many were let go
var _went := {}
var _drawing: Array[int] = []            ## piece → which drawing it belongs to
var _puffs := {}
var _bits: Array = []
var _sparks: Array = []
var _voices: Array[AudioStreamPlayer3D] = []
var _voice := 0
var _heard := 0


## How much of a bullet of a revolver (1) comes out behind `thick` metres of something, 0 to 1.
static func stops(kind: String, thick: float, weight := 1.0) -> float:
	return clampf(1.0 - float(TAKES.get(kind, 0.1)) * thick * 100.0 / maxf(weight, 0.1), 0.0, 1.0)


func setup(lane: KvLane, storm: KvStorm = null) -> void:
	name = "Cover"
	panes = KvPanes.new()
	pieces = KvPieces.new()
	marks = MultiMeshInstance3D.new()
	plates = MultiMeshInstance3D.new()
	skin = ShaderMaterial.new()
	plate_skin = ShaderMaterial.new()
	_storm = storm
	skins = KvSkins.new(lane)
	if DisplayServer.get_name() != "headless":                       # a server draws no holes
		skins.load_shapes()
	skin.shader = preload("res://game/kv/world/cover/kv_cover_marks.gdshader")
	plate_skin.shader = KvShaders.with(skin.shader, "#define KV_PLATE")
	var many: int = MOST[clampi(Graphics.tier, 0, 2)]
	for d: Array in [[marks, skin], [plates, plate_skin]]:
		var m: ShaderMaterial = d[1]
		m.set_shader_parameter("brick_colour", KvSurfaces._picture(KvSurfaces.DIR + "brick_colour.webp"))
		m.set_shader_parameter("brick_form", KvSurfaces._picture(KvSurfaces.DIR + "brick_form.webp"))
		m.set_shader_parameter("grain_tex", KvSurfaces.material("brick").get_shader_parameter("grain_tex"))
		KvFog.join(m)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = QuadMesh.new()
		mm.instance_count = many
		mm.visible_instance_count = 0
		mm.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(180, 50, 60))
		var x: MultiMeshInstance3D = d[0]
		x.multimesh = mm
		x.material_override = m
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		x.visible = false
		add_child(x)
	_places.resize(many)
	_places.fill(KvPieces.NOWHERE)
	_who.resize(many)
	pieces.coloured = true
	add_child(pieces)
	for kind: String in PIECES:
		_pool[kind] = []
		_went[kind] = 0
		var shapes := KvCoverShapes.of(kind)
		for i in PIECES[kind]:
			var s: Array = shapes[i % shapes.size()]
			_pool[kind].append(pieces.lay(s[0], s[1], KvPieces.NOWHERE))
			_drawing.append((pieces._drawn[s[0]] as Node).get_index())
	for d: MultiMeshInstance3D in pieces._drawn.values():
		d.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(180, 50, 60))
		d.visible = false
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pieces.hit.connect(_lands)
	panes.setup(lane)
	panes.falls.connect(_pane_falls)
	add_child(panes)


func _ready() -> void:
	KvRuinSounds.make()
	for i in 6:
		var v := AudioStreamPlayer3D.new()
		v.bus = KvSound.WORLD
		v.unit_size = 7.0
		v.max_distance = 45.0
		add_child(v)
		_voices.append(v)
	for i in 5:
		_puffs[i] = _emitter(12, 0.8, QuadMesh.new(), KvCoverShapes.dust())
		_bits.append(_emitter(12, 0.9, KvCoverShapes.crumb(), KvCoverShapes.plain()))
		_sparks.append(_emitter(12, 0.28, KvCoverShapes.spark(), KvCoverShapes.glow()))


func _exit_tree() -> void:
	skins.finish()
	KvRuinSounds.finish()


## It gets wet with the houses.
func rain(wet: float) -> void:
	skin.set_shader_parameter("wet", wet)
	plate_skin.set_shader_parameter("wet", wet)
	panes.rain(wet)


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		skins.look_from(cam.global_position)
	for i: int in _moves.keys():
		var on: Node3D = _moves[i][0] if is_instance_valid(_moves[i][0]) else null
		if on == null or not on.is_inside_tree():
			_clear(i)
		elif _moves[i][2] != on.global_transform:
			_moves[i][2] = on.global_transform
			_lay(i, on.global_transform * _moves[i][1])


# ---------------------------------------------------------------- a shot

## Everything a bullet does on its way. `hit` says where it ends; a wall there is only a plain block, the skins know better.
func shot(from: Vector3, way: Vector3, hit: Dictionary, weight := 1.0) -> Array:
	var met := []
	var far := from.distance_to(hit.at)                                # hit.far counts from the eye, a bullet leaves the muzzle
	if _storm:
		_storm.shot(from, way, far)
	met.append_array(panes.shot(from, way, far, weight))
	for p: Dictionary in met:
		_answer("glass", p.at, p.normal, weight)
	var last := -9.0
	var there := false
	var wall: bool = hit.get("wall", true)
	for s: Dictionary in skins.along(from, way, far + (0.30 if wall else 0.0)):
		if s.far - last < 0.03:                                      # two skins of the same thing
			continue
		last = s.far
		there = there or s.far > far - 0.30
		mark(s.kind, s.at, s.normal, s.grain, s.colour, weight, way)
		met.append(s)
	if wall and not there:
		var s := _block(from, way, far)
		if s.kind == "" or s.get("crate", false) and hit.normal.y > 0.7:      # an open crate has no top
			return met
		s.at = hit.at
		s.normal = hit.normal
		mark(s.kind, hit.at, hit.normal, Vector3.UP.cross(hit.normal), s.colour, weight, way, s.get("on"))
		met.append(s)
	return met


func _block(from: Vector3, way: Vector3, far: float) -> Dictionary:
	if is_inside_tree():
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * (far + 0.05), 1))
		if not h.is_empty():
			var out := skins.of_body(h.collider, h.shape)
			if h.collider is AnimatableBody3D:
				out.on = h.collider
			return out
	return skins.of_body(null, 0)


## One hole, and perhaps the one that breaks it.
func mark(kind: String, at: Vector3, normal: Vector3, grain: Vector3, colour: Color, weight: float, way: Vector3, on: Node3D = null) -> void:
	var w: Array = WAYS.get(kind, WAYS.stone)
	holes += 1
	var own := _number(at)
	var spot := _spot(kind, at, normal, w[5])
	spot.weight += weight
	_busy = spot
	_answer(kind, at, normal, weight)
	var size: float = w[1] * lerpf(0.72, 1.25, own) * (1.0 if weight >= 1.0 else 0.75) * (1.2 if weight > 1.5 else 1.0)
	var base := _facing(normal, grain, 0.0 if kind in ["wood", "brick"] else own * TAU)
	if spot.broken >= 0 and at.distance_to(spot.at) < float(w[3]) * 0.33 * pow(GROWS, spot.stage):
		pass                                                         # there is nothing left to make a hole in
	else:
		spot.small.append(_put(w[0], size, base, at, colour, own, spot, on))
	if w[2] < 0:
		return
	var needs: float = w[4] * [1.0, 2.2, 3.8, 1e9][spot.stage]
	if spot.weight < needs:
		return
	spot.stage += 1
	if spot.stage == 1:
		var mid := Vector3.ZERO                                      # the middle of its holes
		for i in spot.small:
			mid += _places[i].origin
		if not spot.small.is_empty() and on == null:
			spot.at = mid / spot.small.size()
	var wide: float = w[3] * lerpf(0.85, 1.15, own) * pow(GROWS, spot.stage - 1)
	for i in spot.small.duplicate():                                 # they went with the piece
		if _places[i].origin.distance_to(spot.at) < wide * 0.42:
			_clear(i)
	var straight := _facing(normal, grain if kind == "wood" else Vector3.UP.cross(normal), 0.0)
	if kind != "wood" and kind != "tin" and on == null:              # it breaks off beside an edge, not across it
		var e := _ends(straight, spot.at, wide * 0.5)
		spot.at += (straight.x * (e.y - e.x) + straight.y * (e.w - e.z)) / 7.0 * wide * 0.42
	if spot.broken >= 0:
		_clear(spot.broken)
	spot.broken = _put(w[2], wide, straight, spot.at, colour, own, spot, on)
	_fall(kind, spot.at, normal, straight, wide, own, colour)
	broke.emit(kind, spot.at)


func _spot(kind: String, at: Vector3, normal: Vector3, near: float) -> Spot:
	if near > 0.0:
		for s in _spots:
			if s.kind == kind and s.normal.dot(normal) > 0.8 and s.at.distance_to(at) < near * pow(GROWS, maxi(s.stage - 1, 0)):
				return s
	var s := Spot.new()
	s.kind = kind
	s.at = at
	s.normal = normal
	if near > 0.0:
		_spots.append(s)
	return s


## x along the grain, y up on the wall, z out of it.
static func _facing(normal: Vector3, grain: Vector3, turn: float) -> Basis:
	var x := grain - normal * grain.dot(normal)
	if x.length() < 0.001:
		x = normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT)
	x = x.normalized()
	var y := normal.cross(x)
	if y.y < -0.1:                                                   # bricks lie the right way up
		x = -x
		y = -y
	return Basis(x, y, normal) * Basis(Vector3.BACK, turn)


## A number of its own from the place alone: the same on every phone.
static func _number(at: Vector3) -> float:
	return fposmod(sin(snappedf(at.x, 0.01) * 127.1 + snappedf(at.y, 0.01) * 311.7 + snappedf(at.z, 0.01) * 74.7) * 43758.5453, 1.0)


func _put(kind: int, wide: float, base: Basis, at: Vector3, colour: Color, own: float, spot: Spot, on: Node3D) -> int:
	var i := _next
	for k in _who.size():                                      # broken places stay longest
		i = (_next + k) % _who.size()
		if _who[i] == null or (_who[i] as Spot).broken != i:
			break
	_next = (i + 1) % _who.size()
	_clear(i)
	_who[i] = spot
	var ends := _ends(base, at, wide * 0.5) if on == null else Vector4i(7, 7, 7, 7)
	var t := Transform3D(base.scaled_local(Vector3(wide, wide, 1.0)), at)
	_solid[i] = kind == WAYS.plaster[2]
	var drawn := plates if _solid[i] else marks
	var mm := drawn.multimesh
	drawn.visible = true
	_lay(i, t)
	mm.set_instance_color(i, colour.srgb_to_linear())
	mm.set_instance_custom_data(i, Color(kind + 16 * ends.x + 128 * ends.y, wide, own, ends.z + 8 * ends.w))
	mm.visible_instance_count = maxi(mm.visible_instance_count, i + 1)
	if on:
		_moves[i] = [on, on.global_transform.affine_inverse() * t, on.global_transform]
	return i


## How far the surface goes on to the left, right, down and up, in eighths of `reach` less one: no hole hangs in the air beside a narrow board.
func _ends(base: Basis, at: Vector3, reach: float) -> Vector4i:
	var out := Vector4i(7, 7, 7, 7)
	if not skins.has_near(at):
		return out
	for k in 4:
		var d: Vector3 = [-base.x, base.x, -base.y, base.y][k]
		if skins.there(at + d * reach * 0.96, base.z):
			continue
		var lo := 0
		var hi := 7
		while lo < hi:                                               # where does it end?
			var mid := (lo + hi + 1) / 2
			if skins.there(at + d * reach * (mid + 1) / 8.0, base.z):
				lo = mid
			else:
				hi = mid - 1
		out[k] = lo
	return out


func _clear(i: int) -> void:
	if _who[i] != null:
		var s: Spot = _who[i]
		s.small.erase(i)
		if s.broken == i:
			s.broken = -1
		if s.small.is_empty() and s.broken < 0 and not _busy == s:       # nothing of it is left to see
			_spots.erase(s)
	_who[i] = null
	_moves.erase(i)
	if _places[i] != KvPieces.NOWHERE:
		_lay(i, KvPieces.NOWHERE)


func _lay(i: int, t: Transform3D) -> void:
	_places[i] = t
	(plates if _solid.get(i, false) else marks).multimesh.set_instance_transform(i, t)


# ---------------------------------------------------------------- what flies and falls

func _fall(kind: String, at: Vector3, normal: Vector3, base: Basis, wide: float, own: float, colour: Color) -> void:
	if not _pool.has(kind) or not is_inside_tree():
		return
	var many: int = {"plaster": 4, "brick": 2, "wood": 2}[kind]
	for i in many:
		var a := own * TAU + TAU * i / many
		var p := at + (base.x * cos(a) + base.y * sin(a)) * wide * 0.2 + normal * 0.035
		_let_go(kind, Transform3D(base, p), normal * (0.18 + 0.42 * fposmod(own * 7.0 + i * 0.37, 1.0)) + base.x * cos(a) * 0.3 + Vector3.UP * 0.1,
			base.x * (1.5 + 2.0 * fposmod(own * 5.0 + i * 0.61, 1.0)) + normal * (a - PI) * 0.6,
			Color.WHITE.lerp(colour * (1.0 / maxf(maxf(colour.r, colour.g), maxf(colour.b, 0.3))), 0.6 if kind == "plaster" else 0.25) * (0.80 + 0.35 * fposmod(own * 3.0 + i * 0.7, 1.0)))
	_say("splinter" if kind == "wood" else kind, at, 2.0, 0.85)
	_blow(_puffs.values(), at, normal, FLIES[kind][1], 12, 1.7)


func _let_go(kind: String, where: Transform3D, speed: Vector3, spin: Vector3, colour := Color.WHITE) -> void:
	var list: Array = _pool[kind]
	var i: int = list[_went[kind] % list.size()]
	_went[kind] += 1
	pieces.take_back(i, where)
	(pieces.get_child(_drawing[i]) as Node3D).visible = true
	pieces.paint(i, Color(colour.r, colour.g, colour.b, 1.0))
	pieces.let_go(i, speed, spin)


func _pane_falls(where: Transform3D, size: Vector2, way: Vector3) -> void:
	if not is_inside_tree():
		return
	for i in 12:
		var own := _number(where.origin + Vector3(i, 0, 0))
		var other := _number(where.origin + Vector3(0, i, 0))
		var p := where * Vector3((own - 0.5) * size.x * 0.8, (other - 0.5) * size.y * 0.8, 0.0)
		_let_go("glass", Transform3D(where.basis * Basis(Vector3.BACK, own * TAU), p), way * (0.3 + 0.9 * own) + Vector3.UP * 0.1, where.basis.x * (other - 0.5) * 5.0)
	_say("glass", where.origin, 4.0, 0.9)


func _lands(speed: float, at: Vector3) -> void:
	if Time.get_ticks_msec() - _heard > 60 and speed > 1.2:
		_heard = Time.get_ticks_msec()
		_say("brick", at, -12.0 + minf(speed, 5.0) * 1.5, 1.5)


func _answer(kind: String, at: Vector3, normal: Vector3, weight: float) -> void:
	if not is_inside_tree() or _voices.is_empty():
		return
	var f: Array = FLIES[kind]
	if f[0] > 0:
		_blow(_puffs.values(), at, normal, f[1], ceili(f[0] * minf(weight, 1.0)), 1.0)
	_blow(_bits, at, normal, f[3], ceili(f[2] * minf(weight, 1.0)), 1.0)
	if f[4] > 0:
		_blow(_sparks, at, normal, Color(1.0, 0.72, 0.36), ceili(f[4] * minf(weight, 1.0)), 1.0)
	if weight >= 0.9 or _next % 3 == 0:
		_say(SOUNDS[kind][0], at, -5.0, SOUNDS[kind][1])


var _turns := {}

func _blow(list: Array, at: Vector3, out: Vector3, colour: Color, many: int, size: float) -> void:
	if list.is_empty():
		return
	var key: int = (list[0] as Node).get_instance_id()
	_turns[key] = (int(_turns.get(key, -1)) + 1) % list.size()
	var p: CPUParticles3D = list[_turns[key]]
	p.global_position = at + out * 0.02
	p.direction = out
	p.color = colour
	p.amount = maxi(many, 1)
	p.scale_amount_min = 0.5 * size
	p.scale_amount_max = 1.2 * size
	p.visible = true
	p.restart()


func _emitter(many: int, life: float, mesh: Mesh, m: Material) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = many
	p.lifetime = life
	p.mesh = mesh
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.spread = 48.0
	if mesh is QuadMesh:                                             # dust hangs, grows and goes
		(mesh as QuadMesh).size = Vector2(0.20, 0.20)
		p.initial_velocity_min = 0.4
		p.initial_velocity_max = 2.0
		p.damping_min = 3.0
		p.damping_max = 5.0
		p.gravity = Vector3(0, -0.9, 0)
		p.scale_amount_curve = KvCoverShapes.grows()
		p.color_ramp = KvCoverShapes.goes()
		p.angle_max = 360.0
	else:
		p.initial_velocity_min = 1.0 if life > 0.5 else 3.0
		p.initial_velocity_max = 4.0 if life > 0.5 else 8.0
		p.gravity = Vector3(0, -9.8, 0)
		p.angle_max = 360.0 if life > 0.5 else 0.0
		p.particle_flag_align_y = life < 0.5
	p.visible = false                                                # no draw while nothing flies
	p.finished.connect(p.hide)
	add_child(p)
	return p


func _say(what: String, at: Vector3, db: float, pitch: float) -> void:
	var s := KvRuinSounds.of(what)
	if s == null or not is_inside_tree() or _voices.is_empty():
		return
	var v := _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	v.stream = s
	v.global_position = at
	v.volume_db = db
	v.pitch_scale = pitch * (0.94 + 0.12 * _number(at))
	v.play()
