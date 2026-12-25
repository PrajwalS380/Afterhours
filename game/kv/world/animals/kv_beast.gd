class_name KvBeast
extends Node3D
## Wolves and the snow leopard of Himavat (K-46): long-legged animals that stand on their toes. Like KvBear they walk on their own
## feet: a paw that stands stays where it is, nothing is played back.
##   var w := KvBeast.make("wolf", 3); add_child(w); w.ground = func(x, z): return height; w.put(at, yaw)      3: which wolf of the pack
##   w.at(pos, yaw, speed)                   where the night's rules say it is; or each moment by yourself: w.go(dt, pos, yaw)
##   w.act("howl")                           ACTS says what it can; w.time_to_hit() s until its teeth or claws arrive, INF: they don't
##   w.look_at_ = eye                        what it watches. w.stalks = 1.0: low to the ground, head level, as they come closer
##   w.act("leap"); KvBeast.flight(from, to, w.did)      where it is while it leaps: you move it, it does the rest
## Below 1.3 m/s it walks, then trots, from 5 m/s it gallops. Its front is -z. It only looks: what it wants is the Lead's.

const DIR := "res://game/kv/world/animals/"
## What it can do → how long it lasts, s. 0: until something else comes
const ACTS := {"howl": 4.2, "snarl": 1.8, "bite": 0.8, "leap": 1.45, "sit": 0.0, "lie": 0.0, "smell": 3.0, "hit_right": 0.6, "hit_left": 0.6, "flee": 0.0, "none": 0.0}
const BITES_S := 0.30                    ## teeth shut this long after act("bite")
const CROUCH_S := 0.35                   ## before a leap it gathers itself: that's the warning. Then it flies
const FLIES_S := 0.70
## When in its round each paw comes down. Walk: hind, then the front one on the same side. Trot: two and two crosswise. Gallop.
const WALK := {"heelR": 0.0, "wristR": 0.22, "heelL": 0.5, "wristL": 0.72}
const TROT := {"heelR": 0.0, "wristR": 0.50, "heelL": 0.5, "wristL": 1.00}
const GALLOP := {"heelR": 0.0, "wristR": 0.44, "heelL": 0.12, "wristL": 0.58}
const LEGS := ["R", "L"]
const COATS := [[4, 8, 12], [3, 5, 8], [2, 3, 4]]
const FAR := [6.0, 18.0]

const KINDS := {
	"wolf": {"apart": 0.045, "top": 14.0, "bend": 1.0, "tail": -0.10, "sway": 0.10, "nod": 1.0, "lies": 0.17, "sits": 0.24},
	"leopard": {"apart": 0.060, "top": 15.0, "bend": 1.5, "tail": 0.0, "sway": 0.22, "nod": 0.5, "lies": 0.15, "sits": 0.19},
}

static var _files := {}

var kind := "wolf"
var ground := Callable()                 ## (x, z) → height
var skeleton := Skeleton3D.new()
var skin := MeshInstance3D.new()
var shade := MeshInstance3D.new()
var speed := 0.0
var round_ := 0.0
var look_at_ := Vector3.INF
var stalks := 0.0                        ## 0 … 1
var stepped := 0
var doing := "none"
var did := 0.0

signal steps(at: Vector3, front: bool)
signal hits(at: Vector3)                 ## teeth shut, or it lands on somebody
signal ended(what: String)

var _k: Dictionary
var _rest := {}
var _id := {}
var _tails := 0
var _feet := {}
var _home := {}
var _turn := {}
var _was := Vector3.INF
var _goal := []
var _yaw_speed := 0.0
var _tilt := Vector2.ZERO
var _high := INF
var _t := 0.0
var _gaze := Vector2.ZERO
var _short := 0.0
var _sink := 0.0
var _far := -1
var _trot := 0.0
var _run := 0.0
var _low := 0.0                          ## stalks
var _sit := 0.0
var _lie := 0.0
var _howl := 0.0
var _smells := 0.0
var _fear := 0.0
var _angry := 0.0
var _mouth := 0.0
var _fly := 0.0
var _struck := false
var _flinch := Vector2.ZERO
var _flinch_v := Vector2.ZERO
var _tail_yaw := PackedFloat32Array()
var _air := 0.0
var _out := false
var _cloud: CPUParticles3D
var _nose := Vector3.ZERO


static func make(kind_: String, which := 0) -> KvBeast:
	var b := KvBeast.new()
	b._grow(kind_, which)
	return b


static func file(kind_: String) -> Dictionary:
	if not _files.has(kind_):
		_files[kind_] = JSON.parse_string(FileAccess.get_file_as_string(DIR + kind_ + "_bones.json"))
	return _files[kind_]


