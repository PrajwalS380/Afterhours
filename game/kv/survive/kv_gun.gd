class_name KvGun
extends RefCounted
## One gun in one pair of hands (chapter 59). You and the others use the same. It knows how many rounds are in it, when it
## can fire, how it kicks, and where both hands belong. Rounds go in one by one, and a shot in between is always possible.

const QUEUE_S := 0.14                     ## s a finger that was a little early is remembered
const OWED := 4                          ## shots at most that wait for their turn
const RAMP_S := 0.12
const RAISED_S := 2.2                     ## s it stays up after a shot

signal shot
signal clicked
signal did(what: String)                  ## "open", "round", "shut": what the hands do, to be heard

var kind := ""
var look: KvBody
var rounds := 0
var spare := 0
var aiming := false                       ## over the sights
var up := 0.0                             ## 0 carried low … 1 before the chest, pointing
var ads := 0.0                            ## 0 … 1 at the eye
var kick := 0.0                           ## what's left of the last kick, as the hand shows it: up within two pictures, down like a wrist
var _blow := 0.0                          ## the kick itself
var _up_v := 0.0                          ## /s: nothing in this hand starts or stops at once (D-1865)
var _ads_v := 0.0
var _ads_to := 0.0                       ## the wish itself comes in over RAMP_S: soft at both ends, 0.2 s in all
var hot := 0.0                            ## shots one after another: the circle gets wider
var fired := 0
var held := false                        ## the finger stays on it
var _owed := 0
var in_row := 0                          ## shots since it came down: an automatic one climbs in a way one can learn
var loading := ""                         ## "", "open", "each", "shut"
var _load_t := 0.0
var _wait := 0.0
var _asked := 0.0
var _up_s := 0.0
var own := 0.0                           ## 0…1: seen from your own eyes it is carried where you see it. Only a picture: it is no nearer to a shot
var rushed := 0.0                        ## 0…1: at a run it lies across the chest
var _turned := 0.0                        ## rad the drum has turned
var _swung := 0.0                         ## 0…1 the drum is out
var _way := Vector3.BACK
var _busy := 0.0
var _bolted := true                       ## the bolt was worked since the last shot
var _to_shut := -10.0


static func of(kind_: String, look_: KvBody, rounds_: int, spare_: int) -> KvGun:
	var g := KvGun.new()
	g.kind = kind_
	g.look = look_
	g.rounds = rounds_
	g.spare = spare_
	return g


func numbers() -> Dictionary:
	return KvGuns.KINDS[kind]


func empty() -> bool:
	return rounds + spare <= 0


## The finger. Answers in the same moment when it can.
func pull() -> bool:
	_up_s = RAISED_S
	if loading != "" and rounds > 0:         # shut it, then fire
		if loading != "shut":
			loading = "shut"
			_load_t = 0.0
		_asked = float(numbers().shut) + QUEUE_S
		return false
	if loading != "":
		return false
	if _wait > 0.0:
		_asked = QUEUE_S
		return false
	_asked = 0.0
	if rounds <= 0:
		_wait = 0.25
		clicked.emit()
		reload()
		return false
	rounds -= 1
	fired += 1
	_bolted = false
	_wait = float(numbers().every) + minf(_wait, 0.0)      # what a picture came late the next shot comes earlier: the beat stays
	in_row += 1
	knocked()                                # the shot doesn't wait for the arm, the arm hurries after it
	_turned += TAU / float(numbers().holds)
	shot.emit()
	hot = minf(hot + float(numbers().get("heat", 1.0)), 4.0)
	return true


## A shot that came over the net. Of a burst two often arrive together: none is lost, and none comes faster than the gun can.
func owe() -> void:
	if numbers().has("auto") and _wait > 0.0 and loading == "":
		_owed = mini(_owed + 1, OWED)
	else:
		pull()


## The hand feels a shot.
func knocked() -> void:
	_blow = 1.0


## Toward `to` with a soft start and a soft end, and the same on a phone with 30 pictures a second as with 120. → [where, how fast]
static func glide(x: float, v: float, to: float, quick: float, dt: float) -> Vector2:
	var d := x - to
	var k := (v + quick * d) * dt
	var e := exp(-quick * dt)
	return Vector2(to + (d + k) * e, (v - quick * k) * e)


