class_name KvChest
extends Node3D
## A sea chest the tide left in the sand (K-49, chapter 65): "bronze" green and grown over with shells, "silver" with its lock in ice,
## "gold" warm, so that the sand round it glows. You hold, the lock gives, the lid goes up, water runs out, light falls on what lies in it.
##   var c := KvChest.make("silver"); c.lay(KvGunLook of yours); add_child(c)
##   c.hold(dt)                    while the finger is down: until HOLD s the lock works; let go, and it is as it was
##   c.done                        it went up by itself afterwards; `opened` tells when
##   c.show_at(2.4)                any moment of it, for a film or a picture
## All of it follows from `at`, seconds since you took hold. It draws nothing at random and knows nothing of what may lie in it.

signal gave                                                  ## the lock
signal opened                                                ## the light is on what lies in it

const KINDS := ["bronze", "silver", "gold"]
const HOLD := 1.2                                            ## s until the lock gives
const ALL := 4.0                                             ## s in all
const LID := Vector2(1.45, 2.75)
const SLOPE := 21.0                                          ## the cloth lies higher at the back: you see what's on it
const SUNK := 0.050                                          ## how deep it sits in the sand
const LIES := 0.032                                          ## the bank goes over the stones of the shore, not between them
const LIGHT := {"bronze": Color(0.84, 0.92, 0.88), "silver": Color(0.72, 0.86, 1.0), "gold": Color(1.0, 0.70, 0.36)}
const SOUNDS := {"bronze": "tick:7,700,0.09", "silver": "tick:12,2900,0.055 ring:3900,16", "gold": "tick:4,520,0.11"}

var kind := "bronze"
var at := 0.0
var done := false
var box: KvMachine
var bed := Node3D.new()                                      ## what lies in it: its origin is the middle of the cloth
var _sand := ShaderMaterial.new()
var _water := ShaderMaterial.new()
var _inside := OmniLight3D.new()
var _warm: OmniLight3D
var _gave := false
var _said := {}
var _drops := CPUParticles3D.new()


static func make(kind_: String) -> KvChest:
	var c := KvChest.new()
	c.kind = kind_
	return c


func _init() -> void:
	bed.name = "Bed"


func _ready() -> void:
	box = KvMachine.make("chest_" + kind, "near")
	box.position.y = -SUNK
	box.rotation = Vector3(deg_to_rad(7.0), 0, deg_to_rad(2.6))         # a wave doesn't put things down straight
	add_child(box)
	box.wet(0.55)
	bed.position = box.place("bed").origin
	bed.rotation.x = deg_to_rad(SLOPE)
	box.add_child(bed)
	var grain := KvMachine.steel().get_shader_parameter("grain_tex") as Texture2D
	_sand.shader = preload("res://game/kv/machines/kv_chest_sand.gdshader")
	_sand.set_shader_parameter("grain_tex", grain)
	_put(_bank(), _sand)
	_water.shader = preload("res://game/kv/machines/kv_chest_water.gdshader")
	_water.set_shader_parameter("grain_tex", grain)
	_water.render_priority = 1
	_put(_fall(), _water)
	_inside.position = Vector3(0, 0.42, 0.10)
	_inside.light_color = LIGHT[kind]
	_inside.omni_range = 1.1
	_inside.omni_attenuation = 1.3
	_inside.light_energy = 0.0
	add_child(_inside)
	if kind == "gold":
		_warm = OmniLight3D.new()
		_warm.position = Vector3(0, 0.27, 0.40)
		_warm.light_color = Color(1.0, 0.58, 0.24)
		_warm.omni_range = 1.5
		_warm.omni_attenuation = 1.6
		_warm.light_specular = 0.3
		add_child(_warm)
	_drops.amount = 60 if Graphics.tier > 0 else 28
	_drops.emitting = false
	_drops.lifetime = 0.55
	_drops.local_coords = false
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drops.emission_box_extents = Vector3(0.45, 0.01, 0.01)
	_drops.position = Vector3(0, 0.05, 0.31)
	_drops.direction = Vector3(0, 1, 0.8)
	_drops.spread = 38.0
	_drops.initial_velocity_min = 0.4
	_drops.initial_velocity_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.007, 0.012)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.72, 0.78, 0.80, 0.55)
	m.roughness = 0.2
	q.material = m
	_drops.mesh = q
	add_child(_drops)
	show_at(at)


func _put(mesh: ArrayMesh, m: Material) -> void:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)


