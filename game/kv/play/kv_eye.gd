class_name KvEye
extends Camera3D
## The camera of Kaalvansh (chapter 25): a person holds it. Behind one shoulder, or from the eyes; it has weight, comes
## a little late, never shakes, and never goes into a wall.

const BACK := 4.3                        ## m behind you: you take up a third of the picture's height, the rest is the place and who is in it (D-1871)
const SIDE := 0.56
const UP := 1.84
const CLOSER := 0.5                      ## m it comes nearer when you run: you see the legs work (D-2009; 2.25 m cut them off)
const WIDER := 20.0                      ## degrees more when a wall leaves it no room: you still see what you do with your legs (D-2017)
const POST := 1.25                       ## m before the lens where a post is left out
const PLAIN_NEAR := 0.05
const CLOSE_NEAR := 0.02                 ## with a wall that close the corners of the picture would lie in it (D-2022)
const EDGE := 0.10                       ## m from the lens to those corners, and a little
const TILTS := 0.26                       ## rad the picture tilts for who leans: 15°
const NEARER := 1.25                     ## m it comes nearer in a fight
const POINTS := 0.7                      ## m it comes nearer while your gun is up (D-1994, D-2009)
const ROOM := 2.2                        ## m behind you inside a house: over the shoulder, above the furniture (chapter 71)
const HALL := 3.5                        ## m … and in a hall, where there is room: from head to foot (D-2009)
const HALL_HIGH := [3.9, 5.2]            ## m from the floor to what is overhead: a room, a hall
const OVER_IT := 2.6                     ## m, to see what the hands do
const LATE_S := 0.06
const THICK := 0.16                      ## m the camera keeps from walls
const AHEAD := [0.0, 0.15, 0.32, 0.50, 0.70]   ## s: it looks where walls will be, so it comes in softly before they are there (D-1952)
const COMES := 6.5                       ## m/s it comes in at most for what it saw in time
const INTO := 0.03                       ## m of THICK it may use up on the way
const LAGS := 0.29                       ## s the soft movement itself is late
const NARROW := 0.42                     ## m to both sides: a post or a rope this thin passes through the picture, it isn't dodged
const HOLE := [[Vector2(0, -1.15), Vector2(0, -1.4), Vector2(0, -0.8)], [Vector2(0, 0.75), Vector2(0, 1.1), Vector2(0, 1.5)], [Vector2(-0.95, 0), Vector2(-1.7, 0)], [Vector2(0.95, 0), Vector2(1.7, 0)]]      ## m round the line to the camera: wall on all four sides is a window (D-2025)
const GAIN := 0.35                       ## m more room, for that it goes over the other shoulder
const STAYS := 0.6                       ## s it stays there at least
const BACK_S := 1.5                      ## s before it goes back to yours only because there is room again
const SHOULDER := 0.28                   ## m from your middle: so much of you it must see (D-2026)
const LAYER := 1 << 19                   ## things only the camera feels
const FOV := 58.0
const PAST := 0.24                       ## m it goes round your own head on the way to the sights
const FAR := 6500.0                      ## m: the sky of KvFar

