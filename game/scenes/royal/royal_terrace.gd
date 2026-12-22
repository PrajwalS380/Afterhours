class_name RoyalTerrace
extends Node3D
## The Royal Terrace (D-1556): the place the game opens on and the lobby stands in. A marble palace terrace at dusk
## above the bay: a mirror floor with a brass-inlaid medallion, an arcade of cusped arches with fluted columns, pierced
## marble railings, fire bowls, silk banners with the 3:17 clock, a parked car, and beyond it the sea, the hills, the
## city's towers, a cable bridge and the clock tower. Everything here is ours, built in code.
## The hero stands at the origin facing +z.

const ArcadeZ := -7.0
const FLOOR_LAYER := 1 << 9          ## only the main camera sees the floor; the mirror camera looks up through it
const SUN := Vector3(0.32, 0.03, -0.95)
const IVORY := Color(0.72, 0.64, 0.54)
const GOLD := Color(0.95, 0.66, 0.28)
const WINE := Color(0.2, 0.012, 0.04)

var low := false                     ## Low tier: no mirror, no sun shadows, fewer petals
var camera: Camera3D
var environment: Environment
var _mirror: SubViewport
var _mirror_cam: Camera3D
var _floor_mat: ShaderMaterial
var _fires: Array[OmniLight3D] = []
var _t := 0.0


func _ready() -> void:
	low = Graphics.tier == Graphics.Tier.LOW
	_light()
	_floor()
	_palace()
	_fire_bowls()
	_distance()
	_petals()
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 34.0
	camera.near = 0.1
	camera.far = 4000.0
	add_child(camera)
	camera.current = true
	place_camera(Vector3(0.2, 1.12, 4.7), Vector3(0.05, 1.04, 0.0))
	if not low:
		_mirror_setup()


func place_camera(at: Vector3, look: Vector3, fov := 34.0) -> void:
	camera.look_at_from_position(at, look)
	camera.fov = fov


func _process(delta: float) -> void:
	_t += delta
	for i in _fires.size():
		_fires[i].light_energy = 2.6 + 0.5 * sin(_t * 9.0 + i * 2.1) + 0.35 * sin(_t * 17.3 + i)
	if _mirror_cam:
		var x := camera.global_transform
		var f := -x.basis.z
		var eye := Vector3(x.origin.x, -x.origin.y, x.origin.z)
		_mirror_cam.look_at_from_position(eye, eye + Vector3(f.x, -f.y, f.z))
		_mirror_cam.fov = camera.fov
		var want := Vector2i(get_viewport().get_visible_rect().size * 0.5).max(Vector2i(16, 16))
		if _mirror.size != want:
			_mirror.size = want


# ---------------------------------------------------------------- light and sky

func _light() -> void:
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://game/art/shaders/royal_sky.gdshader")
	sm.set_shader_parameter("noise_tex", NightKit.noise(0.012, 512))
	sm.set_shader_parameter("sun_dir", SUN)
	var sky := Sky.new()
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY      # lit once; the drifting clouds don't re-light the scene
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = Color(0.5, 0.42, 0.78)      # violet dusk in the shade, against the gold
	environment.ambient_light_sky_contribution = 0.35
	environment.ambient_light_energy = 0.62
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 6.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.7
	environment.glow_bloom = 0.03
	environment.glow_hdr_threshold = 1.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.08
	environment.set_meta("no_fog", true)
	var we := WorldEnvironment.new()
	we.environment = environment
	add_child(we)
	var sun := DirectionalLight3D.new()             # the last light, from behind: long shadows towards us, gold rims
	sun.light_color = Color(1.0, 0.64, 0.42)
	sun.light_energy = 1.7
	sun.basis = Basis.looking_at(-Vector3(0.42, 0.24, -0.88))
	sun.shadow_enabled = not low
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 22.0
	sun.shadow_blur = 1.6
	add_child(sun)
	var key := SpotLight3D.new()                    # the portrait key, front left, on the hero
	key.position = Vector3(-2.6, 3.3, 4.0)
	key.basis = Basis.looking_at(Vector3(0, 1.15, 0) - key.position)
	key.light_color = Color(1.0, 0.92, 0.83)
	key.light_energy = 11.0
	key.spot_range = 9.0
	key.spot_angle = 24.0
	key.spot_angle_attenuation = 0.7
	key.shadow_enabled = not low
	add_child(key)
	var fill := OmniLight3D.new()                   # violet sky fill on the shadow side
	fill.position = Vector3(2.8, 1.7, 2.8)
	fill.light_color = Color(0.62, 0.5, 1.0)
	fill.light_energy = 1.5
	fill.omni_range = 5.5
	fill.light_specular = 0.2
	add_child(fill)
	var car_light := SpotLight3D.new()              # a soft box over the car's shoulder
	car_light.position = Vector3(1.6, 3.6, 0.4)
	car_light.basis = Basis.looking_at(Vector3(4.2, 0.7, -3.2) - car_light.position)
	car_light.light_color = Color(1.0, 0.82, 0.66)
	car_light.light_energy = 5.0
	car_light.spot_range = 8.0
	car_light.spot_angle = 32.0
	add_child(car_light)


