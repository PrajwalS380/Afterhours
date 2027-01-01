class_name KvRain
extends Node3D
## The rain of chapter 49, in seven pieces: falling, dry places, on the ground, running down, drips, on people, on the camera.
##   var rain := KvRain.new()
##   rain.level = KvRain.Level.MIDDLE
##   rain.setup(lane.plan)                  # height picture, edges, lamps
##   add_child(rain)
##   rain.weather(state)                    # contract 3, whenever it changes
## It only draws. The Lead's rules decide what the weather is.

enum Level { LOW, MIDDLE, HIGH }
const DIR := "res://game/kv/water/"
const DRIP_S := 240.0                    ## edges drip 4 minutes longer than it rains
const CLAP_S := 2.4
const LAYERS := [                        # reach each way, height, drops for low / middle / high, begins at, half width, open, strength
	{"box": Vector3(6, 6, 6), "drops": [900, 1300, 1900], "near": 0.4, "wide": 0.0013, "open": 0.020, "strength": 3.0},
	{"box": Vector3(16, 10, 16), "drops": [3000, 4200, 6000], "near": 1.4, "wide": 0.0030, "open": 0.026, "strength": 5.0},
	{"box": Vector3(52, 20, 52), "drops": [0, 6000, 9000], "near": 5.0, "wide": 0.0085, "open": 0.045, "strength": 6.0},
]

var level: Level = Level.MIDDLE
var sky: KvSky
var lamps: Array[Dictionary] = []        ## {at, reach, light: Color}
var sky_light := Color(0.12, 0.15, 0.19)
var glass := true                        ## drops on the camera: a player's option
var share := 1.0                         ## 1 all drops, less on a hot phone. Fog and lamps stay (fairness)
var state := {"rain": 0.0, "wind": 0.0, "wind_dir": 0.0, "fog": 200.0, "quiet_minute": false, "snow": 0.0}
var hard := 0.0                          ## 0 to 1: the great storm (KvStorm sets it)
var push := 0.0                          ## m/s: the gust of this moment
var push_way := Vector3.ZERO             ## where it blows to, in the street one stands in (KvStorm sets it). Zero: as the wind does
var speed := 1.0                         ## 0 while the rain stands still
var clap := 0.0                          ## 0 to 1: all drops that hung in the air arrive
var _hung := 0.0                         ## s in the air
var _falls := 99.0                       ## s since they let go
var clock := 0.0
var dripping := 0.0                      ## 1 while it rains, 0 four minutes later
var edges := PackedVector3Array()        ## where it drips
var deep := PackedFloat32Array()         ## how far down from there
var runs: Array[Dictionary] = []         ## {a, b, down, curtain}: strips of running water
var _moved := Vector3.ZERO
var _snowed := Vector3.ZERO
var _stone := {}
var _stone_at := Vector3.ZERO
var _hold := Projection.IDENTITY
var _snow: ShaderMaterial                ## made in the first moment it snows
var _all: Array[ShaderMaterial] = []
var _falling: ShaderMaterial
var _meshes := {}
var _lamps_in := 0.0


func setup(plan: KvLanePlan) -> void:
	_wait()
	if sky == null:
		_work(plan)
	if plan.data.has("lamps"):
		lamps = KvLamps.table(plan).filter(func(l: Dictionary) -> bool: return l.real_one)


var _task := -1
var _cut := {}                          ## name → what its drawing is made of, when a helper has done it

## A second thread finds all edges while the houses are being built (D-1976). Set `level` first. setup() waits for it.
func ahead(plan: KvLanePlan) -> void:
	_task = WorkerThreadPool.add_task(_work.bind(plan), true, "rain")


func _work(plan: KvLanePlan) -> void:
	sky = KvSky.of(plan)
	_find_edges(plan)
	sky.draw()
	_cut = _shapes()


func _wait() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_wait()


