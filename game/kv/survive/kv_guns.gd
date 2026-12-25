class_name KvGuns
extends Node3D
## The guns of Kaalvansh as things, and what a shot does to the world (chapter 59): flash, smoke, echo, splinters, holes
## that stay. Few rounds, never handed out: they lie in crates, or somebody has one. KvGun is the gun in one hand.
## Every number that decides a fight is in KINDS. No skin ever changes one of them.

## m from the origin (where the web of the hand sits) along y, z up. `every` s between shots, `hip`/`ads` degrees of spread.
const KINDS := {
	"revolver": {"class": "pistol", "name": "Old Six", "holds": 6, "spare": 6, "every": 0.34, "body": 34.0, "head": 72.0, "legs": 22.0, "far": 70.0, "full": 14.0, "least": 0.45,
		"hip": 2.6, "ads": 0.22, "kick": 2.5, "aside": 0.7, "sight": 0.0665, "muzzle": Vector3(0, 0.168, 0.044), "palm": Vector3(0, -0.026, -0.036),
		"open": 0.42, "each": 0.46, "shut": 0.30, "loud": 1.0, "pitch": 1.0, "ahead": 0.42, "out": Vector3(0.21, 0.44, -0.15), "fore": Vector3(-0.030, 0.022, -0.022), "lens": 46.0},
	"shotgun": {"class": "shotgun", "name": "Two Doors", "holds": 2, "spare": 6, "every": 0.42, "pellets": 9, "choke": 2.6, "body": 9.5, "head": 13.0, "legs": 6.0, "far": 24.0, "full": 6.0, "least": 0.20,
		"hip": 1.8, "ads": 0.5, "kick": 5.5, "aside": 1.4, "sight": 0.0560, "muzzle": Vector3(0, 0.445, 0.040), "palm": Vector3(0, -0.072, -0.004),
		"open": 0.50, "each": 0.50, "shut": 0.34, "loud": 1.6, "pitch": 0.80, "ahead": 0.30, "out": Vector3(0.16, 0.24, -0.20), "straight": true, "fore": Vector3(0.0, 0.225, 0.026), "lens": 52.0, "quick": 45.0},
	"rifle": {"class": "sr", "name": "Ridge Rifle", "holds": 5, "spare": 5, "every": 1.30, "bolt": true, "body": 62.0, "head": 125.0, "legs": 38.0, "far": 170.0, "full": 60.0, "least": 0.70,
		"hip": 4.2, "ads": 0.05, "kick": 3.4, "aside": 0.8, "sight": 0.0650, "muzzle": Vector3(0, 0.622, 0.036), "palm": Vector3(0, -0.105, 0.002),
		"open": 0.45, "each": 0.48, "shut": 0.36, "loud": 1.8, "pitch": 1.12, "ahead": 0.22, "out": Vector3(0.15, 0.18, -0.17), "straight": true, "fore": Vector3(0.0, 0.290, 0.016), "lens": 30.0, "quick": 40.0},
	"longeye": {"class": "sr", "rear": -0.0905, "name": "Long Eye", "holds": 5, "spare": 5, "every": 1.30, "bolt": true, "body": 62.0, "head": 125.0, "legs": 38.0, "far": 170.0, "full": 60.0, "least": 0.70,
		"hip": 4.8, "ads": 0.02, "kick": 3.4, "aside": 0.8, "sight": 0.0790, "muzzle": Vector3(0, 0.622, 0.036), "palm": Vector3(0, -0.105, 0.002),
		"open": 0.45, "each": 0.48, "shut": 0.36, "loud": 1.8, "pitch": 1.12, "ahead": 0.22, "out": Vector3(0.15, 0.18, -0.17), "straight": true, "fore": Vector3(0.0, 0.290, 0.016), "lens": 12.5, "glass": true, "quick": 40.0},
	"bagula": {"class": "smg", "name": "Bagula", "holds": 30, "more": 40, "spare": 30, "every": 0.095, "auto": true, "magazine": true, "heat": 0.34, "body": 15.0, "head": 27.0, "legs": 10.0, "far": 60.0, "full": 12.0, "least": 0.45,
		"hip": 2.9, "ads": 0.30, "kick": 0.62, "aside": 0.34, "sight": 0.0735, "muzzle": Vector3(0, 0.352, 0.034), "palm": Vector3(0, -0.030, -0.040),
		"open": 0.55, "each": 0.62, "shut": 0.42, "loud": 0.75, "pitch": 1.18, "ahead": 0.30, "out": Vector3(0.15, 0.26, -0.17), "fore": Vector3(0.0, 0.165, 0.052), "lens": 44.0, "quick": 52.0},
	"vesper": {"name": "Vesper 9", "class": "pistol", "holds": 15, "more": 20, "spare": 15, "every": 0.165, "magazine": true, "heat": 0.70, "body": 21.0, "head": 44.0, "legs": 14.0, "far": 55.0, "full": 14.0, "least": 0.45,
		"hip": 2.2, "ads": 0.25, "kick": 1.5, "aside": 0.5, "sight": 0.0600, "muzzle": Vector3(0, 0.154, 0.042), "palm": Vector3(0, -0.024, -0.034),
		"open": 0.38, "each": 0.50, "shut": 0.28, "loud": 0.85, "pitch": 1.16, "ahead": 0.42, "out": Vector3(0.21, 0.44, -0.15), "fore": Vector3(-0.030, 0.020, -0.020), "lens": 46.0, "quick": 62.0},
	"khatmal": {"name": "Khatmal", "class": "smg", "holds": 32, "more": 40, "spare": 32, "every": 0.0667, "auto": true, "magazine": true, "heat": 0.27, "body": 11.5, "head": 20.0, "legs": 8.0, "far": 40.0, "full": 9.0, "least": 0.35,
		"hip": 2.7, "ads": 0.55, "kick": 0.50, "aside": 0.42, "sight": 0.0900, "muzzle": Vector3(0, 0.209, 0.046), "palm": Vector3(0, -0.020, -0.036),
		"open": 0.48, "each": 0.60, "shut": 0.36, "loud": 0.65, "pitch": 1.34, "ahead": 0.34, "out": Vector3(0.16, 0.30, -0.16), "fore": Vector3(0.0, 0.128, 0.021), "fist": true, "lens": 46.0, "quick": 60.0},
	"kestrel": {"name": "Kestrel", "class": "ar", "holds": 30, "more": 40, "spare": 60, "every": 0.094, "auto": true, "one": true, "magazine": true, "heat": 0.32, "body": 18.0, "head": 38.0, "legs": 12.0, "far": 120.0, "full": 40.0, "least": 0.60,
		"hip": 3.4, "ads": 0.14, "kick": 0.72, "aside": 0.30, "sight": 0.0920, "muzzle": Vector3(0, 0.509, 0.044), "palm": Vector3(0, -0.026, -0.036),
		"open": 0.60, "each": 0.70, "shut": 0.50, "loud": 1.15, "pitch": 1.02, "ahead": 0.25, "out": Vector3(0.15, 0.22, -0.17), "fore": Vector3(0.0, 0.265, 0.073), "lens": 40.0, "quick": 47.0},
	"shikra": {"name": "Shikra", "class": "ar", "holds": 30, "more": 40, "spare": 60, "every": 0.115, "auto": true, "one": true, "magazine": true, "heat": 0.42, "body": 23.0, "head": 48.0, "legs": 15.0, "far": 125.0, "full": 40.0, "least": 0.60,
		"hip": 3.8, "ads": 0.18, "kick": 1.12, "aside": 0.48, "sight": 0.0860, "muzzle": Vector3(0, 0.523, 0.040), "palm": Vector3(0, -0.026, -0.036), "through": 1.5,
		"open": 0.66, "each": 0.78, "shut": 0.52, "loud": 1.35, "pitch": 0.86, "ahead": 0.24, "out": Vector3(0.15, 0.20, -0.17), "fore": Vector3(0.0, 0.255, 0.061), "lens": 40.0, "quick": 43.0},
	"longshot": {"rear": -0.0785, "name": "Longshot", "class": "dmr", "holds": 10, "more": 15, "spare": 20, "every": 0.333, "magazine": true, "heat": 0.80, "body": 44.0, "head": 96.0, "legs": 27.0, "far": 165.0, "full": 55.0, "least": 0.65,
		"hip": 4.6, "ads": 0.04, "kick": 2.1, "aside": 0.6, "sight": 0.0860, "muzzle": Vector3(0, 0.655, 0.040), "palm": Vector3(0, -0.026, -0.036), "through": 1.7,
		"open": 0.62, "each": 0.74, "shut": 0.52, "loud": 1.6, "pitch": 1.06, "ahead": 0.23, "out": Vector3(0.15, 0.18, -0.17), "fore": Vector3(0.0, 0.265, 0.040), "lens": 16.5, "glass": true, "quick": 41.0},
	"breaker": {"name": "Breaker", "class": "shotgun", "holds": 6, "spare": 6, "every": 0.92, "pump": true, "pellets": 9, "choke": 2.2, "body": 9.0, "head": 12.5, "legs": 6.0, "far": 28.0, "full": 7.0, "least": 0.20,
		"hip": 2.0, "ads": 0.5, "kick": 5.0, "aside": 1.2, "sight": 0.0705, "muzzle": Vector3(0, 0.475, 0.044), "palm": Vector3(0, -0.030, -0.032),
		"open": 0.40, "each": 0.52, "shut": 0.44, "loud": 1.6, "pitch": 0.74, "ahead": 0.26, "out": Vector3(0.16, 0.22, -0.18), "fore": Vector3(0.0, 0.290, 0.046), "lens": 50.0, "quick": 43.0},
	"winch": {"name": "Winch", "class": "lmg", "holds": 60, "more": 90, "spare": 60, "every": 0.130, "auto": true, "magazine": true, "heat": 0.30, "body": 21.0, "head": 43.0, "legs": 14.0, "far": 130.0, "full": 45.0, "least": 0.60,
		"hip": 5.2, "ads": 0.30, "kick": 1.30, "aside": 0.62, "lies": 0.35, "sight": 0.1040, "muzzle": Vector3(0, 0.605, 0.046), "palm": Vector3(0, -0.024, -0.036), "through": 1.5,
		"open": 1.50, "each": 2.00, "shut": 1.50, "loud": 1.7, "pitch": 0.74, "ahead": 0.25, "out": Vector3(0.16, 0.18, -0.20), "fore": Vector3(0.0, 0.265, 0.052), "lens": 42.0, "quick": 30.0},
}
const HEARD := 95.0                       ## m
const MOST_HOLES := 40

