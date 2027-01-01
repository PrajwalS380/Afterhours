class_name KvEye
extends Camera3D
## The camera of Kaalvansh (chapter 25): a person holds it. Behind one shoulder, or from the eyes; it has weight, comes
## a little late, breathes, and never goes into a wall. Nothing shakes without a cause.

const BACK := 4.3                        ## m behind you: you take up a third of the picture's height, the rest is the place and who is in it (D-1871)
const SIDE := 0.56
const UP := 1.84
const CLOSER := 2.25                     ## m it comes nearer when you run: you see the back work (D-1983)
const POST := 1.25                       ## m before the lens where a post is left out
const PLAIN_NEAR := 0.05
const TILTS := 0.26                       ## rad the picture tilts for who leans: 15°
const NEARER := 1.25                     ## m it comes nearer in a fight
const POINTS := 1.55                     ## m it comes nearer while your gun is up: you see it work (D-1994)
const ROOM := 2.2                        ## m behind you inside a house: over the shoulder, above the furniture (chapter 71)
const OVER_IT := 2.6                     ## m, to see what the hands do
const LATE_S := 0.06
const THICK := 0.16                      ## m the camera keeps from walls
const AHEAD := [0.0, 0.15, 0.32, 0.50, 0.70]   ## s: it looks where walls will be, so it comes in softly before they are there (D-1952)
const COMES := 6.0                       ## m/s it comes in at most for what it saw in time
const INTO := 0.03                       ## m of THICK it may use up on the way
const LAGS := 0.14                       ## s the soft movement itself is late
const NARROW := 0.42                     ## m to both sides: a post or a rope this thin passes through the picture, it isn't dodged
const LAYER := 1 << 19                   ## things only the camera feels
const HAND := 0.0035                     ## rad of a steady hand's movement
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
var shakes := 1.0
var breathes := true
var rushes := true
var calm := false                        ## no hand movement (chapter 23: motion sickness)
var rush := 0.0                          ## 0…1: you run. Low, wide, and every step is felt (chapter 58)
var fight := 0.0                         ## 0…1: beside your shoulder, low and near
var aside := 0.0                         ## 0…1: farther out over the shoulder and higher, to see what the hands do
var room := 0.0                          ## 0…1: you're inside a house
var closer := 0.0                        ## 0…1: a longer lens for a wide view
var _at := Vector3.INF
var _ears := AudioListener3D.new()       ## you hear from where you stand, not from where the picture is taken
var _far := BACK
var _far_v := 0.0
var _off := 0.0                          ## m to the side, now
var _off_v := 0.0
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
var _other := false                      ## it looks over the other shoulder, because a wall is behind this one
var _over := 0.0
var _tight := 0.0
var _room_v := 0.0
var sights := false                      ## over the sights of a gun: into the eyes at once, a longer lens
var lens := 46.0                         ## degrees over the sights
var aim := 0.0                           ## 0…1 over the sights: the gun says it, so hand, picture and lens move as one (D-1865)
var _lens := FOV                         ## degrees from behind
var _knock := Vector2.ZERO
var aside_look := Vector2.ZERO           ## rad: you look elsewhere while your feet keep their way (the small eye button)
var _foot := Vector3.ZERO                ## rad up, aside, round: what each landing of a foot leaves in the picture
var _foot_v := Vector3.ZERO
var _shot := Vector3.ZERO                ## the same for your own shots: quicker, and gone in a fifth of a second
var _shot_v := Vector3.ZERO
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
	calm = bool(Settings.reduced_motion())
	shakes = float(KvPrefs.v("shake"))
	breathes = bool(KvPrefs.v("breath"))
	rushes = bool(KvPrefs.v("rush"))


## A blow: 1.5 degrees at most, and back at once. `way`: x right, y down, in the picture.
func knock(way: Vector2, much := 1.0) -> void:
	if not calm:
		_knock = (_knock + way.limit_length(1.0) * 0.026 * much).limit_length(0.026)


## A foot came down. `side` 1 left, −1 right; `speed` m/s. So the picture goes with the real steps, never by a clock.
func stepped(side: float, speed: float) -> void:
	if calm or aim > 0.5:
		return
	var k := (0.16 * smoothstep(0.2, 1.0, speed) + 0.84 * smoothstep(1.5, 6.0, speed)) * shakes * (1.0 - aim)
	_foot_v += Vector3(-0.50, 0.26 * side, 0.20 * side) * k * (1.0 if rushes else 0.5)


## Your own gun went off. Only the picture jumps: where the shot goes is said by aims(), and that stays calm (D-1986).
func shot(hard: float) -> void:
	if calm:
		return
	var k := clampf(0.60 + 0.14 * hard, 0.6, 1.5) * shakes * lerpf(3.1, 0.28, aim)      # from behind you see far more of it than over the sights (D-1994)
	_shot_v += Vector3(randf_range(0.55, 0.95), randf_range(0.45, 0.85) * (1.0 if randf() < 0.5 else -1.0), randf_range(-0.55, 0.55)) * k