func _shapes() -> Dictionary:
	var at := PackedVector3Array()
	var two := PackedVector2Array()
	for i in LAYERS.size():
		_add_numbers(at, two, LAYERS[i].drops[level], 11 + i, i)
	var out := {"falling": _quads(at, two), "ground": _numbers([700, 2000, 3000][level], 23)}
	if not edges.is_empty():
		out["drips"] = _drip_mesh()
	if level != Level.LOW:
		if not runs.is_empty():
			out["runs"] = _run_mesh()
		out["glass"] = _numbers(5, 31)
	return out


func _ready() -> void:
	add_to_group("kv_rain")
	var m := _material("kv_rain_falling")
	var sizes := PackedVector4Array()
	var more := PackedVector4Array()
	if _cut.is_empty():                    # nobody has prepared it: a test without a plan
		_cut = _shapes()
	for i in LAYERS.size():
		var l: Dictionary = LAYERS[i]
		sizes.append(Vector4(l.box.x, l.box.y, l.wide, l.open))
		more.append(Vector4(l.strength, l.near, 0, 0))
	m.set_shader_parameter("layers", sizes)
	m.set_shader_parameter("layers_more", more)
	_falling = m
	_show("falling", _mesh(_cut.falling), m)
	var g := _material("kv_rain_ground")
	g.set_shader_parameter("crowns", level != Level.LOW)
	g.set_shader_parameter("reach", 4.5 if level == Level.LOW else 7.0)
	_show("ground", _mesh(_cut.ground), g)
	if _cut.has("drips"):
		var d := _material("kv_rain_drips")
		d.set_shader_parameter("reach", 8.0 if level == Level.LOW else 25.0)
		_show("drips", _mesh(_cut.drips), d)
	for n: String in ["runs", "glass"]:
		if _cut.has(n):
			_show(n, _mesh(_cut[n]), _material("kv_rain_" + n))
	_cut.clear()
	weather(state)
	_process(0.0)


## Reads the weather contract. A missing field keeps its last value.
func weather(s: Dictionary) -> void:
	state.merge(s, true)


## Stands a person at this point in the rain? For their cloth, their needs and the sound of drops.
func falls_on(p: Vector3) -> bool:
	return state.rain > 0.0 and not sky.dry(p) and not under_stone(p)


## A rock that stands in the harbour (level 25): nothing falls in its caves nor in its ship.
## `roofs`: KvToothLook.roofs(), `at` its middle, `hold` from the world to the ship's hold, -1 to 1.
func under(roofs: Dictionary, at: Vector3, hold: Projection) -> void:
	_stone = roofs
	_stone_at = at
	_hold = hold
	for m in _all:
		_tell(m)


func _tell(m: ShaderMaterial) -> void:
	if _stone.is_empty():
		return
	m.set_shader_parameter("stone", true)
	m.set_shader_parameter("stone_tex", _stone.tex)
	m.set_shader_parameter("stone_part", _stone.part)
	m.set_shader_parameter("stone_at", _stone_at)
	m.set_shader_parameter("hold", _hold)


## The same question as under_stone() in kv_rain.gdshaderinc.
func under_stone(p: Vector3) -> bool:
	if _stone.is_empty():
		return false
	var h := _hold * Vector4(p.x, p.y, p.z, 1.0)
	if maxf(absf(h.x), maxf(absf(h.y), absf(h.z))) < 1.0:
		return true
	var q := p - _stone_at
	var i := floori((q.x - _stone.part.x) / _stone.part.z)
	var j := floori((q.z - _stone.part.y) / _stone.part.z)
	return i >= 0 and j >= 0 and i < _stone.wide and j < _stone.deep and q.y < _stone.tops[j * _stone.wide + i] / 4.0 - 10.4


## For everything else that asks where it's dry, such as cloth: the same height picture. See kv_rain.gdshaderinc.
func give_to(m: ShaderMaterial) -> void:
	sky.give_to(m)
	_all.append(m)