var _lit: Array[Dictionary] = []          ## flashes that still burn
static var _shapes := {}
static var _bank := {}

var _holes: Array[Node3D] = []
var cover: KvCover                        ## what the world answers (K-33). Without it: dust and a plain hole
var _from := Vector3.ZERO                 ## where the last shot came from, for its other balls
var _weight := 1.0
var lamps: KvLamps                        ## a bullet puts them out (K-36)
var _far := 0.0                          ## m the bullet has flown, behind each thin thing it went through


static func is_gun(kind: String) -> bool:
	return KINDS.has(kind)


# ---------------------------------------------------------------- a shot

## Straight through the air, as far as something stands in the way. `people`: [[id, feet, head, …]].
## → {who, part, at, far, wall, normal}
static func trace(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, people: Array, but: String, far := 120.0) -> Dictionary:
	var out := {"who": "", "part": "", "at": from + way * far, "far": far, "wall": false, "normal": -way}
	if space:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * far, 1))
		if not hit.is_empty():
			out.at = hit.position
			out.far = from.distance_to(hit.position)
			out.wall = true
			out.normal = hit.normal
	for p: Array in people:
		if p[0] == but:
			continue
		var feet: Vector3 = p[1]
		var head: Vector3 = p[2]
		for b: Array in [["head", head, head + Vector3.UP * 0.03, 0.135], ["body", feet.lerp(head, 0.55), feet.lerp(head, 0.86), 0.215], ["legs", feet + Vector3.UP * 0.1, feet.lerp(head, 0.5), 0.15]]:
			var c := Geometry3D.get_closest_points_between_segments(from, from + way * far, b[1], b[2])
			var gap: float = c[0].distance_to(c[1])
			if gap > b[3]:
				continue
			var d := from.distance_to(c[0]) - sqrt(b[3] * b[3] - gap * gap)
			if d < out.far:
				out = {"who": p[0], "part": b[0], "at": from + way * maxf(d, 0.0), "far": maxf(d, 0.0), "wall": false, "normal": -way}
	return out


## 1 a revolver, 2 a rifle, 0.35 one ball of a shotgun.
static func weight(kind: String) -> float:
	return 0.35 if KINDS[kind].has("pellets") else 2.0 if KINDS[kind].has("bolt") else float(KINDS[kind].get("through", 1.0))


static func hurts(kind: String, part: String, far: float) -> float:
	var k: Dictionary = KINDS[kind]
	return float(k[part]) * lerpf(1.0, k.least, clampf((far - k.full) / (k.far - k.full), 0.0, 1.0))


## `way` with a little chance in it: `degrees` is the radius of the circle in which it lands, most near the middle.
static func scatter(way: Vector3, degrees: float, rng: RandomNumberGenerator) -> Vector3:
	var side := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
	return way.rotated(side.rotated(way, rng.randf() * TAU), deg_to_rad(degrees) * sqrt(rng.randf()) * rng.randf_range(0.5, 1.0)).normalized()


## Everything one sees and hears of it.
func fire(kind: String, muzzle: Vector3, way: Vector3, hit: Dictionary, eye: Vector3) -> void:
	_flash(muzzle, way, KINDS[kind].loud)
	_say("rap" if KINDS[kind].has("auto") else "shot", muzzle, 26.0, 6.0 + 2.0 * float(KINDS[kind].loud), KINDS[kind].pitch)
	if hit.far > 4.0:
		_streak(muzzle, hit.at)
	_from = muzzle
	_far = hit.far
	_weight = weight(kind)
	if cover:
		cover.shot(muzzle, muzzle.direction_to(hit.at) if muzzle.distance_to(hit.at) > 0.1 else way, hit, _weight)
	elif hit.wall:
		_splinter(hit.at, hit.normal)
	if lamps:
		lamps.shot(muzzle, hit.at)
	if hit.wall:
		_say("chip", hit.at, 8.0, 0.0 if cover == null else -8.0)
	# past your ear: a crack you duck from
	var near := Geometry3D.get_closest_point_to_segment(eye, muzzle, hit.at)
	if near.distance_to(eye) < 1.8 and near.distance_to(muzzle) > 2.5:
		_say("past", near, 6.0, 2.0)


## A bullet in a coat: dust and water fly off it. No blood.
func cloth(at: Vector3, way: Vector3) -> void:
	var p := _puff(8, 0.5, Color(0.62, 0.64, 0.66, 0.32), 0.05, 0.24)
	p.direction = -way
	p.spread = 45.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, -2.0, 0)
	add_child(p)
	p.global_position = at
	p.emitting = true


func click(at: Vector3) -> void:
	_say("click", at, 4.0, -4.0)


func hand_sound(what: String, at: Vector3) -> void:
	_say(what, at, 3.5, -6.0)


func _say(what: String, at: Vector3, size: float, db: float, pitch := 1.0) -> void:
	var v := AudioStreamPlayer3D.new()
	v.stream = sound(what)
	v.bus = KvSound.GUNS
	v.unit_size = size
	v.volume_db = db
	v.max_distance = HEARD * 1.4 if what in ["shot", "rap"] else 45.0
	v.attenuation_filter_cutoff_hz = 4200.0
	v.pitch_scale = pitch * randf_range(0.97, 1.04)
	add_child(v)
	v.global_position = at
	v.finished.connect(v.queue_free)
	v.play()


## A flash is out after 0.05 s, but never before two pictures have shown it: a slow phone sees it too.
func _process(dt: float) -> void:
	for f: Dictionary in _lit.duplicate():
		f.s += dt
		f.seen += 1
		if f.seen <= 2 or f.s < 0.05:
			continue
		f.flame.visible = false
		f.light.light_energy = f.full * clampf(1.0 - (f.s - 0.05) / 0.09, 0.0, 1.0)
		if f.light.light_energy <= 0.0:
			f.flame.queue_free()
			f.light.queue_free()
			_lit.erase(f)