func _init() -> void:
	far = FAR
	add_child(_ears)


## `head` stays the place your ears are at, however far back the picture is taken.
func _hear(head: Vector3) -> void:
	if current and not _ears.is_current():
		_ears.make_current()
	_ears.position = to_local(head)


## `feet`: where the person stands; `head`: the eyes in the world; `out` 0…1 out of breath.
func follow(feet: Vector3, head: Vector3, low: float, out: float, dt: float, not_these: Array[RID] = []) -> void:
	_t += dt
	_knock *= exp(-11.0 * dt)
	var parts := ceili(minf(dt, 0.1) / 0.008)
	for _i in parts:                         # up and down with each foot, to the side with every other
		var h := minf(dt, 0.1) / parts
		_foot_v += (-_foot * Vector3(330.0, 120.0, 120.0) - _foot_v * Vector3(13.0, 8.0, 8.0)) * h
		_foot += _foot_v * h
		_shot_v += (-_shot * 2900.0 - _shot_v * 30.0) * h
		_shot += _shot_v * h
	_points = lerpf(_points, 1.0 if pointing else 0.0, 1.0 - exp(-(5.0 if pointing else 2.0) * dt))
	_fight = lerpf(_fight, fight, 1.0 - exp(-3.5 * dt))
	_aside = lerpf(_aside, aside, 1.0 - exp(-4.0 * dt))
	var r := KvGun.glide(_room, _room_v, room, 2.7, dt)      # soft at both ends: a doorway is no jump
	_room = r.x
	_room_v = r.y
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
		global_transform = Transform3D(turn * _hand(out), head)
		fov = zoom(fov_own, lens, aim)
		_true = turn * _steady
		_hear(head)
		return
	_rush = lerpf(_rush, rush if rushes else 0.0, 1.0 - exp(-2.2 * dt))
	var want := feet + Vector3.UP * (UP + high - 0.55 * low + 0.22 * _aside + 0.10 * _rush - 0.02 * _fight - 0.34 * _tight)
	_at = want if not _at.is_finite() or _at.distance_to(want) > 3.0 else _at.lerp(want, late)
	var space := get_world_3d().direct_space_state
	_side = lerpf(_side, (SIDE * off_side + 0.14 * _fight + 0.24 * _aside) * lerpf(shoulder, signf(peek) if peek != 0.0 else shoulder, absf(peek)) + 0.10 * peek, 1.0 - exp(-7.0 * dt))
	var jumped := not _last.is_finite() or _last.distance_to(feet) > 3.0
	var soft := 1.0 - exp(-14.0 * dt)
	_go = Vector3.ZERO if jumped else _go.lerp((feet - _last) / maxf(dt, 0.001), soft)
	_yaw_v = 0.0 if jumped else lerpf(_yaw_v, wrapf(yaw - _yaw_was, -PI, PI) / maxf(dt, 0.001), soft)
	_last = feet
	_yaw_was = yaw
	var side := _beside(space, _at, turn.x * signf(_side), absf(_side), not_these) * signf(_side)
	var most := lerpf((BACK - maxf(maxf(NEARER * _fight, POINTS * _points), CLOSER * _rush)) * stand - OVER_IT * _aside, minf(ROOM, BACK * stand) - 0.6 * _aside, _room)
	# a wall close behind this shoulder: over the other one, until there is room again (D-1984)
	if not jumped and _room < 0.5 and aim <= 0.0:
		var here := _past(space, _at, side, turn, most, not_these)
		if _other:
			_other = here < most * 0.85
		elif here < most * 0.55:
			var there := -signf(_side) * _beside(space, _at, -turn.x * signf(_side), absf(_side), not_these)
			_other = _past(space, _at, there, turn, most, not_these) > here + 0.8
		_over = move_toward(_over, 1.0 if _other else 0.0, dt * 4.5)
	else:
		_other = false
		_over = move_toward(_over, 0.0, dt * 4.5)
	if _over > 0.0:
		var there := -signf(_side) * _beside(space, _at, -turn.x * signf(_side), absf(_side), not_these)
		side = lerpf(side, there, smoothstep(0.0, 1.0, _over))
	var o := KvGun.glide(_off, _off_v, side, 16.0, dt)
	_off = side if jumped else o.x
	_off_v = 0.0 if jumped else o.y
	if absf(_off) > absf(side) + INTO and not jumped and (_over <= 0.0 or _over >= 1.0):      # out of a wall quickly; on the way to the other shoulder it isn't in one
		o = KvGun.glide(_off, _off_v, side, 48.0, dt)
		_off = o.x
		_off_v = o.y
	var far := most
	var wall := most
	for t: float in AHEAD:
		var then := Basis(Vector3.UP, clampf(_yaw_v * t, -1.2, 1.2)) * turn
		var at := _at + _go * t
		var s := signf(side) if side != 0.0 else signf(_side)
		var by := absf(side) if t == 0.0 else _beside(space, at, then.x * s, absf(_side), not_these)
		var free := _past(space, at, by * s, then, most, not_these)
		wall = free if t == 0.0 else wall
		far = minf(far, free + COMES * maxf(t - LAGS, 0.0))
	var f := KvGun.glide(_far, _far_v, far, 14.0 if far < _far else 5.0, dt)      # in quickly, out slowly, never at once
	_far = far if jumped else f.x
	if _far > wall + INTO and not jumped:    # it wasn't foreseen: there in four pictures, not in one
		f = KvGun.glide(_far, _far_v, wall, 48.0, dt)
		_far = f.x
		_far_v = f.y
	_far_v = 0.0 if jumped else f.y
	_tight = lerpf(_tight, smoothstep(2.0, 0.9, _far) * (1.0 - _room), 1.0 - exp(-5.0 * dt))      # no room anywhere: lower, so that you still see your back and not only your head
	var pivot := _at + turn.x * _off
	global_transform = Transform3D(turn * _hand(out), pivot + turn.z * _far)
	_lens = lerpf(_lens, lerpf(lerpf(fov_behind, 40.0, closer), fov_behind + 2.0, _rush), 1.0 - exp(-2.5 * dt))
	fov = zoom(lerpf(_lens, fov_own, smoothstep(0.0, 1.0, inside)), lens, aim)
	if k > 0.0:
		global_position = global_position.lerp(head, k) + turn.x * signf(_side) * PAST * sin(PI * minf(aim, 1.0)) * (1.0 - pow(aim, 6.0)) * (1.0 - smoothstep(0.0, 1.0, inside))
	_past_a_post(space, turn, k, not_these)
	_true = turn * _steady
	_hear(head)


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


