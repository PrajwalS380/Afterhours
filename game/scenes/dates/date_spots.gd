class_name DateSpots
extends RefCounted
## The date spots (DATE-002, DATE-006, D-1063). Each is a private place for exactly two people, built in code so it
## can be changed from a phone. Every spot has the same date controls (End date / block / report, sit, emotes,
## cards, chat, photo, personal space) because they all run inside RooftopDate; only the place changes.
## Walkable areas must match SPOT_HALF in server/src/social/date_room.ts. Each spot stays under 8 real lights.

const INFO := {
	"rooftop": {"name": "Rooftop", "half": Vector2(9.0, 7.0), "spawn": [Vector3(2.0, 0, 3.0), Vector3(-2.0, 0, 3.0)]},
	"night_market": {"name": "Night market", "half": Vector2(2.6, 14.0), "spawn": [Vector3(0.8, 0, 11.0), Vector3(-0.8, 0, 11.0)]},
	"bonfire": {"name": "Beach bonfire", "half": Vector2(10.0, 8.0), "spawn": [Vector3(2.5, 0, 4.0), Vector3(-2.5, 0, 4.0)]},
	"ferris_wheel": {"name": "Ferris wheel", "half": Vector2(1.05, 0.85), "spawn": [Vector3(0.3, 0, 0.0), Vector3(-0.3, 0, 0.0)]},
}


static func valid(id: String) -> String:
	return id if INFO.has(id) else "rooftop"


static func label(id: String) -> String:
	return str(INFO[valid(id)].name)


static func half(id: String) -> Vector2:
	return INFO[valid(id)].half


static func spawn(id: String, index: int) -> Vector3:
	return INFO[valid(id)].spawn[clampi(index, 0, 1)]


static func build(root: Node3D, id: String) -> void:
	match valid(id):
		"night_market":
			_market(root)
		"bonfire":
			_bonfire(root)
		"ferris_wheel":
			_ferris(root)
		_:
			RooftopDate.build_world(root)


static func _real() -> bool:
	return DisplayServer.get_name() != "headless"


## A photoscanned CC0 material on Medium/High screens (DATE-006 AC3, D-1140); `plain` on Low, servers, tests, or when
## the file is missing. Looks only: shapes and collisions never change.
static func _photo(id: String, uv: float, opts: Dictionary, plain: Material) -> Material:
	if not Greybox.use_realism():
		return plain
	var m: Material = DocksDressing.new().surface(id, uv, opts)
	return m if m else plain


## Small props from the Docks kit, outside the walkable area only (never where the two of you walk or sit).
static func _prop(root: Node3D, id: String, pos: Vector3, yaw := 0.0) -> void:
	if Greybox.use_realism():
		DocksDressing.new()._model(root, id, pos, yaw)


static func _env(root: Node3D, weather: String) -> Environment:
	var we := WorldEnvironment.new()
	we.environment = NightKit.environment(weather, Graphics.profile()) if _real() else Environment.new()
	root.add_child(we)
	return we.environment


static func _moon(root: Node3D, energy: float, shadows := true, rot := Vector3(-38, 150, 0)) -> DirectionalLight3D:
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = Color(0.62, 0.7, 0.95)
	moon.light_energy = energy
	moon.rotation_degrees = rot
	moon.shadow_enabled = shadows
	root.add_child(moon)
	return moon


## The night sky over the date spots (DATE-006 AC3 realism pass, D-1190): the moon you can see, where its light comes
## from; and, when `water_y` is given, the moon's glitter path on the sea running from the horizon towards you. Not
## drawn on servers or in tests. The moon and stars are the sky's own since L-518 (D-1600: with ours there were two).
static func _sky(root: Node3D, moon: DirectionalLight3D, water_y := NAN) -> void:
	if not _real():
		return
	var to_moon := moon.global_transform.basis.z if moon.is_inside_tree() else Basis.from_euler(moon.rotation).z
	moon_in_sky(root, to_moon)
	if not is_nan(water_y):
		var flat := Vector3(to_moon.x, 0, to_moon.z).normalized()
		var path := QuadMesh.new()
		path.size = Vector2(1.0, 1.0)
		var pm := ShaderMaterial.new()
		if _glitter == null:
			_glitter = Shader.new()
			_glitter.code = GLITTER
		pm.shader = _glitter
		var g := MeshInstance3D.new()
		g.name = "MoonPath"
		g.mesh = path
		g.material_override = pm
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(g)
		# A long strip lying flat on the water, from 25 m out to 370 m in the moon's direction (UV.y runs from the near
		# end to the far end).
		var side := Vector3.UP.cross(flat).normalized()
		g.transform = Transform3D(Basis(side * 30.0, -flat * 345.0, Vector3.UP), Vector3(0, water_y + 0.02, 0) + flat * 197.5)


## Puts the sky's own moon where the moonlight comes from, and takes the rust out of the horizon: at sea and from up
## here the far glow of the city is a dim warm grey (D-1600).
static func moon_in_sky(root: Node3D, to_moon: Vector3) -> void:
	for we: WorldEnvironment in root.find_children("*", "WorldEnvironment", false, false):
		var env := we.environment
		if env and env.sky and env.sky.sky_material is ShaderMaterial:
			var sm := env.sky.sky_material as ShaderMaterial
			sm.set_shader_parameter("moon_dir", to_moon)
			sm.set_shader_parameter("city_glow", HORIZON)