func _flash(at: Vector3, way: Vector3, loud := 1.0) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.38)
	l.light_energy = 16.0 * loud
	l.omni_range = 13.0 + 3.0 * loud
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	add_child(l)
	l.global_position = at + way * 0.15
	var f := MeshInstance3D.new()
	f.mesh = _flame()
	add_child(f)
	f.global_transform = Transform3D(_along(way).rotated(way, randf() * TAU).scaled(Vector3.ONE * randf_range(0.95, 1.2) * sqrt(loud)), at)
	_lit.append({"light": l, "flame": f, "full": l.light_energy, "s": 0.0, "seen": 0})
	var smoke := _puff(int(9 * loud), 1.3, Color(0.62, 0.62, 0.60, 0.20), 0.09, 0.42)
	smoke.direction = way
	smoke.spread = 12.0
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 2.6
	smoke.damping_min = 3.0
	smoke.damping_max = 4.5
	smoke.gravity = KvBody.wind * 0.25 + Vector3(0, 0.25, 0)
	add_child(smoke)
	smoke.global_position = at
	smoke.emitting = true


## Where a bullet ends that went through something first.
func behind(hit: Dictionary, way: Vector3) -> void:
	if lamps:
		lamps.shot(hit.at - way * (float(hit.far) - _far), hit.at)
	_far = hit.far
	if cover and hit.wall:
		cover.shot(hit.at - way * 0.05, way, hit, _weight * float(hit.left))


## A lead ball that went its own way.
func pellet(hit: Dictionary) -> void:
	if lamps:
		lamps.shot(_from, hit.at)
	if cover:
		cover.shot(_from, _from.direction_to(hit.at), hit, _weight)
	elif hit.wall:
		_splinter(hit.at, hit.normal, 0.6)


func _splinter(at: Vector3, out: Vector3, much := 1.0) -> void:
	var dust := _puff(int(10 * much), 0.7, Color(0.50, 0.46, 0.40, 0.34), 0.05, 0.26)
	dust.direction = out
	dust.spread = 38.0
	dust.initial_velocity_min = 0.6
	dust.initial_velocity_max = 2.4
	dust.damping_min = 3.0
	dust.damping_max = 5.0
	dust.gravity = Vector3(0, -1.0, 0)
	add_child(dust)
	dust.global_position = at + out * 0.02
	dust.emitting = true
	var bits := CPUParticles3D.new()
	bits.one_shot = true
	bits.explosiveness = 1.0
	bits.amount = int(9 * much)
	bits.lifetime = 0.8
	bits.mesh = BoxMesh.new()
	bits.mesh.size = Vector3(0.012, 0.007, 0.018)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.37, 0.31)
	bits.mesh.material = m
	bits.direction = out
	bits.spread = 50.0
	bits.initial_velocity_min = 1.0
	bits.initial_velocity_max = 4.0
	bits.gravity = Vector3(0, -9.8, 0)
	bits.angle_max = 360.0
	bits.scale_amount_min = 0.4
	add_child(bits)
	bits.global_position = at
	bits.emitting = true
	bits.finished.connect(bits.queue_free)
	var hole := MeshInstance3D.new()
	hole.mesh = _hole()
	add_child(hole)
	hole.global_transform = Transform3D(_along(out).rotated(out, randf() * TAU).scaled(Vector3.ONE * randf_range(0.8, 1.25) * lerpf(0.4, 1.0, much)), at + out * 0.004)
	_holes.append(hole)
	if _holes.size() > MOST_HOLES:
		_holes.pop_front().queue_free()


## What the bullet leaves in the rain for two pictures.
func _streak(from: Vector3, to: Vector3) -> void:
	var way := (to - from).normalized()
	var long := minf(from.distance_to(to) - 1.0, 14.0)
	var n := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0015
	c.bottom_radius = 0.004
	c.height = long
	c.radial_segments = 4
	c.rings = 0
	n.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.86, 0.62, 0.30)
	n.material_override = m
	add_child(n)
	n.global_transform = Transform3D(_along(way), from + way * (0.6 + long / 2.0))
	var t := create_tween()
	t.tween_property(m, "albedo_color:a", 0.0, 0.07)
	t.tween_callback(n.queue_free)


## y along `way`.
static func _along(way: Vector3) -> Basis:
	var x := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
	return Basis(x, way, x.cross(way))


static func _puff(n: int, life: float, c: Color, from: float, to: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	if not _shapes.has("puff"):
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.45))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 64
		tex.height = 64
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.roughness = 1.0
		q.material = m
		_shapes.puff = q
	p.mesh = _shapes.puff
	var size := Curve.new()
	size.add_point(Vector2(0, from / to))
	size.add_point(Vector2(1, 1))
	p.scale_amount_curve = size
	p.scale_amount_min = to * 0.7
	p.scale_amount_max = to
	var fade := Gradient.new()
	fade.set_color(0, c)
	fade.set_color(1, Color(c, 0.0))
	p.color_ramp = fade
	p.finished.connect(p.queue_free)
	return p


## Light that adds itself to what is behind it, soft at every edge.
static func _glow(shape: String) -> Material:
	var key := "glow_" + shape
	if not _shapes.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_texture = _fire(shape)
		m.albedo_color = Color(1.8, 1.8, 1.8)
		_shapes[key] = m
	return _shapes[key]


## Burning gas, painted by numbers: "star" as one sees it from behind, "tongue" from the side (up = forward).
static func _fire(shape: String) -> Texture2D:
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 17
	noise.frequency = 0.045
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
			var ragged := noise.get_noise_2d(x * 2.0, y * 2.0)
			var k := 0.0
			if shape == "star":
				var a := p.angle()
				var far := 0.42 + 0.20 * pow(absf(cos(a * 2.5 + 0.4)), 5.0) + 0.13 * pow(absf(cos(a * 1.5 - 0.9)), 8.0) + 0.16 * ragged
				k = clampf(1.0 - p.length() / far, 0.0, 1.0)
			else:
				var up := (1.0 - p.y) * 0.5          # 0 at the muzzle
				var wide := 0.52 * sin(PI * pow(clampf(up, 0.0, 1.0), 0.55)) * (1.0 + 0.5 * ragged) + 0.02
				k = clampf(1.0 - absf(p.x) / wide, 0.0, 1.0) * smoothstep(1.0, 0.45, up + 0.25 * ragged) * smoothstep(0.0, 0.05, up)
			k = k * k * (3.0 - 2.0 * k)
			var c := Color(1.0, 0.34, 0.08).lerp(Color(1.0, 0.74, 0.34), smoothstep(0.1, 0.5, k)).lerp(Color(1.0, 0.97, 0.88), smoothstep(0.45, 0.9, k))
			c.a = smoothstep(0.0, 0.55, k)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Two tongues through each other, along +y, and the star that stands across them.
static func _flame() -> ArrayMesh:
	if not _shapes.has("flame"):
		var m := ArrayMesh.new()
		for s: String in ["tongue", "star"]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var sheets := [[Vector3(0.10, 0, 0), Vector3(0, 0.17, 0), Vector3(0, 0.165, 0)], [Vector3(0, 0, 0.10), Vector3(0, 0.17, 0), Vector3(0, 0.165, 0)]] if s == "tongue" else [[Vector3(0.21, 0, 0), Vector3(0, 0, 0.21), Vector3(0, 0.05, 0)]]
			for q: Array in sheets:
				for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					st.set_uv(Vector2(0.5 + 0.5 * c.x, 0.5 - 0.5 * c.y))
					st.add_vertex(q[2] + q[0] * c.x + q[1] * c.y)
			st.set_material(_glow(s))
			st.commit(m)
		_shapes.flame = m
	return _shapes.flame