var yaw := 0.0
var pitch := -0.16                       ## a little down: the feet are in the picture
var first_person := false                ## the player wants it so
var indoors := false                     ## a small room: there it always looks from the eyes, and glides out behind you outside (D-1783)
var inside := 0.0                        ## 0…1 of the way into the eyes
var shoulder := 1.0                      ## 1 right, −1 left
var stand := 1.0                         ## × how far behind you it stands, as you like it
var fov_behind := FOV                    ## degrees, as you like it
var fov_own := 68.0
var high := 0.0                          ## m
var off_side := 1.0                      ## × how far over the shoulder
var late_s := LATE_S
var rushes := true
var rush := 0.0                          ## 0…1: you run. Low, wide, and every step is felt (chapter 58)
var fight := 0.0                         ## 0…1: beside your shoulder, low and near
var aside := 0.0                         ## 0…1: farther out over the shoulder and higher, to see what the hands do
var room := 0.0                          ## 0…1: you're inside a house
var closer := 0.0                        ## 0…1: a longer lens for a wide view
var _at := Vector3.INF
var _over_you := Vector3.INF             ## … if nothing were overhead
var _caught_s := 0.0                     ## s the lens has been inside something
var _duck_v := 0.0
var _duck := 0.0                         ## m it looks from lower, because of a beam or a stair
var _ears := AudioListener3D.new()       ## you hear from where you stand, not from where the picture is taken
var _far := BACK
var _far_v := 0.0
var _off := 0.0                          ## m to the side, now
var _off_v := 0.0
var _wide := 0.0                         ## degrees more, because a wall is close behind you
var _wide_v := 0.0
var _last := Vector3.INF                 ## the feet in the last picture
var _go := Vector3.ZERO                  ## m/s of the feet, softly
var _yaw_was := 0.0
var _yaw_v := 0.0                        ## rad/s the view turns, softly
var _side := SIDE
var _t := 0.0
var _rush := 0.0
var _fight := 0.0
var pointing := false                    ## your gun is at the shoulder
var _points := 0.0
var _aside := 0.0
var _room := 0.0
var _k := 1.0                            ## over which shoulder it looks now: 1 yours, −1 the other one
var _k_to := 1.0                         ## … and where it goes, because a wall is behind this one
var _ask := PhysicsShapeQueryParameters3D.new()      ## one of each for all questions: dozens in every picture
var _line := PhysicsRayQueryParameters3D.new()
var _ball := SphereShape3D.new()
var _hall_box := BoxShape3D.new()
var _had := Vector2(99.0, 99.0)          ## m it had behind it in the last picture: foreseen, and then
var _asks := 0
var _k_s := 0.0                          ## s since it chose
var _over := 0.0                         ## 0…1 of the way to the other shoulder
var _tight := 0.0
var sunk := 0.0                          ## m the body is lower than it stands on the flat: down the stairs (D-2013)
var _sunk := 0.0                         ## … without its steps
var _room_v := 0.0
var _hall := 0.0                         ## 0…1: that house is a hall
var sights := false                      ## over the sights of a gun: into the eyes at once, a longer lens
var lens := 46.0                         ## degrees over the sights
var aim := 0.0                           ## 0…1 over the sights: the gun says it, so hand, picture and lens move as one (D-1865)
var _lens := FOV                         ## degrees from behind
var _head := Vector3.INF                 ## the eyes from the feet, without the bobbing of the steps
var _head_v := Vector3.ZERO
var _feet := Vector3.ZERO
var aside_look := Vector2.ZERO           ## rad: you look elsewhere while your feet keep their way (the small eye button)
var _steady := Basis.IDENTITY            ## the hand alone, without them
var _true := Basis.IDENTITY              ## where you look without what steps and shots do to the picture
var peek := 0.0                          ## −1…1: leaning past an edge, the picture tilts a little


## How the player wants it (KvPrefs, "Camera").
func as_liked() -> void:
	stand = float(KvPrefs.v("far"))
	high = float(KvPrefs.v("high"))
	fov_behind = float(KvPrefs.v("fov_tpp"))
	fov_own = float(KvPrefs.v("fov_fpp"))
	shoulder = -1.0 if str(KvPrefs.v("side")) == "left" else 1.0
	off_side = float(KvPrefs.v("aside"))
	late_s = LATE_S * float(KvPrefs.v("smooth"))
	rushes = bool(KvPrefs.v("rush"))


func _init() -> void:
	far = FAR
	_ask.collision_mask = 1 | LAYER
	add_child(_ears)


## `head` stays the place your ears are at, however far back the picture is taken.
func _hear(head: Vector3) -> void:
	if current and not _ears.is_current():
		_ears.make_current()
	_ears.position = to_local(head)


