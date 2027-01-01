class_name KvFlood
extends MeshInstance3D
## The flood of the first lane (K-21): one brown surface from 0 to 3.2 m, what floats on it, and what it leaves.
##   var flood := KvFlood.new()
##   flood.setup(plan, wet, far, lane)      # KvWet for lamps and people in its mirror; the far city's sea rises too
##   add_child(flood)
##   flood.weather(state)                   # contract 3: `flood` in metres above low tide, and the wind
##   flood.leave()                          # the state "after": 2.9 m for good, mud up to 3.2 m, boats at the landing
##   flood.deep(point)                      # how much water is over this point of the ground
## Two drawings on every phone: the water, and all things that float together.

const MESH := "res://game/kv/water/first_lane_flood.res"      ## made by tests/tools/kv_flood_make.tscn
const HIGHEST := 3.2
const AFTER := 2.9
const SHED := 2.27                           ## from here on the boat in the shed swims
const RISE := 0.02                           ## metres a second at most: it never jumps
const DRY := 0.05                            ## less than this above low tide: no flood at all

## Everything on the water. name, x, z, turn in degrees, lies on its side (0 no, 1 on its back, 2 rolled), how deep it lies in
## the water, how far it drifts, 1: only after the flood, 2: only while it swims.
const FLOATS := [
	["crate", 3.5, -0.3, 20, 1, 0.12, 0.5, 0], ["plank", 6.0, 0.5, 75, 0, 0.03, 0.30, 0], ["oil_drum", 8.4, -0.5, 100, 1, 0.24, 0.35, 0], ["bucket", 10.6, 0.3, 40, 0, 0.12, 0.6, 0],
	["mat", 12.3, -0.4, 10, 0, 0.05, 0.5, 0], ["bottle", 13.4, 0.8, 130, 1, 0.03, 0.4, 0], ["newspaper", 14.8, -0.5, 60, 0, 0.004, 0.6, 0], ["stool", 16.2, 0.2, 200, 2, 0.12, 0.5, 0],
	["broom", 17.6, 0.4, 15, 1, 0.03, 0.4, 0], ["basket", 19.0, -0.4, 80, 0, 0.09, 0.5, 0], ["umbrella", 20.3, 0.5, 160, 1, 0.04, 0.5, 0], ["basin", 21.5, -0.5, 0, 0, 0.04, 0.5, 0],
	["photo_frame", 22.6, 0.4, 70, 1, 0.03, 0.4, 0], ["violin_case", 24.0, -0.3, 35, 0, 0.05, 0.4, 0], ["bottle", 25.4, 0.4, 20, 1, 0.03, 0.4, 0], ["lunch_tin", 7.4, 4.6, 0, 1, 0.07, 0.4, 0],
	["ladder", 6.6, 5.0, 10, 1, 0.05, 0.3, 0], ["crate", 1.8, 5.2, 50, 1, 0.12, 0.4, 0], ["poster_roll", 18.4, 0.9, 110, 0, 0.03, 0.25, 0], ["water_can", 11.4, -0.9, 15, 2, 0.08, 0.25, 0],
	["tray", 9.4, 0.8, 80, 0, 0.012, 0.3, 0], ["plank", 15.6, -0.7, 5, 0, 0.03, 0.15, 0], ["sack", -2.0, 0.6, 30, 0, 0.17, 0.5, 0],
	["boat_blue", 5.2, 2.75, 4, 0, 0.17, 0.06, 1], ["boat_red", -2.5, -2.45, 172, 0, 0.17, 0.08, 1],
	["boat_blue", 3.4, 8.4, 88, 0, 0.17, 0.3, 2],
	["way", 11.6, -1.2, 0, 0, 9.0, 0.0, 1], ["way", 14.7, -1.2, 0, 0, 9.0, 0.0, 1], ["way", 17.8, -1.2, 0, 0, 9.0, 0.0, 1],
]
const WAY := Vector3(3.0, 0.35, 0.44)        ## a plank way: two crates and two planks. Its walking height above the ground is y