## A dark hole with a pale broken rim. Flat, facing y.
static func _hole() -> ArrayMesh:
	if not _shapes.has("hole"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = 8
		var rims := []
		for r: Array in [[0.007, 0.10], [0.012, 0.35], [0.030, 0.45]]:
			var ring := []
			for k in 11:
				ring.append(Vector2.from_angle(TAU * k / 11.0) * float(r[0]) * (1.0 + rng.randf_range(-1, 1) * r[1]))
			ring.append(ring[0])
			rims.append(ring)
		var put := func(p: Vector2, c: Color) -> void:
			st.set_normal(Vector3.UP)
			st.set_color(c)
			st.add_vertex(Vector3(p.x, 0, p.y))
		var ink := [Color(0.01, 0.01, 0.01, 1), Color(0.05, 0.045, 0.04, 1), Color(0.55, 0.52, 0.47, 0.9), Color(0.5, 0.48, 0.44, 0.0)]
		for k in 11:
			for p: Array in [[Vector2.ZERO, 0], [rims[0][k], 1], [rims[0][k + 1], 1]]:
				put.call(p[0], ink[p[1]])
			for i in 2:
				for p: Array in [[rims[i][k], i + 1], [rims[i + 1][k], i + 2], [rims[i + 1][k + 1], i + 2], [rims[i][k], i + 1], [rims[i + 1][k + 1], i + 2], [rims[i][k + 1], i + 1]]:
					put.call(p[0], ink[p[1]])
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
		st.set_material(m)
		_shapes.hole = st.commit()
	return _shapes.hole


# ---------------------------------------------------------------- how they're made. y = where it shoots, z = up

const STEEL := Color(0.270, 0.280, 0.305, 0.36)
const WORN := Color(0.46, 0.46, 0.465, 0.32)
const GRIP := Color(0.225, 0.118, 0.060, 0.45)

## The gun, with "Drum" (what turns) and "Hammer" as children of their own. `x`: what is on it (KvGun.LONG_MAG, QUICK_MAG).
static func make(kind: String, x := 0) -> MeshInstance3D:
	if not KINDS[kind].has("more"):
		x = 0
	var key := "%s/%d" % [kind, x]
	if not _shapes.has(key):
		_shapes[key] = {"revolver": _revolver, "shotgun": _shotgun, "rifle": _rifle, "longeye": _longeye, "bagula": _bagula}[kind].call() if kind in ["revolver", "shotgun", "rifle", "longeye", "bagula"] else KvGunShapes.make(kind, x & KvGun.LONG_MAG != 0)
		if kind == "bagula" and x & KvGun.LONG_MAG:
			_shapes[key][1] = ["Magazine", KvGunShapes.make("bagula", true)[0], Vector3.ZERO]
		if x & KvGun.QUICK_MAG:
			_shapes[key].append(["Loop", KvGunShapes.loop(_shapes[key][1][1]), Vector3.ZERO])
	var parts: Array = _shapes[key]
	var n := MeshInstance3D.new()
	n.mesh = parts[0]
	n.lod_bias = 6.0
	for i in range(1, parts.size()):
		var c := MeshInstance3D.new()
		c.name = parts[i][0]
		c.mesh = parts[i][1]
		c.position = parts[i][2]
		c.lod_bias = 6.0
		(n.get_node("Magazine") if parts[i][0] == "Loop" else n).add_child(c)
	return n


## A body along a line of points: [place, half width x, half width across, colour].
static func _loft(b: KvBuild, line: Array, sides := 16, square := 0.8) -> void:
	var rings := []
	for i in line.size():
		var before: Vector3 = line[maxi(i - 1, 0)][0]
		var after: Vector3 = line[mini(i + 1, line.size() - 1)][0]
		var along := (after - before).normalized()
		var across := along.cross(Vector3.RIGHT).normalized()
		var ring := []
		for k in sides:
			var s := Vector2.from_angle(TAU * k / sides)
			s = Vector2(signf(s.x) * pow(absf(s.x), square), signf(s.y) * pow(absf(s.y), square))
			ring.append((line[i][0] as Vector3) + Vector3.RIGHT * s.x * line[i][1] + across * s.y * line[i][2])
		rings.append(ring)
	for i in line.size() - 1:
		for k in sides:
			var c := [rings[i][k], rings[i][(k + 1) % sides], rings[i + 1][(k + 1) % sides], rings[i + 1][k]]
			var n := ((c[2] - c[0]) as Vector3).cross(c[3] - c[1]).normalized()
			var middle: Vector3 = ((line[i][0] as Vector3) + (line[i + 1][0] as Vector3)) / 2.0
			var out := n.dot((c[0] + c[2]) / 2.0 - middle) > 0.0
			for j: int in ([0, 2, 1, 0, 3, 2] if out else [0, 1, 2, 0, 2, 3]):
				var nn := n if out else -n
				if square >= 0.75:           # round things are round
					var m: Vector3 = line[i if j < 2 else i + 1][0]
					var r := Vector2(line[i][1], line[i][2])
					var d: Vector3 = c[j] - m
					var x := Vector3.RIGHT * d.x / (r.x * r.x)
					var y := (d - Vector3.RIGHT * d.x) / (r.y * r.y)
					nn = ((x + y).normalized() * 0.92 + nn * 0.08 + (nn - nn.slide(line_way(line, i))) * 0.9).normalized()
				b.corner(c[j], nn, line[i][3], Vector2(c[j].y, c[j].x + c[j].z))
	for e: int in [0, line.size() - 1]:
		var out := ((line[0][0] as Vector3) - (line[1][0] as Vector3)).normalized() if e == 0 else ((line[-1][0] as Vector3) - (line[-2][0] as Vector3)).normalized()
		for k in sides:
			var p: Vector3 = line[e][0]
			var q: Vector3 = rings[e][k]
			var r: Vector3 = rings[e][(k + 1) % sides]
			if (q - p).cross(r - p).dot(out) > 0.0:      # seen from outside they go clockwise
				var w := q
				q = r
				r = w
			for v: Vector3 in [p, q, r]:
				b.corner(v, out, line[e][3], Vector2(v.x, v.z))


static func line_way(line: Array, i: int) -> Vector3:
	return ((line[i + 1][0] as Vector3) - (line[i][0] as Vector3)).normalized()


static func _tube(b: KvBuild, from: Vector3, to: Vector3, r0: float, r1: float, c: Color, sides := 18) -> void:
	_loft(b, [[from, r0, r0, c], [to, r1, r1, c]], sides, 1.0)


static func _revolver() -> Array:
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 8)
	var bore := 0.044
	# barrel, a little thicker at the root and at the mouth, with the dark hole in it
	_loft(b, [[Vector3(0, 0.056, bore), 0.0092, 0.0092, STEEL], [Vector3(0, 0.075, bore), 0.0084, 0.0084, STEEL], [Vector3(0, 0.150, bore), 0.0076, 0.0076, STEEL], [Vector3(0, 0.153, bore), 0.0083, 0.0083, WORN], [Vector3(0, 0.166, bore), 0.0083, 0.0083, WORN], [Vector3(0, 0.168, bore), 0.0070, 0.0070, WORN]], 20, 1.0)
	_tube(b, Vector3(0, 0.1676, bore), Vector3(0, 0.1684, bore), 0.0046, 0.0046, Color(0.004, 0.004, 0.004, 1.0))
	# the rod under it, and what it lies in
	_loft(b, [[Vector3(0, 0.056, 0.0305), 0.0050, 0.0062, STEEL], [Vector3(0, 0.098, 0.0315), 0.0046, 0.0055, STEEL], [Vector3(0, 0.103, 0.0320), 0.0030, 0.0030, STEEL]], 12, 0.8)
	_tube(b, Vector3(0, 0.100, 0.0305), Vector3(0, 0.116, 0.0305), 0.0021, 0.0021, WORN, 10)
	_tube(b, Vector3(0, 0.114, 0.0305), Vector3(0, 0.120, 0.0305), 0.0036, 0.0036, WORN, 10)
	# frame: over the drum, under it, before and behind it
	_loft(b, [[Vector3(0, -0.014, 0.0500), 0.0040, 0.0030, STEEL], [Vector3(0, -0.006, 0.0520), 0.0056, 0.0036, STEEL], [Vector3(0, 0.056, 0.0528), 0.0058, 0.0036, STEEL], [Vector3(0, 0.064, 0.0515), 0.0050, 0.0030, STEEL]], 12, 0.5)
	_loft(b, [[Vector3(0, -0.004, 0.0050), 0.0062, 0.0042, STEEL], [Vector3(0, 0.056, 0.0055), 0.0062, 0.0040, STEEL]], 12, 0.5)
	_loft(b, [[Vector3(0, 0.0585, 0.0020), 0.0062, 0.0042, STEEL], [Vector3(0, 0.0585, 0.030), 0.0068, 0.0046, STEEL], [Vector3(0, 0.0585, 0.0535), 0.0060, 0.0044, STEEL]], 12, 0.5)
	_loft(b, [[Vector3(0, -0.022, -0.012), 0.0058, 0.0110, STEEL], [Vector3(0, -0.013, 0.004), 0.0070, 0.0125, STEEL], [Vector3(0, -0.006, 0.022), 0.0092, 0.0095, STEEL], [Vector3(0, -0.004, 0.040), 0.0088, 0.0080, STEEL], [Vector3(0, -0.005, 0.0525), 0.0056, 0.0072, STEEL]], 14, 0.6)
	# sights
	b.box(KvBuild.at(Vector3(0, 0.158, 0.0585)), Vector3(0.0022, 0.012, 0.0150), WORN)
	for s: float in [-1.0, 1.0]:
		b.box(KvBuild.at(Vector3(0.0038 * s, -0.004, 0.0595)), Vector3(0.0036, 0.0060, 0.0110), STEEL)
	b.box(KvBuild.at(Vector3(0, -0.004, 0.0565)), Vector3(0.0100, 0.0060, 0.0050), STEEL)
	# trigger and the bow around it
	var bow := []
	for i in 13:
		var a := lerpf(0.10, PI + 0.35, i / 12.0)
		bow.append([Vector3(0, 0.0215 + 0.0215 * cos(a), 0.0010 - 0.0220 * sin(a)), 0.0036, 0.0013, STEEL])
	_loft(b, bow, 8, 0.6)
	_loft(b, [[Vector3(0, 0.0165, 0.004), 0.0028, 0.0026, WORN], [Vector3(0, 0.0195, -0.006), 0.0026, 0.0018, WORN], [Vector3(0, 0.0175, -0.0155), 0.0022, 0.0012, WORN]], 8, 0.7)
	# wood for the hand: narrow under the hammer, full in the palm, wider at the end
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	_loft(b, [[Vector3(0, -0.0185, 0.0060), 0.0080, 0.0120, GRIP], [Vector3(0, -0.0225, -0.0080), 0.0125, 0.0142, GRIP], [Vector3(0, -0.0270, -0.0260), 0.0142, 0.0152, GRIP * 1.08], [Vector3(0, -0.0325, -0.0460), 0.0138, 0.0150, GRIP], [Vector3(0, -0.0400, -0.0660), 0.0148, 0.0172, GRIP * 0.92], [Vector3(0, -0.0450, -0.0760), 0.0146, 0.0178, GRIP * 0.85], [Vector3(0, -0.0465, -0.0790), 0.0110, 0.0140, GRIP * 0.7]], 20, 0.85)
	b.uv2 = Vector2(KvBuild.METAL, 8)
	for s: float in [-1.0, 1.0]:
		_tube(b, Vector3(0.0125 * s, -0.030, -0.034), Vector3(0.0149 * s, -0.030, -0.034), 0.0040, 0.0034, WORN, 12)
	var body := b.mesh(KvThings.material())
	# the drum: six rooms, a groove between each two
	b = KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 8)
	var n := 48
	var line := [[-0.0205, 0.0183, 0.0], [-0.0190, 0.0198, 0.0], [-0.004, 0.0198, 0.0], [0.002, 0.0198, 1.0], [0.0170, 0.0194, 1.0], [0.0195, 0.0180, 1.0]]
	var at_ := func(i: int, k: int) -> Vector3:
		var a := TAU * k / n
		var deep := pow(maxf(cos(a * 6.0), 0.0), 2.0) * 0.0032 * float(line[i][2])
		return Vector3(cos(a) * (line[i][1] - deep), line[i][0], sin(a) * (line[i][1] - deep))
	for i in line.size() - 1:
		for k in n:
			var c := [at_.call(i, k), at_.call(i + 1, k), at_.call(i + 1, k + 1), at_.call(i, k + 1)]
			var o := ((c[0] + c[2]) as Vector3) * Vector3(1, 0, 1)
			var nn := ((c[2] - c[0]) as Vector3).cross(c[3] - c[1]).normalized()
			nn = nn if nn.dot(o) > 0.0 else -nn
			var turned: bool = ((c[1] - c[0]) as Vector3).cross(c[2] - c[0]).dot(nn) > 0.0
			for j: int in ([0, 2, 1, 0, 3, 2] if turned else [0, 1, 2, 0, 2, 3]):
				b.corner(c[j], nn, STEEL * (1.25 if i in [0, 4] else 1.0), Vector2(c[j].y, k * 0.0025))
	for e: Array in [[0, -1.0], [line.size() - 1, 1.0]]:
		for k in n:
			var tri := [Vector3(0, line[e[0]][0], 0), at_.call(e[0], k), at_.call(e[0], k + 1)]
			if ((tri[1] - tri[0]) as Vector3).cross(tri[2] - tri[0]).y * float(e[1]) > 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for v: Vector3 in tri:
				b.corner(v, Vector3.UP * e[1], STEEL, Vector2(v.x, v.z))
	for k in 6:                              # brass from behind, dark holes from the front
		var a := TAU * (k + 0.5) / 6.0 + TAU / 12.0
		var p := Vector3(cos(a) * 0.0120, 0, sin(a) * 0.0120)
		_tube(b, p + Vector3(0, 0.0192, 0), p + Vector3(0, 0.0199, 0), 0.0049, 0.0049, Color(0.006, 0.006, 0.006, 1.0), 14)
		_tube(b, p + Vector3(0, -0.0212, 0), p + Vector3(0, -0.0200, 0), 0.0054, 0.0054, Color(0.46, 0.33, 0.12, 0.30), 14)
		_tube(b, p + Vector3(0, -0.0215, 0), p + Vector3(0, -0.0210, 0), 0.0022, 0.0022, Color(0.62, 0.45, 0.24, 0.35), 10)
	var drum := b.mesh(KvThings.material())
	b = KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 8)
	_loft(b, [[Vector3(0, 0.002, 0.0), 0.0034, 0.0050, STEEL], [Vector3(0, -0.004, 0.012), 0.0034, 0.0045, STEEL], [Vector3(0, -0.012, 0.019), 0.0036, 0.0030, WORN], [Vector3(0, -0.019, 0.020), 0.0046, 0.0018, WORN]], 10, 0.6)
	return [body, ["Drum", drum, Vector3(0, 0.0320, 0.0285)], ["Hammer", b.mesh(KvThings.material()), Vector3(0, -0.012, 0.036)]]