## `feet`: where the person stands; `head`: the eyes in the world; `out` 0…1 out of breath.
func follow(feet: Vector3, head: Vector3, low: float, _out: float, dt: float, not_these: Array[RID] = []) -> void:
	_t += dt
	# the head goes up and down with each step; what it sees doesn't
	var to := head - feet
	if not _head.is_finite() or _head.distance_to(to) > 1.5:
		_head = to
		_head_v = Vector3.ZERO
	for i in 3:
		var h := KvGun.glide(_head[i], _head_v[i], to[i], 7.0, dt)
		_head[i] = h.x
		_head_v[i] = h.y
	_feet = feet
	head = feet + _head
	_points = lerpf(_points, 1.0 if pointing else 0.0, 1.0 - exp(-(5.0 if pointing else 2.0) * dt))
	_fight = lerpf(_fight, fight, 1.0 - exp(-3.5 * dt))
	_aside = lerpf(_aside, aside, 1.0 - exp(-4.0 * dt))
	var r := KvGun.glide(_room, _room_v, room, 2.7, dt)      # soft at both ends: a doorway is no jump
	_room = r.x
	_room_v = r.y
	var tall := 0.0
	if room > 0.0:
		tall = smoothstep(HALL_HIGH[0], HALL_HIGH[1], 1.0 + _free(get_world_3d().direct_space_state, feet + Vector3.UP, Vector3.UP, HALL_HIGH[1], not_these))
	_hall = lerpf(_hall, tall, 1.0 - exp(-1.6 * dt))      # slowly: under a gallery it is a hall still
	var late := 1.0 - exp(-dt / maxf(late_s, 0.001))
	var turn := Basis(Vector3.UP, yaw + aside_look.x) * Basis(Vector3.RIGHT, clampf(pitch + aside_look.y, -1.25, 1.1))
	inside = move_toward(inside, 1.0 if first_person or indoors else 0.0, dt / (0.28 if first_person else 0.45))
	var k := 1.0 - (1.0 - smoothstep(0.0, 1.0, inside)) * (1.0 - aim)
	if k > 0.0:         # leaning over something must not put the eyes into a wall
		var axis := Vector3(feet.x, head.y, feet.z)
		var lean := head - axis
		if lean.length() > 0.02:
			head = axis + lean.normalized() * _free(get_world_3d().direct_space_state, axis, lean.normalized(), lean.length(), not_these)
	if inside >= 1.0:
		near = PLAIN_NEAR
		_at = head
		_lens = fov_behind
		global_transform = Transform3D(turn * _hand(), head)
		fov = zoom(fov_own, lens, aim)
		_true = turn * _steady
		_hear(head)
		return
	_sunk = lerpf(_sunk, sunk, 1.0 - exp(-2.6 * dt))
	_rush = lerpf(_rush, rush if rushes else 0.0, 1.0 - exp(-2.2 * dt))
	var want := feet + Vector3.UP * (UP + high - 0.55 * low + 0.22 * _aside + 0.10 * _rush - 0.02 * _fight - 0.34 * _tight - _sunk)
	var new_ := not _over_you.is_finite() or _over_you.distance_to(want) > 3.0
	_over_you = want if new_ else _over_you.lerp(want, late)
	_at = _over_you
	var space := get_world_3d().direct_space_state
	# a beam over the door, a stair overhead: it looks from under it, ducks before it comes and rises slowly behind it (D-2005)
	var chest := feet.y + minf(1.2, (want.y - feet.y) * 0.7)
	var high_ := _at.y - chest
	var duck := 0.0
	for t_: float in [0.0, 0.12, 0.25]:
		var from := Vector3(_at.x, chest, _at.z) + _go * t_
		if not _inside(space, from, not_these):
			duck = maxf(duck, high_ - maxf(_free(space, from, Vector3.UP, high_ + 0.05, not_these) - 0.05, 0.0))
	var d_ := KvGun.glide(_duck, _duck_v, duck, 15.0 if duck > _duck else 6.0, dt)
	_duck = duck if new_ else d_.x
	_duck_v = 0.0 if new_ else d_.y
	_at.y -= _duck
	_side = lerpf(_side, (SIDE * off_side + 0.14 * _fight + 0.24 * _aside) * lerpf(shoulder, signf(peek) if peek != 0.0 else shoulder, absf(peek)) + 0.10 * peek, 1.0 - exp(-7.0 * dt))
	var jumped := not _last.is_finite() or _last.distance_to(feet) > 3.0
	var soft := 1.0 - exp(-14.0 * dt)
	_go = Vector3.ZERO if jumped else _go.lerp((feet - _last) / maxf(dt, 0.001), soft)
	_yaw_v = 0.0 if jumped else lerpf(_yaw_v, wrapf(yaw - _yaw_was, -PI, PI) / maxf(dt, 0.001), soft)
	_last = feet
	_yaw_was = yaw
	var most := lerpf((BACK - maxf(maxf(NEARER * _fight, POINTS * _points), CLOSER * _rush)) * stand - OVER_IT * _aside, minf(lerpf(ROOM, HALL, _hall), BACK * stand) - 0.6 * _aside, _room)
	# nobody walks through a wall: what it foresees ends there
	var goes := _go.length()
	var clear := _free(space, _at, _go / goes, goes * AHEAD[-1], not_these) if goes > 0.2 else 0.0
	_choose(space, turn, most, clear, jumped, dt, not_these)
	var side := _beside(space, _at, turn.x * signf(_side * _k), absf(_side * _k), not_these) * signf(_side * _k)
	var o := KvGun.glide(_off, _off_v, side, 16.0, dt)
	_off = side if jumped else o.x
	_off_v = 0.0 if jumped else o.y
	if absf(_off) > absf(side) + INTO and not jumped and absf(_k) > 0.999:      # out of a wall quickly; on the way to the other shoulder it isn't in one
		o = KvGun.glide(_off, _off_v, side, 48.0, dt)
		_off = o.x
		_off_v = o.y
	_had = _reach(space, _k, turn, most, clear, not_these)
	var far := _had.x
	var wall := _had.y
	var f := KvGun.glide(_far, _far_v, far, 14.0 if far < _far else 5.0, dt)      # in quickly, out slowly, never at once
	_far = far if jumped else f.x
	if _far > wall + INTO and not jumped:    # it wasn't foreseen: there in four pictures, not in one
		f = KvGun.glide(_far, _far_v, wall, 48.0, dt)
		_far = f.x
		_far_v = f.y
	_far_v = 0.0 if jumped else f.y
	if _far < 0.0:                           # the soft movement may run on a little, but never through your head into what is before you
		_far = 0.0
		_far_v = 0.0
	var small := _room * (1.0 - _hall)       # in a room it is near anyway: there it sinks only when it gets really tight (D-2029)
	_tight = lerpf(_tight, smoothstep(lerpf(2.0, 1.6, small), lerpf(0.9, 0.7, small), _far), 1.0 - exp(-5.0 * dt))      # no room anywhere: lower, so that you still see your back and not only your head
	var pivot := _at + turn.x * _off
	var stands := pivot + turn.z * _far
	var caught := _inside(space, stands, not_these, 0.02) and not (_clear(space, stands, turn.x, not_these) and _clear(space, stands, -turn.x, not_these))      # a post passes through the picture (D-1992).
	# soft movements are late, so it may be in the edge of a wall for a tenth of a second; where it would stay, it goes before it, on the way from your head
	_caught_s = _caught_s + dt if caught else 0.0
	if _caught_s > 0.0:
		var way := stands - _at
		var free := _free(space, _at, way.normalized(), way.length(), not_these, 0.05)
		stands = _at + way.normalized() * maxf(free - 0.01, 0.0)
		_far = clampf((stands - pivot).dot(turn.z), 0.0, _far)      # and goes out from there softly
		_far_v = 0.0
	global_transform = Transform3D(turn * _hand(), stands)
	var wide := 0.0 if aim > 0.0 else WIDER * smoothstep(lerpf(2.9, 1.7, _room), 0.8, _far) * (1.0 - _aside) * (1.0 - closer)
	var w_ := KvGun.glide(_wide, _wide_v, wide, 3.6, dt)
	_wide = 0.0 if jumped else w_.x
	_wide_v = 0.0 if jumped else w_.y
	_lens = lerpf(_lens, lerpf(lerpf(fov_behind, 40.0, closer), fov_behind + 2.0, _rush), 1.0 - exp(-2.5 * dt))
	fov = zoom(lerpf(_lens + _wide, fov_own, smoothstep(0.0, 1.0, inside)), lens, aim)
	if k > 0.0:
		global_position = global_position.lerp(head, k) + turn.x * signf(_side) * PAST * sin(PI * minf(aim, 1.0)) * (1.0 - pow(aim, 6.0)) * (1.0 - smoothstep(0.0, 1.0, inside))
	_past_a_post(space, turn, k, not_these)
	_true = turn * _steady
	_hear(head)