func _grow(kind_: String, which: int) -> void:
	kind = kind_
	_k = KINDS[kind]
	var s := Skin.new()
	var all: Array = file(kind).bones
	for i in all.size():
		var b: Dictionary = all[i]
		_rest[b.name] = Vector3(b.at[0], b.at[1], b.at[2])
		_id[b.name] = skeleton.add_bone(b.name)
		if b.parent != "":
			skeleton.set_bone_parent(i, _id[b.parent])
		var local: Vector3 = _rest[b.name] - (_rest[b.parent] if b.parent != "" else Vector3.ZERO)
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, local))
		skeleton.set_bone_pose_position(i, local)
		s.add_bind(i, Transform3D(Basis.IDENTITY, -_rest[b.name]))
		_tails += int((b.name as String).begins_with("tail"))
	_tail_yaw.resize(_tails)
	var e: Array = file(kind).tail_end
	_rest["tail%d" % (_tails + 1)] = Vector3(e[0], e[1], e[2])
	for side: String in LEGS:
		var own := 1.0 if side == "R" else -1.0
		_home["heel" + side] = Vector3(_k.apart * own, 0, _rest["toes" + side].z)
		_home["wrist" + side] = Vector3(_k.apart * own, 0, _rest["claws" + side].z)
	add_child(skeleton)
	skin.material_override = KvFur.material(kind, which)
	_dress(0)
	skin.skin = s
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.mesh = load(DIR + kind + "_far.res")
	shade.skin = s
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var thin := StandardMaterial3D.new()
	thin.grow = true
	thin.grow_amount = -0.010
	shade.material_override = thin
	for m: MeshInstance3D in [skin, shade]:
		skeleton.add_child(m)
		m.skeleton = NodePath("..")
		m.custom_aabb = AABB(Vector3(-0.9, -0.6, -1.6), Vector3(1.8, 2.2, 3.6))
	_t = which * 7.3                                   # no two of a pack nod and blink together
	round_ = fposmod(which * 0.37, 1.0)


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
		_flinch_v += Vector2(-9.0 if what == "hit_right" else 9.0, 3.0)


func time_to_hit() -> float:
	var s := BITES_S if doing == "bite" else CROUCH_S + FLIES_S if doing == "leap" else 0.0
	return s - did if did < s else INF


## Where a leap is `did` seconds after act("leap"): it gathers itself, flies in a bow, lands.
static func flight(from: Vector3, to: Vector3, did_: float) -> Vector3:
	var k := clampf((did_ - CROUCH_S) / FLIES_S, 0.0, 1.0)
	var p := from.lerp(to, k)
	var high := 0.35 + 0.10 * Vector2(to.x - from.x, to.z - from.z).length()
	# over the edge first, then down: more so the deeper it goes
	var deep := maxf(from.y - to.y, 0.0)
	p.y = lerpf(from.y, to.y, k if deep < 0.5 else k * k) + high * 4.0 * k * (1.0 - k)
	return p


func put(at_: Vector3, yaw: float) -> void:
	position = at_
	if is_inside_tree():
		global_position = at_
	rotation = Vector3(0, yaw, 0)
	_was = at_
	speed = 0.0
	_high = INF
	for n: String in _home:
		var p := _floor(_there() * (_home[n] as Vector3))
		_feet[n] = {"at": p, "from": p, "to": p, "yaw": yaw, "down": 1.0, "swing": -1.0, "from_yaw": yaw, "off": false, "own": -1.0}
	go(0.0, at_, yaw)


func _there() -> Transform3D:
	return global_transform if is_inside_tree() else transform


func _floor(p: Vector3) -> Vector3:
	return Vector3(p.x, ground.call(p.x, p.z) if ground.is_valid() else 0.0, p.z)


## m the body goes in one round of steps, and what share of it a paw stands.
static func stride(v: float) -> float:
	return lerpf(0.52, 0.98, smoothstep(0.15, 1.3, v)) + 0.27 * maxf(v - 1.3, 0.0)


## Slowly it has moments on all four, or it could never stop.
static func stands(v: float) -> float:
	return lerpf(lerpf(0.80, 0.62, smoothstep(0.3, 1.2, v)), lerpf(0.40, 0.19, smoothstep(4.0, 9.0, v)), smoothstep(1.2, 2.0, v))


func _stride() -> float:
	return stride(speed) * (1.0 - clampf(absf(_tilt.x) * 1.0 + absf(_tilt.y) * 0.4, 0.0, 0.45)) * (1.0 - 0.18 * _low)