## Up it goes, without a shot.
func point() -> void:
	_up_s = maxf(_up_s, 0.4)


func reload() -> bool:
	if loading != "" or spare <= 0 or rounds >= int(numbers().holds):
		return false
	loading = "open"
	_load_t = 0.0
	did.emit("open")
	_bolted = true
	return true


func stop() -> void:
	loading = ""
	aiming = false
	_asked = 0.0


## How this shot throws the picture: × kick and × aside. The first of an automatic gun is calm, then it climbs, leans to the
## right, comes back to the left. Always the same way, with a little chance on top: whoever practises can hold it.
func throws() -> Vector2:
	if not numbers().has("auto"):
		return Vector2(0.0, 1.0)
	var i := float(in_row)
	return Vector2(1.5 * sin(maxf(i - 3.0, 0.0) * 0.36), [0.7, 1.15, 1.35, 1.25][mini(in_row - 1, 3)] if in_row < 5 else lerpf(1.05, 0.55, clampf((i - 5.0) / 9.0, 0.0, 1.0)))


## Degrees around the middle. `speed` m/s, `cold` 0…1.
func spread(speed: float, cold: float, stance := 0, air := false) -> float:
	var k := numbers()
	return (lerpf(k.hip, k.ads, ads) + (0.55 - 0.25 * ads) * speed + 0.55 * hot * (1.0 - 0.5 * ads)) * [1.0, 0.85, 0.60][stance] + 1.4 * cold + (4.5 if air else 0.0)


## Time goes on. `slow`: cold hands need longer.
func step(dt: float, slow := 1.0) -> void:
	_wait = maxf(_wait - dt, -dt if held else 0.0)
	if held and numbers().has("auto") and _wait <= 0.0 and loading == "" and rounds > 0:
		pull()
	if _owed > 0 and _wait <= 0.0:
		_owed = _owed - 1 if loading == "" and rounds > 0 else 0
		if loading == "" and rounds > 0:
			pull()
	if not held and _wait <= 0.0:
		in_row = 0
	_up_s = maxf(_up_s - dt, 0.0)
	hot = maxf(hot - dt * 1.7, 0.0)
	_blow *= exp(-9.0 * dt)
	kick += (_blow * 1.25 - kick) * (1.0 - exp(-62.0 * dt))
	if numbers().has("bolt") and not _bolted and _wait < 0.75 * float(numbers().every):
		_bolted = true
		did.emit("open")
		_to_shut = 0.30
	_to_shut -= dt
	if _to_shut > -9.0 and _to_shut <= 0.0:
		_to_shut = -10.0
		did.emit("shut")
	var raised := aiming or _up_s > 0.0
	var u := glide(up, _up_v, 1.0 if raised and loading == "" else 0.0, 85.0 if _blow > 0.35 else 32.0, dt)
	up = clampf(u.x, 0.0, 1.0)
	_up_v = u.y
	_ads_to = move_toward(_ads_to, 1.0 if aiming and loading == "" else 0.0, dt / RAMP_S)
	var a := glide(ads, _ads_v, _ads_to, float(numbers().get("quick", 50.0)), dt)
	ads = clampf(a.x, 0.0, 1.0)
	_ads_v = a.y
	if loading != "":
		_load_t += dt / slow
		var k := numbers()
		if loading == "open" and _load_t >= float(k.open):
			loading = "each"
			_load_t = 0.0
		elif loading == "each" and _load_t >= float(k.each):
			_load_t = 0.0
			var n := mini(int(k.holds) - rounds, spare) if k.has("magazine") else 1
			rounds += n
			spare -= n
			_turned += TAU / float(k.holds)
			did.emit("round")
			if spare <= 0 or rounds >= int(k.holds):
				loading = "shut"
		elif loading == "shut" and _load_t >= float(k.shut):
			loading = ""
			did.emit("shut")
	_swung = move_toward(_swung, 1.0 if loading in ["open", "each"] else 0.0, dt / 0.16)
	if _asked > 0.0:
		_asked -= dt
		if _wait <= 0.0 and loading == "":
			pull()


