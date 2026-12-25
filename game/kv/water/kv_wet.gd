class_name KvWet
extends Node3D
## Wet ground, puddles, the running drain and the streaks of lamps (K-15, chapter 49).
##   var wet := KvWet.new()
##   wet.setup(plan, rain.lamps)      # the lamps of KvRain: {at, reach, light}
##   add_child(wet)
##   wet.over(lane)                               # a dressed KvLane: all its ground. Or wet.ground("slab") for one mesh
##   wet.weather(state)                           # contract 3, whenever it changes
##   wet.people([Vector3, …])                     # feet of those near the camera: they stand in the lamps' way
## The same on every phone: with fewer lamps or without the walls in the mirror, people stand out up to 60% less against
## wet ground. The contrast test of K-17 measured it.
## It only draws, but it also answers: `deep(point)` for steps and shoes.

const PICTURE := "res://game/kv/water/first_lane_water.res"
const FROM := Vector2(-0.5, -18.1)               ## corner of the picture, as KvGroundWater makes it
const QUARTER_PICTURE := "res://game/kv/water/port_quarter_water.res"      ## the port quarter's, 25 cm a point
const QUARTER_FROM := Vector2(-18.5, 17.1)
const FULL_S := 600.0                            ## the heaviest rain fills the hollows in ten minutes
const DRY_S := 2100.0                            ## and 35 minutes without rain empty them, from the edges
const FILM_S := 150.0                            ## stone gets wet in 2 to 5 minutes
const FILM_DRY_S := 1800.0

var filled := 0.0
var film := 0.0                                  ## the `wet` of the surfaces: 0 dry, 0.35 damp, 0.75 wet, 1 water stands
var torrent := 0.0                       ## 0 to 1: in the great storm water runs down the whole lane (KvStorm sets it)
var running := 0.0
var clock := 0.0
var speed := 1.0
var state := {"rain": 0.0, "quiet_minute": false}
var lamps: Array = []
var _all: Array[ShaderMaterial] = []
var _grounds := {}
var _drain: MeshInstance3D
var _map: Image
var _lamps_in := 0.0
var _tex: Texture2D
var _map_q: Image
var _tex_q: Texture2D


func setup(plan: KvLanePlan, lamps_: Array) -> void:
	lamps = lamps_
	_map = (load(PICTURE) as KvWaterMap).image()
	_tex = ImageTexture.create_from_image(_map)
	if plan.quarter:
		_map_q = (load(QUARTER_PICTURE) as KvWaterMap).image()
		_tex_q = ImageTexture.create_from_image(_map_q)
	_drain = MeshInstance3D.new()
	_drain.name = "drain"
	_drain.mesh = _drain_mesh(plan)
	_drain.material_override = give(ShaderMaterial.new(), "res://game/kv/water/kv_drain.gdshader")
	_drain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drain)
	_tell()


## The material for ground on which water stands. One for each surface, by place.
func ground(name_: String, lit := false) -> ShaderMaterial:
	var key := name_ + ("+" if lit else "")
	if not _grounds.has(key):
		var m := KvSurfaces.material(name_, true, true, lit)
		_grounds[key] = give(m, "res://game/kv/world/surfaces/kv_surface_water%s.gdshader" % ("_lit" if lit else ""))
		_tell()
	return _grounds[key]


## Puts water on all the ground of a dressed lane. Everything else about its materials stays.
func over(lane: KvLane) -> void:
	for i: MeshInstance3D in lane.find_children("*", "MeshInstance3D", true, false):
		var group: String = i.get_meta("group", "")
		if group not in KvLane.GROUNDS:
			continue
		for n in i.mesh.get_surface_count():
			var was: ShaderMaterial = i.mesh.surface_get_material(n)
			if was == null:
				continue
			var key := [was, group]
			if not _grounds.has(key):
				_grounds[key] = give(was.duplicate(), "res://game/kv/world/surfaces/kv_surface_water.gdshader", group == KvLane.GROUNDS[1])
			i.mesh.surface_set_material(n, _grounds[key])
	_tell()


## The water's picture, its lamps and the people in its mirror for one more material. The flood asks for it too (K-21).
func give(m: ShaderMaterial, shader: String, quarter := false) -> ShaderMaterial:
	m.shader = load(shader)
	m.set_shader_parameter("water_tex", _tex_q if quarter else _tex)
	m.set_shader_parameter("water_from", QUARTER_FROM if quarter else FROM)
	m.set_shader_parameter("water_size", Vector2(_tex_q.get_size()) * KvGroundWater.CELL * 2.0 if quarter else Vector2(_tex.get_size()) * KvGroundWater.CELL)
	_all.append(m)
	KvFog.join(m)
	return m