## Over which shoulder there is room, now and where you will be (D-1984, D-2027): yours, if it can be, else the other one. It stays
## there for a while: a row of doors must not swing the picture to and fro.
func _choose(space: PhysicsDirectSpaceState3D, turn: Basis, most: float, clear: float, jumped: bool, dt: float, not_these: Array[RID]) -> void:
	_k_s += dt
	_asks = (_asks + 1) % 3
	if jumped or aim > 0.0:
		_k_to = 1.0
		_k_s = STAYS
	elif _asks == 0 and (_k_s >= STAYS and _had.x < most * 0.5 or _k_to < 0.0 and _k_s >= BACK_S):      # not in every picture, and by what it found in the last one: it costs
		var there := _reach(space, -_k_to, turn, most, clear, not_these).x
		if there > _had.x + GAIN or _k_to < 0.0 and _k_s >= BACK_S and there >= most * 0.85:
			_k_to = -_k_to
			_k_s = 0.0
	_over = move_toward(_over, (1.0 - _k_to) * 0.5, dt * 4.5)
	_k = 1.0 - 2.0 * smoothstep(0.0, 1.0, _over)


## How far back it can stand over this shoulder: [in what it foresees, now].
func _reach(space: PhysicsDirectSpaceState3D, k: float, turn: Basis, most: float, clear: float, not_these: Array[RID]) -> Vector2:
	var far := most
	var wall := most
	var s := signf(_side * k)
	for t: float in AHEAD:
		var then := Basis(Vector3.UP, clampf(_yaw_v * t, -1.2, 1.2)) * turn
		var at := _at + _go.limit_length(minf(_go.length() * t, clear) / t if t > 0.0 else 0.0) * t
		var by := _beside(space, at, then.x * s, absf(_side * k), not_these)
		var free := _past(space, at, by * s, then, most, not_these)
		wall = free if t == 0.0 else wall
		far = minf(far, free + COMES * maxf(t - LAGS, 0.0))
	return Vector2(far, wall)