func _acts(dt: float) -> void:
	did += dt
	var lasts: float = ACTS[doing]
	if lasts > 0.0 and did >= lasts:
		var was := doing
		doing = "none"
		did = 0.0
		ended.emit(was)
	var e := func(from: float, to: float, s: float) -> float: return move_toward(from, to, dt / s)
	_trot = e.call(_trot, smoothstep(1.2, 1.7, speed), 0.35)
	_run = e.call(_run, smoothstep(4.3, 5.6, speed), 0.40)
	_low = e.call(_low, maxf(stalks, 1.0 if doing == "leap" and did < CROUCH_S else 0.0), 0.30 if doing == "leap" else 0.9)
	_sit = e.call(_sit, 1.0 if doing == "sit" else 0.0, 0.9)
	_lie = e.call(_lie, 1.0 if doing == "lie" else 0.0, 1.2)
	_howl = e.call(_howl, 1.0 if doing == "howl" and did < 3.5 else 0.0, 0.8)
	_smells = e.call(_smells, 1.0 if doing == "smell" and did < 2.5 else 0.0, 0.5)
	_fear = e.call(_fear, 1.0 if doing == "flee" else 0.0, 0.3)
	_angry = e.call(_angry, 1.0 if doing in ["snarl", "bite", "hit_right", "hit_left"] or doing == "leap" and did > 0.2 else 0.0, 0.25)
	_fly = e.call(_fly, 1.0 if flies() else 0.0, 0.16)
	var wide := 0.30 * _run
	if doing == "howl":
		wide = 0.42 * smoothstep(0.55, 0.9, did) * (1.0 - smoothstep(3.0, 3.5, did))
	elif doing == "snarl" or doing.begins_with("hit"):
		wide = 0.38 + 0.06 * sin(_t * 31.0)
	elif doing == "bite":
		wide = 1.15 * smoothstep(0.04, 0.20, did) * (1.0 - smoothstep(BITES_S - 0.05, BITES_S, did))
	elif doing == "leap":
		wide = 0.8 * smoothstep(CROUCH_S, CROUCH_S + 0.4, did) * (1.0 - smoothstep(1.05, 1.2, did))
	_mouth = e.call(_mouth, wide, 0.10 if doing in ["bite", "leap"] else 0.35)
	if time_to_hit() == INF and doing in ["bite", "leap"] and not _struck:
		_struck = true
		hits.emit(_there() * _nose)
	_flinch_v += (-_flinch * 150.0 - _flinch_v * 13.0) * minf(dt, 0.04)
	_flinch += _flinch_v * minf(dt, 0.04)
	_air = fposmod(_air + dt / lerpf(lerpf(3.0, 1.3, smoothstep(0.1, 2.5, speed)), 0.42, _run), 1.0)
	_out = _air > 0.45
	if is_inside_tree():
		if _cloud == null:
			_cloud = KvFur.breath()
			_cloud.scale_amount_min = 0.3
			_cloud.scale_amount_max = 0.55
			add_child(_cloud)
		_cloud.emitting = (_out or _howl > 0.8) and _far < 2
		_cloud.position = _nose
		_cloud.direction = (_turn.get("head", Basis.IDENTITY) as Basis) * Vector3(0, -0.15, -1)


func flies() -> bool:
	return doing == "leap" and did >= CROUCH_S and did < CROUCH_S + FLIES_S


func go(dt: float, at_: Vector3, yaw: float) -> void:
	_t += dt
	_acts(dt)
	if dt > 0.0:
		var d := Vector3(at_.x - _was.x, 0, at_.z - _was.z)
		speed = lerpf(speed, d.length() / dt if not flies() else 0.0, 1.0 - exp(-dt * 9.0))
		_yaw_speed = lerpf(_yaw_speed, angle_difference(rotation.y, yaw) / dt, 1.0 - exp(-dt * 7.0))
	_was = at_
	rotation.y = yaw
	position = Vector3(at_.x, position.y, at_.z)
	var goes := maxf(speed, absf(_yaw_speed) * 0.35)
	var share := stands(speed)
	var down := true
	for n: String in _feet:
		down = down and _feet[n].swing < 0.0
	var still := _sit + _lie > 0.1
	if not still and (goes > 0.05 or not down or _astray()):
		round_ = fposmod(round_ + dt * maxf(goes, 0.40) / _stride() * (1.0 + clampf(_short * 12.0, 0.0, 1.4) * (1.0 - _run)), 1.0)
	for n: String in _feet:
		var f: Dictionary = _feet[n]
		if _fly > 0.0 or still and n.begins_with("heel"):
			var p := _floor(_there() * (_home[n] as Vector3))
			f.merge({"at": p, "from": p, "to": p, "yaw": yaw, "down": 0.4, "swing": -1.0, "from_yaw": yaw, "off": true, "own": -1.0}, true)
			continue
		if f.off:
			f.off = false
			steps.emit(f.at, n.begins_with("wrist"))
		_step(n, share, dt)
	_stand(dt, at_.y)
	_pose(dt)
	_how_far()


func _phase(n: String) -> float:
	return lerpf(lerpf(WALK[n], TROT[n], _trot), GALLOP[n], _run)


func _astray() -> bool:
	for n: String in _feet:
		var home := _there() * (_home[n] as Vector3)
		if Vector2(home.x - _feet[n].at.x, home.z - _feet[n].at.z).length() > 0.16:
			return true
	return false