## Barrels cut to the length of an arm, two triggers, and it breaks in the middle to be loaded.
static func _shotgun() -> Array:
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 8)
	var z := 0.040
	# the box it breaks from
	_loft(b, [[Vector3(0, -0.046, 0.026), 0.0090, 0.0120, WORN], [Vector3(0, -0.034, 0.025), 0.0165, 0.0175, WORN], [Vector3(0, 0.030, 0.024), 0.0195, 0.0205, WORN], [Vector3(0, 0.058, 0.026), 0.0200, 0.0190, WORN]], 18, 0.45)
	_loft(b, [[Vector3(0, -0.040, 0.0470), 0.0050, 0.0030, STEEL], [Vector3(0, -0.018, 0.0490), 0.0042, 0.0026, STEEL], [Vector3(0.010, -0.006, 0.0480), 0.0036, 0.0022, STEEL]], 10, 0.8)      # the key that opens it
	for t: float in [-0.012, 0.014]:
		_loft(b, [[Vector3(0, t, 0.004), 0.0026, 0.0026, STEEL], [Vector3(0, t + 0.003, -0.007), 0.0024, 0.0018, STEEL], [Vector3(0, t, -0.0165), 0.0020, 0.0012, STEEL]], 8, 0.7)
	var bow := []
	for i in 15:
		var a := lerpf(-0.12, PI + 0.30, i / 14.0)
		bow.append([Vector3(0, 0.002 + 0.0340 * cos(a), 0.0020 - 0.0250 * sin(a)), 0.0042, 0.0013, STEEL])
	_loft(b, bow, 8, 0.6)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	_loft(b, [[Vector3(0, -0.036, 0.024), 0.0145, 0.0165, GRIP], [Vector3(0, -0.055, 0.014), 0.0150, 0.0160, GRIP], [Vector3(0, -0.080, -0.002), 0.0150, 0.0165, GRIP * 1.08], [Vector3(0, -0.115, -0.016), 0.0158, 0.0200, GRIP], [Vector3(0, -0.165, -0.028), 0.0178, 0.0300, GRIP * 0.95], [Vector3(0, -0.230, -0.040), 0.0190, 0.0400, GRIP * 0.9], [Vector3(0, -0.252, -0.044), 0.0185, 0.0410, GRIP * 0.8]], 22, 0.85)
	b.uv2 = Vector2(KvBuild.METAL, 8)
	_loft(b, [[Vector3(0, -0.252, -0.044), 0.0180, 0.0405, STEEL], [Vector3(0, -0.257, -0.045), 0.0170, 0.0390, STEEL]], 22, 0.85)
	var body := b.mesh(KvThings.material())
	# what falls open: barrels, the rib between them, the wood under them. Its zero is the hinge
	b = KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 8)
	var h := Vector3(0, 0.052, 0.010)
	for s: float in [-1.0, 1.0]:
		var x := 0.0112 * s
		_loft(b, [[Vector3(x, 0.056, z) - h, 0.0122, 0.0122, STEEL], [Vector3(x, 0.090, z) - h, 0.0116, 0.0116, STEEL], [Vector3(x, 0.300, z) - h, 0.0106, 0.0106, STEEL], [Vector3(x, 0.442, z) - h, 0.0103, 0.0103, STEEL], [Vector3(x, 0.445, z) - h, 0.0094, 0.0094, WORN]], 20, 1.0)
		_tube(b, Vector3(x, 0.4446, z) - h, Vector3(x, 0.4456, z) - h, 0.0082, 0.0082, Color(0.004, 0.004, 0.004, 1.0))
		_tube(b, Vector3(x, 0.0545, z) - h, Vector3(x, 0.0562, z) - h, 0.0094, 0.0094, Color(0.50, 0.36, 0.13, 0.30), 16)      # brass, seen when it's open
		_tube(b, Vector3(x, 0.0540, z) - h, Vector3(x, 0.0546, z) - h, 0.0030, 0.0030, Color(0.62, 0.45, 0.24, 0.35), 10)
	_loft(b, [[Vector3(0, 0.060, z + 0.0098) - h, 0.0040, 0.0020, STEEL], [Vector3(0, 0.440, z + 0.0092) - h, 0.0034, 0.0018, STEEL]], 8, 0.5)
	_tube(b, Vector3(0, 0.432, z + 0.0095) - h, Vector3(0, 0.432, z + 0.0160) - h, 0.0017, 0.0019, Color(0.62, 0.50, 0.24, 0.3), 10)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	_loft(b, [[Vector3(0, 0.064, 0.0215) - h, 0.0195, 0.0120, GRIP], [Vector3(0, 0.090, 0.0195) - h, 0.0215, 0.0145, GRIP], [Vector3(0, 0.170, 0.0190) - h, 0.0205, 0.0140, GRIP * 1.06], [Vector3(0, 0.222, 0.0225) - h, 0.0170, 0.0100, GRIP], [Vector3(0, 0.236, 0.0255) - h, 0.0110, 0.0050, GRIP * 0.8]], 20, 0.8)
	return [body, ["Barrels", b.mesh(KvThings.material()), h]]