# ---------------------------------------------------------------- the mirror floor

func _floor() -> void:
	_floor_mat = ShaderMaterial.new()
	_floor_mat.shader = preload("res://game/art/shaders/royal_marble.gdshader")
	_floor_mat.set_shader_parameter("noise_tex", NightKit.noise(0.01, 512))
	_floor_mat.set_shader_parameter("mirror", 0.0)
	var p := PlaneMesh.new()
	p.size = Vector2(30, 22)
	var mi := MeshInstance3D.new()
	mi.name = "Floor"
	mi.mesh = p
	mi.material_override = _floor_mat
	mi.position = Vector3(0, 0, 2.6)
	mi.layers = FLOOR_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _mirror_setup() -> void:
	_mirror = SubViewport.new()
	_mirror.name = "Mirror"
	_mirror.world_3d = get_viewport().find_world_3d()
	_mirror.size = Vector2i(640, 288)
	_mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_mirror.msaa_3d = Viewport.MSAA_DISABLED
	_mirror.positional_shadow_atlas_size = 0
	add_child(_mirror)
	_mirror_cam = Camera3D.new()
	_mirror_cam.near = 0.1
	_mirror_cam.far = 4000.0
	_mirror_cam.cull_mask = 0xFFFFF & ~FLOOR_LAYER
	var env := environment.duplicate() as Environment
	env.glow_enabled = false
	env.adjustment_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_mirror_cam.environment = env
	_mirror.add_child(_mirror_cam)
	_mirror_cam.current = true
	_floor_mat.set_shader_parameter("mirror_tex", _mirror.get_texture())
	_floor_mat.set_shader_parameter("mirror", 1.0)


# ---------------------------------------------------------------- the palace

func _palace() -> void:
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://game/art/shaders/royal_stone.gdshader")
	stone.set_shader_parameter("noise_tex", NightKit.noise(0.012, 512))
	var k := PartKit.new(not low)
	k.custom_mats["ivory"] = stone
	if not PartKit.cached("royal_palace"):
		palace(k)
	k.commit(self, "Palace", 400.0, "royal_palace")
	var car := VehicleLook.build(load("res://game/data/vehicles/garuda.tres") as VehicleData)
	car.name = "Car"
	car.position = Vector3(4.55, 0.0, -3.9)
	car.rotation.y = PI - 0.7
	add_child(car)


