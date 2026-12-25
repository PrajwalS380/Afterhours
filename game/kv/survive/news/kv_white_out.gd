class_name KvWhiteOut
extends Node3D
## Level 20 (S-16): the snow comes so thick that nobody sees farther than 6 m. It comes and goes, and longer each time.
## Ropes hang from post to post along the wide streets: whoever keeps one beside them finds the next corner. Computers see
## no better than you. All from the clock of the night: no word between server and phones.

const LEVEL := 20
const SIGHT := 6.0                       ## m
const WIND := 6.0                        ## m/s more than the weather has
const COMES_S := 5.0                     ## and it takes as long to go
const LONG_S := [16.0, 34.0]             ## the first one, the last one
const BREAK_S := [48.0, 26.0]            ## of clear air between them
const STREETS := ["fish_road", "quay", "rope_street", "yard_road", "court_street", "store_road", "tar_road", "wall_road", "end_road"]
const HIGH := 1.05                       ## m, a hand's height
const POST_M := 8.0

var rules: KvSurvive
var all: Array[Dictionary] = []          ## {t, long}
var spans: Array[PackedVector3Array] = []      ## ropes, from post to post


static func tonight(level: int) -> bool:
	return level == LEVEL


func setup(plan: KvLanePlan, rules_: KvSurvive, seed_: int) -> void:
	rules = rules_
	all = times(rules.long, seed_)
	spans = ropes(plan)


static func times(long: float, seed_: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 29 + 11
	var out: Array[Dictionary] = []
	var still := long * KvSurvive.STILL
	var storm := still + KvSurvive.STILL_S
	var t := long * KvSurvive.FIRST * 0.7
	while t < long - 20.0:
		var k := t / long
		var lasts := lerpf(LONG_S[0], LONG_S[1], k) * rng.randf_range(0.85, 1.15)
		if t + lasts > still and t < storm:
			t = storm + 6.0                  # while time stands, the flakes hang in the air and one sees between them
			continue
		out.append({"t": t, "long": lasts})
		t += lasts + lerpf(BREAK_S[0], BREAK_S[1], k) * rng.randf_range(0.8, 1.2)
	return out


## 0: clear, 1: white.
func now() -> float:
	return at(all, rules.t)


static func at(all_: Array[Dictionary], t: float) -> float:
	for q in all_:
		var s: float = t - q.t
		if s >= 0.0 and s < q.long:
			return smoothstep(0.0, COMES_S, s) * smoothstep(q.long, q.long - COMES_S, s)
	return 0.0


## How far one sees when the weather alone would let one see `m`. Distances shrink evenly for the eye, not in metres.
func sees(m: float) -> float:
	if now() <= 0.0:
		return m
	return exp(lerpf(log(m), log(minf(SIGHT, m)), now()))


static func ropes(plan: KvLanePlan) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for s: Dictionary in KvQuarterPlan.data().streets:
		if s.id not in STREETS:
			continue
		var a := Vector2(s.a[0], s.a[1])
		var b := Vector2(s.b[0], s.b[1])
		var way := (b - a).normalized()
		var side := Vector2(-way.y, way.x) * (minf(float(s.half), 3.2) - 0.55)
		var many := floori(a.distance_to(b) / POST_M)
		var line := PackedVector3Array()
		for i in many + 1:
			var p := a + way * POST_M * i + side
			var foot := Vector3(p.x, KvQuarterPlan.height(plan, p.x), p.y)
			if _free(plan, foot):
				line.append(foot)
			else:
				if line.size() > 1:
					out.append(line)
				line = PackedVector3Array()
		if line.size() > 1:
			out.append(line)
	return out


static func _free(plan: KvLanePlan, foot: Vector3) -> bool:
	if not KvQuarterPlan.inside(foot.x, foot.z).is_empty() or KvQuarterPlan.closed(foot.x, foot.z):
		return false
	for b: KvLanePlan.Block in plan.blocks:
		if b.lo.x < foot.x + 0.2 and b.hi.x > foot.x - 0.2 and b.lo.z < foot.z + 0.2 and b.hi.z > foot.z - 0.2 and b.lo.y < foot.y + 1.3 and b.hi.y > foot.y + 0.12:
			return false
	return true


## The nearest place on a rope for a hand, or INF when none is within `reach` m.
func hold(p: Vector3, reach := 0.9) -> Vector3:
	var best := Vector3.INF
	var gap := reach
	for line in spans:
		for i in line.size() - 1:
			var a := line[i] + Vector3(0, HIGH, 0)
			var b := line[i + 1] + Vector3(0, HIGH, 0)
			var k := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			var q := a.lerp(b, k) - Vector3(0, _sag(k), 0)
			var d := Vector2(q.x - p.x, q.z - p.z).length()
			if d < gap and absf(q.y - p.y) < 1.6:
				gap = d
				best = q
	return best


static func _sag(k: float) -> float:
	return 0.17 * 4.0 * k * (1.0 - k)


func _ready() -> void:
	name = "WhiteOut"


## Posts and ropes as one drawing for each line: a server makes none.
func dress() -> void:
	for line in spans:
		var b := KvBuild.new()
		var wood := Color(0.17, 0.12, 0.075, 0.85)
		for i in line.size():
			b.uv2 = Vector2(KvBuild.WOOD, 0)
			var lean := Vector3(sin(i * 2.3 + line[0].x) * 0.05, 0, sin(i * 3.1 + line[0].z) * 0.05)
			b.rod([line[i] - Vector3(0, 0.15, 0), line[i] + Vector3(0, HIGH + 0.10, 0) + lean], 0.045, wood, 6)
			b.uv2 = Vector2(KvBuild.CLOTH, 0)
			var rope := Color(0.40, 0.33, 0.20, 0.95)
			var top := line[i] + Vector3(0, HIGH, 0) + lean
			for q in 3:                          # three turns round the post
				var ring := []
				for j in 9:
					ring.append(top + Vector3(cos(j * TAU / 8.0) * 0.056, (q - 1) * 0.024, sin(j * TAU / 8.0) * 0.056))
				b.rod(ring, 0.012, rope, 3)
			if i + 1 < line.size():
				var lean2 := Vector3(sin((i + 1) * 2.3 + line[0].x) * 0.05, 0, sin((i + 1) * 3.1 + line[0].z) * 0.05)
				var to := line[i + 1] + Vector3(0, HIGH, 0) + lean2
				var points := []
				for j in 9:
					points.append(top.lerp(to, j / 8.0) - Vector3(0, _sag(j / 8.0), 0))
				b.rod(points, 0.014, rope, 4)
		var m := MeshInstance3D.new()
		m.mesh = b.mesh(KvThings.material())
		m.visibility_range_end = 60.0 + m.mesh.get_aabb().size.length() * 0.5
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		KvThings.outside(m, 0.6)
		add_child(m)
