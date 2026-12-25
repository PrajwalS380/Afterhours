class_name KvBear
extends Node3D
## The White Bear of Himavat (K-45): a body on a real bear's bones that walks on its own feet. A paw that stands stays where it is in
## the world; the body goes over it. Nothing is played back: all of it follows from where the bear goes and what the ground is like.
##   var b := KvBear.new(); add_child(b); b.ground = func(x, z): return height; b.put(at, yaw)
##   each moment: b.go(dt, at, yaw)          at and yaw: where the night's rules say it is. It looks after its legs itself
##   b.at(pos, yaw, speed)                  the same without dt: it goes there by itself, picture by picture
##   b.act("stand")                          ACTS says what it can; b.time_to_hit() s until a paw strikes, INF: none is on its way
## It runs when it's moved fast. Its front is -z. It only looks: what it wants, hears and does is the Lead's (S-18).

const BONES := "res://game/kv/world/animals/bear_bones.json"
const LEGS := ["R", "L"]
## When in its round each paw comes down: hind, then the front one on the same side soon after, as heavy bears walk
const PHASE := {"heelR": 0.0, "wristR": 0.79, "heelL": 0.5, "wristL": 0.29}
const HOME := {"heelR": Vector3(0.165, 0, 0.44), "heelL": Vector3(-0.165, 0, 0.44), "wristR": Vector3(0.150, 0, -0.700), "wristL": Vector3(-0.150, 0, -0.700)}

## The same at a gallop: the hind paws together, then the front ones
const GALLOP := {"heelR": 0.0, "wristR": 0.56, "heelL": 0.12, "wristL": 0.42}
const TOP_SPEED := 9.0
## What it can do → how long it lasts, s. 0: until something else comes.
const ACTS := {"stand": 3.5, "strike_right": 1.15, "strike_left": 1.15, "smell": 4.0, "sleep": 0.0, "wake": 1.8, "growl": 1.6, "hit_right": 0.7, "hit_left": 0.7, "flee": 0.0, "none": 0.0}
const HIT_S := 0.45                      ## a paw strikes this long after act("strike_…")
const BODY_UP := Vector2(0.040, 0.045)   ## m, front and hind: higher than the bones were drawn, so that a leg that stands is almost straight
## A striking right paw, in the chest's space: [s, place]. It's lifted back and out, comes across, goes on, comes down
const BLOW := [[0.0, Vector3(0.15, 0.06, -0.70)], [0.24, Vector3(0.52, 0.92, -0.62)], [0.36, Vector3(0.44, 1.06, -1.10)], [0.45, Vector3(0.02, 0.92, -1.50)], [0.58, Vector3(-0.36, 0.52, -1.28)], [0.86, Vector3(0.12, 0.06, -0.80)], [1.15, Vector3(0.15, 0.06, -0.70)]]

## Coats of hair on Low, Middle and High
const COATS := [[5, 10, 16], [3, 6, 10], [3, 5, 6]]
const FAR := [9.0, 25.0]

static var _bones: Array
static var _rest := {}

var ground := Callable()                 ## (x, z) → height
var skeleton := Skeleton3D.new()
var skin := MeshInstance3D.new()
var shade := MeshInstance3D.new()        ## throws its shadow: far simpler, and a little thinner
var speed := 0.0                         ## m/s now
var round_ := 0.0                        ## where in its round of steps it is, 0 to 1
var look_at_ := Vector3.INF              ## what its head turns to, in the world. INF: ahead
var stepped := 0                         ## how many paws have come down so far

var doing := "none"
var did := 0.0                           ## s since it began that

signal steps(at: Vector3, front: bool)
signal hits(paw: Vector3)                ## the moment a paw strikes
signal ended(what: String)
signal breathes(out: bool)               ## each time it begins to breathe out or in: for the sound

var _far := -1
var _id := {}
var _feet := {}                          ## name → {at: where the paw's ball stands or is (world), from, to, yaw, down: 0 … 1, up}
var _turn := {}                          ## name → rotation of this bone, in the bear's own space
var _was := Vector3.INF
var _yaw_speed := 0.0
var _belly := Vector2.ZERO               ## how far the belly hangs away: aside, up and down
var _belly_v := Vector2.ZERO
var _tilt := Vector2.ZERO                ## of the ground below it: forward, aside
var _high := INF
var _t := 0.0
var _gaze := Vector2.ZERO
var _short := 0.0                         ## m that a leg is too short for where its paw stands: it steps sooner, and sinks
var _sink := 0.0
var _goal := []                          ## of at(): [pos, yaw]
var _run := 0.0                          ## 0 walks, 1 gallops
var _up := 0.0                           ## 1 stands on its hind legs
var _low := 0.0                          ## 1 lies and sleeps
var _smells := 0.0
var _fear := 0.0
var _mouth := 0.0
var _blow := 0.0                         ## how much the striking arm belongs to the blow
var _struck := false
var _flinch := Vector2.ZERO              ## aside and up, with a will of its own
var _flinch_v := Vector2.ZERO
var _air := 0.0                          ## where in its breath it is
var _out := false
var _cloud: CPUParticles3D
var _nose := Vector3.ZERO                ## where its nose is, in its own space