## The multifoil arch line, from the right springing to the left: a pointed curve scalloped into lobes.
static func arch_line(half: float, spring: float, rise: float, lobes: int, depth: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var steps := lobes * 10
	for i in steps + 1:
		var f := float(i) / steps
		var a := PI * f
		var side := cos(a)
		var up := pow(sin(a), 0.82) + 0.12 * pow(maxf(0.0, 1.0 - absf(side) * 3.2), 1.6)       # a small ogee point
		var lobe := absf(sin(f * lobes * PI)) * depth
		out.append(Vector2(side * (half + lobe - depth), spring + up * (rise + lobe - depth)))
	return out


static func palace(k: PartKit) -> void:
	var bays := [[0.0, 3.3, 3.1, 1.35, 11], [-5.35, 1.55, 3.0, 0.95, 9], [5.35, 1.55, 3.0, 0.95, 9], [-9.35, 1.55, 3.0, 0.95, 9], [9.35, 1.55, 3.0, 0.95, 9]]
	for b: Array in bays:
		_bay(k, float(b[0]), float(b[1]), float(b[2]), float(b[3]), int(b[4]))
	for x: float in [-11.35, -7.35, -3.75, 3.75, 7.35, 11.35]:
		_column(k, Vector3(x, 0, ArcadeZ), 3.0)
	# cornice, brackets and parapet over the arcade
	k.box("ivory", IVORY, Vector3(0, 5.28, ArcadeZ), Vector3(24.0, 0.22, 0.95))
	k.box("metal_bright", GOLD, Vector3(0, 5.16, ArcadeZ + 0.45), Vector3(24.0, 0.035, 0.03))
	k.box("ivory", IVORY.darkened(0.08), Vector3(0, 5.5, ArcadeZ + 0.25), Vector3(24.4, 0.12, 1.7), Basis(Vector3.RIGHT, 0.18))
	for i in 49:
		var bx := -12.0 + i * 0.5
		k.blob("ivory", IVORY.darkened(0.1), Vector3(bx, 5.1, ArcadeZ + 0.55), Vector3(0.06, 0.14, 0.2), Basis(Vector3.RIGHT, 0.5), 0.6)
	# railings between the columns and down the terrace's sides
	for b: Array in bays:
		var half: float = b[1]
		_railing(k, Transform3D(Basis.IDENTITY, Vector3(float(b[0]) - half + 0.1, 0, ArcadeZ)), (half - 0.1) * 2.0)
	for s: float in [-1.0, 1.0]:
		_railing(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * 11.35, 0, ArcadeZ + 14.0)), 14.0)
	# steps' edge below the arcade, a brass strip along the floor
	k.box("ivory", IVORY.darkened(0.15), Vector3(0, 0.05, ArcadeZ + 0.05), Vector3(24.0, 0.1, 1.1))
	k.box("metal_bright", GOLD, Vector3(0, 0.104, ArcadeZ + 0.56), Vector3(24.0, 0.012, 0.03))
	for s: float in [-1.0, 1.0]:
		_banner(k, Vector3(s * 3.75, 2.72, ArcadeZ + 0.62))
		_banner(k, Vector3(s * 7.35, 2.72, ArcadeZ + 0.62))
		_pedestal(k, Vector3(s * 2.05, 0, -3.4))
		_pedestal(k, Vector3(s * 6.6, 0, -5.8))
	for x: float in [0.0, -5.35, 5.35]:
		_lantern(k, Vector3(x, 4.2 if x == 0.0 else 3.75, ArcadeZ), 0.75 if x == 0.0 else 0.5)
	# velvet ropes on brass posts, leading in to the hero from behind
	for s: float in [-1.0, 1.0]:
		var prev := Vector3.INF
		for i in 4:
			var at := Vector3(s * (1.35 + i * 0.12), 0, -1.7 - i * 1.35)
			k.lathe("metal_bright", GOLD, at, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.16, 0.02),
				Vector2(0.12, 0.045), Vector2(0.035, 0.07), Vector2(0.022, 0.12), Vector2(0.022, 0.78), Vector2(0.04, 0.8), Vector2(0.04, 0.83),
				Vector2(0.022, 0.85), Vector2(0.045, 0.9), Vector2(0.05, 0.93), Vector2(0.035, 0.97), Vector2(0.0, 0.985)]), 20)
			var top := at + Vector3(0, 0.815, 0)
			if prev != Vector3.INF:
				var rope := PackedVector3Array()
				for j in 13:
					var f := j / 12.0
					rope.append(prev.lerp(top, f) - Vector3(0, 0.24 * sin(PI * f), 0))
				k.tube("fabric", Color(0.3, 0.015, 0.05), rope, 0.021, 10)
				for e: Vector3 in [rope[0], rope[12]]:
					k.blob("metal_bright", GOLD, e, Vector3(0.028, 0.028, 0.028), Basis.IDENTITY, 0.9)
			prev = top


static func _bay(k: PartKit, cx: float, half: float, spring: float, rise: float, lobes: int) -> void:
	var line := arch_line(half - 0.02, spring, rise, lobes, 0.17)
	var top := 5.2
	var wall := PackedVector2Array([Vector2(-half - 0.45, spring), Vector2(-half - 0.45, top), Vector2(half + 0.45, top), Vector2(half + 0.45, spring)])
	wall.append_array(line)
	k.plate("ivory", IVORY, Vector3(cx, 0, ArcadeZ), Vector3.RIGHT, Vector3.UP, wall, 0.5)
	for z: float in [0.262, -0.262]:                         # a gold bead round the scallops, an ivory moulding outside it
		var bead := PackedVector3Array()
		var outer := PackedVector3Array()
		for p in line:
			bead.append(Vector3(cx + p.x, p.y, ArcadeZ + z))
			outer.append(Vector3(cx + p.x * (1.0 + 0.13 / half), p.y + 0.12, ArcadeZ + z))
		k.tube("metal_bright", GOLD, bead, 0.022, 6)
		k.tube("ivory", IVORY.lightened(0.15), outer, 0.03, 6)
	# spandrels: a brass sun-flower each side, leaves trailing down
	for s: float in [-1.0, 1.0]:
		var c := Vector3(cx + s * (half - 0.35), top - 0.55, ArcadeZ + 0.26)
		var r := 0.24 if half > 2.0 else 0.17
		k.torus("metal_bright", GOLD, c, Vector3.BACK, r, 0.014, 28, 6)
		for i in 12:
			var a := TAU * i / 12.0
			k.blob("metal_bright", GOLD, c + Vector3(cos(a), sin(a), 0) * r * 0.62, Vector3(r * 0.3, r * 0.1, 0.018), Basis(Vector3.BACK, a), 0.9)
		k.blob("paint", Color(0.02, 0.2, 0.14), c + Vector3(0, 0, 0.01), Vector3(r * 0.26, r * 0.26, 0.03), Basis.IDENTITY, 1.0)


