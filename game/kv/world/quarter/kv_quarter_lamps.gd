class_name KvQuarterLamps
extends Node3D
## The street lamps of the port quarter: iron posts with an arm, and the harbour's green lanterns. KvLamps chooses which
## of them are real lights; what the others throw on the ground is painted here, as KvLampLook does it for the lane.

const FROM := 100                        ## their numbers begin here
const MOST := 22
const HIGH := {"post": 5.2, "harbour": 4.2}
const ARM := {"post": 1.3, "harbour": 0.7}

const ZONE := 36.0                        ## m: lamps of one square are drawn together

var lamps: KvLamps
var things := MeshInstance3D.new()
var pools := MeshInstance3D.new()
var _b := KvBuild.new()
var _was := PackedFloat32Array()


static func table(plan: KvLanePlan) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for l: Array in KvQuarterPlan.data().lamps:
		var harbour: bool = l[0] == "harbour"
		var kind := "harbour" if harbour else "sodium"
		var k: Array = KvLamps.KINDS[kind]
		var c: Color = KvLamps.TINT.get(kind, KvStoredLight.colour_of(k[0]))
		c = Color(c.r, c.g, c.b) / maxf(c.r, maxf(c.g, c.b))
		var way: Vector2 = KvQuarterPlan.OUT[l[3]] * float(ARM[l[0]])
		var foot := plan.level(l[1], l[2])
		out.append({"id": "quarter/lamp/%d" % out.size(), "line": FROM + out.size(), "kind": kind, "what": "street lamp", "reason": "the street", "kelvin": k[0], "lumen": k[1], "shadow": k[2],
			"group": "street", "meter": "line/harbour" if harbour else "line/city", "at": Vector3(l[1] + way.x, foot + HIGH[l[0]], l[2] + way.y), "foot": Vector3(l[1], foot, l[2]), "way": way,
			"reach": 13.0 if harbour else 15.0, "colour": c, "strength": KvLamps.strength(k[1]), "real_one": true, "cone": out.size() % 4 != 3, "n": FROM + out.size(), "light": Color.BLACK})
		out[-1].light = KvLamps._shown(out[-1], 1.0)
	return out


func setup(l: KvLamps) -> void:
	lamps = l
	name = "Quarter lamps"
	var at := PackedVector4Array()
	at.resize(MOST)
	var posts := KvZones.new(ZONE)
	var ground := KvZones.new(ZONE)
	for q in _mine():
		at[_i(q)] = Vector4(q.at.x, q.at.y, q.at.z, q.reach)
		_b = posts.at(q.at)
		_post(q)
	things.material_override = KvLampLook._material("kv_lamp_look")
	for q in _mine():
		_b = ground.at(q.at)
		_pool(q)
	pools.material_override = KvLampLook._material("kv_lamp_pools")
	pools.material_override.set_shader_parameter("lamp_at", at)
	for m: MeshInstance3D in [things, pools]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	posts.hang_under(things)
	ground.hang_under(pools)
	_process(0.0)


func _mine() -> Array[Dictionary]:
	return lamps.lamps.filter(func(l: Dictionary) -> bool: return int(l.n) >= FROM)


static func _i(l: Dictionary) -> int:
	return int(l.n) - FROM


func _process(_dt: float) -> void:
	var glow := PackedFloat32Array()
	var paint := PackedVector4Array()
	glow.resize(MOST)
	paint.resize(MOST)
	var sum := PackedFloat32Array()
	for l in lamps.lamps:
		if int(l.n) < FROM:
			continue
		var k: float = l.get("shown", l.level)
		glow[_i(l)] = -1.0 if l.get("out", false) else k          # below 0 its glass isn't drawn (K-36)
		paint[_i(l)] = Vector4(l.colour.r, l.colour.g, l.colour.b, k * l.strength * (1.0 - l.real))
		sum.append(glow[_i(l)])
		sum.append(l.real)
	if sum == _was:
		return
	_was = sum
	things.material_override.set_shader_parameter("glow", glow)
	pools.material_override.set_shader_parameter("lamps", paint)