static func rest() -> Dictionary:
	if _rest.is_empty():
		_bones = JSON.parse_string(FileAccess.get_file_as_string(BONES)).bones
		for b: Dictionary in _bones:
			_rest[b.name] = Vector3(b.at[0], b.at[1], b.at[2])
	return _rest


func _init() -> void:
	rest()
	var s := Skin.new()
	for i in _bones.size():
		var b: Dictionary = _bones[i]
		_id[b.name] = skeleton.add_bone(b.name)
		if b.parent != "":
			skeleton.set_bone_parent(i, _id[b.parent])
		var local: Vector3 = _rest[b.name] - (_rest[b.parent] if b.parent != "" else Vector3.ZERO)
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, local))
		skeleton.set_bone_pose_position(i, local)
		s.add_bind(i, Transform3D(Basis.IDENTITY, -_rest[b.name]))
	add_child(skeleton)
	skin.material_override = KvFur.material()
	weather(0.65, 0.55)
	_dress(0)
	skin.skin = s
	skeleton.add_child(skin)
	skin.skeleton = NodePath("..")
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # its hair would stand in its own shadow
	shade.mesh = load("res://game/kv/world/animals/bear_far.res")
	shade.skin = s
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var thin := StandardMaterial3D.new()
	thin.grow = true
	thin.grow_amount = -0.035
	shade.material_override = thin
	skeleton.add_child(shade)
	shade.skeleton = NodePath("..")
	shade.custom_aabb = AABB(Vector3(-1.2, -0.4, -2.2), Vector3(2.4, 3.4, 3.8))
	skin.custom_aabb = AABB(Vector3(-1.2, -0.4, -2.2), Vector3(2.4, 3.4, 3.8))


## Where it is now and how fast it goes. Call it as often as you know something new, it does the rest itself.
func at(pos: Vector3, yaw: float, speed_ := -1.0) -> void:
	if _was == Vector3.INF:
		put(pos, yaw)
	_goal = [pos, yaw, speed_]


func _process(dt: float) -> void:
	if not _goal.is_empty():
		go(dt, _goal[0], _goal[1])
		if _goal[2] >= 0.0:
			speed = lerpf(speed, _goal[2], 1.0 - exp(-dt * 8.0))


func act(what: String) -> void:
	assert(ACTS.has(what))
	if what == doing and ACTS[what] == 0.0:
		return
	doing = what
	did = 0.0
	_struck = false
	if what.begins_with("hit"):
		_flinch_v += Vector2(-7.5 if what == "hit_right" else 7.5, 2.6)


func time_to_hit() -> float:
	return HIT_S - did if doing.begins_with("strike") and did < HIT_S else INF


## Is it so busy with that that your rules shouldn't move it?
func busy() -> bool:
	return doing in ["stand", "smell", "sleep", "wake"] or doing.begins_with("strike")


func _acts(dt: float) -> void:
	did += dt
	var lasts: float = ACTS[doing]
	if lasts > 0.0 and did >= lasts:
		var was := doing
		doing = "none"
		did = 0.0
		ended.emit(was)
	var ease_ := func(from: float, to: float, s: float) -> float: return move_toward(from, to, dt / s)
	var run := smoothstep(2.4, 4.4, speed)
	_run = ease_.call(_run, run, 0.55)
	_up = ease_.call(_up, 1.0 if doing == "stand" and did < 2.85 else 0.26 if doing.begins_with("strike") and did < 0.42 else 0.0, 0.80 if doing == "stand" else 0.62 if doing == "none" else 1.3)
	_low = ease_.call(_low, 1.0 if doing == "sleep" else 0.0, 1.7)
	_smells = ease_.call(_smells, 1.0 if doing == "smell" and did < 3.3 else 0.0, 0.8)
	_fear = ease_.call(_fear, 1.0 if doing == "flee" else 0.0, 0.35)
	var strikes := doing.begins_with("strike")
	_mouth = ease_.call(_mouth, 1.0 if doing in ["growl", "hit_right", "hit_left"] or doing == "stand" and did > 0.7 and did < 2.6 or strikes and did < 0.7 else 0.35 * _run, 0.22)
	_blow = smoothstep(0.0, 0.10, did) * (1.0 - smoothstep(0.86, 1.10, did)) if strikes else 0.0
	if strikes and did >= HIT_S and not _struck:
		_struck = true
		hits.emit(global_transform * _swipe(HIT_S))
	_flinch_v += (-_flinch * 130.0 - _flinch_v * 13.0) * minf(dt, 0.04)
	_flinch += _flinch_v * minf(dt, 0.04)
	# it breathes: slow asleep, short and quick when it smells, with every bound when it runs
	var a := lerpf(lerpf(4.2, 2.4, smoothstep(0.05, 1.1, speed)), 1.0, _run)
	a = lerpf(lerpf(a, 6.0, _low), 0.42, _smells)
	_air = fposmod(_air + dt / a, 1.0)
	var out := _air > 0.45
	if out != _out:
		_out = out
		breathes.emit(out)
	_breathe()