var level := 0.0
var was := 0.0                               ## the highest it ever stood
var state := {"flood": 0.0, "wind": 4.0}
var after := false
var surge := Vector2(-99, 0)             ## where a big wave is, and its height (KvStorm sets it). Only for the eye
var _plan: KvLanePlan
var _wet: KvWet
var _far: Node3D
var _lane: KvLane
var _mats: Array[ShaderMaterial] = []
var _ways: StaticBody3D
var _more: MeshInstance3D                    ## the port quarter's water


func setup(plan: KvLanePlan, wet: KvWet, far: Node3D = null, lane: KvLane = null) -> void:
	_plan = plan
	_wet = wet
	_far = far
	_lane = lane
	name = "Flood"
	mesh = load(MESH)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-21, 0, -18), Vector3(65, 5, 36))
	if plan.quarter:
		_quarter()
	_look()
	Graphics.tier_changed.connect(_on_tier)
	_tell()


## A method of its own, no lambda: it ends with this node.
func _on_tier(_t: int) -> void:
	_look()


## Low: the water is a closed surface. Middle and High: at its edge you see the stones through it.
func _look() -> void:
	for m in _mats:
		_wet.forget(m)
	var water := _wet.give(ShaderMaterial.new(), "res://game/kv/water/kv_flood%s.gdshader" % ("" if Graphics.tier == 0 else "_clear"))
	water.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
	var float_ := KvThings.material().duplicate() as ShaderMaterial
	float_.shader = KvShaders.with(load(KvThings.DIR + "kv_things.gdshader"), "#define KV_FLOAT")
	KvFog.join(float_)
	_mats = [water, float_]
	for i in mesh.get_surface_count():
		set_surface_override_material(i, water if mesh.surface_get_name(i) == "water" else float_)
	set_instance_shader_parameter("wet", 0.9)
	if _more:
		_more.material_override = water
	_tell()


## The same water over the quay and the low streets of the port quarter, and the harbour before them.
func _quarter() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var known := {}
	var add := func(x: float, z: float, y: float) -> int:
		var k := Vector3(x, y, z)
		if not known.has(k):
			known[k] = known.size()
			st.set_uv2(Vector2(y, 0))
			st.add_vertex(Vector3(x, 0, z))
		return known[k]
	for part: Array in [[-58.0, -18.0, 5.0], [-18.0, 36.0, 1.5]]:
		var d: float = part[2]
		var i0 := 0
		while part[0] + i0 * d < part[1]:
			var x: float = part[0] + i0 * d
			i0 += 1
			for j in ceili(211.0 / d):
				var z := KvLanePlan.SOUTH_END + j * d
				var mid := KvQuarterPlan.closed(x + d * 0.5, z + d * 0.5)
				if mid or KvQuarterPlan.height(_plan, x) > HIGHEST + 0.06:
					continue
				var ix: Array[int] = []
				for q: Vector2 in [Vector2(0, 0), Vector2(d, 0), Vector2(d, d), Vector2(0, d)]:
					var g := ground(_plan, clampf(x + q.x, x + 0.05, x + d - 0.05), clampf(z + q.y, z + 0.05, z + d - 0.05))
					ix.append(add.call(x + q.x, z + q.y, g))
				for k: int in [0, 1, 2, 0, 2, 3]:
					st.add_index(ix[k])
	_more = MeshInstance3D.new()
	_more.name = "quarter water"
	_more.mesh = st.commit()
	_more.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_more.custom_aabb = AABB(Vector3(-58, 0, 17), Vector3(96, 5, 215))
	add_child(_more)


func weather(s: Dictionary) -> void:
	state.merge(s, true)


## The night after the flood, and every night from then on.
func leave() -> void:
	after = true
	was = maxf(was, HIGHEST)
	level = AFTER
	state.flood = AFTER
	_tell()


func _process(dt: float) -> void:
	step(dt)


func step(dt: float) -> void:
	var to := maxf(state.flood, AFTER if after else 0.0)
	level = move_toward(level, to, RISE * minf(dt, 0.1) * _wet.speed)
	was = maxf(was, level)
	_tell()


## At once: for a player who comes in the middle of it.
func stand_at(metres: float) -> void:
	state.flood = metres
	level = metres
	was = maxf(was, metres)
	_tell()