func draws() -> int:
	return _meshes.values().filter(func(n: MeshInstance3D) -> bool: return n.visible).size()


## The way of a drop, m/s. `wind_dir` is where the wind blows to: 0 north (−z), 90 uphill (+x). Between houses half of the wind is left.
func fall() -> Vector3:
	return _wind_way() * (float(state.wind) * 0.5) + _push() + Vector3.DOWN * 9.0


func _wind_way() -> Vector3:
	var a := deg_to_rad(float(state.wind_dir))
	return Vector3(sin(a), 0, -cos(a))


func _push() -> Vector3:
	return (push_way if push_way != Vector3.ZERO else _wind_way()) * push


func _process(dt: float) -> void:
	if state.quiet_minute:
		speed = move_toward(speed, 0.0, dt / 0.12)
		_hung += dt
		_falls = 0.0
	else:
		speed = move_toward(speed, 1.0, dt * 9.8 / 9.0 * (1.0 if _hung > 1.0 else 8.0))      # they fall from rest, as things do
		_falls += dt
		if speed == 1.0 and _falls > CLAP_S:
			_hung = 0.0
	clap = smoothstep(0.1, 0.7, _falls) * smoothstep(CLAP_S, 0.9, _falls) if _hung > 1.0 else 0.0
	clock = fmod(clock + dt * speed, 7200.0)
	_snows(dt * speed)
	var way := fall()
	_moved += way * dt * speed
	if _moved.length_squared() > 4e8:                  # after 40 minutes, before numbers get coarse
		_moved = Vector3.ZERO
	var r: float = state.rain
	dripping = 1.0 if r > 0.02 else move_toward(dripping, 0.0, dt * speed / DRIP_S)
	_falling.set_shader_parameter("moved", _moved)
	_falling.set_shader_parameter("fall", way)
	_falling.set_shader_parameter("far_share", clampf(float(state.fog) / 55.0, 0.45, 1.0))      # fog hides the farthest anyway
	for m in _all:
		m.set_shader_parameter("clock", clock)
		m.set_shader_parameter("speed", speed)
		m.set_shader_parameter("clap", clap)
		m.set_shader_parameter("hard", hard)
		m.set_shader_parameter("rain", r)
		m.set_shader_parameter("share", share)
		m.set_shader_parameter("fog_m", state.fog)
		m.set_shader_parameter("sky_light", sky_light)
		m.set_shader_parameter("drip", dripping)
		m.set_shader_parameter("running", clampf(r * 1.6, 0.0, 1.0) if r > 0.02 else dripping * 0.4)
	for n: String in _meshes:
		if n == "snow":
			_meshes[n].visible = state.snow > 0.01
			continue
		_meshes[n].visible = r > 0.0 if n.begins_with("falling") or n == "ground" else dripping > 0.0
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or sky == null:
		return
	if _meshes.has("glass"):
		var wet := glass and r > 0.15 and not sky.dry(cam.global_position) and not under_stone(cam.global_position)
		_meshes.glass.visible = wet
		_meshes.glass.material_override.set_shader_parameter("drops", r)
	_lamps_in -= dt
	if _lamps_in <= 0.0:
		_lamps_in = 0.2
		_nearest_lamps(cam.global_position)


## Frost nights: `snow` 0 to 1 in the state, in the place of rain.
func _snows(dt: float) -> void:
	var much: float = state.snow
	if much <= 0.0 and _snow == null:
		return
	if _snow == null:
		_snow = _material("kv_snow")
		var at := PackedVector3Array()
		var two := PackedVector2Array()
		_add_numbers(at, two, [700, 1200, 1800][level], 51, 0)
		_add_numbers(at, two, [2400, 4200, 6500][level], 52, 1)
		_show("snow", _mesh(_quads(at, two)), _snow)
	_snowed += (_wind_way() * (float(state.wind) * 0.35) + _push() * 0.6 + Vector3.DOWN * 1.25) * dt
	if _snowed.length_squared() > 4e8:
		_snowed = Vector3.ZERO
	_snow.set_shader_parameter("moved", _snowed)
	_snow.set_shader_parameter("snow", much)