## Where the striking paw is, in its own space.
func _swipe(s: float) -> Vector3:
	var p: Vector3 = BLOW[-1][1]
	for i in range(1, BLOW.size()):
		if s < BLOW[i][0]:
			var a: Vector3 = BLOW[i - 1][1]
			var k: float = (s - BLOW[i - 1][0]) / (BLOW[i][0] - BLOW[i - 1][0])
			p = a.cubic_interpolate(BLOW[i][1], BLOW[maxi(i - 2, 0)][1], BLOW[mini(i + 1, BLOW.size() - 1)][1], k)
			break
	return p * Vector3(1.0 if doing != "strike_left" else -1.0, 1, 1)


## Its breath stands in the cold, as long as somebody is near enough to see it.
func _breathe() -> void:
	if not is_inside_tree():
		return
	if _cloud == null:
		_cloud = KvFur.breath()
		add_child(_cloud)
	_cloud.emitting = _out and _far < 2 and _smells < 0.9
	_cloud.position = _nose
	_cloud.direction = (_turn.get("head", Basis.IDENTITY) as Basis) * Vector3(0, -0.25, -1)


## How wet its legs and belly are, and how much snow lies on its back: 0 to 1 each.
func weather(soaked: float, snowed: float) -> void:
	var m: ShaderMaterial = skin.material_override
	m.set_shader_parameter("soaked", soaked)
	m.set_shader_parameter("snowed", snowed)


## The nearer, the more coats of hair: 0 beside you, 1 from 9 m, 2 from 25 m.
func _dress(far: int) -> void:
	if far == _far:
		return
	_far = far
	var t := clampi(Graphics.tier, 0, 2)
	skin.mesh = KvFur.coat("res://game/kv/world/animals/bear_%s.res" % ("far" if far == 2 else "near"), COATS[far][t])
	shade.visible = far < 2                        # from 25 m on it is one draw
	(skin.material_override as ShaderMaterial).set_shader_parameter("locks", clampf((COATS[far][t] - 2) * 0.035, 0.0, 0.30))


func _how_far() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var d := cam.global_position.distance_to(global_position) * cam.fov / 70.0
	for i in 2:                                       # half a metre of give, so that it never flickers between two
		var line: float = FAR[i] + (-0.5 if _far > i else 0.5)
		if d < line:
			_dress(i)
			return
	_dress(2)


func put(at: Vector3, yaw: float) -> void:
	global_position = at
	rotation = Vector3(0, yaw, 0)
	_was = at
	speed = 0.0
	_high = INF
	for n: String in HOME:
		var p := _floor(global_transform * (HOME[n] as Vector3))
		_feet[n] = {"at": p, "from": p, "to": p, "yaw": yaw, "down": 1.0, "swing": -1.0, "from_yaw": yaw}
	go(0.0, at, yaw)


func _floor(p: Vector3) -> Vector3:
	return Vector3(p.x, ground.call(p.x, p.z) if ground.is_valid() else 0.0, p.z)


## How long one step takes the body, and what share of the time a paw stands.
static func stride(v: float) -> float:
	return lerpf(1.05, 1.95, smoothstep(0.2, 1.8, v)) + 0.27 * maxf(v - 1.8, 0.0)


## On a slope it takes shorter ones.
func _stride() -> float:
	return stride(speed) * (1.0 - clampf(absf(_tilt.x) * 1.1 + absf(_tilt.y) * 0.4, 0.0, 0.45))


static func stands(v: float) -> float:
	return lerpf(lerpf(0.76, 0.62, smoothstep(0.3, 1.8, v)), 0.28, smoothstep(2.0, 7.5, v))


func go(dt: float, at: Vector3, yaw: float) -> void:
	_t += dt
	_acts(dt)
	if dt > 0.0:
		var d := Vector3(at.x - _was.x, 0, at.z - _was.z)
		speed = lerpf(speed, d.length() / dt, 1.0 - exp(-dt * 8.0))
		_yaw_speed = lerpf(_yaw_speed, angle_difference(rotation.y, yaw) / dt, 1.0 - exp(-dt * 6.0))
	_was = at
	rotation.y = yaw
	global_position = Vector3(at.x, 0, at.z)
	var goes := maxf(speed, absf(_yaw_speed) * 0.55)
	var share := stands(speed)
	var all_down := true
	for n: String in _feet:
		if _feet[n].swing >= 0.0:
			all_down = false
	# it stops with all four on the ground, never with one in the air
	if goes > 0.06 or not all_down or _astray():
		round_ = fposmod(round_ + dt * maxf(goes, 0.45) / _stride() * (1.0 + clampf(_short * 9.0, 0.0, 1.4) * (1.0 - _run)), 1.0)
	for n: String in _feet:
		if _lifted(n):
			var p := _floor(global_transform * (HOME[n] as Vector3))
			_feet[n].merge({"at": p, "from": p, "to": p, "yaw": yaw, "down": 0.4, "swing": -1.0, "from_yaw": yaw, "off": true}, true)
			continue
		if _feet[n].get("off", false):               # back on the ground, with all its weight
			_feet[n].off = false
			steps.emit(_feet[n].at, n.begins_with("wrist"))
		_step(n, share, dt)
	_stand(dt)
	_pose()
	_how_far()