func _step(n: String, share: float, dt: float) -> void:
	var f: Dictionary = _feet[n]
	var p := fposmod(round_ - _phase(n), 1.0)
	var lasts := _stride() / maxf(speed, 0.40)
	var left_behind: float = (_there().affine_inverse() * (f.at as Vector3)).z - (_home[n] as Vector3).z
	if p < share and (f.own >= 0.0 or f.swing < 0.0 and absf(left_behind) > _stride() * share * 0.5 + 0.07):
		# it goes faster or slower than this paw thought: a quick step in between
		f.own = maxf(f.own, 0.0) + dt / 0.13
		p = share + (1.0 - share) * minf(f.own, 0.999)
		if f.own >= 1.0:
			f.own = -1.0
			p = fposmod(round_ - _phase(n), 1.0)
		lasts = 0.13 / (1.0 - share) if f.own >= 0.0 else lasts
	else:
		f.own = -1.0
	if p < share:
		if f.swing >= 0.0:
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
	var left: float = (1.0 - p) * lasts
	var ahead := left + share * lasts * 0.5
	var b := _there().basis.orthonormalized()
	var turned := Basis(Vector3.UP, rotation.y + clampf(_yaw_speed * ahead, -0.8, 0.8))
	f.to = _floor(_there().origin - b.z * speed * ahead + turned * (_home[n] as Vector3))
	var k: float = f.swing
	var e := smoothstep(0.0, 1.0, k) * 0.75 + k * 0.25
	var front := n.begins_with("wrist")
	var high := (0.085 if front else 0.070) * lerpf(0.6, 1.0, smoothstep(0.2, 1.2, speed)) + 0.035 * _trot + _run * (0.13 if front else 0.10)
	f.at = (f.from as Vector3).lerp(f.to, e)
	f.at.y += high * pow(sin(PI * pow(k, 0.80 if front else 0.9)), 1.2) + maxf(_floor(f.at).y - lerpf(f.from.y, f.to.y, e), 0.0)
	f.yaw = lerp_angle(f.from_yaw, rotation.y, e)


func _stand(dt: float, y: float) -> void:
	var t := _there()
	var a := _floor(t * Vector3(0, 0, _home.wristR.z)).y
	var b := _floor(t * Vector3(0, 0, _home.heelR.z)).y
	var r := _floor(t * Vector3(0.15, 0, 0)).y - _floor(t * Vector3(-0.15, 0, 0)).y
	var k := 1.0 if _high == INF else 1.0 - exp(-dt * 8.0)
	var want := (a + b) * 0.5
	if flies():
		want = y
		k = 1.0
	_high = want if _high == INF else lerpf(_high, want, k)
	var tilt := Vector2(atan2(a - b, _home.heelR.z - _home.wristR.z), atan2(r, 0.3)).clampf(-0.75, 0.75)
	_tilt = _tilt.lerp(tilt if not flies() else Vector2.ZERO, k if not flies() else 1.0 - exp(-dt * 8.0))
	_sink = lerpf(_sink, clampf(_short * 1.1, 0.0, 0.10), 1.0 - exp(-dt * 11.0))
	position.y = _high - (_sink if not flies() else 0.0)
	_short = 0.0


func _wave(phase: float, many := 1.0) -> float:
	return cos(TAU * many * (round_ - phase))