func _nearest_lamps(p: Vector3) -> void:
	var near := lamps.filter(func(l: Dictionary) -> bool: return l.light.get_luminance() > 0.004)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.distance_squared_to(p) < b.at.distance_squared_to(p))
	var n := mini(near.size(), 4 if level == Level.LOW else 8)
	var at := PackedVector4Array()
	var light := PackedVector4Array()
	for i in 8:
		var l: Dictionary = near[i] if i < n else {"at": Vector3.ZERO, "reach": 0.0, "light": Color.BLACK}
		var c: Color = l.light.srgb_to_linear()
		at.append(Vector4(l.at.x, l.at.y, l.at.z, l.reach))
		light.append(Vector4(c.r, c.g, c.b, 0))
	for m in _all:
		m.set_shader_parameter("lamp_at", at)
		m.set_shader_parameter("lamp_light", light)
		m.set_shader_parameter("lamps", n)


func _material(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(DIR + file + ".gdshader")
	give_to(m)
	_tell(m)
	return m


func _show(n: String, mesh: ArrayMesh, m: ShaderMaterial) -> void:
	var i := MeshInstance3D.new()
	i.name = n
	i.mesh = mesh
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(-1000, -1000, -1000), Vector3(3000, 3000, 3000))      # it goes with the camera
	add_child(i)
	_meshes[n] = i


## Quads that know only their own numbers. The shader finds their place.
func _numbers(n: int, seed_: int) -> Array:
	var at := PackedVector3Array()
	var two := PackedVector2Array()
	_add_numbers(at, two, n, seed_)
	return _quads(at, two)


func _add_numbers(at: PackedVector3Array, two: PackedVector2Array, n: int, seed_: int, layer := 0) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	for i in n:
		at.append(Vector3(dice.randf(), dice.randf(), dice.randf()))
		two.append(Vector2(layer + (i + 0.5) / n, dice.randf()))


func _drip_mesh() -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var two := PackedVector2Array()
	for i in edges.size():
		two.append(Vector2(dice.randf(), deep[i]))
	return _quads(edges, two)


func _quads(at: PackedVector3Array, two: PackedVector2Array) -> Array:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in at.size():
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(at[i])
			uv.append(c)
			uv2.append(two[i])
		for k: int in [0, 1, 2, 0, 2, 3]:
			ix.append(i * 4 + k)
	return _arrays(v, uv, uv2, ix)


func _arrays(v: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, ix: PackedInt32Array, colors := PackedColorArray()) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = ix
	if not colors.is_empty():
		a[Mesh.ARRAY_COLOR] = colors
	return a