## Is this paw in the air for something else than walking?
func _lifted(n: String) -> bool:
	return n.begins_with("wrist") and (_up > 0.45 or _blow > 0.05 and n == ("wristL" if doing == "strike_left" else "wristR"))


func _phase(n: String) -> float:
	return lerpf(PHASE[n], GALLOP[n], _run)


## Has a paw been left behind, so that it has to be put right even when the bear stands?
func _astray() -> bool:
	for n: String in _feet:
		var home := _floor(global_transform * (HOME[n] as Vector3))
		if Vector2(home.x - _feet[n].at.x, home.z - _feet[n].at.z).length() > 0.30:
			return true
	return false


func _step(n: String, share: float, _dt: float) -> void:
	var f: Dictionary = _feet[n]
	var p := fposmod(round_ - _phase(n), 1.0)                 # 0: it comes down here
	var lasts := _stride() / maxf(speed, 0.45)           # s for one round
	if p < share:
		if f.swing >= 0.0:                                   # down
			f.at = f.to
			f.swing = -1.0
			stepped += 1
			steps.emit(f.at, n.begins_with("wrist"))
		f.down = p / share
		return
	if f.swing < 0.0:
		f.from = f.at
		f.from_yaw = f.yaw
	f.swing = (p - share) / (1.0 - share)
	# where the body will be when it lands, and half of a stand further
	var left: float = (1.0 - p) * lasts
	var ahead := left + share * lasts * 0.5
	var fwd := -global_basis.z * speed
	var turned := Basis(Vector3.UP, rotation.y + clampf(_yaw_speed * ahead, -0.7, 0.7))
	f.to = _floor(global_position + fwd * ahead + turned * (HOME[n] as Vector3))
	var k: float = f.swing
	var e := smoothstep(0.0, 1.0, k) * 0.75 + k * 0.25
	var front := n.begins_with("wrist")
	var high := (0.150 if front else 0.105) * lerpf(0.65, 1.0, smoothstep(0.2, 1.2, speed)) + _run * (0.16 if front else 0.12)
	f.at = (f.from as Vector3).lerp(f.to, e)
	var arc := pow(sin(PI * pow(k, 0.80 if front else 0.9)), 1.2)
	var over := maxf(_floor(f.at).y - lerpf(f.from.y, f.to.y, e), 0.0)      # a stone on its way: higher over it
	f.at.y += high * arc + over
	# heavy paws swing in a bow round the leg that stands
	f.at += global_basis.x * signf(HOME[n].x) * 0.045 * sin(PI * k)
	f.yaw = lerp_angle(f.from_yaw, rotation.y, e)


## Height, tilt and sway of the body over its four paws.
func _stand(dt: float) -> void:
	var fr := global_transform * Vector3(0, 0, HOME.wristR.z)
	var hi := global_transform * Vector3(0, 0, HOME.heelR.z)
	var a := _floor(fr).y
	var b := _floor(hi).y
	var r := _floor(global_transform * Vector3(0.3, 0, 0)).y - _floor(global_transform * Vector3(-0.3, 0, 0)).y
	var k := 1.0 if _high == INF else 1.0 - exp(-dt * 5.0)
	if _high == INF:
		_high = (a + b) * 0.5
	_high = lerpf(_high, (a + b) * 0.5, k)
	_tilt = _tilt.lerp(Vector2(atan2(a - b, HOME.heelR.z - HOME.wristR.z), atan2(r, 0.6)), k)
	_sink = lerpf(_sink, clampf(_short * 0.9, 0.0, 0.10), 1.0 - exp(-dt * 9.0))
	global_position.y = _high - _sink
	_short = 0.0


# ---------------------------------------------------------------- the pose, in the bear's own space

func _wave(phase: float, many := 1.0) -> float:
	return cos(TAU * many * (round_ - phase))