const HORIZON := Color(0.125, 0.11, 0.105)
static var _glitter: Shader

const GLITTER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// The moon's path on the sea: narrow near you, wider far away, broken into flickering glints by the swell.
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
void fragment() {
	float far = UV.y;                              // 0 near you, 1 at the horizon
	float width = mix(0.08, 0.5, far);
	float across = abs(UV.x - 0.5) / width;
	float core = exp(-across * across * 3.0);
	vec2 cell = floor(vec2(UV.x * 140.0, UV.y * 900.0 + TIME * 2.0));
	float glint = step(0.72, hash(cell + floor(TIME * 3.0)));
	float k = core * (0.25 + 0.75 * glint) * smoothstep(0.0, 0.08, far) * (1.0 - smoothstep(0.92, 1.0, far));
	ALBEDO = vec3(0.75, 0.8, 0.95) * k * 0.85;
}
"""


static func _seat(root: Node3D, name: String, pos: Vector3, yaw: float) -> void:
	var seat := Node3D.new()
	seat.name = name
	seat.add_to_group(PlayerBody.SEAT_GROUP)
	root.add_child(seat)
	seat.position = pos
	seat.rotation.y = yaw          # a seated person faces the seat's −Z


## A collision box with nothing drawn (the stall model stands over it).
static func _counter_body(root: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	root.add_child(body)


static func _walls(root: Node3D, h: Vector2, height: float, mat: Material) -> void:
	for side in [-1.0, 1.0]:
		RooftopDate._solid(root, Vector3(0, height * 0.5, side * (h.y + 0.15)), Vector3(h.x * 2 + 0.6, height, 0.3), mat)
		RooftopDate._solid(root, Vector3(side * (h.x + 0.15), height * 0.5, 0), Vector3(0.3, height, h.y * 2 + 0.6), mat)


static func _invisible_walls(root: Node3D, h: Vector2) -> void:
	for side in [-1.0, 1.0]:
		for size_pos in [[Vector3(h.x * 2 + 0.6, 3.0, 0.3), Vector3(0, 1.5, side * (h.y + 0.15))],
				[Vector3(0.3, 3.0, h.y * 2 + 0.6), Vector3(side * (h.x + 0.15), 1.5, 0)]]:
			var body := StaticBody3D.new()
			body.position = size_pos[1]
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = size_pos[0]
			cs.shape = box
			body.add_child(cs)
			root.add_child(body)


static func _bulbs(root: Node3D, a: Vector3, b: Vector3, count: int, sag: float, color: Color, energy := 5.0) -> void:
	var bulb := SphereMesh.new()   # one draw for the whole strand (MultiMesh)
	bulb.radius = 0.05
	bulb.height = 0.1
	bulb.radial_segments = 8
	bulb.rings = 4
	bulb.material = NightKit.glow_mat(color, energy)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bulb
	mm.instance_count = count
	for i in count:
		var t := (i + 0.5) / count
		mm.set_instance_transform(i, Transform3D(Basis(), a.lerp(b, t) - Vector3(0, sin(t * PI) * sag, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


# ---------------------------------------------------------------- Night market stroll

## A lane of food stalls after closing time, only the chai stall still lit: tarp awnings in faded colours, crates,
## hanging bulbs, steam from the kettle, a bench by the chai stall, shop houses on both sides with lit windows.
static func _market(root: Node3D) -> void:
	var h: Vector2 = INFO.night_market.half
	var env := _env(root, "humid haze")
	env.ambient_light_energy *= 1.5                 # the lane's ends were black (D-1600)
	moon_in_sky(root, _moon(root, 0.2, false).transform.basis.z)
	var ground: Material = NightKit.wet_road(0.66) if _real() else StandardMaterial3D.new()
	if ground is ShaderMaterial:
		(ground as ShaderMaterial).set_shader_parameter("base_color", Color(0.24, 0.235, 0.23))
	RooftopDate._solid(root, Vector3(0, -0.2, 0), Vector3(h.x * 2 + 9, 0.4, h.y * 2 + 4), ground)
	_invisible_walls(root, h)
	var wood := _photo("weathered_planks", 0.7, {"wetness": 0.45, "porosity": 0.6, "tint": Color(0.55, 0.38, 0.24), "tint_amount": 0.35},
		NightKit.paint(Color(0.33, 0.21, 0.12), 0.75))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6006
	var stalls := BuildingParts.Batch.new()
	for side in [-1.0, 1.0]:
		for i in 6:
			var z := -12.0 + i * 4.6
			# The stall part by part (MarketParts, D-1275): plank counter, bamboo frame lashed with rope, a sagging
			# tarp, baskets of produce, a pan balance, a price slate and a bare bulb. Customers' side to the lane.
			var face: float = side * (h.x + 0.4)                 # the counter's front, where the old counter's was
			var cx: float = face + side * MarketParts.HALF.z
			_counter_body(root, Vector3(cx, MarketParts.HALF.y * 0.5, z), Vector3(MarketParts.HALF.z * 2.0, MarketParts.HALF.y, MarketParts.HALF.x * 2.0))
			stalls.put("date", "stall_fruit" if (i + int(side > 0)) % 2 == 0 else "stall_veg",
				Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(cx, 0, z)))
			if i % 2 == 0:   # stock behind the counter, on the vendor's side (outside the lane)
				_prop(root, "plastic_crate_01", Vector3(side * (h.x + 2.35), 0, z - 0.8), rng.randf_range(-0.4, 0.4))
				_prop(root, "trashbag" if i % 4 == 0 else "wooden_crate_02", Vector3(side * (h.x + 2.35), 0, z + 0.9), rng.randf_range(-0.5, 0.5))
			var back := Vector3(side * (h.x + 6.5), 6.0, z)                                                     # shop houses
			var house := BoxMesh.new()
			house.size = Vector3(7.0, 12.0, 4.5)
			var mat: Material = NightKit.brick(Color("5a3328") if i % 2 == 0 else Color("4a4f5a"), 0.4) if _real() else StandardMaterial3D.new()
			NightKit.mesh(root, house, mat, back)
			BuildingParts.shop_front(stalls, "date", Vector3(side * (h.x + 3.0), 0, z), Basis(Vector3.UP, -side * PI / 2.0), 4.5, i * 2 + int(side > 0))
	# Both ends of the lane close on shop houses across it (no black void behind you): brick, a shuttered shop front
	# with its tube light still on, one lit window upstairs.
	for end in [-1.0, 1.0]:
		var z_end: float = end * (h.y + 5.5)
		var front := BoxMesh.new()
		front.size = Vector3(h.x * 2 + 20.0, 12.0, 3.0)
		var fm: Material = NightKit.brick(Color("4f3a33") if end > 0 else Color("4a4f5a"), 0.35) if _real() else StandardMaterial3D.new()
		NightKit.mesh(root, front, fm, Vector3(0, 6.0, z_end))
		BuildingParts.shop_front(stalls, "date", Vector3(-1.2 * end, 0, z_end - end * 1.5), Basis(Vector3.UP, 0.0 if end < 0 else PI), 6.0, 20 + int(end > 0), 0.0)
		# Its tube light still on, in a batten on the wall (D-1467); the windows upstairs are the brick's own.
		_kit_look(root, "date_tube_batten", Vector3(-1.2 * end + 2.0, 2.88, z_end - end * 1.5), 0.0 if end < 0 else PI,
			func(k: PartKit) -> void: ChaiParts.tube_batten(k, 1.2))
		if end < 0.0:   # the end you face from the start: its tube lights the shutter (lights: 7 of the 8 allowed)
			RooftopDate._light(root, Vector3(-1.2 * end + 2.0, 2.7, z_end - end * 1.9), Color(0.75, 0.9, 1.0), 0.9, 4.5)
	# The chai stall (east side, near the start) is the one still open: warm light, a kettle glow, a bench for two.
	var chai := Vector3(h.x + 1.6, 0, 8.8)
	stalls.finish(root)
	# The chai cart part by part (ChaiParts, D-1386): plank counter, stove and hose, the kettle on the ring, a carrier
	# of glasses, sugar tin, strainer. The ring's blue-orange flame is the only glow.
	var cart_at := chai + Vector3(-0.6, 0, 0)
	_counter_body(root, cart_at + Vector3(0, ChaiParts.TOP * 0.5, 0), Vector3(0.6, ChaiParts.TOP, 1.0))
	_kit_look(root, "chai_cart", cart_at, -PI / 2.0, ChaiParts.cart)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.045
	ring.outer_radius = 0.065
	NightKit.mesh(root, ring, NightKit.glow_mat(Color(0.35, 0.55, 1.0), 2.0), cart_at + Vector3(0.05, ChaiParts.TOP + 0.1, -0.2))
	_prop(root, "propane_tank", chai + Vector3(0.0, 0, -0.6), 0.4)        # the chai stall's gas cylinder, behind the counter
	_prop(root, "plastic_monobloc_chair_01", chai + Vector3(1.3, 0, 1.0), 2.6)
	# The name hand-painted on a tin board on two bamboo poles (D-1467), not letters floating in the air.
	_kit_look(root, "chai_sign_board", chai + Vector3(-1.25, 2.45, 0), -PI / 2, func(k: PartKit) -> void: ChaiParts.sign_board(k, 1.5, 2.45))
	var sign := Label3D.new()
	sign.text = "CHAI"
	sign.font_size = 64
	sign.outline_size = 0
	sign.pixel_size = 0.0055
	sign.modulate = Color(1.0, 0.86, 0.45)
	sign.shaded = true
	sign.position = chai + Vector3(-1.25 - 0.002, 2.45, 0)
	sign.rotation.y = -PI / 2
	root.add_child(sign)
	RooftopDate._solid(root, Vector3(h.x - 0.35, 0.42, 6.0), Vector3(0.5, 0.08, 2.0), wood, false)            # bench
	RooftopDate._solid(root, Vector3(h.x - 0.1, 0.75, 6.0), Vector3(0.06, 0.5, 2.0), wood, false)
	_kit_look(root, "chai_bench", Vector3(h.x - 0.35, 0, 6.0), -PI / 2.0, ChaiParts.bench)
	_seat(root, "Seat0", Vector3(h.x - 0.55, 0, 5.4), PI / 2)     # facing −X: across the lane
	_seat(root, "Seat1", Vector3(h.x - 0.55, 0, 6.6), PI / 2)
	# Hanging bulbs zig-zag over the lane; five real lights carry them.
	for i in 6:   # none right over where you start: a bulb next to the camera only blooms into a white blob
		var z0 := -13.0 + i * 4.0
		_bulbs(root, Vector3(-h.x - 0.5, 2.9, z0), Vector3(h.x + 0.5, 2.9, z0 + 2.0), 9, 0.35, Color(1.0, 0.8, 0.5), 2.2)
	for z in [-10.0, -3.0, 4.0, 10.5]:
		RooftopDate._light(root, Vector3(0, 2.5, z), Color(1.0, 0.75, 0.45), 2.4, 8.0)
	RooftopDate._light(root, chai + Vector3(-0.8, 2.0, 0), Color(1.0, 0.62, 0.3), 2.6, 6.0)
	RooftopDate._light(root, Vector3(-h.x - 1.0, 2.2, -8.0), Color(0.4, 0.75, 1.0), 1.2, 5.0)   # a shut stall's blue tube
	if _real():
		var steam := CPUParticles3D.new()      # from the kettle
		steam.amount = 14
		steam.lifetime = 2.6
		steam.direction = Vector3.UP
		steam.spread = 12.0
		steam.initial_velocity_min = 0.3
		steam.initial_velocity_max = 0.5
		steam.gravity = Vector3(0, 0.05, 0)
		steam.scale_amount_min = 0.3
		steam.scale_amount_max = 0.7
		var puff := QuadMesh.new()
		puff.size = Vector2(0.4, 0.4)
		var pm := StandardMaterial3D.new()
		pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.albedo_color = Color(1, 0.92, 0.85, 0.07)
		pm.albedo_texture = _soft_dot()      # round, soft puffs, never square cards
		puff.material = pm
		steam.mesh = puff
		steam.position = chai + Vector3(-0.85, ChaiParts.TOP + 0.33, -0.2)   # off the spout
		root.add_child(steam)


static func _kit_look(root: Node3D, key: String, at: Vector3, yaw: float, build: Callable) -> void:
	var node := Node3D.new()
	node.name = key.capitalize().replace(" ", "")
	node.position = at
	node.rotation.y = yaw
	root.add_child(node)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(node, "Look", 60.0, key)


# ---------------------------------------------------------------- Beach bonfire

## A quiet stretch of beach after midnight: soft sand, the sea breathing in the dark, a bonfire with two driftwood
## logs to sit on, a few coconut palms, the city's lights strung along the bay.
static func _bonfire(root: Node3D) -> void:
	var h: Vector2 = INFO.bonfire.half
	var env := _env(root, "clear")
	if _real():
		env.fog_density = NightKit.fog_density(1500.0)
		env.ambient_light_energy *= 1.5
	# The moon hangs low over the sea, straight past the fire from the logs, so its path on the water is in view.
	var moon := _moon(root, 0.5, true, Vector3(-20, 192, 0))
	_sky(root, moon, -0.15)
	var sand := _photo("coast_sand_01", 0.35, {"wetness": 0.05, "porosity": 0.8, "tint": Color(0.62, 0.6, 0.55), "tint_amount": 0.6}, NightKit.paint(Color(0.5, 0.44, 0.34), 0.95))
	RooftopDate._solid(root, Vector3(0, -0.2, 0), Vector3(80, 0.4, 40), sand)
	_invisible_walls(root, h)
	var sea := PlaneMesh.new()
	sea.size = Vector2(900, 400)
	var water: Material = StandardMaterial3D.new()
	if _real():
		water = ShaderMaterial.new()
		(water as ShaderMaterial).shader = preload("res://game/art/shaders/harbour_water.gdshader")
		(water as ShaderMaterial).set_shader_parameter("wave_noise", NightKit.noise(0.03, 256))
		(water as ShaderMaterial).set_shader_parameter("horizon", HORIZON)
	NightKit.mesh(root, sea, water, Vector3(0, -0.15, -220))
	# The waterline: a wet dark band of sand, then two broken lines of foam (a wave coming in, one going out).
	var wet := BoxMesh.new()
	wet.size = Vector3(80, 0.02, 3.0)
	NightKit.mesh(root, wet, NightKit.paint(Color(0.16, 0.14, 0.12), 0.15), Vector3(0, -0.005, -19.0))
	if _real():   # D-1600: waves that run up the sand and slide back (two straight white bars before)
		var surf := QuadMesh.new()
		surf.size = Vector2(80, 17)
		surf.orientation = PlaneMesh.FACE_Y
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://game/art/shaders/shore.gdshader")
		sm.set_shader_parameter("noise_tex", NightKit.noise(0.04, 256))
		NightKit.mesh(root, surf, sm, Vector3(0, 0.02, -22.0), Vector3(0, PI, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The fire, part by part (D-1274): stones, ash, glowing charcoal, a teepee of split logs, flames and smoke.
	var stone := NightKit.paint(Color(0.25, 0.24, 0.23), 0.9)
	for i in 10:   # the ring's footprint (hidden inside the stones), as before
		var a := TAU * i / 10.0
		RooftopDate._solid(root, Vector3(cos(a) * 0.75, 0.04, sin(a) * 0.75 - 2.0), Vector3(0.2, 0.08, 0.16), stone)
	var kit := PartKit.new(_real())
	kit.push(Transform3D(Basis(), Vector3(0, 0, -2.0)))
	CampfireParts.build_fire(kit)
	kit.pop()
	kit.commit(root, "Campfire", 60.0)
	CampfireParts.flames(root, Vector3(0, 0, -2.0))
	var fire := OmniLight3D.new()
	fire.name = "FireLight"
	fire.light_color = Color(1.0, 0.66, 0.36)   # firelight on pale sand is gold; deeper orange turned it brick red
	fire.light_energy = 4.2
	fire.omni_range = 12.0
	fire.omni_attenuation = 1.3
	fire.shadow_enabled = _real()
	fire.position = Vector3(0, 1.0, -2.0)
	fire.set_script(preload("res://game/scenes/dates/fire_flicker.gd"))
	root.add_child(fire)
	var bounce := OmniLight3D.new()    # the fire's light thrown back off the sand onto faces and the logs
	bounce.name = "FireBounce"
	bounce.light_color = Color(1.0, 0.64, 0.38)
	bounce.light_energy = 0.9
	bounce.omni_range = 5.0
	bounce.position = Vector3(0, 0.15, -1.2)
	root.add_child(bounce)
	if _real():
		var embers := CPUParticles3D.new()
		embers.amount = 24
		embers.lifetime = 2.2
		embers.direction = Vector3.UP
		embers.spread = 20.0
		embers.initial_velocity_min = 0.8
		embers.initial_velocity_max = 1.6
		embers.gravity = Vector3(0.15, 0.1, 0)
		var spark := SphereMesh.new()
		spark.radius = 0.015
		spark.height = 0.03
		spark.material = NightKit.glow_mat(Color(1.0, 0.5, 0.1), 8.0)
		embers.mesh = spark
		embers.position = Vector3(0, 0.7, -2.0)
		root.add_child(embers)
	# Two driftwood logs to sit on, either side of the fire, both looking at it and the sea beyond. Driftwood is
	# sea-bleached: the willow bark, greyed.
	var seats := PartKit.new(_real())
	for side in [-1.0, 1.0]:
		# The seat is 0.2 m in front of the log; a sawn end out, the worn end toward the other log (D-1274).
		seats.push(Transform3D(Basis(Vector3.UP, 0.0 if side < 0.0 else PI), Vector3(side * 0.9, 0.0, 0.25)))
		CampfireParts.driftwood(seats, Vector3(0, 0.21, 0), 1.6, 0.21, 51 if side < 0.0 else 77)
		seats.pop()
	seats.commit(root, "Driftwood", 60.0)
	_seat(root, "Seat0", Vector3(-0.9, 0, 0.05), 0.0)       # facing −Z: the fire, then the sea
	_seat(root, "Seat1", Vector3(0.9, 0, 0.05), 0.0)
	# Palms (D-1385): ringed curving trunks and feathered fronds; two variants for the four trees.
	var i_palm := 0
	for p in [Vector3(-8, 0, 5), Vector3(7.5, 0, 6.5), Vector3(-12, 0, -4), Vector3(13, 0, 1)]:
		var tree := Node3D.new()
		tree.name = "Palm%d" % i_palm
		tree.position = p
		tree.rotation.y = i_palm * 1.7
		root.add_child(tree)
		var key := "date_palm_%d" % (i_palm % 2)
		var seed_i := 300 + (i_palm % 2) * 17
		var k := PartKit.new()
		if not PartKit.cached(key):
			NatureParts.coconut_palm(k, 6.6 - (i_palm % 2) * 0.8, seed_i)
		k.commit(tree, "Look", 200.0, key)
		i_palm += 1
	_beach_things(root)
	# The bay: a line of city lights far across the water, and a lighthouse blinking at the point.
	if _real():
		var rng := RandomNumberGenerator.new()
		rng.seed = 3133
		var dot := SphereMesh.new()
		dot.radius = 0.6
		dot.height = 1.2
		var warm := NightKit.glow_mat(Color(1.0, 0.78, 0.45), 6.0)
		for i in 70:
			var x := rng.randf_range(-260, 260)
			NightKit.mesh(root, dot, warm, Vector3(x, rng.randf_range(1, 14), -300 - rng.randf_range(0, 40)))
		var towers := [NightKit.brick(Color("3f4652"), 0.5), NightKit.brick(Color("4a4f5a"), 0.4)]
		for i in 14:
			var tw := BoxMesh.new()
			tw.size = Vector3(rng.randf_range(16, 30), rng.randf_range(30, 80), 16)
			var mi := NightKit.mesh(root, tw, towers[i % 2], Vector3(-200 + i * 30 + rng.randf_range(-8, 8), tw.size.y * 0.5, -340))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in 16:   # and the sleeping town behind the beach road, over the palms (it was a black void)
			var tb := BoxMesh.new()
			tb.size = Vector3(rng.randf_range(9, 16), rng.randf_range(7, 26), 10)
			NightKit.mesh(root, tb, NightKit.brick(Color("7a6450") if i % 2 == 0 else Color("6a6258"), 0.4), Vector3(-96 + i * 12.8, tb.size.y * 0.5 - 0.3, rng.randf_range(46, 62))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		NightKit.mesh(root, _box(Vector3(220, 0.3, 80)), NightKit.paint(Color(0.05, 0.05, 0.045), 0.95), Vector3(0, -0.2, 60))


## What lies on this beach (D-1600), all of it round the edge, outside where the two of you can walk, but the rug.
static func _beach_things(root: Node3D) -> void:
	if not _real():
		return
	_kit_look(root, "date_boat", Vector3(-13.5, 0, -11.0), 0.5, DateParts.fishing_boat)
	_kit_look(root, "date_boat", Vector3(15.5, 0, -9.5), 2.4, DateParts.fishing_boat)
	_kit_look(root, "date_shack", Vector3(-6.0, 0, 11.5), PI * 0.96, DateParts.shack)
	_kit_look(root, "date_tide_line", Vector3(0, 0.0, -13.6), 0.0, func(k: PartKit) -> void: DateParts.tide_line(k, 40.0, 2.2, 77))
	_kit_look(root, "date_tide_near", Vector3(0, 0.0, -6.0), 0.3, func(k: PartKit) -> void: DateParts.tide_line(k, 18.0, 5.0, 78))
	_kit_look(root, "date_sand_lanterns", Vector3(0.0, 0, -9.0), 0.0, func(k: PartKit) -> void: DateParts.sand_lanterns(k, 7, 2.4))
	_kit_look(root, "date_beach_rug", Vector3(3.4, 0.0, -0.6), 0.35, func(k: PartKit) -> void:
		DateParts.rug(k, Vector2(2.2, 1.6), Color(0.05, 0.15, 0.2))
		DateParts.cushion(k, Vector3(-0.6, 0.015, 0.3), 0.3, Color(0.45, 0.28, 0.05))
		DateParts.cushion(k, Vector3(0.5, 0.015, 0.4), -0.2, Color(0.3, 0.12, 0.28)))
	for at: Vector3 in [Vector3(-3.6, 0.7, -9.0), Vector3(3.6, 0.7, -9.0)]:   # the lanterns' glow on the sand
		RooftopDate._light(root, at, Color(1.0, 0.7, 0.4), 0.8, 5.5)


# ---------------------------------------------------------------- Ferris wheel

## A gondola on the big wheel at the seafront fair. Two benches facing each other, glass all round; the wheel turns
## slowly (one turn in six minutes), so the fair and the city sink away and come back. The cabin stays still and the
## world outside moves, so walking and sitting work exactly as on the ground.
static func _ferris(root: Node3D) -> void:
	var h: Vector2 = INFO.ferris_wheel.half
	var env := _env(root, "clear")
	var moon := _moon(root, 0.25, false, Vector3(-24, 20, 0))
	_sky(root, moon)
	# A deep sea-green enamel cabin with cream trim: an old fairground wheel, not a toy-red box.
	var cabin_paint := NightKit.paint(Color(0.07, 0.2, 0.2), 0.4, 0.35)
	var steel := NightKit.paint(Color(0.75, 0.75, 0.72), 0.35, 0.7)
	RooftopDate._solid(root, Vector3(0, -0.1, 0), Vector3(h.x * 2 + 0.6, 0.2, h.y * 2 + 0.6),
		_photo("metal_plate", 1.2, {"wetness": 0.0, "metal": 0.7, "brightness": 0.7}, NightKit.paint(Color(0.22, 0.2, 0.2), 0.8)))   # a chequer-plate floor
	# Low painted walls, then glass to the roof (glass is see-through, the walls hold you in).
	for side in [-1.0, 1.0]:
		RooftopDate._solid(root, Vector3(0, 0.45, side * (h.y + 0.15)), Vector3(h.x * 2 + 0.6, 0.9, 0.3), cabin_paint)
		RooftopDate._solid(root, Vector3(side * (h.x + 0.15), 0.45, 0), Vector3(0.3, 0.9, h.y * 2 + 0.6), cabin_paint)
	_invisible_walls(root, h)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.8, 0.9, 0.08)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.2
	for side in [-1.0, 1.0]:
		var pane := BoxMesh.new()
		pane.size = Vector3(h.x * 2 + 0.6, 1.25, 0.02)
		NightKit.mesh(root, pane, glass, Vector3(0, 1.52, side * (h.y + 0.25)))
		var pane2 := BoxMesh.new()
		pane2.size = Vector3(0.02, 1.25, h.y * 2 + 0.6)
		NightKit.mesh(root, pane2, glass, Vector3(side * (h.x + 0.25), 1.52, 0))
	for cx in [-1.0, 1.0]:          # corner posts and roof
		for cz in [-1.0, 1.0]:
			RooftopDate._solid(root, Vector3(cx * (h.x + 0.25), 1.5, cz * (h.y + 0.25)), Vector3(0.06, 1.3, 0.06), steel, false)
	RooftopDate._solid(root, Vector3(0, 2.2, 0), Vector3(h.x * 2 + 0.8, 0.12, h.y * 2 + 0.8), cabin_paint)
	# Two benches facing each other along X; you look out sideways over the sea and the city.
	for side in [-1.0, 1.0]:
		RooftopDate._solid(root, Vector3(0.0, 0.42, side * 0.62), Vector3(1.6, 0.08, 0.4), steel, false)
	_seat(root, "Seat0", Vector3(0.36, 0, -0.42), PI)      # on the −Z bench facing +Z, and across from it…
	_seat(root, "Seat1", Vector3(-0.36, 0, 0.42), 0.0)     # …the +Z bench facing −Z (1.1 m apart: personal space)
	var lamp := OmniLight3D.new()                          # a small warm lamp in the roof
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.light_energy = 1.3
	lamp.omni_range = 3.5
	lamp.position = Vector3(0, 2.0, 0)
	root.add_child(lamp)
	NightKit.mesh(root, _ball(0.08), NightKit.glow_mat(Color(1.0, 0.8, 0.55), 4.0), Vector3(0, 2.1, 0))
	# The cabin's hanger: a post up from the roof and the arm out to the wheel's rim behind you (they never move:
	# the world outside does).
	RooftopDate._solid(root, Vector3(0, 2.8, 0), Vector3(0.14, 1.2, 0.14), steel, false)
	# The cabin's inside part by part (FerrisParts.cabin_inside, D-1387): panelled walls, cap rail, window gaskets and
	# safety bars, upholstered benches, a caged lamp, the door's hinges and latch, the hanger post and arm.
	_kit_look(root, "ferris_cabin", Vector3.ZERO, 0.0, func(k: PartKit) -> void: FerrisParts.cabin_inside(k, h.x, h.y))
	# Everything outside lives under one node that the ride moves.
	var outside := Node3D.new()
	outside.name = "Outside"
	outside.set_script(preload("res://game/scenes/dates/wheel_ride.gd"))
	root.add_child(outside)
	var radius := 24.0
	outside.set("radius", radius)
	# The cabin hangs off its arm beside the wheel, behind you as you step in: you look out at the city and the sea, and
	# turn round to see the rim (a lit rim right in front of the glass only blooms).
	var plane_z := 6.0
	var wheel := Node3D.new()                # turns about the hub, so the rim always meets the cabin
	wheel.name = "Wheel"
	outside.add_child(wheel)
	wheel.position = Vector3(0, radius + 3.4, plane_z)
	outside.set("wheel", wheel)
	# The wheel part by part (D-1276): laced double rims with bulbs and neon, crossed spokes, the hub and axle; two
	# lattice A-frame towers on footings; fifteen more gondolas that hang level as it turns (ours is the sixteenth).
	var wk := PartKit.new(_real())
	FerrisParts.wheel(wk, radius)
	wk.commit(wheel, "WheelParts", 500.0)
	var sk := PartKit.new(_real())
	sk.push(Transform3D(Basis(), Vector3(0, -2.9, plane_z)))
	FerrisParts.stand(sk, radius + 3.4 + 2.9)
	sk.pop()
	sk.commit(outside, "WheelStand", 500.0)
	var gk := PartKit.new(false)
	FerrisParts.gondola(gk)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = gk.mesh()
	mm.instance_count = FerrisParts.SLOTS - 1
	var gondolas := MultiMeshInstance3D.new()
	gondolas.name = "Gondolas"
	gondolas.multimesh = mm
	gondolas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outside.add_child(gondolas)
	outside.set("gondolas", gondolas)
	_fairground(root, outside, env)


## The fair below, the city's streets past it and the sea behind (D-1603): everything rides on `outside`.
static func _fairground(root: Node3D, outside: Node3D, env: Environment) -> void:
	var sea := PlaneMesh.new()
	sea.size = Vector2(1600, 900)
	if not _real():
		var plain := BoxMesh.new()
		plain.size = Vector3(400, 0.2, 400)
		NightKit.mesh(outside, plain, NightKit.paint(Color(0.12, 0.11, 0.1), 0.9), Vector3(0, -3.0, 0))
		return
	outside.set("env", env)
	env.fog_height_density = 0.012
	var water := ShaderMaterial.new()
	water.shader = preload("res://game/art/shaders/harbour_water.gdshader")
	water.set_shader_parameter("wave_noise", NightKit.noise(0.03, 256))
	water.set_shader_parameter("horizon", HORIZON)
	NightKit.mesh(outside, sea, water, Vector3(0, -4.2, 62 + 450))
	NightKit.mesh(outside, _box(Vector3(1600, 1.6, 1.2)), NightKit.concrete(Color(0.4, 0.39, 0.37)), Vector3(0, -3.3, 62))   # the sea wall
	var rng := RandomNumberGenerator.new()
	rng.seed = 7117
	var cols := [Color(1.0, 0.35, 0.3), Color(0.3, 0.8, 1.0), Color(1.0, 0.85, 0.3), Color(0.5, 1.0, 0.5)]
	# Two streets of stalls crossing under the wheel and a ring round the carousel, as fairs are laid out: people walk
	# between facing rows (they stood scattered on a brown plain).
	var spots: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var z := -14.0 - i * 5.2
			spots.append(Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(side * 5.6 + 4.0, -2.9, z)))
		for i in 6:
			spots.append(Transform3D(Basis(Vector3.UP, PI if side > 0.0 else 0.0), Vector3(15.0 + i * 5.2, -2.9, -10.0 + side * 5.2)))
	for i in 8:
		var a := TAU * i / 8.0 + 0.4
		spots.append(Transform3D(Basis(Vector3.UP, -a - PI / 2.0), Vector3(-25 + cos(a) * 14.0, -2.9, -30 + sin(a) * 14.0)))
	var stalls := [[], [], [], []]
	var at := PackedVector4Array()
	var lit := PackedVector4Array()
	for i in spots.size():
		stalls[i % 4].append(spots[i])
		var front := spots[i].origin + spots[i].basis.z * 1.8
		at.append(Vector4(front.x, front.z, 7.5, 2.4))
		var c := Color(1.0, 0.76, 0.45).lerp(cols[i % 4], 0.25)
		lit.append(Vector4(c.r, c.g, c.b, 1.0))
	at.append_array([Vector4(-25, -30, 13.0, 3.4), Vector4(0, 6, 16.0, 1.6)])   # the carousel, the wheel's own foot
	lit.append_array([Vector4(1.0, 0.66, 0.36, 1.0), Vector4(1.0, 0.62, 0.8, 1.0)])
	while at.size() < 40:
		at.append(Vector4(0, 0, 1, 0))
		lit.append(Vector4.ZERO)
	for c in 4:
		var stk := PartKit.new(false)
		FerrisParts.fair_stall(stk, cols[c] * 0.6, c)
		_many(outside, "Stalls%d" % c, stk, stalls[c])
	# Visitors, in small groups along the two streets and round the carousel: seen from above they are what makes it a fair.
	var people := [[], [], [], []]
	for i in 72:
		var p := Vector3(4.0 + rng.randf_range(-2.6, 2.6), -2.9, rng.randf_range(-60.0, -8.0))
		if i % 3 == 1:
			p = Vector3(rng.randf_range(10.0, 44.0), -2.9, -10.0 + rng.randf_range(-2.4, 2.4))
		elif i % 3 == 2:
			var a := rng.randf() * TAU
			p = Vector3(-25 + cos(a) * rng.randf_range(7.5, 11.5), -2.9, -30 + sin(a) * rng.randf_range(7.5, 11.5))
		var turn := rng.randf() * TAU
		people[i % 4].append(Transform3D(Basis(Vector3.UP, turn), p))
		if i % 2 == 0:
			people[(i + 1) % 4].append(Transform3D(Basis(Vector3.UP, turn + PI + 0.4), p + Vector3(sin(turn), 0, cos(turn)) * 0.8))
	for c in 4:
		var pk := PartKit.new(false)
		FerrisParts.visitor(pk, c)
		_many(outside, "Visitors%d" % c, pk, people[c])
	# Trees round the edge of the ground and a small park beside the stalls.
	var trees: Array[Transform3D] = []
	for i in 46:
		var a := TAU * i / 46.0
		var out := rng.randf_range(47.0, 52.0)
		var p := Vector3(FAIR_MID.x + cos(a) * out, -2.9, FAIR_MID.y + sin(a) * out)
		if p.z > -4.0 or p.distance_to(Vector3(4, -2.9, -64)) < 9.0:
			continue                                                       # keep the sea open, and the way out to town
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.35)), p))
	for i in 16:
		trees.append(Transform3D(Basis(Vector3.UP, i * 1.7), Vector3(18.0 + (i % 4) * 7.0 + rng.randf_range(-1.5, 1.5), -2.9, -27.0 - (i / 4) * 7.5)))   # the park beside the stalls
	var tk := PartKit.new(false)
	FerrisParts.far_tree(tk)
	_many(outside, "Trees", tk, trees)
	_kit_look(outside, "fair_carousel", Vector3(-25, -2.9, -30), 0.0, FerrisParts.carousel)
	_kit_look(outside, "fair_strings", Vector3(0, -2.9, 0), 0.0, FerrisParts.light_strings)
	var ground := PlaneMesh.new()
	ground.size = Vector2(900, 460)
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://game/art/shaders/streets_below.gdshader")
	gm.set_shader_parameter("grain_noise", NightKit.noise(0.1, 256))
	gm.set_shader_parameter("fair_r", 54.0)
	gm.set_shader_parameter("fair_mid", FAIR_MID)
	gm.set_shader_parameter("lamps", 0.4)
	gm.set_shader_parameter("stall_count", at.size())
	gm.set_shader_parameter("stall_at", at)
	gm.set_shader_parameter("stall_col", lit)
	NightKit.mesh(outside, ground, gm, Vector3(0, -2.9, 62 - 230))
	var ride_mats: Array[ShaderMaterial] = [gm]
	var towers := [NightKit.brick(Color("4a4f5a"), 0.45), NightKit.brick(Color("5a3328"), 0.35), NightKit.brick(Color("3f4652"), 0.55)]
	for m: ShaderMaterial in towers:
		m.set_shader_parameter("brick_size", Vector2(0.7, 0.35))
		m.set_shader_parameter("lit_energy", 2.2)
		ride_mats.append(m)
	outside.set("world_mats", ride_mats)
	# One building in every block of the street grid (streets_below.gdshader: roads every 38 m), low by the fair, tall behind.
	var cube := _box(Vector3.ONE)
	var blocks := [[], [], []]
	var n := 0
	for bx in range(-9, 9):
		for bz in range(-7, 1):
			var mid := Vector2(38.0 * (bx + 0.5), 38.0 * (bz + 0.5) - 11.0)
			var away := mid.distance_to(FAIR_MID)
			if away < 54.0 + 15.0 or mid.y > 24.0:
				continue
			n += 1
			var tall := rng.randf_range(10, 24) if away < 105.0 else (rng.randf_range(20, 74) if away < 230.0 else rng.randf_range(30, 60))
			var size := Vector3(rng.randf_range(17, 24), tall, rng.randf_range(17, 24))
			blocks[n % 3].append(Transform3D(Basis.from_scale(size), Vector3(mid.x, -2.9 + tall * 0.5, mid.y)))
	for c in 3:
		_many_of(outside, "Blocks%d" % c, cube, blocks[c]).material_override = towers[c]


const FAIR_MID := Vector2(2, -26)


static func _many(parent: Node3D, node_name: String, k: PartKit, spots: Array) -> void:
	_many_of(parent, node_name, k.mesh(), spots)


static func _many_of(parent: Node3D, node_name: String, mesh: Mesh, spots: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for j in spots.size():
		mm.set_instance_transform(j, spots[j])
	var mi := MultiMeshInstance3D.new()
	mi.name = node_name
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A white dot fading to clear at its edge: the texture for steam and smoke puffs.
static func _soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


static func _ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m