## A long barrel in old walnut, five rounds, a bolt for every one of them.
static func _rifle() -> Array:
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 8)
	var z := 0.036
	_loft(b, [[Vector3(0, 0.085, z), 0.0135, 0.0135, STEEL], [Vector3(0, 0.120, z), 0.0112, 0.0112, STEEL], [Vector3(0, 0.300, z), 0.0086, 0.0086, STEEL], [Vector3(0, 0.618, z), 0.0072, 0.0072, STEEL], [Vector3(0, 0.622, z), 0.0058, 0.0058, WORN]], 20, 1.0)
	_tube(b, Vector3(0, 0.6214, z), Vector3(0, 0.6226, z), 0.0040, 0.0040, Color(0.004, 0.004, 0.004, 1.0))
	# the house of the bolt, open on top and to the right
	_loft(b, [[Vector3(0, -0.062, 0.030), 0.0105, 0.0075, STEEL], [Vector3(0, -0.050, 0.031), 0.0135, 0.0100, STEEL], [Vector3(0, 0.088, 0.031), 0.0140, 0.0100, STEEL]], 16, 0.7)
	for r: Array in [[0.052, 0.090], [-0.062, -0.030]]:
		_loft(b, [[Vector3(0, r[0], z), 0.0136, 0.0136, STEEL], [Vector3(0, r[1], z), 0.0136, 0.0136, STEEL]], 18, 1.0)
	# a leaf behind, a blade between two ears in front
	b.box(KvBuild.at(Vector3(0, 0.128, z + 0.0125)), Vector3(0.0130, 0.0360, 0.0050), STEEL)
	for s: float in [-1.0, 1.0]:
		b.box(KvBuild.at(Vector3(0.0042 * s, 0.112, z + 0.0215)), Vector3(0.0046, 0.0036, 0.0130), STEEL)
		b.box(Transform3D(Basis(Vector3.UP, -0.28 * s), Vector3(0.0072 * s, 0.600, z + 0.0190)), Vector3(0.0018, 0.0120, 0.0240), STEEL)
	b.box(KvBuild.at(Vector3(0, 0.112, z + 0.0175)), Vector3(0.0130, 0.0036, 0.0060), STEEL)
	b.box(KvBuild.at(Vector3(0, 0.600, z + 0.0170)), Vector3(0.0018, 0.0080, 0.0240), WORN)
	_loft(b, [[Vector3(0, 0.592, z), 0.0098, 0.0098, STEEL], [Vector3(0, 0.610, z), 0.0098, 0.0098, STEEL]], 16, 1.0)
	# trigger, bow, the box for the rounds, two bands, the plate behind
	_loft(b, [[Vector3(0, -0.026, 0.006), 0.0026, 0.0026, WORN], [Vector3(0, -0.022, -0.008), 0.0024, 0.0018, WORN], [Vector3(0, -0.026, -0.0175), 0.0020, 0.0012, WORN]], 8, 0.7)
	var bow := []
	for i in 15:
		var a := lerpf(-0.10, PI + 0.25, i / 14.0)
		bow.append([Vector3(0, -0.026 + 0.0300 * cos(a), -0.0020 - 0.0230 * sin(a)), 0.0046, 0.0013, STEEL])
	_loft(b, bow, 8, 0.6)
	_loft(b, [[Vector3(0, 0.012, -0.012), 0.0088, 0.0030, STEEL], [Vector3(0, 0.070, -0.010), 0.0088, 0.0034, STEEL]], 10, 0.4)
	for y: float in [0.268, 0.405]:
		_loft(b, [[Vector3(0, y, 0.0275), 0.0186 - 0.012 * (y - 0.268), 0.0222 - 0.014 * (y - 0.268), WORN], [Vector3(0, y + 0.012, 0.0275), 0.0184 - 0.012 * (y - 0.268), 0.0220 - 0.014 * (y - 0.268), WORN]], 20, 0.85)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	_loft(b, [[Vector3(0, 0.432, 0.0290), 0.0110, 0.0100, GRIP * 0.8], [Vector3(0, 0.424, 0.0270), 0.0155, 0.0170, GRIP], [Vector3(0, 0.270, 0.0230), 0.0178, 0.0180, GRIP], [Vector3(0, 0.110, 0.0160), 0.0205, 0.0205, GRIP * 1.06], [Vector3(0, -0.020, 0.0130), 0.0205, 0.0195, GRIP], [Vector3(0, -0.066, 0.0130), 0.0165, 0.0180, GRIP], [Vector3(0, -0.105, 0.0040), 0.0152, 0.0175, GRIP * 1.05],
		[Vector3(0, -0.150, -0.0080), 0.0162, 0.0230, GRIP], [Vector3(0, -0.220, -0.0200), 0.0182, 0.0360, GRIP * 0.95], [Vector3(0, -0.340, -0.0340), 0.0200, 0.0500, GRIP * 0.9]], 24, 0.85)
	b.uv2 = Vector2(KvBuild.METAL, 8)
	_loft(b, [[Vector3(0, -0.340, -0.0340), 0.0196, 0.0496, WORN], [Vector3(0, -0.346, -0.0345), 0.0186, 0.0480, WORN]], 24, 0.85)
	var body := b.mesh(KvThings.material())
	b = KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 8)
	_loft(b, [[Vector3(0, 0.060, 0), 0.0072, 0.0072, WORN], [Vector3(0, -0.066, 0), 0.0072, 0.0072, WORN], [Vector3(0, -0.070, 0), 0.0086, 0.0086, STEEL], [Vector3(0, -0.084, 0), 0.0080, 0.0080, STEEL], [Vector3(0, -0.088, 0), 0.0050, 0.0050, STEEL]], 18, 1.0)
	_loft(b, [[Vector3(0.004, -0.050, 0), 0.0052, 0.0052, WORN], [Vector3(0.022, -0.052, -0.006), 0.0040, 0.0040, WORN], [Vector3(0.036, -0.054, -0.018), 0.0034, 0.0034, WORN]], 10, 1.0)
	b.turned(Transform3D(Basis.IDENTITY, Vector3(0.040, -0.054, -0.022)), [[0.0, 0.0085], [0.0060, 0.0060], [0.0085, 0.0], [0.0060, -0.0060], [0.0, -0.0085]], WORN, 14)
	return [body, ["Bolt", b.mesh(KvThings.material()), Vector3(0, 0, z)]]