func _pose() -> void:
	var r := _rest
	var v := smoothstep(0.05, 1.1, maxf(speed, absf(_yaw_speed) * 0.4))
	var w := v * (1.0 - _run)                                 # what only belongs to its walk
	var share := stands(speed)
	var mid := share * 0.5
	var breath := sin(_air * TAU)
	var up := smoothstep(0.0, 1.0, _up)
	var low := smoothstep(0.0, 1.0, _low)
	var four := 1.0 - up
	# each end rides highest when one of its legs stands straight under it; at a gallop lowest while both of its legs carry
	var up_f := 0.017 * w * _wave(PHASE.wristR + mid, 2.0) - 0.075 * _run * _wave(0.49 + mid)
	var up_h := 0.020 * w * _wave(PHASE.heelR + mid, 2.0) - 0.065 * _run * _wave(0.06 + mid)
	var side_f := 0.036 * w * _wave(PHASE.wristR + mid + 0.03)      # over the leg that stands
	var side_h := 0.038 * w * _wave(PHASE.heelR + mid + 0.03)
	var pitch := _tilt.x * 0.85 * four
	var roll := -_tilt.y * 0.35
	var hip_roll := 0.065 * w * _wave(PHASE.heelR + mid - 0.05)       # the side whose leg swings hangs lower
	var hip_yaw := 0.075 * w * _wave(PHASE.heelR + share)            # and its hip goes forward with it
	var chest_roll := 0.085 * w * _wave(PHASE.wristR + mid - 0.05)
	var chest_yaw := 0.055 * w * _wave(PHASE.wristR + share)
	var lean := clampf(_yaw_speed * 0.28, -0.32, 0.32) * four
	# at a gallop its back bends and stretches like a bow: bent when the hind paws come down far in front, long when they push
	var bow := _run * _wave(-0.03)
	# the blow: the whole front end winds up, then follows the paw
	var side := -1.0 if doing == "strike_left" else 1.0
	var wind := 0.0
	var lunge := 0.0
	if doing.begins_with("strike"):
		wind = smoothstep(0.0, 0.24, did) * (1.0 - smoothstep(0.26, 0.46, did)) - 0.9 * smoothstep(0.28, 0.48, did) * (1.0 - smoothstep(0.55, 1.05, did))
		lunge = smoothstep(0.22, 0.46, did) * (1.0 - smoothstep(0.60, 1.10, did))
	chest_yaw += -side * 0.34 * wind + _flinch.x * 0.35
	chest_roll += side * 0.20 * wind - _flinch.x * 0.25
	hip_yaw += -side * 0.12 * wind + _flinch.x * 0.10
	var sway := sin(_t * 1.7) * 0.5 + sin(_t * 2.9) * 0.3
	var all := Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
	_turn.root = all
	var tall := BODY_UP * (1.0 - low) * four
	var hips := all * (r.hips as Vector3) + Vector3(side_h, up_h - 0.012 * v + tall.y, -0.13 * bow - 0.10 * lunge)
	hips = hips.lerp(Vector3(0.035 * sway, 0.93 + 0.01 * breath, 0.42), up)                 # over its hind paws
	hips = hips.lerp(Vector3(0.10, 0.50 + 0.006 * breath, 0.52), low)
	var rears := 1.36 * up + 0.03 * sway * up
	_turn.hips = all * Basis(Vector3.UP, hip_yaw - lean * 0.5 + 0.28 * low) * Basis(Vector3.BACK, hip_roll + 0.03 * sway * up - 0.16 * low) * Basis(Vector3.RIGHT, 0.02 * _wave(PHASE.heelR + mid, 2.0) * w + rears * 0.86 + 0.24 * bow)
	_turn.chest = all * Basis(Vector3.UP, chest_yaw + lean * 0.5 + 0.10 * sway * up - 0.30 * low) * Basis(Vector3.BACK, chest_roll) * Basis(Vector3.RIGHT, -0.025 * _wave(PHASE.wristR + mid, 2.0) * w + rears * 1.02 - 0.17 * bow - 0.10 * _smells + 0.05 * low)
	_turn.loin = _mix(_turn.hips, _turn.chest, 0.33)
	_turn.back = _mix(_turn.hips, _turn.chest, 0.67)
	_place("root", Vector3.ZERO, all)
	_place("hips", hips, _turn.hips)
	var at := {"hips": hips}
	at.loin = at.hips + _turn.hips * (r.loin - r.hips)
	at.back = at.loin + _turn.loin * (r.back - r.loin)
	at.chest = at.back + _turn.back * (r.chest - r.back)
	# the front end has its own sway: the spine gives way to it
	var want := all * (r.chest as Vector3) + Vector3(side_f + 0.05 * _flinch.x, up_f - 0.010 * v + tall.x - 0.15 * _smells + 0.04 * _flinch.y, 0.07 * bow - 0.20 * lunge - 0.06 * _smells)
	want = want.lerp(Vector3(-0.02, 0.50 + 0.008 * breath, r.chest.z + 0.06), low)
	var push: Vector3 = (want - at.chest) * 0.8 * four
	at.chest += push
	at.back += push * 0.6
	at.loin += push * 0.25
	_place("loin", at.loin, _turn.loin)
	_place("back", at.back, _turn.back, 1.0 + (0.012 + 0.012 * low) * breath)
	_place("chest", at.chest, _turn.chest, 1.0 + (0.010 + 0.010 * low + 0.008 * _run) * breath)
	_swing_belly(at.loin, breath)
	_neck(at, w, share, bow, up, low)
	_place("tail", at.hips + _turn.hips * (r.tail - r.hips), _turn.hips * Basis(Vector3.RIGHT, 0.75 - 0.5 * _run - 0.5 * _fear) * Basis(Vector3.UP, 0.12 * v * _wave(0.2)))
	for s: String in LEGS:
		_front(s, at.chest, v, up, low)
		_hind(s, at.hips, v, low)