static func _column(k: PartKit, at: Vector3, h: float) -> void:
	k.box("ivory", IVORY, at + Vector3(0, 0.2, 0), Vector3(0.78, 0.4, 0.78))
	k.box("metal_bright", GOLD, at + Vector3(0, 0.41, 0), Vector3(0.7, 0.02, 0.7))
	k.lathe("ivory", IVORY, at + Vector3(0, 0.42, 0), Vector3.UP, PackedVector2Array([Vector2(0.33, 0.0), Vector2(0.35, 0.04), Vector2(0.33, 0.09),
		Vector2(0.27, 0.12), Vector2(0.3, 0.2), Vector2(0.31, 0.27), Vector2(0.26, 0.36), Vector2(0.24, 0.38)]), 32)
	for i in 16:                                                # lotus petals round the foot
		var a := TAU * i / 16.0
		k.blob("ivory", IVORY.lightened(0.1), at + Vector3(cos(a) * 0.285, 0.66, sin(a) * 0.285), Vector3(0.03, 0.11, 0.05), Basis(Vector3.UP, -a), 0.9)
	k.torus("metal_bright", GOLD, at + Vector3(0, 0.81, 0), Vector3.UP, 0.245, 0.018, 32, 6)
	var rows := []                                               # the fluted shaft, slightly swelling
	for j in 9:
		var f := j / 8.0
		var row := []
		for i in 96:
			var a := TAU * i / 96.0
			var r := (0.225 - 0.035 * f + 0.012 * sin(PI * f)) * (1.0 - 0.075 * absf(sin(a * 8.0)))
			row.append(at + Vector3(cos(a) * r, lerpf(0.82, h - 0.42, f), sin(a) * r))
		rows.append(row)
	k.grid("ivory", IVORY, rows)
	k.torus("metal_bright", GOLD, at + Vector3(0, h - 0.42, 0), Vector3.UP, 0.2, 0.02, 32, 6)
	k.lathe("ivory", IVORY, at + Vector3(0, h - 0.4, 0), Vector3.UP, PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.21, 0.06), Vector2(0.28, 0.16),
		Vector2(0.36, 0.22), Vector2(0.36, 0.25), Vector2(0.0, 0.25)]), 32)
	for i in 12:
		var a := TAU * i / 12.0
		k.blob("metal_bright", GOLD, at + Vector3(cos(a) * 0.255, h - 0.27, sin(a) * 0.255), Vector3(0.018, 0.1, 0.045), Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.45), 0.9)
	k.box("ivory", IVORY, at + Vector3(0, h - 0.07, 0), Vector3(0.82, 0.16, 0.72))
	k.box("ivory", IVORY, at + Vector3(0, (h + 5.2) * 0.5, 0), Vector3(0.5, 5.2 - h, 0.56))
	k.box("metal_bright", GOLD, at + Vector3(0, h + 0.03, 0), Vector3(0.84, 0.018, 0.74))