func _mesh(a: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _run_mesh() -> Array:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for i in runs.size():
		var r: Dictionary = runs[i]
		var wide: float = r.a.distance_to(r.b)
		var steps := maxi(1, ceili(r.down / 1.5))            # so lamps light only the part near them
		var own := fmod(i * 0.618, 1.0)
		for k in steps + 1:
			var y: float = r.down * k / steps
			var left := 1.0 if r.curtain else 1.0 - float(k) / steps
			for e in 2:
				v.append((r.b if e else r.a) + Vector3.DOWN * y)
				uv.append(Vector2(wide * e, y))
				uv2.append(Vector2(own, 1.0 if r.curtain else 0.0))
				c.append(Color(1.0 - float(k) / steps if r.curtain else left, 1.0, 0))
			if k > 0:
				var n := v.size() - 4
				for q: int in [0, 1, 3, 0, 3, 2]:
					ix.append(n + q)
	return _arrays(v, uv, uv2, ix, c)


# --- edges --------------------------------------------------------------------------------------------------------------

## Goes along the upper edges of all blocks. With air below, it drips there. With a wall below, water runs down it.
func _find_edges(plan: KvLanePlan) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	for b in plan.blocks:
		if b.group in ["neighbours", "ground"] or b.hi.y - b.lo.y > 6.0 and b.group == "godown" or b.name.ends_with("rail") or b.name in ["gate", "gate post", "door step"]:
			continue
		for s: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			var lean := b.dx * s.x + b.dz * s.z
			if lean > 0.01 or (b.leans() and absf(lean) <= 0.01):
				continue                                      # water leaves on the low side
			var long := b.hi.z - b.lo.z if s.x != 0.0 else b.hi.x - b.lo.x
			var t := dice.randf_range(0.05, 0.3)
			var broken := -1.0
			if long > 3.0 and dice.randf() < 0.55:
				broken = dice.randf_range(0.5, long - 1.2)
			while t < long:
				var x := b.lo.x + t if s.x == 0.0 else (b.hi.x if s.x > 0 else b.lo.x)
				var z := b.lo.z + t if s.x != 0.0 else (b.hi.z if s.z > 0 else b.lo.z)
				var was := t
				t += dice.randf_range(0.22, 0.6)
				_edge(b, x, z, s, was, broken, dice)


func _edge(b: KvLanePlan.Block, x: float, z: float, s: Vector3, t: float, broken: float, dice: RandomNumberGenerator) -> void:
	var y := b.top(x, z)
	var inside := Vector2(x - s.x * 0.03, z - s.z * 0.03)
	var under := y - 100.0
	for q: KvLanePlan.Block in sky.stack(inside.x, inside.y):
		if q == b:
			continue
		var top := q.top(inside.x, inside.y)
		if top > y + 0.02:
			return                                            # sheltered itself, or another block goes on above
		if q.bottom(inside.x, inside.y) < b.bottom(inside.x, inside.y):
			under = maxf(under, top)
	var out := Vector3(x + s.x * 0.03, 0, z + s.z * 0.03)
	var floor_ := KvSky.OPEN
	for q: KvLanePlan.Block in sky.stack(out.x, out.z):
		floor_ = maxf(floor_, q.top(out.x, out.z))
	if floor_ < -50.0 or y - floor_ < 0.8:
		return
	var low := b.bottom(inside.x, inside.y)
	if low - under > 0.3:                                     # air below
		if low - floor_ < 0.8:
			return
		edges.append(Vector3(out.x, low, out.z))
		deep.append(low - floor_)
		if broken >= 0.0 and t <= broken and t + 0.6 > broken and runs.all(func(r: Dictionary) -> bool: return not r.curtain or r.a.distance_to(Vector3(x, low, z)) > 6.0):
			var along := Vector3(absf(s.z), 0, absf(s.x)) * 0.35
			var mid := Vector3(x + s.x * 0.05, low, z + s.z * 0.05)
			runs.append({"a": mid - along, "b": mid + along, "down": low - floor_, "curtain": true})
	elif dice.randf() < 0.3:
		var half := Vector3(absf(s.z), 0, absf(s.x)) * dice.randf_range(0.1, 0.3)
		var at := Vector3(x + s.x * 0.006, y, z + s.z * 0.006)
		var down := minf(y - floor_, dice.randf_range(1.2, 4.5))
		for e: Vector3 in [at - half, at, at + half]:      # water needs a wall: it ends above a window
			down = minf(down, y - _wall_ends(e - s * 0.03, y))
		if down > 0.4:
			runs.append({"a": at - half, "b": at + half, "down": down, "curtain": false})


## How far down the wall goes on from here without a hole.
func _wall_ends(p: Vector3, y: float) -> float:
	var end := y
	var list: Array = sky.stack(p.x, p.z)
	list.sort_custom(func(a: KvLanePlan.Block, b: KvLanePlan.Block) -> bool: return a.hi.y > b.hi.y)
	for b: KvLanePlan.Block in list:
		if b.top(p.x, p.z) >= end - 0.02:
			end = minf(end, b.bottom(p.x, p.z))
	return end