## Pressed steel from a harbour workshop: a tube in a sleeve with holes, a straight magazine, a stock of bent wire. It fires as
## long as the finger stays (D-1867). Nobody else has made one like it.
static func _bagula() -> Array:
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 8)
	var z := 0.034
	# the housing, and the barrel in its sleeve
	_loft(b, [[Vector3(0, -0.090, z), 0.0150, 0.0165, STEEL], [Vector3(0, -0.086, z), 0.0168, 0.0182, STEEL], [Vector3(0, 0.150, z), 0.0168, 0.0182, STEEL], [Vector3(0, 0.156, z), 0.0150, 0.0165, STEEL]], 24, 0.62)
	_loft(b, [[Vector3(0, 0.150, z), 0.0142, 0.0142, STEEL], [Vector3(0, 0.318, z), 0.0138, 0.0138, STEEL], [Vector3(0, 0.324, z), 0.0112, 0.0112, STEEL]], 22, 1.0)
	_loft(b, [[Vector3(0, 0.318, z), 0.0076, 0.0076, WORN], [Vector3(0, 0.352, z), 0.0074, 0.0074, WORN]], 18, 1.0)
	_tube(b, Vector3(0, 0.3516, z), Vector3(0, 0.3526, z), 0.0046, 0.0046, Color(0.004, 0.004, 0.004, 1.0))
	for i in 6:                              # holes that let the heat out
		for a: float in [0.0, 1.0, 2.0, 3.0]:
			var w := Vector3(cos(a * PI / 2.0 + PI / 4.0), 0, sin(a * PI / 2.0 + PI / 4.0))
			var p := Vector3(0, 0.176 + 0.023 * i, z) + w * 0.0134
			_tube(b, p, p + w * 0.0009, 0.0052, 0.0052, Color(0.006, 0.006, 0.007, 1.0), 12)
	# sights: a ring behind, a post between two ears in front
	for s_: float in [-1.0, 1.0]:
		b.box(KvBuild.at(Vector3(0.0088 * s_, -0.060, z + 0.0290)), Vector3(0.0030, 0.0080, 0.0260), STEEL)
		b.box(Transform3D(Basis(Vector3.UP, -0.25 * s_), Vector3(0.0078 * s_, 0.302, z + 0.0270)), Vector3(0.0020, 0.0110, 0.0280), STEEL)
	b.box(KvBuild.at(Vector3(0, -0.060, z + 0.0240)), Vector3(0.0180, 0.0080, 0.0090), STEEL)
	b.box(KvBuild.at(Vector3(0, 0.302, z + 0.0265)), Vector3(0.0020, 0.0060, 0.0260), WORN)
	# the shaft of the magazine, trigger and bow
	b.box(KvBuild.at(Vector3(0, 0.088, -0.0020)), Vector3(0.0290, 0.0440, 0.0460), STEEL)
	_loft(b, [[Vector3(0, 0.014, 0.014), 0.0030, 0.0030, WORN], [Vector3(0, 0.018, 0.000), 0.0028, 0.0020, WORN], [Vector3(0, 0.014, -0.010), 0.0024, 0.0014, WORN]], 8, 0.7)
	var bow := []
	for i in 15:
		var a := lerpf(-0.05, PI + 0.10, i / 14.0)
		bow.append([Vector3(0, 0.022 + 0.0360 * cos(a), 0.0120 - 0.0280 * sin(a)), 0.0050, 0.0014, STEEL])
	_loft(b, bow, 8, 0.6)
	# the stock: one long wire, bent twice, a plate for the shoulder
	for s_: float in [-1.0, 1.0]:
		_loft(b, [[Vector3(0.0130 * s_, -0.080, z), 0.0034, 0.0034, WORN], [Vector3(0.0130 * s_, -0.200, z - 0.006), 0.0034, 0.0034, WORN], [Vector3(0.0125 * s_, -0.286, z - 0.012), 0.0034, 0.0034, WORN]], 10, 1.0)
	_loft(b, [[Vector3(0, -0.284, z + 0.012), 0.0165, 0.0050, STEEL], [Vector3(0, -0.290, z - 0.012), 0.0175, 0.0050, STEEL], [Vector3(0, -0.284, z - 0.075), 0.0150, 0.0050, STEEL]], 14, 0.6)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	_loft(b, [[Vector3(0, -0.012, 0.022), 0.0135, 0.0200, GRIP], [Vector3(0, -0.020, -0.004), 0.0140, 0.0185, GRIP * 1.05], [Vector3(0, -0.032, -0.040), 0.0148, 0.0190, GRIP], [Vector3(0, -0.044, -0.078), 0.0150, 0.0205, GRIP * 0.92], [Vector3(0, -0.047, -0.086), 0.0135, 0.0190, GRIP * 0.8]], 20, 0.8)
	_loft(b, [[Vector3(0, 0.150, 0.016), 0.0150, 0.0120, GRIP], [Vector3(0, 0.156, 0.012), 0.0178, 0.0150, GRIP], [Vector3(0, 0.225, 0.012), 0.0172, 0.0145, GRIP * 1.06], [Vector3(0, 0.232, 0.016), 0.0140, 0.0110, GRIP * 0.85]], 20, 0.8)
	var body := b.mesh(KvThings.material())
	b = KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 8)
	b.box(KvBuild.at(Vector3(0, 0.088, -0.0820)), Vector3(0.0200, 0.0330, 0.1700), STEEL * 1.15)
	b.box(KvBuild.at(Vector3(0, 0.088, -0.1690)), Vector3(0.0240, 0.0370, 0.0060), WORN)
	for i in 3:
		b.box(KvBuild.at(Vector3(0, 0.088, -0.0480 - 0.036 * i)), Vector3(0.0212, 0.0270, 0.0040), STEEL)
	var mag := b.mesh(KvThings.material())
	b = KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 8)
	_loft(b, [[Vector3(0.0160, 0.118, z + 0.004), 0.0040, 0.0040, WORN], [Vector3(0.0300, 0.118, z + 0.004), 0.0040, 0.0040, WORN]], 12, 1.0)
	b.box(KvBuild.at(Vector3(0.0170, 0.105, z + 0.004)), Vector3(0.0012, 0.0560, 0.0110), WORN)
	return [body, ["Magazine", mag, Vector3.ZERO], ["Slide", b.mesh(KvThings.material()), Vector3.ZERO]]