## A post that goes by right before the lens would hide everything for a moment: it isn't drawn while it is that near (D-1992).
## Only what has room on both sides of it: a wall never opens.
func _past_a_post(space: PhysicsDirectSpaceState3D, turn: Basis, own_k: float, not_these: Array[RID]) -> void:
	var wants := PLAIN_NEAR
	if own_k <= 0.0 and _far > POST + 0.5:
		var from := global_position - turn.z * POST
		var f := _free(space, from, turn.z, POST, not_these, 0.25)
		if f < POST - 0.01:
			var sides := 0
			for s: float in [-0.7, 0.7]:
				sides += int(not _inside(space, from + turn.x * s, not_these) and _free(space, from + turn.x * s, turn.z, POST, not_these) >= POST - 0.01)
			if sides == 2:
				wants = POST - maxf(f - 0.05, 0.0)
	if wants == PLAIN_NEAR and _inside(space, global_position, not_these, EDGE):
		wants = CLOSE_NEAR
	if near != wants:
		near = wants


## × how much smaller things are than without a glass: 1, and 0.2 through it.
func nearer() -> float:
	return minf(tan(deg_to_rad(fov) / 2.0) / 0.55, 1.0) if aim > 0.5 else 1.0


## Between two lenses so that things grow evenly: halfway is half as much nearer, not half the degrees.
static func zoom(from: float, to: float, k: float) -> float:
	k = pow(k, 1.6) if to < 20.0 else k       # a strong one comes in late: first the hand, then the lens
	return rad_to_deg(2.0 * atan(exp(lerpf(log(tan(deg_to_rad(from) / 2.0)), log(tan(deg_to_rad(to) / 2.0)), k))))