func _pose(dt: float) -> void:
	var r := _rest
	var tall: float = r.hips.y
	var v := smoothstep(0.05, 0.9, maxf(speed, absf(_yaw_speed) * 0.3))
	var w := v * (1.0 - _trot)
	var t := _trot * (1.0 - _run)
	var share := stands(speed)
	var mid := share * 0.5
	var breath := sin(_air * TAU)
	var sit := smoothstep(0.0, 1.0, _sit)
	var lie := smoothstep(0.0, 1.0, _lie)
	var low := smoothstep(0.0, 1.0, _low) * (1.0 - sit) * (1.0 - lie)
	var fly := smoothstep(0.0, 1.0, _fly)
	var bend: float = _k.bend
	var wr := _phase("wristR")
	# walking each end rides over the leg that stands; trotting the whole back bounces twice in a round; at a gallop it's a bow
	var up_f := 0.010 * w * _wave(wr + mid, 2.0) - 0.016 * t * _wave(wr + mid, 2.0) - 0.045 * _run * _wave(0.51 + mid)
	var up_h := 0.012 * w * _wave(mid, 2.0) - 0.014 * t * _wave(mid, 2.0) - 0.040 * _run * _wave(0.06 + mid)
	var side_f := 0.012 * w * _wave(wr + mid)
	var side_h := 0.014 * w * _wave(mid)
	var bow := _run * _wave(-0.03) * bend
	var gather := smoothstep(0.0, CROUCH_S, did) * (1.0 - smoothstep(CROUCH_S, CROUCH_S + 0.15, did)) if doing == "leap" else 0.0
	var stretch := fly * (1.0 - smoothstep(CROUCH_S + 0.45, CROUCH_S + FLIES_S, did)) if doing == "leap" else 0.0
	var lands := smoothstep(CROUCH_S + 0.55, CROUCH_S + FLIES_S + 0.06, did) * (1.0 - smoothstep(1.15, 1.45, did)) if doing == "leap" else 0.0
	var snap := smoothstep(0.05, BITES_S, did) * (1.0 - smoothstep(BITES_S + 0.05, 0.75, did)) if doing == "bite" else 0.0
	var pitch := _tilt.x * 0.9 * (1.0 - sit) + 0.30 * stretch - 0.38 * lands
	var roll := -_tilt.y * 0.30 * (1.0 - sit)
	var lean := clampf(_yaw_speed * 0.20, -0.35, 0.35) * (0.4 + 0.6 * v)
	var hip_roll := 0.050 * w * _wave(mid - 0.05)
	var hip_yaw := 0.070 * w * _wave(share) + 0.030 * t * _wave(share)
	var chest_roll := 0.045 * w * _wave(wr + mid - 0.05)
	var chest_yaw := 0.045 * w * _wave(wr + share) + _flinch.x * 0.5
	var all := Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll - lean * 0.35 * smoothstep(1.0, 5.0, speed))
	_turn.root = all
	var down := tall * (0.27 * low + 0.10 * gather + 0.16 * lands + 0.05 * _angry * (1.0 - fly) + 0.05 * _fear)
	var hips := all * (r.hips as Vector3) + Vector3(side_h, up_h - down - 0.006 * v, -0.075 * bow + 0.05 * gather - 0.05 * snap)
	var chest := all * (r.chest as Vector3) + Vector3(side_f + 0.03 * _flinch.x, up_f - down * (1.0 - 0.15 * gather) + 0.03 * _flinch.y - 0.10 * tall * _smells, 0.045 * bow + 0.05 * gather - 0.12 * snap - 0.03 * _angry)
	var seat := Vector3(0, _k.sits, r.hips.z - 0.10)
	hips = hips.lerp(seat, sit).lerp(Vector3(0.03, _k.lies + 0.05, r.hips.z), lie)
	chest = chest.lerp(Vector3(0, tall * 0.985, r.chest.z + 0.085), sit).lerp(Vector3(0, _k.lies + 0.085 + 0.004 * breath, r.chest.z), lie)
	# hips and chest look along the line between them, and the back bends
	var along := (chest - hips).normalized()
	var line := KvBear._aim(r.chest - r.hips, along)
	var turn_h := line * Basis(Vector3.UP, hip_yaw - lean * 0.6) * Basis(Vector3.BACK, hip_roll + roll) * Basis(Vector3.RIGHT, 0.30 * bow + 0.25 * gather + 0.10 * sit)
	var turn_c := line * Basis(Vector3.UP, chest_yaw + lean * 0.6) * Basis(Vector3.BACK, chest_roll + roll) * Basis(Vector3.RIGHT, -0.24 * bow - 0.15 * gather - 0.42 * sit)
	_turn.loin = KvBear._mix(turn_h, turn_c, 0.33)
	_turn.back = KvBear._mix(turn_h, turn_c, 0.67)
	_place("root", Vector3.ZERO, all)
	_place("hips", hips, turn_h)
	var at := {"hips": hips, "chest": chest}
	at.loin = hips + turn_h * (r.loin - r.hips)
	at.back = at.loin + _turn.loin * (r.back - r.loin)
	var miss: Vector3 = chest - (at.back + _turn.back * (r.chest - r.back))
	at.loin += miss * 0.33
	at.back += miss * 0.67
	_place("loin", at.loin, _turn.loin)
	_place("back", at.back, _turn.back, 1.0 + 0.012 * breath * (1.0 + _run))
	_place("chest", chest, turn_c, 1.0 + 0.010 * breath * (1.0 + _run))
	_neck(at, w, t, low, fly, sit, lie, snap, bow, lands)
	_tail(at, dt, low, fly, sit, lie)
	for s: String in LEGS:
		_front(s, chest, v, low, fly, lands, lie, sit)
		_hind(s, hips, v, fly, lands, maxf(sit, lie))