func _post(l: Dictionary) -> void:
	var iron := Color(0.10, 0.115, 0.11)
	var f: Vector3 = l.foot
	var p: Vector3 = l.at
	var top := Vector3(f.x, p.y + 0.38, f.z)
	_b.uv2 = Vector2(_i(l), 0.0)
	_b.turned(KvBuild.at(f), [[0.03, 0.96], [0.085, 0.92], [0.085, 0.30], [0.13, 0.24], [0.15, 0.0]], iron, 10)      # the thick foot with its door
	_b.rod([f + Vector3(0, 0.9, 0), top], 0.052, iron, 8)
	var over := Vector3(p.x, p.y + 0.42, p.z)
	_b.rod([top - Vector3(0, 0.75, 0), top.lerp(over, 0.55) - Vector3(0, 0.12, 0), over - Vector3(0, 0.02, 0)], 0.018, iron, 6)
	_b.rod([top - Vector3(0, 0.03, 0), over], 0.028, iron, 6)
	_b.turned(KvBuild.at(top), [[0.004, 0.16], [0.04, 0.08], [0.062, 0.0], [0.055, -0.05]], iron, 8)
	if l.kind == "harbour":
		_b.uv2 = Vector2(_i(l), 1.1)
		_b.turned(KvBuild.at(p), [[0.10, 0.17], [0.125, 0.12], [0.125, -0.12], [0.10, -0.17]], KvLampLook.brittle(0.3, 0.9, 0.55), 12)
		_b.uv2 = Vector2(_i(l), 0.0)
		KvLampLook.teeth(_b, p + Vector3(0, 0.165, 0), 0.104, 0.11, 9)
		KvLampLook.teeth(_b, p - Vector3(0, 0.165, 0), 0.104, 0.07, 7, Vector3.UP)
		_b.turned(KvBuild.at(p), [[0.004, 0.16], [0.02, 0.15], [0.02, 0.07], [0.013, 0.068]], Color(0.05, 0.035, 0.025), 8)
		_b.turned(KvBuild.at(p), [[0.02, 0.36], [0.07, 0.28], [0.19, 0.18], [0.19, 0.16], [0.11, 0.15]], iron, 12)
		for k in 6:
			var a := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0)) * 0.145
			_b.rod([p + a + Vector3(0, 0.17, 0), p + a - Vector3(0, 0.18, 0)], 0.006, iron, 4)
		return
	_b.turned(KvBuild.at(p), [[0.03, 0.42], [0.10, 0.36], [0.12, 0.20], [0.30, 0.03], [0.31, 0.0]], iron, 14)
	_b.uv2 = Vector2(_i(l), 0.45)
	_b.turned(KvBuild.at(p), [[0.30, 0.0], [0.11, 0.18], [0.03, 0.20]], Color(0.75, 0.76, 0.72), 14)
	_b.uv2 = Vector2(_i(l), 1.5)
	_b.turned(KvBuild.at(p), [[0.05, 0.14], [0.065, 0.02], [0.05, -0.05], [0.002, -0.08]], KvLampLook.brittle(1.0, 0.75, 0.4), 10)
	_b.uv2 = Vector2(_i(l), 0.0)
	KvLampLook.teeth(_b, p + Vector3(0, 0.14, 0), 0.05, 0.12, 8)
	_b.rod([p + Vector3(0, 0.15, 0), p - Vector3(0, 0.03, 0)], 0.007, Color(0.30, 0.27, 0.24), 5)      # the burner in it


## The ground below it, in squares of 2 m, as far as no house stands there.
func _pool(l: Dictionary) -> void:
	var plan := lamps.lane.plan
	var p: Vector3 = l.at
	var r: float = l.reach * 0.8
	var walls: Array = KvQuarterPlan.data().plots.filter(func(q: Dictionary) -> bool: return q.kind != "open_hall" and q.x1 > p.x - r and q.x0 < p.x + r and q.z1 > p.z - r and q.z0 < p.z + r)
	_b.uv2 = Vector2(_i(l), l.reach)
	var x := snappedf(p.x - r, 2.0)
	while x < p.x + r:
		var z := snappedf(p.z - r, 2.0)
		while z < p.z + r:
			var mid := Vector2(x + 1.0, z + 1.0)
			if x >= -18.0 and x < 106.0 and z > KvLanePlan.SOUTH_END and Vector2(p.x, p.z).distance_to(mid) < r and not walls.any(func(q: Dictionary) -> bool: return mid.x > q.x0 and mid.x < q.x1 and mid.y > q.z0 and mid.y < q.z1):
				var y0 := KvQuarterPlan.height(plan, x) + 0.014
				var y1 := KvQuarterPlan.height(plan, x + 2.0) + 0.014
				_b.quad([Vector3(x, y0, z + 2.0), Vector3(x + 2.0, y1, z + 2.0), Vector3(x + 2.0, y1, z), Vector3(x, y0, z)], Vector3.UP, Color.WHITE)
			z += 2.0
		x += 2.0
	for q: Dictionary in walls:                       # and the house walls that look at it
		for side: String in ["-z", "+z", "-x", "+x"]:
			var out: Vector2 = KvQuarterPlan.OUT[side]
			var along_x := out.x == 0.0
			var at: float = {"-z": q.z0, "+z": q.z1, "-x": q.x0, "+x": q.x1}[side] + (out.x + out.y) * 0.02
			var gap: float = ((p.z if along_x else p.x) - at) * (out.x + out.y)
			if gap < 0.1 or gap > r:
				continue
			var mid: float = p.x if along_x else p.z
			var a := maxf(q.x0 if along_x else q.z0, mid - r)
			var b := minf(q.x1 if along_x else q.z1, mid + r)
			var y: float = KvQuarterPlan.height(plan, q.x0) - 0.1
			var y1: float = minf(KvQuarterPlan.floor_of(plan, q) + q.floors * KvQuarterPlan.STOREY, p.y + r)
			if b - a < 0.1:
				continue
			var corners := [Vector3(a, y, at), Vector3(b, y, at), Vector3(b, y1, at), Vector3(a, y1, at)] if along_x else [Vector3(at, y, a), Vector3(at, y, b), Vector3(at, y1, b), Vector3(at, y1, a)]
			_b.quad(corners, Vector3(out.x, 0, out.y), Color.WHITE)