func _tell() -> void:
	visible = was > DRY
	for m in _mats:
		m.set_shader_parameter("level", level)
		m.set_shader_parameter("wind_waves", wind_waves())
		m.set_shader_parameter("surge", surge)
		m.set_shader_parameter("flood_was", was)
		m.set_shader_parameter("after", 1.0 if after else 0.0)
		m.set_shader_parameter("water_clock", _wet.clock)
	KvFog.tell({"flood_now": level if visible else -9.0, "flood_was": was if visible else -9.0})
	if _far:
		_far.set("sea", level)
	if _lane and _lane.houses.has("S1"):         # the mender's boat swims, and what lies on the slipway is under water
		var parts: Dictionary = (_lane.houses.S1 as KvHouse).parts
		for p: String in parts:
			if p.begins_with("furniture") or p.begins_with("small"):
				(parts[p] as MeshInstance3D).layers = 0 if level > SHED else 1
	if after and _ways == null and is_inside_tree():
		_solid_ways()


## 0 a still night, 1 a storm.
func wind_waves() -> float:
	return clampf(0.25 + float(state.wind) / 16.0, 0.25, 1.0)


## How far the surface is above its own level here: the same three waves as in kv_flood.gdshaderinc.
func wave(x: float, z: float, deep_: float) -> float:
	var t := _wet.clock
	return 0.06 * wind_waves() * smoothstep(0.02, 0.45, deep_) * (0.5 * sin(x * 2.1 + z * 0.35 - t * 1.7) + 0.3 * sin(x * 3.7 - z * 1.3 - t * 2.6 + 1.0) + 0.2 * sin(x * 0.9 + z * 2.9 + t * 1.1 + 4.0))


## The water's surface here, or -INF where none stands.
func top(p: Vector3) -> float:
	var d := level - ground(_plan, p.x, p.z)
	return level + wave(p.x, p.z, d) if visible and d > 0.0 else -INF


## How much water stands over a point, in metres. 0: none.
func deep(p: Vector3) -> float:
	return maxf(top(p) - p.y, 0.0)


## The ground below the water: streets, courts, steps, the slipway, and the floors of houses.
static func ground(plan: KvLanePlan, x: float, z: float) -> float:
	if plan.quarter and z > KvLanePlan.SOUTH_END:
		return plan.level(x, z) if x >= -18.0 or plan.ship != "none" and not KvQuarterPlan.inside(x, z).is_empty() else 0.0
	var y := plan.level(x, z) if absf(z) > KvLanePlan.HALF and x >= 0.0 else -1.0
	for b in plan.blocks:
		if b.group == "ground" and x >= b.lo.x and x <= b.hi.x and z >= b.lo.z and z <= b.hi.z:
			y = maxf(y, b.top(x, z)) if b.name != "slipway" else b.top(x, z)
	return y


## Where a floating thing is, and how it's turned. As kv_float.gdshaderinc has it.
func float_at(i: int) -> Vector3:
	var f: Array = FLOATS[i]
	var own := number(i)
	var g := ground(_plan, f[1], f[2])
	var swims := smoothstep(-0.02, 0.05, level - g - f[5])
	var when := _wet.clock * (0.05 + 0.03 * own)
	return Vector3(f[1] + f[6] * swims * sin(when + own * 40.0), maxf(level - f[5], g), f[2] + f[6] * swims * sin(when * 0.73 + own * 17.0))


static func number(i: int) -> float:
	return fposmod(i * 0.618034, 1.0)


func _solid_ways() -> void:
	_ways = StaticBody3D.new()
	_ways.name = "plank ways"
	_ways.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	var list := []
	for f: Array in FLOATS:
		if f[0] == "way":
			var s := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(WAY.x, WAY.y, WAY.z)
			s.shape = box
			s.position = Vector3(f[1], ground(_plan, f[1], f[2]) + WAY.y / 2, f[2])
			_ways.add_child(s)
			var b := KvLanePlan.Block.new()
			b.name = "plank"
			b.group = "way"
			b.lo = s.position - box.size / 2
			b.hi = s.position + box.size / 2
			list.append(b)
	_ways.set_meta("blocks", list)
	add_child(_ways)