func _neck(at: Dictionary, w: float, t: float, low: float, fly: float, sit: float, lie: float, snap: float, bow: float, lands: float) -> void:
	var r := _rest
	var cat := kind == "leopard"
	var idle := 1.0 - minf(w + t + _run, 1.0)
	var to := Vector2(sin(_t * 0.43) * 0.22 * idle * (1.0 - _howl), sin(_t * 0.27) * 0.05 * idle)
	if look_at_ != Vector3.INF and _howl < 0.3:
		var d: Vector3 = _there().affine_inverse() * look_at_ - at.chest - Vector3(0, 0.2, -0.2)
		to = Vector2(clampf(atan2(-d.x, -d.z), -1.25, 1.25), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.95, 0.6))
	_gaze = _gaze.lerp(to, 0.08)
	var look := _gaze + Vector2(_flinch.x * 1.2, _flinch.y * 0.6)
	var nod: float = (0.050 * w * _wave(_phase("wristR") + stands(speed) * 0.5 + 0.10, 2.0) + 0.012 * t * _wave(0.1, 2.0)) * _k.nod + 0.10 * bow
	# how high it carries its neck: up when it stands and listens, level at a trot, stretched when it runs, low when it stalks or snarls
	var drop := 0.24 * w + 0.50 * t + 0.68 * _run + 0.85 * low + 0.55 * _angry * (1.0 - fly) + 0.55 * _fear + 0.35 * fly + 0.12 * snap - 0.10 * sit - 0.55 * lands
	if cat:
		drop = drop * 0.75 + 0.05
	var b := KvBear._mix(_turn.root, Basis.IDENTITY, 0.6)
	_turn.neck = b * Basis(Vector3.UP, look.x * 0.35) * Basis(Vector3.RIGHT, nod - drop + look.y * 0.25 + 0.62 * _howl)
	_turn.nape = b * Basis(Vector3.UP, look.x * 0.7) * Basis(Vector3.RIGHT, nod * 0.5 - drop * 0.75 + look.y * 0.5 + 0.95 * _howl)
	_turn.head = Basis(Vector3.UP, look.x) * Basis(Vector3.RIGHT, -nod * 0.6 + look.y - 0.06 - 0.10 * _angry + 1.02 * _howl + 0.05 * _howl * sin(_t * 5.0) - 0.12 * _trot) * Basis(Vector3.BACK, _flinch.x * 0.5 + 0.20 * snap)
	at.neck = at.chest + _place_from("chest", "neck")
	var goes_down := _smells
	if goes_down > 0.0:
		var goal: Vector3 = at.neck + Vector3(0.05 * sin(did * 2.1), 0, -0.30)
		goal.y = 0.10 + 0.015 * sin(did * 14.0)
		var nose := _nose_rest() - (r.head as Vector3)
		var joint := KvBear._joint(at.neck, goal, (r.head - r.neck).length(), nose.length(), Vector3(0, 1.0, -0.4))
		var one := KvBear._aim(r.head - r.neck, joint - at.neck)
		_turn.neck = KvBear._mix(_turn.neck, one, goes_down)
		_turn.nape = KvBear._mix(_turn.nape, one, goes_down)
		_turn.head = KvBear._mix(_turn.head, KvBear._aim(nose, goal - joint), goes_down)
	at.nape = at.neck + _turn.neck * (r.nape - r.neck)
	at.head = at.nape + _turn.nape * (r.head - r.nape)
	_place("neck", at.neck, _turn.neck)
	_place("nape", at.nape, _turn.nape)
	_place("head", at.head, _turn.head)
	_nose = at.head + _turn.head * (_nose_rest() - (r.head as Vector3))
	var blink := smoothstep(0.985, 0.995, sin(_t * 1.31) * sin(_t * 0.47 + 1.0) + 0.02)
	var m: ShaderMaterial = skin.material_override
	m.set_shader_parameter("shut", maxf(blink, maxf(0.85 * _howl, 0.24 + 0.14 * _angry)))
	m.set_shader_parameter("bristle", _angry)
	_place("jaw", at.head + _turn.head * (r.jaw - r.head), _turn.head * Basis(Vector3.RIGHT, 0.045 - _mouth))
	var back := clampf(_fear + 0.9 * _angry + 0.6 * _howl + 0.55 * _run + 0.35 * low, 0.0, 1.0)
	for s: String in LEGS:
		var own := 1.0 if s == "R" else -1.0
		var flick := pow(maxf(sin(_t * 0.8 + (1.0 if s == "R" else 2.4)), 0.0), 40.0) * 0.5
		var listens := 0.35 * sin(_t * 0.31 + own) * idle                       # each ear for itself
		_place("ear" + s, at.head + _turn.head * (r["ear" + s] - r.head), _turn.head * Basis(Vector3.UP, (listens + flick) * own * (1.0 - back)) * Basis(Vector3.RIGHT, 0.95 * back) * Basis(Vector3.BACK, -0.45 * back * own))


func _nose_rest() -> Vector3:
	var n: Array = file(kind).nose
	return Vector3(n[0], n[1], n[2])


func _place_from(a: String, b: String) -> Vector3:
	return _turn[a] * ((_rest[b] as Vector3) - (_rest[a] as Vector3))


## A wolf's tail says how it feels. The leopard's is its balance: it goes the other way when the body turns, and its end is never still.
func _tail(at: Dictionary, dt: float, low: float, fly: float, sit: float, lie: float) -> void:
	var cat := kind == "leopard"
	var p: Vector3 = at.hips + _place_from("hips", "tail1")
	var pull := -_yaw_speed * (0.22 if cat else 0.10)
	var b := KvBear._mix(_turn.hips, _turn.root, 0.5)
	var floor_ := 0.045
	var lift: float = 0.10 * _trot + (0.42 if cat else 0.62) * _run + 0.55 * fly + 0.35 * _angry * (1.0 - fly) - (0.0 if cat else 0.75) * _fear + _k.tail
	for i in _tails:
		var n := "tail%d" % (i + 1)
		var end := float(i + 1) / _tails
		var goal: float = pull + _k.sway * (0.4 + end) * sin(_t * (1.4 + 2.2 * _angry) - i * 0.75) * (1.0 + 0.8 * _angry) + 0.05 * _wave(0.1) * (1.0 - _run)
		if lie + sit > 0.0:
			goal += (0.42 if cat else 0.30) * maxf(lie, sit)                         # it lays it round its paws
		_tail_yaw[i] = lerpf(_tail_yaw[i], goal, 1.0 - exp(-maxf(dt, 0.001) * (9.0 - 5.0 * end)))
		var a: float = -lift * (0.42 if i == 0 else 0.16) - 0.05 * _wave(0.2 + i * 0.12, 2.0) * _run
		if cat:
			a -= 0.10 * end * end * (1.0 + sin(_t * 1.9 - 1.0)) * (1.0 - low * 0.5) * float(i >= _tails - 2) * (1.0 - 0.85 * maxf(sit, lie))
		b = b * Basis(Vector3.UP, _tail_yaw[i]) * Basis(Vector3.RIGHT, a)
		var way: Vector3 = b * ((_rest["tail%d" % (i + 2)] as Vector3) - (_rest[n] as Vector3))
		if sit + lie > 0.0:                                       # it lies on the ground
			var lies := Vector3(way.x, clampf(floor_ - p.y, -0.8 * way.length(), 0.0), way.z).normalized() * way.length()
			b = KvBear._mix(b, KvBear._aim(way, lies) * b, maxf(sit, lie))
			way = way.slerp(lies, maxf(sit, lie))
		# it never hangs into the ground
		if p.y + way.y < floor_ and not flies():
			var flat := Vector3(way.x, clampf(floor_ - p.y, -0.6 * way.length(), 0.6 * way.length()), way.z).normalized() * way.length()
			b = KvBear._aim(way, flat) * b
			way = flat
		_place(n, p, b)
		p += way