## Lies on the cloth. A gun on its side, so that you see it whole.
func lay(what: Node3D) -> void:
	bed.add_child(what)
	if what is KvGunShape:
		what.by_itself = false
		what.set_level("near")
		what.basis = Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN) * Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)).inverse()      # its left side up: that's where a look shows most
		var m: KvMachine = what.shape
		var b: AABB = Transform3D(what.basis) * (m.transform * (m.skeleton.transform * m.look.mesh.get_aabb()))
		var k := minf(1.0, 1.09 / b.size.x)                    # only the bow is longer than a chest
		what.scale = Vector3.ONE * k
		what.position = Vector3(-b.get_center().x, 0.006 - b.position.y, -b.get_center().z) * k


func hold(dt: float) -> void:
	if at < HOLD:
		show_at(minf(at + dt, HOLD))


## Not held: before HOLD the lock settles again; after it, all goes its way.
func _process(dt: float) -> void:
	if at >= HOLD and at < ALL:
		show_at(minf(at + dt, ALL))


func let_go() -> void:
	if at < HOLD:
		show_at(0.0)


func show_at(s: float) -> void:
	at = s
	if box == null:
		return
	var work := smoothstep(0.0, HOLD, s)
	var shiver := sin(s * 71.0) * 0.5 + sin(s * 113.0) * 0.5 if s < HOLD else 0.0
	# what grew over the lock breaks off piece by piece and falls where such things fall
	for i in 5:
		var name_ := "crust_%d" % (i + 1)
		var broke := HOLD * (0.42 + 0.145 * i)
		_loose(name_, s - broke, Vector3((i - 2) * 0.22, 0.7 + 0.2 * (i % 2), 0.55 + 0.12 * (i % 3)), Vector3(3 + i, 5 - i, 4), shiver * work * 0.0012)
	var fell := s - HOLD
	_loose("lock", fell - 0.06, Vector3(0.10, 0.15, 0.55), Vector3(5, 1, 2.5), 0.0)
	if fell <= 0.06:
		box.move("lock", clampf(work * 0.25 + shiver * work * 0.13, 0.0, 1.0))
	box.move("hasp", smoothstep(HOLD + 0.05, HOLD + 0.30, s) * (1.0 - 0.75 * smoothstep(LID.x + 0.2, LID.y, s)))
	# the lid: stuck, a jerk, then it swings and comes to rest
	var up := smoothstep(LID.x, LID.y, s)
	var jerk := 0.05 * smoothstep(LID.x - 0.12, LID.x, s)
	var rest := 0.035 * sin((s - LID.y) * 13.0) * exp(-(s - LID.y) * 5.0) if s > LID.y else 0.0
	box.move("lid", clampf(maxf(up, jerk) * 0.96 + rest, 0.0, 1.0))
	var shake := 0.004 * exp(-maxf(fell, 0.0) * 9.0) * sin(s * 90.0) if fell > 0.0 else 0.0012 * shiver * work
	box.position = Vector3(shake, -SUNK, 0)
	# water: first over the front, all at once, then in threads, then drops
	var w := smoothstep(LID.x - 0.10, LID.x + 0.20, s) * (1.0 - 0.72 * smoothstep(2.2, 3.1, s)) * (1.0 - smoothstep(3.0, 4.6, s))
	_water.set_shader_parameter("runs", w)
	_water.set_shader_parameter("at", maxf(s - LID.x + 0.10, 0.0))
	_sand.set_shader_parameter("ran", smoothstep(LID.x + 0.1, 3.0, s))
	_drops.emitting = w > 0.25 and is_inside_tree()
	var lit := smoothstep(LID.x + 0.35, 3.3, s)
	_inside.light_energy = lit * (2.6 if kind == "gold" else 2.0)
	if _warm:
		_warm.light_energy = (0.55 + 0.05 * sin(Time.get_ticks_msec() * 0.0021)) * (1.0 + 1.4 * lit)
	for q: Array in [["work", 0.10, SOUNDS[kind]], ["gave", HOLD, "drop:190 ring:640,14"], ["creak", LID.x, "creak:150,0.9"], ["pour", LID.x + 0.05, "pour:1.6"], ["rests", LID.y, "drop:120"]]:
		if s >= q[1] and s < q[1] + 0.3 and not _said.has(q[0]):
			_said[q[0]] = true
			_say(q[2])
	if s <= 0.0:
		_said.clear()
		_gave = false
		done = false
	if s >= HOLD and not _gave:
		_gave = true
		gave.emit()
	if s >= ALL and not done:
		done = true
		opened.emit()