## Its long neck carries the head low, nods against the steps and swings a little from side to side.
func _neck(at: Dictionary, v: float, share: float, bow: float, up: float, low: float) -> void:
	var r := _rest
	var nod := 0.045 * v * _wave(PHASE.wristR + share * 0.5 + 0.10, 2.0) + 0.10 * bow
	var swing := 0.085 * v * _wave(PHASE.wristR + share * 0.5 + 0.16)
	var idle := (1.0 - v) * (1.0 - low)
	var to := Vector2(sin(_t * 0.37) * 0.05 * idle, sin(_t * 0.23) * 0.04 * idle)
	if look_at_ != Vector3.INF and low < 0.5:
		var d := global_transform.affine_inverse() * look_at_ - Vector3(0, lerpf(1.05, 2.3, up), lerpf(-1.1, -0.3, up))
		to = Vector2(clampf(atan2(-d.x, -d.z), -1.1, 1.1), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.6))
	to.y -= 0.16 * _run + 0.12 * _fear
	_gaze = _gaze.lerp(to, 0.06)
	var look := _gaze + Vector2(_flinch.x * 1.3, _flinch.y * 0.7)
	var level := Basis(Vector3.RIGHT, -_tilt.x * 0.4)
	# upright it lifts its nose into the wind, and draws it in in little jerks
	var smells := up * (0.10 + 0.10 * sin(_t * 1.1) + 0.03 * sin(_t * 15.0))
	var b := _mix(_turn.chest, Basis.IDENTITY * level, 0.45)
	_turn.neck = b * Basis(Vector3.UP, look.x * 0.35 + swing * 0.6) * Basis(Vector3.RIGHT, nod + look.y * 0.3 - 0.05)
	_turn.nape = b * Basis(Vector3.UP, look.x * 0.7 + swing) * Basis(Vector3.RIGHT, nod * 0.4 + look.y * 0.6 - 0.02)
	_turn.head = Basis(Vector3.UP, look.x + swing * 0.4) * Basis(Vector3.RIGHT, -nod * 0.7 + look.y - 0.02 + _tilt.x * 0.3 + smells) * Basis(Vector3.BACK, swing * 0.25 + _flinch.x * 0.5)
	at.neck = at.chest + _turn.chest * (r.neck - r.chest)
	# nose to a place on the ground: at the face of who lies there, or on its own paws, asleep
	var k := maxf(smoothstep(0.0, 1.0, _smells), low)
	if k > 0.0:
		var goal := Vector3(0.05, 0.13, at.neck.z - 0.72) if low > _smells else _smell_at(at.neck)
		var a: float = (r.head - r.neck).length()
		var tip: Vector3 = Vector3(0, 0.968, -1.712) - r.head
		var bent := _joint(at.neck, goal, a, tip.length(), Vector3(0.9 * low, 1.0 - 0.75 * low, -0.2))
		var lies := 0.55 * low                                      # on its cheek
		var one := _aim(r.head - r.neck, bent - at.neck)
		_turn.neck = _mix(_turn.neck, _mix(_turn.chest, one, 0.8), k)
		_turn.nape = _mix(_turn.nape, one, k)
		_turn.head = _mix(_turn.head, _aim(tip, goal - bent) * Basis(Vector3.BACK, lies), k)
	at.nape = at.neck + _turn.neck * (r.nape - r.neck)
	at.head = at.nape + _turn.nape * (r.head - r.nape)
	_place("neck", at.neck, _turn.neck)
	_place("nape", at.nape, _turn.nape)
	_place("head", at.head, _turn.head)
	_nose = at.head + _turn.head * (Vector3(0, 0.95, -1.74) - r.head)
	var blink := smoothstep(0.985, 0.995, sin(_t * 1.31) * sin(_t * 0.47 + 1.0) + 0.02)
	(skin.material_override as ShaderMaterial).set_shader_parameter("shut", maxf(maxf(low, blink), 0.6 * _mouth * float(doing.begins_with("hit"))))
	_place("jaw", at.head + _turn.head * (r.jaw - r.head), _turn.head * Basis(Vector3.RIGHT, 0.03 - 0.02 * maxf(sin(_t * 1.3), 0.0) - _mouth * (0.42 + 0.05 * sin(_t * 23.0))))
	var back := maxf(_fear, maxf(0.7 * _run, _mouth))               # its ears lie back
	for s: String in LEGS:
		var own := 1.0 if s == "R" else -1.0
		var flick := pow(maxf(sin(_t * 0.9 + (1.0 if s == "R" else 2.2)), 0.0), 40.0) * 0.4
		_place("ear" + s, at.head + _turn.head * (r["ear" + s] - r.head), _turn.head * Basis(Vector3.RIGHT, 0.75 * back) * Basis(Vector3.BACK, flick * own - 0.25 * back * own))


## A hand's width before the face it smells, and a little here and there.
func _smell_at(neck: Vector3) -> Vector3:
	var p := Vector3(0, 0.22, neck.z - 0.70)
	if look_at_ != Vector3.INF:
		p = global_transform.affine_inverse() * look_at_ + Vector3(0, 0.05, 0.10)
	p += Vector3(0.07 * sin(did * 1.9), 0.02 + 0.03 * sin(did * 1.3) + 0.008 * sin(did * 15.0), 0.05 * cos(did * 1.6))
	return Vector3(clampf(p.x, -0.45, 0.45), maxf(p.y, 0.10), clampf(p.z, neck.z - 1.0, neck.z - 0.45))