func _front(s: String, chest: Vector3, v: float, low: float, fly: float, lands: float, lie: float, _sits: float) -> void:
	var r := _rest
	var f: Dictionary = _feet["wrist" + s]
	var own := 1.0 if s == "R" else -1.0
	var to := _there().affine_inverse()
	var ball: Vector3 = to * (f.at as Vector3) + Vector3(0, r["claws" + s].y, 0)
	var bend := 0.0
	if f.swing < 0.0:
		bend = -0.55 * smoothstep(0.60, 1.0, f.down) * v + 0.18 * sin(PI * clampf(f.down / 0.8, 0.0, 1.0)) * v      # it gives under the weight, then rolls off
	else:
		var k: float = f.swing
		bend = lerpf(-0.55 * v, -1.75 * v, smoothstep(0.0, 0.38, k)) if k < 0.38 else lerpf(-1.75 * v, 0.10 * v, smoothstep(0.38, 0.90, k))
	var turn := Basis(Vector3.UP, f.yaw - rotation.y - 0.06 * own) * Basis(Vector3.RIGHT, bend)
	if fly > 0.0:                                              # both reach out for where it will land
		var reach := Vector3(0.055 * own, lerpf(-0.26, -0.46, lands), lerpf(-0.44, -0.30, lands))
		ball = ball.lerp(chest + _turn.root * reach, fly)
		turn = KvBear._mix(turn, Basis(Vector3.RIGHT, lerpf(-0.9, 0.15, lands)), fly)
	if lie > 0.0:
		ball = ball.lerp(Vector3(0.075 * own, r["claws" + s].y, r["claws" + s].z - 0.16 - 0.03 * own), lie)
		turn = KvBear._mix(turn, Basis(Vector3.RIGHT, 1.05), lie)
	var wrist: Vector3 = ball + turn * (r["wrist" + s] - r["claws" + s])
	var top: Vector3 = chest + _place_from("chest", "blade" + s)
	var reach_ := clampf((r["wrist" + s].z - wrist.z) * 1.25, -0.55, 0.55) * (1.0 - lie)
	var loaded := sin(PI * clampf(f.down, 0.0, 1.0)) if f.swing < 0.0 else -0.3 * sin(PI * f.swing)
	top += Vector3(0, 0.020 * loaded * v + 0.045 * low + 0.02 * lie, -reach_ * 0.05)            # the blades stand up when it creeps
	_turn["blade" + s] = _turn.chest * Basis(Vector3.RIGHT, reach_)
	var shoulder: Vector3 = top + _place_from("blade" + s, "arm" + s)
	var la: float = (r["fore" + s] - r["arm" + s]).length()
	var lb: float = (r["wrist" + s] - r["fore" + s]).length()
	for i in 8:                                               # out of reach: it goes up on its toes
		if shoulder.distance_to(wrist) < (la + lb) * 0.985 + 0.05 or bend < -1.4 or fly + lie > 0.05:
			break
		bend -= 0.10
		turn = Basis(Vector3.UP, f.yaw - rotation.y - 0.06 * own) * Basis(Vector3.RIGHT, bend)
		wrist = ball + turn * (r["wrist" + s] - r["claws" + s])
	if f.swing >= 0.0 and fly + lie < 0.05:                   # in the air it never reaches further than it can
		wrist -= _pull(shoulder, wrist, la + lb, 1.0, false) * 0.9
	var give := _pull(shoulder, wrist, la + lb, 0.07 + 0.05 * _run, fly < 0.05 and lie < 0.05)
	shoulder += give
	top += give
	var elbow := KvBear._joint(shoulder, wrist, la, lb, Vector3((0.05 + 0.30 * maxf(low, lie)) * own, 0.0, 1.0))
	_place("blade" + s, top, _turn["blade" + s])
	_place("arm" + s, shoulder, KvBear._aim(r["fore" + s] - r["arm" + s], elbow - shoulder))
	_place("fore" + s, elbow, KvBear._aim(r["wrist" + s] - r["fore" + s], wrist - elbow))
	_place("wrist" + s, wrist, turn)
	_place("claws" + s, wrist + turn * (r["claws" + s] - r["wrist" + s]), turn * Basis(Vector3.RIGHT, (maxf(-bend, 0.0) * (0.95 if f.swing < 0.0 else 0.25) - maxf(bend, 0.0)) * (1.0 - fly) * (1.0 - lie) - 1.05 * lie))