## A part that comes off: flies, falls, lies.
func _loose(part: String, since: float, flies: Vector3, spins: Vector3, trembles: float) -> void:
	if not box.parts.has(part):
		return
	var b: int = box.parts[part]
	var home := box.skeleton.get_bone_rest(b).origin
	if since <= 0.0:
		box.skeleton.set_bone_pose_position(b, home + Vector3(trembles, 0, 0))
		box.skeleton.set_bone_pose_rotation(b, Quaternion.IDENTITY)
		return
	var ground := SUNK + LIES + 0.012 + 0.10 * clampf(1.0 - (home.z + 0.1 - 0.235) / 0.5, 0.0, 1.0)
	var falls := (flies.y + sqrt(flies.y * flies.y + 2.0 * 9.8 * maxf(home.y - ground, 0.0))) / 9.8
	var t := minf(since, falls)
	box.skeleton.set_bone_pose_position(b, home + flies * t + Vector3.DOWN * 4.9 * t * t)
	box.skeleton.set_bone_pose_rotation(b, Quaternion.from_euler(spins * t))


## Sand and stones thrown up round it by the waves, more on one side. A hole where the chest stands.
func _bank() -> ArrayMesh:
	var n := 72
	var rows := 15
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var half := Vector2(0.565, 0.222)
	for j in rows + 1:
		var q := float(j) / rows
		for i in n + 1:
			var a := TAU * i / n
			var way := Vector2(cos(a), sin(a))
			var edge := way * minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
			var far := (0.62 + 0.13 * sin(a * 3.0 + 1.0) + 0.07 * sin(a * 7.0)) * (0.75 + 0.25 * absf(way.y))
			var p := edge + way * far * q
			var high := (0.060 + 0.045 * sin(a + 2.4) + 0.012 * sin(a * 5.0)) * pow(1.0 - q, 1.7) * (1.0 + 0.5 * sin(q * 5.0)) - 0.010 * q
			var front := maxf(0.0, way.y)
			high *= 1.0 - 0.85 * front * (1.0 - absf(way.x))
			v.append(Vector3(p.x, high + LIES, p.y))
			c.append(Color(1.0 - smoothstep(0.0, 0.45, q), clampf((1.0 - q) * smoothstep(0.35, 0.8, front) * (1.0 - smoothstep(0.35, 0.75, absf(p.x))) + 0.001, 0.0, 1.0) if front > 0.3 else 0.0, 0.0, 1.0 - q))
	for j in rows:
		for i in n:
			var k := j * (n + 1) + i
			ix.append_array(PackedInt32Array([k, k + n + 2, k + 1, k, k + n + 1, k + n + 2]))
	return _mesh(v, c, PackedVector2Array(), ix)


## Over the front's edge, down to the sand, a little away from the boards.
func _fall() -> ArrayMesh:
	var n := 40
	var rows := 8
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for j in rows + 1:
		var q := float(j) / rows
		for i in n + 1:
			var x := -0.54 + 1.08 * i / n
			var edge := box.transform * Vector3(x, 0.304, 0.226)
			var out := edge.z + 0.030 * minf(q * 6.0, 1.0) + 0.060 * sqrt(q) + 0.008 * sin(x * 23.0) * q
			var y := lerpf(edge.y, 0.016 + LIES, q * q * 0.75 + q * 0.25)
			v.append(Vector3(x, y, out))
			c.append(Color(1, 1, 1, clampf(0.62 + 0.38 * sin(x * 9.0 + 1.1) + 0.25 * sin(x * 21.0) + x * 0.35, 0.05, 1.0)))
			uv.append(Vector2(x, q * (0.302 - SUNK) / 0.25))
	for j in rows:
		for i in n:
			var k := j * (n + 1) + i
			ix.append_array(PackedInt32Array([k, k + 1, k + n + 2, k, k + n + 2, k + n + 1]))
	return _mesh(v, c, uv, ix)


static func _mesh(v: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, ix: PackedInt32Array) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in v.size():
		t.set_color(c[i])
		t.set_uv(uv[i] if not uv.is_empty() else Vector2(v[i].x, v[i].z))
		t.add_vertex(v[i])
	for i in ix:
		t.add_index(i)
	t.generate_normals()
	return t.commit()


func _say(recipe: String) -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var a := AudioStreamPlayer3D.new()
	a.bus = KvSound.WORLD
	a.stream = KvGunTale.sound(recipe)
	a.unit_size = 4.0
	a.volume_db = -6.0
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()