## Where a gun or a hand goes: the middle of the picture, or, while you only look aside, straight ahead of you. [from, way]
func aims(head: Vector3) -> Array:
	if aside_look.length() < 0.01:
		return [global_position, -_true.z]
	return [head, -(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).z]


## Where you look, free of what steps and shots do to the picture: for throws and helps.
func ahead() -> Vector3:
	return -_true.z


## The middle of your chest, as far as the picture knows.
func chest() -> Vector3:
	return _feet + Vector3.UP * 1.2


## Where your eyes are, without the bobbing of the steps.
## `head`: what it is before the first picture.
func eyes(head: Vector3) -> Vector3:
	return _feet + _head if _head.is_finite() else head


## You see with your own eyes: no shoulder in the picture.
func own() -> bool:
	return inside >= 1.0 or aim > 0.97


## Room beside it, as there is beside a post and never beside a wall?
func _clear(space: PhysicsDirectSpaceState3D, at: Vector3, way: Vector3, not_these: Array[RID]) -> bool:
	return not _inside(space, at + way * NARROW, not_these, 0.05)


func _free(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, far: float, not_these: Array[RID], thick := THICK) -> float:
	_ball.radius = thick
	_ask.shape = _ball
	_ask.transform = Transform3D(Basis.IDENTITY, from)
	_ask.motion = way * far
	_ask.exclude = not_these
	var r := space.cast_motion(_ask)
	return far * r[0] if not r.is_empty() else far


func _inside(space: PhysicsDirectSpaceState3D, at: Vector3, not_these: Array[RID], thick := THICK * 0.9) -> bool:
	_ball.radius = thick
	_ask.shape = _ball
	_ask.transform = Transform3D(Basis.IDENTITY, at)
	_ask.motion = Vector3.ZERO
	_ask.exclude = not_these
	return not space.intersect_shape(_ask, 1).is_empty()


## Nothing at all behind you, as wide as a window and its walls: then no finer question is needed. It is so most of the time outside.
func _empty(space: PhysicsDirectSpaceState3D, head: Vector3, turn: Basis, far: float, not_these: Array[RID]) -> bool:
	_hall_box.size = Vector3(3.5, 1.3, far + 0.6)
	_ask.shape = _hall_box
	_ask.transform = Transform3D(turn, head + turn.z * (far * 0.5))
	_ask.motion = Vector3.ZERO
	_ask.exclude = not_these
	return space.intersect_shape(_ask, 1).is_empty()


## A little less than up to the thing beside the shoulder: whoever touches it finds no way back from there.
func _beside(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, far: float, not_these: Array[RID]) -> float:
	var f := _free(space, from, way, far, not_these)
	return f if f >= far - 0.001 else maxf(f - 0.05, 0.0)


## How far back it can stand. What is as thin as a post may pass between you and it.
func _past(space: PhysicsDirectSpaceState3D, head: Vector3, off: float, turn: Basis, far: float, not_these: Array[RID]) -> float:
	if _empty(space, head, turn, far, not_these):
		return far
	var from := head + turn.x * off
	var f := _free(space, from, turn.z, far, not_these)
	if f < 0.005:                            # begins inside something thin beside the shoulder: that isn't behind you
		f = _free(space, head + turn.x * off * 0.4, turn.z, far, not_these)
	if f >= far - 0.01:
		return minf(_before_window(space, from, turn, far, not_these), _in_sight(space, head, off, turn, far, not_these))
	# When it still sees the head past the edge of something, it needn't come in.
	var to := from + turn.z * far - head
	if _free(space, head, to.normalized(), to.length(), not_these) >= to.length() - 0.01:
		return _before_window(space, head, turn, far, not_these)
	var close := far - f < 0.84              # it stands where the camera would: then it isn't drawn (_past_a_post), and nobody jumps out of its way
	var along := 1.2 if close else minf(1.2, far - f + 0.35)
	for s: float in [-NARROW, NARROW]:
		var at := from + turn.z * maxf(f - 0.35, 0.0) + turn.x * s
		if _inside(space, at, not_these):    # beside a wall: whoever starts inside one feels nothing of it
			return f
		if _free(space, at, turn.z, along, not_these) < along - 0.01:
			return f                         # wide: a wall
	if close:
		return _in_sight(space, head, off, turn, far, not_these)
	var behind := from + turn.z * far        # and is there room behind it?
	var back := _free(space, behind, -turn.z, far - f, not_these)
	return maxf(_in_sight(space, head, off, turn, far, not_these), f) if back > 0.3 else f