## Where both hands go. `eye`: where the eyes are, `way`: where they look.
func pose(at: Vector3, facing: float, eye: Vector3, way: Vector3) -> void:
	if look.held == null or look.held_kind != kind:
		return
	var k := numbers()
	var front := Vector3(sin(facing), 0, cos(facing))
	var right := front.cross(Vector3.UP)
	var u := up
	var a := ads
	# three places for the hand: low and ready, out before the shoulder, under the eye
	_busy = move_toward(_busy, 1.0 if loading != "" else 0.0, 5.4 * look.get_process_delta_time())
	var busy := maxf(smoothstep(0.0, 1.0, _busy), look.flat)
	var low: Vector3 = (at + Vector3.UP * 1.10 + front * 0.30 + right * 0.10).lerp(eye - Vector3.UP * 0.25 + front * 0.31 + right * 0.02, busy)
	var low_way := (front * 0.80 - Vector3.UP * lerpf(0.60, -0.25, busy) - right * lerpf(0.10, 0.55, busy)).normalized()
	if own > 0.0 and busy < 1.0:
		var o := smoothstep(0.0, 1.0, own) * (1.0 - busy)
		low = low.lerp(eye + way * lerpf(0.36, 0.33, rushed) + right * lerpf(0.13, 0.05, rushed) - Vector3.UP * lerpf(0.20, 0.25, rushed), o)
		low_way = low_way.slerp((way - Vector3.UP * lerpf(0.10, -0.30, rushed) - right * lerpf(0.10, 0.95, rushed)).normalized(), o).normalized()
	var top := way.cross(right).normalized() if absf(way.y) < 0.95 else Vector3.UP
	top = top if top.y > 0.0 else -top
	var out: Vector3 = eye + right * k.out.x + way * k.out.y + Vector3.UP * k.out.z
	var near_by := look.flat * (0.135 if kind == "revolver" else 0.03)      # on the elbows the arms are bent
	var sight := eye + way * (float(k.ahead) - near_by) - top * float(k.sight) + top * float(k.palm.z)
	var hand := low.lerp(out, u).lerp(sight, a)
	var dir := low_way.slerp(way, maxf(u, a)).normalized()
	var turn := kick * deg_to_rad(9.0 - 4.5 * a)
	dir = dir.rotated(dir.cross(Vector3.UP).normalized(), turn).normalized()
	hand -= dir * 0.030 * kick * (1.0 - 0.4 * a)
	if kind != "revolver" and look.fight < 0.5:      # side on: the left shoulder goes to the front
		look.twist = -0.62 * maxf(u, a) * (1.0 - look.flat)
	look.held_way = dir
	look.held_top = Vector3.UP.lerp(right, 0.55 * busy * (1.0 - u))
	look.held_at = hand
	look.reach[1] = hand                     # for a gun this is the palm, not the wrist
	look.reach_k[1] = 1.0
	# the left hand: round the right one, or from the belt to the drum with a round
	var side := dir.cross(look.held_top).normalized()
	var over := side.cross(dir).normalized()
	var cup: Vector3 = hand + side * k.fore.x + dir * k.fore.y + over * k.fore.z
	if loading in ["open", "each"]:
		var drum: Vector3 = hand + (dir * 0.055 + over * 0.075 - side * 0.055 if kind == "revolver" else dir * 0.10 + over * 0.06 - side * 0.02)
		var belt := at + Vector3.UP * 0.98 + front * 0.13 - right * 0.17
		var t := _load_t / float(k.each)
		cup = drum.lerp(belt, sin(PI * clampf(t * 1.25, 0.0, 1.0)) if loading == "each" else 0.0)
	look.reach[0] = cup
	look.reach_k[0] = 1.0
	look.grip = 0.75
	look.held_true = maxf(a, 0.0 if kind == "revolver" else 1.0)      # a long one stands on its own three points
	if k.has("bolt") and loading == "":      # the right hand goes to the bolt, and back to the trigger
		var b := KvGuns.bolt(_wait / float(k.every))
		var near_ := smoothstep(0.0, 0.25, b)
		look.reach[1] = hand.lerp(hand + side * 0.055 + dir * (0.05 - 0.075 * b) + over * 0.045, near_)
	_way = dir
	KvGuns.move_parts(kind, look.held, smoothstep(0.0, 1.0, _swung), _turned, clampf(_wait / float(k.every), 0.0, 1.0), kick)


func muzzle() -> Vector3:
	return look.held.global_transform * (numbers().muzzle as Vector3) if look.held and look.visible else Vector3.INF