## A pierced marble railing along +x of `x`: posts, a rounded rail and star-and-ring lattice panels.
static func _railing(k: PartKit, x: Transform3D, length: float) -> void:
	k.push(x)
	var n := maxi(1, roundi(length / 1.25))
	var w := length / n
	k.box("ivory", IVORY, Vector3(length * 0.5, 0.12, 0), Vector3(length, 0.16, 0.26))
	k.loft("ivory", IVORY.lightened(0.08), PackedVector3Array([Vector3(0, 0.98, 0), Vector3(length, 0.98, 0)]),
		[Vector4(0.15, 0.055, 0.6, 0), Vector4(0.15, 0.055, 0.6, 0)], Vector3.BACK, 16)
	k.box("metal_bright", GOLD, Vector3(length * 0.5, 0.905, 0.1), Vector3(length, 0.014, 0.02))
	for i in n + 1:
		k.box("ivory", IVORY, Vector3(i * w, 0.52, 0), Vector3(0.12, 0.8, 0.16))
	for i in n:
		var c := Vector3((i + 0.5) * w, 0.55, 0)
		var pw := w - 0.12
		var cell := pw / 4.0
		for cx in 4:
			for cy in 3:
				var o := c + Vector3((cx - 1.5) * cell, (cy - 1.0) * 0.235, 0)
				k.torus("ivory", IVORY, o, Vector3.BACK, 0.075, 0.013, 14, 5)
				for d in 4:
					var a := PI * 0.25 + d * PI * 0.5
					var dir := Vector3(cos(a), sin(a), 0)
					k.cyl("ivory", IVORY, o + dir * 0.07, o + Vector3(signf(dir.x) * cell * 0.5, signf(dir.y) * 0.118, 0), 0.012, -1.0, 5, false)
				k.blob("ivory", IVORY, o, Vector3(0.03, 0.03, 0.014), Basis(Vector3.BACK, PI * 0.25), 0.5)
	k.pop()


## Silk hanging on a brass rod: wine red, gold bordered, the 3:17 clock in gold thread, a swallow-tail hem with tassels.
static func _banner(k: PartKit, at: Vector3) -> void:
	k.cyl("metal_bright", GOLD, at + Vector3(-0.42, 0, 0), at + Vector3(0.42, 0, 0), 0.02, -1.0, 12)
	for s: float in [-1.0, 1.0]:
		k.blob("metal_bright", GOLD, at + Vector3(s * 0.45, 0, 0), Vector3(0.045, 0.035, 0.035), Basis.IDENTITY, 1.0)
	var rows := []
	for j in 17:
		var f := j / 16.0
		var row := []
		for i in 13:
			var u := i / 12.0 * 2.0 - 1.0
			row.append(at + Vector3(u * 0.35, -f * (1.55 + 0.25 * (1.0 - absf(u)) * -1.0), 0.03 + 0.025 * sin(u * 7.0) * f))
		rows.append(row)
	k.grid("cloth", WINE, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.BACK)
	var back := rows.duplicate()
	k.grid("cloth", WINE.darkened(0.4), back, false, false, func(_p: Vector3) -> Vector3: return Vector3.FORWARD)
	for s: float in [-1.0, 1.0]:
		k.box("metal_bright", GOLD, at + Vector3(s * 0.33, -0.74, 0.062), Vector3(0.016, 1.42, 0.004))
	var c := at + Vector3(0, -0.62, 0.07)
	k.torus("metal_bright", GOLD, c, Vector3.BACK, 0.2, 0.013, 36, 6)
	k.torus("metal_bright", GOLD, c, Vector3.BACK, 0.165, 0.004, 36, 5)
	for i in 12:
		var a := TAU * i / 12.0
		k.box("metal_bright", GOLD, c + Vector3(cos(a), sin(a), 0) * 0.143, Vector3(0.028, 0.007 if i % 3 else 0.013, 0.005), Basis(Vector3.BACK, a))
	for hand: Array in [[PI * 0.5 - deg_to_rad(98.5), 0.085, 0.013], [PI * 0.5 - deg_to_rad(102.0), 0.125, 0.008]]:
		var a: float = hand[0]
		k.box("metal_bright", GOLD, c + Vector3(cos(a), sin(a), 0) * float(hand[1]) * 0.5, Vector3(hand[1], hand[2], 0.006), Basis(Vector3.BACK, a))
	for p: Vector3 in [Vector3(-0.34, -1.58, 0.03), Vector3(0.34, -1.58, 0.03)]:
		k.cyl("metal_bright", GOLD, at + p, at + p + Vector3(0, -0.12, 0), 0.012, 0.024, 8)