func forget(m: ShaderMaterial) -> void:
	_all.erase(m)


func weather(s: Dictionary) -> void:
	state.merge(s, true)


func _process(dt: float) -> void:
	step(dt)
	_lamps_in -= dt
	if _lamps_in <= 0.0 and is_inside_tree() and get_viewport().get_camera_3d():
		_lamps_in = 0.2
		look_from(get_viewport().get_camera_3d().global_position)


## `dt` seconds of the game's time.
func step(dt: float) -> void:
	speed = move_toward(speed, 0.0 if state.quiet_minute else 1.0, minf(dt, 0.1) / 0.12)
	clock = fmod(clock + minf(dt, 0.1) * speed, 3600.0)
	dt *= speed
	var r: float = state.rain
	if r > 0.02:
		filled = minf(filled + dt * r / FULL_S, 1.0)
		film = move_toward(film, minf(0.35 + r * 0.65, 0.95), dt / FILM_S * (0.4 + r))
		running = move_toward(running, r, dt / 60.0)
	else:
		filled = maxf(filled - dt / DRY_S, 0.0)
		film = maxf(film - dt / FILM_DRY_S, 0.0)
		running = maxf(running - dt / 420.0, 0.0)        # roofs and yards go on giving water for minutes
	_tell()


func _tell() -> void:
	for m in _all:
		m.set_shader_parameter("filled", filled)
		m.set_shader_parameter("running", running)
		m.set_shader_parameter("torrent", torrent)
		m.set_shader_parameter("water_clock", clock)
	for m: ShaderMaterial in _grounds.values():
		m.set_shader_parameter("wet", minf(film, 0.69))        # standing water comes from the picture, not from the stone's own hollows
	if _drain:
		_drain.visible = running > 0.001


## The lamps that shine in the water: the 8 nearest.
func look_from(eye: Vector3) -> void:
	var near := lamps.filter(func(l: Dictionary) -> bool: return l.light.get_luminance() > 0.004)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.distance_squared_to(eye) < b.at.distance_squared_to(eye))
	var n := mini(near.size(), 8)
	var at := PackedVector4Array()
	var light := PackedVector4Array()
	at.resize(8)
	light.resize(8)
	for i in n:
		var c: Color = near[i].light.srgb_to_linear()
		at[i] = Vector4(near[i].at.x, near[i].at.y, near[i].at.z, near[i].reach)
		light[i] = Vector4(c.r, c.g, c.b, 0)
	for m in _all:
		m.set_shader_parameter("lamp_at", at)
		m.set_shader_parameter("lamp_light", light)
		m.set_shader_parameter("lamps", n)


## Feet of up to six people.
func people(feet: Array, tall := 1.7) -> void:
	var out := PackedVector4Array()
	out.resize(6)
	for i in mini(feet.size(), 6):
		out[i] = Vector4(feet[i].x, feet[i].z, tall, 1.0)
	for m in _all:
		m.set_shader_parameter("people", out)


## How deep the water is at this point of the ground, in metres. For steps, shoes and sound.
func deep(p: Vector3) -> float:
	if p.x >= 0.0 and p.x <= 103.0 and p.z > KvLanePlan.HALF - 0.35 and p.z < KvLanePlan.HALF:
		return KvGroundWater.drain(p.x, running).high if running > 0.0 else 0.0
	var far_ := _map_q != null and p.z > KvLanePlan.SOUTH_END
	var map := _map_q if far_ else _map
	var c := Vector2i(((Vector2(p.x, p.z) - (QUARTER_FROM if far_ else FROM)) / (KvGroundWater.CELL * (2.0 if far_ else 1.0))).floor())
	if c.x < 0 or c.y < 0 or c.x >= map.get_width() or c.y >= map.get_height():
		return 0.0
	return maxf(filled - map.get_pixelv(c).r / KvGroundWater.TEN, 0.0) * 0.05


func _drain_mesh(plan: KvLanePlan) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var two := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in 104:                                            # a piece for each metre, so that the light fits
		var high: float = KvGroundWater.drain(i, 1.0).high
		for e in 2:
			v.append(Vector3(i, plan.data.foot + plan.data.slope * i - KvGroundWater.DRAIN.y, KvLanePlan.HALF - 0.35 * (1 - e)))
			uv.append(Vector2(e, i))
			two.append(Vector2(high, 0))
		if i > 0:
			var n := v.size() - 4
			for k: int in [0, 2, 3, 0, 3, 1]:
				ix.append(n + k)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = two
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.custom_aabb = AABB(Vector3(0, 2, 1.2), Vector3(103, 3, 0.45))
	return m