## The same rifle with a glass on it: a tube in two rings, two small wheels, dark blue at both ends (D-1866).
static func _longeye() -> Array:
	var parts: Array = _rifle().duplicate()
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 8)
	var z := float(KINDS.longeye.sight)
	var dark := STEEL * 0.55
	dark.a = 0.42
	_loft(b, [[Vector3(0, -0.092, z), 0.0190, 0.0190, dark], [Vector3(0, -0.090, z), 0.0205, 0.0205, dark], [Vector3(0, -0.066, z), 0.0205, 0.0205, dark], [Vector3(0, -0.060, z), 0.0192, 0.0192, dark], [Vector3(0, -0.030, z), 0.0130, 0.0130, dark],
		[Vector3(0, 0.110, z), 0.0130, 0.0130, dark], [Vector3(0, 0.165, z), 0.0222, 0.0222, dark], [Vector3(0, 0.214, z), 0.0228, 0.0228, dark], [Vector3(0, 0.217, z), 0.0212, 0.0212, dark]], 28, 1.0)
	for i in 9:                              # the ring one turns to make it sharp
		_loft(b, [[Vector3(0, -0.088 + 0.0024 * i, z), 0.0208 + 0.0006 * (i % 2), 0.0208 + 0.0006 * (i % 2), dark], [Vector3(0, -0.0864 + 0.0024 * i, z), 0.0208 + 0.0006 * (i % 2), 0.0208 + 0.0006 * (i % 2), dark]], 28, 1.0)
	for y: float in [-0.012, 0.082]:
		_loft(b, [[Vector3(0, y, z), 0.0152, 0.0152, STEEL], [Vector3(0, y + 0.014, z), 0.0152, 0.0152, STEEL]], 22, 1.0)
		b.box(KvBuild.at(Vector3(0, y + 0.007, (z + 0.044) / 2.0)), Vector3(0.0120, 0.0140, z - 0.044), STEEL)
	b.turned(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.040, z + 0.012)), [[0.0100, 0.0], [0.0100, 0.0110], [0.0088, 0.0125], [0.0, 0.0125]], dark, 20)
	b.turned(Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0.012, 0.040, z)), [[0.0092, 0.0], [0.0092, 0.0100], [0.0080, 0.0115], [0.0, 0.0115]], dark, 20)
	b.uv2 = Vector2(KvBuild.METAL, 0)
	var glass := Color(0.018, 0.030, 0.055, 0.06)
	_loft(b, [[Vector3(0, -0.0905, z), 0.0178, 0.0178, glass], [Vector3(0, -0.0895, z), 0.0178, 0.0178, glass]], 28, 1.0)
	_loft(b, [[Vector3(0, 0.2145, z), 0.0200, 0.0200, glass], [Vector3(0, 0.2155, z), 0.0200, 0.0200, glass]], 28, 1.0)
	parts.append(["Glass", b.mesh(KvThings.material()), Vector3.ZERO])
	return parts


## Where its moving parts are. `open`: 0…1 for loading, `turned`: rad of the drum, `wait`: 1…0 since the last shot.
static func move_parts(kind: String, gun: Node3D, open: float, turned: float, wait: float, kick: float) -> void:
	match kind:
		"revolver":
			var drum: Node3D = gun.get_node("Drum")
			drum.position = Vector3(-0.030 * open, 0.0320, 0.0285 - 0.012 * open)
			drum.rotation.y = lerp_angle(drum.rotation.y, turned, 0.45)
			gun.get_node("Hammer").rotation.x = 0.75 * wait * (1.0 - clampf(kick * 1.2 - 0.6, 0.0, 1.0))
		"shotgun":
			gun.get_node("Barrels").rotation.x = -0.62 * open
		"vesper", "bagula", "khatmal", "kestrel", "shikra", "longshot", "winch":
			gun.get_node("Slide").position = Vector3(0, -(0.036 if kind == "vesper" else 0.052) * maxf(sin(PI * clampf(wait * 1.6, 0.0, 1.0)), open), 0)
		"breaker":
			gun.get_node("Pump").position = Vector3(0, -0.085 * bolt(wait), 0)
		"rifle", "longeye":
			var k := maxf(open, bolt(wait))
			var lift := clampf(k * 4.0, 0.0, 1.0)
			var back := clampf((k - 0.25) / 0.75, 0.0, 1.0)
			gun.get_node("Bolt").transform = Transform3D(Basis(Vector3.UP, -1.05 * lift), Vector3(0, -0.075 * back, 0.036))


## 0 shut … 1 pulled back, while `wait` goes from 1 (the shot) to 0 (ready again).
static func bolt(wait: float) -> float:
	return smoothstep(0.80, 0.52, wait) * smoothstep(0.10, 0.36, wait)


# ---------------------------------------------------------------- how they sound

static func warm() -> void:
	_flame()
	for w: String in ["shot", "rap", "chip", "past", "click", "open", "round", "shut"]:
		sound(w)


static func sound(what: String) -> AudioStreamWAV:
	if _bank.has(what):
		return _bank[what]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(what)
	var v := [0.0, 0.0, 0.0, 0.0]
	var rate := float(KvShelters.RATE)
	match what:
		"shot":                              # the crack, the thump in the chest, then the lane answers from wall to wall
			var back := []
			for i in 13:
				back.append([0.045 + 0.055 * i + rng.randf_range(0.0, 0.03), 0.42 * pow(0.76, i)])
			_bank[what] = KvShelters._wav(int(rate * 1.9), func(i: int) -> float:
				var s := i / rate
				var out := clampf(3.2 * rng.randf_range(-1, 1) * exp(-55.0 * s), -1, 1) * 0.9 + 0.95 * sin(TAU * (62.0 + 70.0 * exp(-30.0 * s)) * s) * exp(-11.0 * s)
				v[2] = 0.0
				for e: Array in back:
					var u: float = s - e[0]
					if u > 0.0 and u < 0.35:
						v[2] += e[1] * exp(-15.0 * u)
				var soft := 0.42 * exp(-1.1 * s) + 0.05      # each wall takes more of the bright part away
				v[0] += (rng.randf_range(-1, 1) - v[0]) * soft
				v[1] += (v[0] - v[1]) * soft
				return clampf(out + 1.5 * v[1] * v[2] + 0.30 * v[1] * exp(-2.4 * s), -1, 1) * smoothstep(1.9, 1.5, s))
		"rap":                               # one of many: a dry crack and one short answer, the next comes before the lane has gone quiet
			_bank[what] = KvShelters._wav(int(rate * 0.55), func(i: int) -> float:
				var s := i / rate
				var out := clampf(3.0 * rng.randf_range(-1, 1) * exp(-75.0 * s), -1, 1) * 0.85 + 0.80 * sin(TAU * (84.0 + 90.0 * exp(-38.0 * s)) * s) * exp(-19.0 * s)
				v[0] += (rng.randf_range(-1, 1) - v[0]) * (0.34 * exp(-3.0 * s) + 0.04)
				var u := s - 0.052
				return clampf(out + v[0] * (0.9 * exp(-9.0 * s) + (0.55 * exp(-12.0 * u) if u > 0.0 else 0.0)), -1, 1) * smoothstep(0.55, 0.34, s))
		"chip":
			_bank[what] = KvShelters._wav(int(rate * 0.4), func(i: int) -> float:
				var s := i / rate
				if rng.randf() < 0.010 * exp(-8.0 * s):
					v[0] = rng.randf_range(0.2, 0.7)
				v[0] *= 0.97
				return clampf(rng.randf_range(-1, 1) * (0.9 * exp(-70.0 * s) + v[0] * 0.5) + 0.5 * sin(TAU * 210.0 * s) * exp(-45.0 * s), -1, 1))
		"past":
			_bank[what] = KvShelters._wav(int(rate * 0.22), func(i: int) -> float:
				var s := i / rate
				return clampf(2.0 * rng.randf_range(-1, 1) * exp(-160.0 * s), -1, 1) * 0.8 + 0.22 * rng.randf_range(-1, 1) * exp(-18.0 * s))
		_:
			var tones: Array = {"click": [[2900.0, 160.0, 0.5], [1300.0, 110.0, 0.4]], "open": [[1850.0, 60.0, 0.4], [3300.0, 80.0, 0.3], [760.0, 50.0, 0.4]], "round": [[2400.0, 75.0, 0.35], [4100.0, 90.0, 0.25]], "shut": [[980.0, 45.0, 0.6], [2100.0, 60.0, 0.4], [3600.0, 90.0, 0.2]]}[what]
			_bank[what] = KvShelters._wav(int(rate * 0.18), func(i: int) -> float:
				var s := i / rate
				var out := 0.5 * rng.randf_range(-1, 1) * exp(-300.0 * s)
				for m: Array in tones:
					out += m[2] * sin(TAU * m[0] * s) * exp(-m[1] * s)
				return clampf(out, -1, 1))
	return _bank[what]