## 80 kg of fat: it comes after the body, and goes on when the body stops.
func _swing_belly(loin: Vector3, breath: float) -> void:
	var dt := minf(get_process_delta_time() if is_inside_tree() else 0.033, 0.05)
	var drive := Vector2(loin.x, loin.y - _rest.loin.y)
	_belly_v += ((drive - _belly) * 95.0 - _belly_v * 7.0) * dt
	_belly += _belly_v * dt
	var off := (_belly - drive).clampf(-0.05, 0.05)
	_place("belly", loin + _turn.loin * (_rest.belly - _rest.loin) + Vector3(off.x * 1.3, off.y * 1.6 - 0.004 * breath + 0.06 * _low, 0), _turn.loin * Basis(Vector3.BACK, -off.x * 1.4))


## The way from its paw up: the paw stands or swings, the wrist follows, elbow and shoulder bend, the blade slides on the ribs.
func _front(s: String, chest: Vector3, v: float, up: float, low: float) -> void:
	var r := _rest
	var f: Dictionary = _feet["wrist" + s]
	var own := 1.0 if s == "R" else -1.0
	var to := global_transform.affine_inverse()
	var ball: Vector3 = to * (f.at as Vector3) + Vector3(0, r["claws" + s].y, 0)
	var in_ := Basis(Vector3.UP, f.yaw - rotation.y + 0.16 * own)      # its toes point inward
	var bend := 0.0
	if f.swing < 0.0:
		bend = -0.62 * smoothstep(0.70, 1.0, f.down) * v                    # the heel of the paw lifts first
	else:
		var k: float = f.swing
		bend = lerpf(-0.62 * v, -1.25 * v, smoothstep(0.0, 0.35, k)) if k < 0.35 else lerpf(-1.25 * v, 0.16 * v, smoothstep(0.35, 0.88, k))      # then it hangs, and turns up to land
	if f.swing < 0.0 and f.down < 0.10:
		bend = 0.16 * v * (1.0 - f.down / 0.10)
	var turn := in_ * Basis(Vector3.RIGHT, bend)
	# paws that hang before its chest when it stands up
	if up > 0.0:
		var k := smoothstep(0.20, 0.75, _up)
		ball = ball.lerp(chest + Vector3(0.20 * own, -0.52 + 0.03 * sin(_t * 1.7 + own), -0.50), k)
		turn = _mix(turn, Basis(Vector3.UP, 0.25 * own) * Basis(Vector3.RIGHT, -0.75), k)
	# paws that lie before it, asleep
	ball = ball.lerp(Vector3(0.17 * own + 0.04, 0.06, -1.02 - 0.10 * own), low)
	# the blow
	if _blow > 0.0 and s == ("L" if doing == "strike_left" else "R"):
		var before := _swipe(did - 0.03)
		var here := _swipe(did)
		var way := (here - before).normalized()
		ball = ball.lerp(here, _blow)
		var open_ := smoothstep(0.10, 0.30, did) * (1.0 - smoothstep(0.62, 0.85, did))      # claws first, the palm turned in
		turn = _mix(turn, Basis(Vector3.UP, 0.75 * own * open_) * Basis(Vector3.BACK, 0.9 * own * open_) * Basis(Vector3.RIGHT, 0.55 * open_ - 0.9 * smoothstep(0.42, 0.55, did) * open_ - 0.2 * absf(way.y)), _blow)
	var wrist: Vector3 = ball + turn * (r["wrist" + s] - r["claws" + s])
	# the blade: with the leg, forward and back, and up when the leg carries
	var top: Vector3 = chest + _turn.chest * (r["blade" + s] - r.chest)
	var reach := clampf((r["wrist" + s].z - wrist.z) * 0.62, -0.38, 0.38)
	reach = lerpf(reach, 0.16, up) * (1.0 - low)
	var loaded := sin(PI * clampf(f.down, 0.0, 1.0)) if f.swing < 0.0 else -0.35 * sin(PI * f.swing)
	top += Vector3(0, 0.040 * loaded * v, -reach * 0.10) * (1.0 - up)
	_turn["blade" + s] = _turn.chest * Basis(Vector3.RIGHT, reach)
	var shoulder: Vector3 = top + _turn["blade" + s] * (r["arm" + s] - r["blade" + s])
	var give := _pull(shoulder, wrist, (r["fore" + s] - r["arm" + s]).length() + (r["wrist" + s] - r["fore" + s]).length(), 0.13 + 0.06 * _run, up < 0.1 and _blow < 0.05)
	shoulder += give
	top += give
	var pole := Vector3(0.10 * own, -0.1, 1.0)
	if up > 0.0 or low > 0.0:
		pole = pole.lerp(Vector3(0.45 * own, -1.0, 0.35), maxf(up, 0.0)).lerp(Vector3(0.35 * own, -0.1, 1.0), low)
	var elbow := _joint(shoulder, wrist, (r["fore" + s] - r["arm" + s]).length(), (r["wrist" + s] - r["fore" + s]).length(), pole)
	_place("blade" + s, top, _turn["blade" + s])
	_place("arm" + s, shoulder, _aim(r["fore" + s] - r["arm" + s], elbow - shoulder))
	_place("fore" + s, elbow, _aim(r["wrist" + s] - r["fore" + s], wrist - elbow))
	_place("wrist" + s, wrist, turn)
	_place("claws" + s, wrist + turn * (r["claws" + s] - r["wrist" + s]), turn * Basis(Vector3.RIGHT, maxf(-bend, 0.0) * (0.85 if f.swing < 0.0 else 0.2) * (1.0 - up) * (1.0 - _blow)))