## Room behind the shoulder isn't enough: past the edge of a wall close behind you it would stand free, and you behind that wall
## (D-2026). So only as far as it still sees you.
func _in_sight(space: PhysicsDirectSpaceState3D, head: Vector3, off: float, turn: Basis, far: float, not_these: Array[RID]) -> float:
	var of := PackedVector3Array([head])     ## what must be seen of you: the middle and both shoulders. A wall beside you hides nothing of you
	for s: float in [signf(-off) * SHOULDER, signf(off) * SHOULDER]:
		if s != 0.0 and _sight(space, head, head + turn.x * s, not_these):
			of.append(head + turn.x * s)
	var from := head + turn.x * off
	if _whole(space, of, from + turn.z * far, not_these) or _post(space, head, from + turn.z * far, turn.x, not_these):
		return far
	var yes := 0.0
	var no := far
	for i in 5:
		var d := (yes + no) * 0.5
		if _whole(space, of, from + turn.z * d, not_these):
			yes = d
		else:
			no = d
	return yes


func _whole(space: PhysicsDirectSpaceState3D, of: PackedVector3Array, from: Vector3, not_these: Array[RID]) -> bool:
	for p in of:
		if not _sight(space, from, p, not_these):
			return false
	return true


## What hides you is only a post: free sight on both sides of it, where the edge of a wall has it only on one. Or it is right before
## the lens: then it isn't drawn (_past_a_post), if there is room on both sides of it. Who looks from inside a wall sees nothing of that wall.
func _post(space: PhysicsDirectSpaceState3D, head: Vector3, from: Vector3, x: Vector3, not_these: Array[RID]) -> bool:
	if _sight(space, from, head + x * NARROW, not_these) and _sight(space, from, head - x * NARROW, not_these):
		return true
	for s: float in [-0.7, 0.7]:
		if _inside(space, from + x * s, not_these, 0.02) or not _sight(space, from + x * s, head, not_these):
			return false
	return true


func _sight(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, not_these: Array[RID]) -> bool:
	_line.from = from
	_line.to = to
	_line.collision_mask = 1
	_line.exclude = not_these
	return space.intersect_ray(_line).is_empty()


## Through an open window it doesn't go: you would see yourself through a hole in somebody's house (D-2025). Wall below, above and on
## both sides at nearly the same distance is a window. A door has no wall below, a low wall none above.
func _before_window(space: PhysicsDirectSpaceState3D, from: Vector3, turn: Basis, far: float, not_these: Array[RID]) -> float:
	var near_ := INF
	var far_ := 0.0
	for side: Array in HOLE:
		var found := false
		for o: Vector2 in side:
			var at := from + turn.x * o.x + Vector3.UP * o.y
			_line.from = at
			_line.to = at + turn.z * far
			_line.collision_mask = 1 | LAYER
			_line.exclude = not_these
			var hit := space.intersect_ray(_line)
			if hit.is_empty():
				continue
			var d := at.distance_to(hit.position)
			if d < 0.05 or maxf(far_, d) - minf(near_, d) > 0.9:
				continue
			near_ = minf(near_, d)
			far_ = maxf(far_, d)
			found = true
			break
		if not found:
			return far
	return maxf(near_ - THICK, 0.0)


## The picture never shakes: not from a step, a shot, a blow, the breath or the wind (the owner, D-1997). It only leans when you lean.
func _hand() -> Basis:
	_steady = Basis(Vector3.BACK, -TILTS * peek)
	return _steady