## You see with your own eyes: no shoulder in the picture.
func own() -> bool:
	return inside >= 1.0 or aim > 0.97


func _free(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, far: float, not_these: Array[RID], thick := THICK) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = thick
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = way * far
	q.collision_mask = 1 | LAYER
	q.exclude = not_these
	var r := space.cast_motion(q)
	return far * r[0] if not r.is_empty() else far


func _inside(space: PhysicsDirectSpaceState3D, at: Vector3, not_these: Array[RID]) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = THICK * 0.9
	q.shape = s
	q.transform.origin = at
	q.collision_mask = 1 | LAYER
	q.exclude = not_these
	return not space.intersect_shape(q, 1).is_empty()


## A little less than up to the thing beside the shoulder: whoever touches it finds no way back from there.
func _beside(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, far: float, not_these: Array[RID]) -> float:
	var f := _free(space, from, way, far, not_these)
	return f if f >= far - 0.001 else maxf(f - 0.05, 0.0)


## How far back it can stand. What is as thin as a post may pass between you and it.
func _past(space: PhysicsDirectSpaceState3D, head: Vector3, off: float, turn: Basis, far: float, not_these: Array[RID]) -> float:
	var from := head + turn.x * off
	var f := _free(space, from, turn.z, far, not_these)
	if f < 0.005:                            # begins inside something thin beside the shoulder: that isn't behind you
		f = _free(space, head + turn.x * off * 0.4, turn.z, far, not_these)
	if f >= far - 0.01:
		return f
	# When it still sees the head past the edge of something, it needn't come in.
	var to := from + turn.z * far - head
	if _free(space, head, to.normalized(), to.length(), not_these) >= to.length() - 0.01:
		return far
	var close := far - f < 0.84              # it stands where the camera would: then it isn't drawn (_past_a_post), and nobody jumps out of its way
	var along := 1.2 if close else minf(1.2, far - f + 0.35)
	for s: float in [-NARROW, NARROW]:
		var at := from + turn.z * maxf(f - 0.35, 0.0) + turn.x * s
		if _inside(space, at, not_these):    # beside a wall: whoever starts inside one feels nothing of it
			return f
		if _free(space, at, turn.z, along, not_these) < along - 0.01:
			return f                         # wide: a wall
	if close:
		return far
	var behind := from + turn.z * far        # and is there room behind it?
	var back := _free(space, behind, -turn.z, far - f, not_these)
	return far if back > 0.3 else f


func jumps() -> Basis:
	var j := _foot + _shot
	return Basis(Vector3.RIGHT, j.x) * Basis(Vector3.BACK, j.y) * Basis(Vector3.UP, j.z)


func _hand(out: float) -> Basis:
	_steady = Basis.IDENTITY
	if calm:
		return Basis.IDENTITY
	var struck := Basis(Vector3.RIGHT, -_knock.y * shakes) * Basis(Vector3.BACK, -_knock.x * shakes)
	var a := HAND * (1.0 + 3.0 * out) * (1.0 if breathes else 0.0)
	struck *= Basis(Vector3.BACK, -TILTS * peek)
	var breath := Basis(Vector3.RIGHT, a * (sin(_t * 1.1) * 0.6 + sin(_t * 2.7 + 1.0) * 0.3 + sin(_t * lerpf(1.6, 5.0, out)) * out)) \
		* Basis(Vector3.UP, a * (sin(_t * 0.8 + 2.0) * 0.6 + sin(_t * 1.9) * 0.3))
	_steady = struck * breath
	return struck * jumps() * breath