func _hind(s: String, hips: Vector3, v: float, low: float) -> void:
	var r := _rest
	var f: Dictionary = _feet["heel" + s]
	var own := 1.0 if s == "R" else -1.0
	var to := global_transform.affine_inverse()
	var ball: Vector3 = to * (f.at as Vector3) + Vector3(0, r["toes" + s].y, 0)
	var turn := Basis(Vector3.UP, f.yaw - rotation.y - 0.10 * own)
	var bend := 0.0
	if f.swing < 0.0:
		bend = -0.75 * pow(smoothstep(0.55, 1.0, f.down), 1.4) * v          # like a man's foot: the heel first, the toes last
	else:
		var k: float = f.swing
		bend = lerpf(-0.75 * v, -0.55 * v, k / 0.4) if k < 0.4 else lerpf(-0.55 * v, 0.14 * v, smoothstep(0.4, 0.95, k))
	if f.swing < 0.0 and f.down < 0.12:
		bend = 0.14 * v * (1.0 - f.down / 0.12)
	ball = ball.lerp(Vector3(hips.x + 0.36 * own, 0.05, 0.16), low)      # folded beside its belly
	var hip: Vector3 = hips + _turn.hips * (r["thigh" + s] - r.hips)
	var long: float = (r["shin" + s] - r["thigh" + s]).length() + (r["heel" + s] - r["shin" + s]).length()
	var foot: Vector3 = r["heel" + s] - r["toes" + s]
	var flat := turn
	turn = flat * Basis(Vector3.RIGHT, bend)
	var heel: Vector3 = ball + turn * foot
	for i in 6:
		if hip.distance_to(heel) < long * 0.985 or bend < -1.2:
			break
		bend -= 0.12
		turn = flat * Basis(Vector3.RIGHT, bend)
		heel = ball + turn * foot
	hip += _pull(hip, heel, long, 0.07 + 0.06 * _run, true)
	var knee := _joint(hip, heel, (r["shin" + s] - r["thigh" + s]).length(), (r["heel" + s] - r["shin" + s]).length(), Vector3((0.28 + 0.75 * low) * own, 0.1 + 0.5 * low, -1.0))
	_place("thigh" + s, hip, _aim(r["shin" + s] - r["thigh" + s], knee - hip))
	_place("shin" + s, knee, _aim(r["heel" + s] - r["shin" + s], heel - knee))
	_place("heel" + s, heel, turn)
	_place("toes" + s, heel + turn * (r["toes" + s] - r["heel" + s]), turn * Basis(Vector3.RIGHT, maxf(-bend, 0.0) * (0.9 if f.swing < 0.0 else 0.3)))


## A shoulder and a hip give way a little towards a paw that is far off. What is still missing goes to `_short`.
func _pull(a: Vector3, b: Vector3, long: float, most: float, counts := true) -> Vector3:
	var over := a.distance_to(b) - long * 0.985
	if counts:
		_short = maxf(_short, over - most * 0.5)
	return (b - a).normalized() * clampf(over, 0.0, most)


## Where the joint between two bones is, when it bends towards `pole`. Too far away: the leg is straight, and a little longer.
static func _joint(a: Vector3, b: Vector3, la: float, lb: float, pole: Vector3) -> Vector3:
	var d := b - a
	var far := clampf(d.length(), absf(la - lb) + 0.01, (la + lb) * 0.997)
	var along := d.normalized()
	var x := (la * la - lb * lb + far * far) / (2.0 * far)
	var h := sqrt(maxf(la * la - x * x, 0.0))
	return a + along * x + (pole - along * pole.dot(along)).normalized() * h


## The rotation that brings a bone from how it lies at rest to where it has to point, without a twist.
static func _aim(rest_way: Vector3, way: Vector3) -> Basis:
	return Basis(Quaternion(rest_way.normalized(), way.normalized()))


static func _mix(a: Basis, b: Basis, k: float) -> Basis:
	return Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), k))


func _place(n: String, at: Vector3, turn: Basis, big := 1.0) -> void:
	_turn[n] = turn
	skeleton.set_bone_global_pose(_id[n], Transform3D(turn.scaled(Vector3.ONE * big) if big != 1.0 else turn, at))