func _hind(s: String, hips: Vector3, v: float, fly: float, lands: float, rests: float) -> void:
	var r := _rest
	var f: Dictionary = _feet["heel" + s]
	var own := 1.0 if s == "R" else -1.0
	var ball: Vector3 = _there().affine_inverse() * (f.at as Vector3) + Vector3(0, r["toes" + s].y, 0)
	var flat := Basis(Vector3.UP, f.yaw - rotation.y - 0.10 * own)
	var bend := 0.0
	if f.swing < 0.0:
		bend = 0.12 * v * (1.0 - smoothstep(0.0, 0.3, f.down)) - 0.75 * smoothstep(0.45, 1.0, f.down) * v
	else:
		var k: float = f.swing
		bend = lerpf(-0.75 * v, -0.95 * v, k / 0.35) if k < 0.35 else lerpf(-0.95 * v, 0.12 * v, smoothstep(0.35, 0.95, k))
	if fly > 0.0:                                             # they push off and trail, then come under it to land
		ball = ball.lerp(hips + _turn.root * Vector3(0.05 * own, lerpf(-0.30, -0.42, lands), lerpf(0.44, -0.12, lands)), fly)
		bend = lerpf(bend, lerpf(-1.5, 0.0, lands), fly)
	if rests > 0.0:                                           # folded: the whole foot lies on the ground
		ball = ball.lerp(Vector3((0.115 if kind == "wolf" else 0.130) * own + hips.x, r["toes" + s].y * 0.8, hips.z - 0.17), rests)
		bend = lerpf(bend, 1.28, rests)
	var turn := flat * Basis(Vector3.RIGHT, bend)
	var foot: Vector3 = r["heel" + s] - r["toes" + s]
	var hip: Vector3 = hips + _place_from("hips", "thigh" + s)
	var la: float = (r["shin" + s] - r["thigh" + s]).length()
	var lb: float = (r["heel" + s] - r["shin" + s]).length()
	var heel: Vector3 = ball + turn * foot
	for i in 8:
		if hip.distance_to(heel) < (la + lb) * 0.985 or bend < -1.4 or fly + rests > 0.05:
			break
		bend -= 0.10
		turn = flat * Basis(Vector3.RIGHT, bend)
		heel = ball + turn * foot
	if f.swing >= 0.0 and fly + rests < 0.05:
		heel -= _pull(hip, heel, la + lb, 1.0, false) * 0.9
	hip += _pull(hip, heel, la + lb, 0.035 + 0.05 * _run, fly < 0.05 and rests < 0.05)
	var knee := KvBear._joint(hip, heel, la, lb, Vector3((0.12 + 0.35 * rests) * own, 0.1 + 0.8 * rests, -1.0))
	_place("thigh" + s, hip, KvBear._aim(r["shin" + s] - r["thigh" + s], knee - hip))
	_place("shin" + s, knee, KvBear._aim(r["heel" + s] - r["shin" + s], heel - knee))
	_place("heel" + s, heel, turn)
	_place("toes" + s, heel + turn * (r["toes" + s] - r["heel" + s]), turn * Basis(Vector3.RIGHT, (maxf(-bend, 0.0) * (0.95 if f.swing < 0.0 else 0.3) - maxf(bend, 0.0)) * (1.0 - fly)))


func _pull(a: Vector3, b: Vector3, long: float, most: float, counts: bool) -> Vector3:
	var over := a.distance_to(b) - long * 0.985
	if counts:
		_short = maxf(_short, over - most * 0.5)
	return (b - a).normalized() * clampf(over, 0.0, most)


func _place(n: String, at_: Vector3, turn: Basis, big := 1.0) -> void:
	_turn[n] = turn
	skeleton.set_bone_global_pose(_id[n], Transform3D(turn.scaled(Vector3.ONE * big) if big != 1.0 else turn, at_))


func weather(soaked: float, snowed: float) -> void:
	var m: ShaderMaterial = skin.material_override
	m.set_shader_parameter("soaked", soaked)
	m.set_shader_parameter("snowed", snowed)


func _dress(far: int) -> void:
	if far == _far:
		return
	_far = far
	var t := clampi(Graphics.tier, 0, 2)
	skin.mesh = KvFur.coat(DIR + "%s_%s.res" % [kind, "far" if far == 2 else "near"], COATS[far][t])
	shade.visible = far < 2
	(skin.material_override as ShaderMaterial).set_shader_parameter("locks", clampf((COATS[far][t] - 2) * 0.035, 0.0, 0.26))


func _how_far() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var d := cam.global_position.distance_to(global_position) * cam.fov / 70.0
	for i in 2:
		if d < FAR[i] + (-0.4 if _far > i else 0.4):
			_dress(i)
			return
	_dress(2)