static func _pedestal(k: PartKit, at: Vector3) -> void:
	k.lathe("ivory", IVORY, at, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.34, 0.08), Vector2(0.28, 0.12), Vector2(0.22, 0.17),
		Vector2(0.15, 0.24), Vector2(0.13, 0.45), Vector2(0.15, 0.62), Vector2(0.2, 0.68), Vector2(0.24, 0.7), Vector2(0.24, 0.74), Vector2(0.0, 0.74)]), 32)
	k.torus("metal_bright", GOLD, at + Vector3(0, 0.45, 0), Vector3.UP, 0.137, 0.014, 28, 6)
	k.torus("metal_bright", GOLD, at + Vector3(0, 0.1, 0), Vector3.UP, 0.312, 0.012, 32, 6)
	k.lathe("metal_bright", GOLD, at + Vector3(0, 0.74, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.07, 0.04), Vector2(0.16, 0.08),
		Vector2(0.29, 0.17), Vector2(0.36, 0.27), Vector2(0.39, 0.3), Vector2(0.385, 0.315), Vector2(0.34, 0.29), Vector2(0.2, 0.2), Vector2(0.0, 0.17)]), 40)
	for i in 20:                                              # hammered flutes round the bowl
		var a := TAU * i / 20.0
		k.blob("metal_bright", GOLD.darkened(0.12), at + Vector3(cos(a) * 0.268, 0.905, sin(a) * 0.268), Vector3(0.022, 0.075, 0.03), Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.85), 0.9)
	k.lathe("raw", Color(0.03, 0.015, 0.01), at + Vector3(0, 0.95, 0), Vector3.UP, PackedVector2Array([Vector2(0.33, 0.0), Vector2(0.2, 0.05), Vector2(0.0, 0.07)]), 20)


## A pierced brass lantern on its chain; the light inside is a halo added in _fire_bowls.
static func _lantern(k: PartKit, at: Vector3, size: float) -> void:
	k.push(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at))
	k.cyl("metal", GOLD, Vector3(0, 0.0, 0), Vector3(0, 0.6, 0), 0.008, -1.0, 6)
	k.lathe("metal_bright", GOLD, Vector3(0, -0.2, 0), Vector3.UP, PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.17, 0.05), Vector2(0.06, 0.13), Vector2(0.02, 0.2)]), 16)
	k.lathe("metal_bright", GOLD, Vector3(0, -0.72, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.03), Vector2(0.12, 0.1), Vector2(0.2, 0.14), Vector2(0.2, 0.16)]), 16)
	for i in 8:
		var a := TAU * i / 8.0
		k.cyl("metal_bright", GOLD, Vector3(cos(a) * 0.19, -0.57, sin(a) * 0.19), Vector3(cos(a) * 0.19, -0.2, sin(a) * 0.19), 0.01, -1.0, 6)
	k.cyl("lamp", Color(1, 1, 1), Vector3(0, -0.54, 0), Vector3(0, -0.24, 0), 0.13, -1.0, 16)
	k.pop()


# ---------------------------------------------------------------- fire

func _fire_bowls() -> void:
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://game/art/shaders/campfire_flame.gdshader")
	fm.set_shader_parameter("gain", 0.42)
	for bowl: Vector3 in [Vector3(-2.05, 0.98, -3.4), Vector3(2.05, 0.98, -3.4), Vector3(-6.6, 0.98, -5.8), Vector3(6.6, 0.98, -5.8)]:
		var tongues := [[Vector3(0, 0, 0), 0.62, 0.95, 0.12], [Vector3(0.1, 0, 0.05), 0.34, 0.6, 0.43], [Vector3(-0.11, 0, 0.04), 0.34, 0.55, 0.77]]
		for tg: Array in tongues:
			var q := QuadMesh.new()
			q.size = Vector2(tg[1], tg[2])
			q.center_offset = Vector3(0, float(tg[2]) * 0.5, 0)
			var mi := MeshInstance3D.new()
			mi.mesh = q
			mi.material_override = fm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = bowl + (tg[0] as Vector3)
			mi.set_instance_shader_parameter("seed", float(tg[3]) + bowl.x * 0.13)
			add_child(mi)
		var h := NightKit.halo(Color(1.0, 0.5, 0.18), 1.3, 0.28)
		h.position = bowl + Vector3(0, 0.35, 0)
		add_child(h)
		if absf(bowl.x) < 4.0:
			var l := OmniLight3D.new()
			l.position = bowl + Vector3(0, 0.5, 0)
			l.light_color = Color(1.0, 0.5, 0.2)
			l.omni_range = 6.5
			l.light_size = 0.2
			add_child(l)
			_fires.append(l)
	for x: float in [0.0, -5.35, 5.35]:
		var h := NightKit.halo(Color(1.0, 0.72, 0.38), 0.8, 0.9)
		h.position = Vector3(x, 3.9 if x == 0.0 else 3.55, ArcadeZ)
		add_child(h)


# ---------------------------------------------------------------- the bay and the city

func _distance() -> void:
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	var sp := PlaneMesh.new()
	sp.size = Vector2(7000, 3600)
	sea.mesh = sp
	sea.position = Vector3(0, -38, -1812)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://game/art/shaders/royal_sea.gdshader")
	sm.set_shader_parameter("noise_tex", NightKit.noise(0.02, 256))
	sm.set_shader_parameter("sun_dir", SUN)
	sea.material_override = sm
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	city(st)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "City"
	mi.mesh = st.commit()
	var cm := ShaderMaterial.new()
	cm.shader = preload("res://game/art/shaders/royal_city.gdshader")
	cm.set_shader_parameter("sun_dir", SUN)
	mi.material_override = cm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# the clock tower's lit face
	var dial := NightKit.halo(Color(1.0, 0.82, 0.5), 11.0, 1.1)
	dial.position = Vector3(-62, 47, -372)
	add_child(dial)


## Hills, towers, domes, the bridge and the clock tower as one mesh. Colour alpha 1 = has windows.
static func city(st: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	var ridge := FastNoiseLite.new()
	ridge.seed = 5
	ridge.frequency = 0.0022
	for layer: Array in [[-2700.0, 250.0, 0.0], [-1900.0, 140.0, 700.0]]:            # two far ranges
		var z: float = layer[0]
		var px := -2600.0
		while px < 2600.0:
			var h0 := _ridge(ridge, px, layer)
			var h1 := _ridge(ridge, px + 52.0, layer)
			_quad(st, Vector3(px, -40, z), Vector3(px + 52, -40, z), Vector3(px + 52, h1, z - 60), Vector3(px, h0, z - 60), Color(0.9, 0.8, 1.1, 0.0))
			px += 52.0
	for i in 130:                                                                       # the far shore's towers
		var left := i < 80
		var x := rng.randf_range(-900, -70) if left else rng.randf_range(330, 1100)
		var z := rng.randf_range(-1150, -640)
		var tall := pow(rng.randf(), 2.6) * (190.0 if left else 150.0) + 24.0
		var w := rng.randf_range(16, 34)
		var shade := rng.randf_range(0.75, 1.25)
		var c := Color(shade, shade, shade, 1.0)
		_block(st, Vector3(x, -38, z), Vector3(w, tall + 38.0, w * rng.randf_range(0.7, 1.2)), c)
		if tall > 70.0:                                                                 # set-back crowns and masts
			_block(st, Vector3(x, tall, z), Vector3(w * 0.62, tall * 0.13, w * 0.6), c)
			_block(st, Vector3(x, tall * 1.13, z), Vector3(1.4, tall * 0.2, 1.4), Color(0.5, 0.5, 0.6, 0.0))
	for i in 60:                                                                       # low roofs along the water
		_block(st, Vector3(rng.randf_range(-900, 1000), -38, rng.randf_range(-640, -580)), Vector3(rng.randf_range(14, 40), rng.randf_range(9, 30), 18), Color(0.9, 0.85, 0.9, 1.0))
	var stone := Color(1.5, 1.15, 1.05, 0.0)
	# the clock tower
	var ct := Vector3(-62, -38, -390)
	_block(st, ct, Vector3(24, 20, 24), stone)
	_block(st, ct + Vector3(0, 20, 0), Vector3(15, 52, 15), stone)
	_block(st, ct + Vector3(0, 72, 0), Vector3(18, 3, 18), stone)
	_block(st, ct + Vector3(0, 75, 0), Vector3(16, 20, 16), stone)
	_block(st, ct + Vector3(0, 95, 0), Vector3(19, 2.4, 19), stone)
	_dome(st, ct + Vector3(0, 97, 0), 8.0, 15.0, stone)
	for sx: float in [-8.0, 8.0]:
		_dome(st, ct + Vector3(sx, 97, 8), 1.8, 6.0, stone)
	# a domed palace on the point to the right
	var pl := Vector3(118, -38, -330)
	_block(st, pl, Vector3(110, 26, 34), Color(1.5, 1.15, 1.05, 1.0))
	_dome(st, pl + Vector3(0, 30, 0), 15.0, 26.0, stone)
	_block(st, pl + Vector3(0, 24, 0), Vector3(30, 8, 30), stone)
	for dx: float in [-52.0, -27.0, 27.0, 52.0]:
		_block(st, pl + Vector3(dx, 26, 0), Vector3(9, 9, 9), stone)
		_dome(st, pl + Vector3(dx, 35, 0), 5.0, 9.5, stone)
	# the cable-stayed bridge over the bay
	var deck := -14.0
	_block(st, Vector3(330, deck, -560), Vector3(760, 2.4, 12), Color(1.1, 0.9, 1.0, 0.0))
	for tx: float in [120.0, 400.0]:
		for s: float in [-1.0, 1.0]:
			_beam(st, Vector3(tx + s * 16, -38, -560), Vector3(tx, 96, -560), 3.0, Color(1.4, 1.1, 1.1, 0.0))
		_block(st, Vector3(tx, 90, -560), Vector3(4.5, 22, 5), Color(1.4, 1.1, 1.1, 0.0))
		for i in 15:
			for s: float in [-1.0, 1.0]:
				_beam(st, Vector3(tx + s * (14 + i * 9.2), deck + 2, -560), Vector3(tx, 58 + i * 3.2, -560), 0.42, Color(2.2, 1.7, 1.5, 0.0))


static func _ridge(n: FastNoiseLite, x: float, layer: Array) -> float:
	return -20.0 + float(layer[1]) * (0.45 + 0.55 * n.get_noise_1d(x + float(layer[2]))) * (0.55 + 0.45 * minf(1.0, absf(x - 700.0) / 1400.0))


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	for p: Vector3 in [a, d, c, a, c, b]:
		st.set_color(col)
		st.set_smooth_group(-1)
		st.add_vertex(p)


## A box standing on `foot`.
static func _block(st: SurfaceTool, foot: Vector3, s: Vector3, col: Color) -> void:
	var a := foot + Vector3(-s.x, 0, s.z) * 0.5
	var b := foot + Vector3(s.x, 0, s.z) * 0.5
	var c := foot + Vector3(s.x, 0, -s.z) * 0.5
	var d := foot + Vector3(-s.x, 0, -s.z) * 0.5
	var u := Vector3(0, s.y, 0)
	_quad(st, a, b, b + u, a + u, col)
	_quad(st, b, c, c + u, b + u, col)
	_quad(st, d, a, a + u, d + u, col)
	_quad(st, a + u, b + u, c + u, d + u, Color(col, 0.0))


static func _beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	var side := (b - a).cross(Vector3.BACK).normalized() * w * 0.5
	_quad(st, a - side, a + side, b + side, b - side, col)
	_quad(st, a + side, a - side, b - side, b + side, col)


## An onion dome with its finial.
static func _dome(st: SurfaceTool, foot: Vector3, r: float, h: float, col: Color) -> void:
	var prof := [[0.82, 0.0], [1.0, 0.16], [1.03, 0.3], [0.9, 0.5], [0.62, 0.68], [0.3, 0.8], [0.1, 0.88], [0.045, 1.0], [0.0, 1.25]]
	for i in prof.size() - 1:
		for s in 14:
			var a0 := TAU * s / 14.0
			var a1 := TAU * (s + 1) / 14.0
			var p := func(k: int, a: float) -> Vector3: return foot + Vector3(sin(a) * float(prof[k][0]) * r, float(prof[k][1]) * h, cos(a) * float(prof[k][0]) * r)
			_quad(st, p.call(i, a0), p.call(i, a1), p.call(i + 1, a1), p.call(i + 1, a0), col)


# ---------------------------------------------------------------- air: marigold petals and sparks

func _petals() -> void:
	var petal := QuadMesh.new()
	petal.size = Vector2(0.034, 0.05)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.8
	m.backlight_enabled = true
	m.backlight = Color(0.6, 0.25, 0.05)
	petal.material = m
	var p := CPUParticles3D.new()
	p.name = "Petals"
	p.mesh = petal
	p.amount = 26 if low else 60
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(5.5, 0.4, 4.0)
	p.position = Vector3(0.0, 4.2, -1.2)
	p.direction = Vector3(-1, -0.4, 0.2)
	p.spread = 25.0
	p.gravity = Vector3(0.05, -0.12, 0.0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.35
	p.particle_flag_rotate_y = true
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -120.0
	p.angular_velocity_max = 160.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.25
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.42, 0.03))
	g.set_color(1, Color(1.0, 0.72, 0.1))
	p.color_initial_ramp = g
	add_child(p)
	var spark := QuadMesh.new()
	spark.size = Vector2(0.012, 0.012)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(4.0, 1.7, 0.5)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark.material = sm
	for s: float in [-1.0, 1.0]:
		var e := CPUParticles3D.new()
		e.mesh = spark
		e.amount = 14
		e.lifetime = 2.4
		e.position = Vector3(s * 2.05, 1.35, -3.4)
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		e.emission_sphere_radius = 0.14
		e.direction = Vector3.UP
		e.spread = 18.0
		e.gravity = Vector3(-0.12, 0.35, 0.05)
		e.initial_velocity_min = 0.3
		e.initial_velocity_max = 0.9
		var c := Curve.new()
		c.add_point(Vector2(0, 1))
		c.add_point(Vector2(1, 0))
		e.scale_amount_curve = c
		add_child(e)
