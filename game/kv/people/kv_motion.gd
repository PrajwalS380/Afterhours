class_name KvMotion
extends RefCounted
## Whole-body movement of real people (D-1977, chapter 73). Out of 106 recordings it picks, about ten times a second, the
## moment that fits best how the feet stand now, how fast the body goes and where it will be in 0.2, 0.4 and 0.7 s, and goes
## on from there softly. Feet that stand are held on their spot. Made by tools/kv/moves/library.py.
##
## The body still goes exactly where PlayerBody says; this says how it looks.

const DIR := "res://game/kv/people/moves/"
const FREE := "library"                  ## with empty hands: 106 recordings, every start, stop and turn
const RIFLE := "rifle"                   ## with a long gun: strides in eight directions, +z is where they look (chapter 75)
const AHEAD := [0.2, 0.4, 0.7]
static var SOFT := 0.14                      ## s: half of a jump between two moments is gone after this
const FAR := 0.84                        ## × the leg: no standing foot is farther from under the hips. Recorded people: 0.81
const TIPTOE := 1.05                     ## rad: higher nobody rises on the ball of a standing foot
static var STAY := 1.5
static var KEEP := 0.65
const WRONG := 60.0                      ## … and a ring of another speed: this × the square of how far off
const ASKEW := 60.0                      ## what it costs to take the steps of another way, per rad² beyond half the way to the next one (rifle)
const RING := 3.0                        ## what anything else costs more while one goes steadily on
static var SEARCH := 0.12                      ## s between two looks for a better moment
## Where things are in a row of the library.
const HIP := 3
const HIPS := 6
const CHEST := 10
const HEAD := 14
const ARMS := 18
const LOW := "crouch"                     ## the same, crouched
const FEET := 30                         ## for each: down, x, z, lift, roll, yaw
const GUN := 44                          ## with a long gun: its palm from between the shoulders, and the barrel's way

static var _books := {}                  ## name → everything of it, read once
var book := ""
var _other_book := false                 ## just changed: no moment of this one is shown yet
static var _lookers := PackedInt64Array()
static var _looks_at := -1
var _n := 0
var _ring := 0                    ## from this row on they are strides closed to a ring: for going steadily on
var _w := 0                       ## numbers a row
var _qw := 0
var _hz := 30.0
var _a: PackedFloat32Array
var _q: PackedFloat32Array
var _scale: PackedFloat32Array
var _clips: PackedInt32Array
var _order: PackedInt32Array
var _balls: PackedInt32Array
var _wide: PackedFloat32Array
var _mid: PackedFloat32Array
var _pace: PackedFloat32Array     ## log of how fast each recording goes, in legs a second
var _ways: PackedVector2Array            ## the way each recording goes, as the hips see it
var _of: PackedInt32Array         ## row → its recording

var leg := 0.84                          ## m, hip to ankle
var heading := 0.0                       ## where the hips point
var now: PackedFloat32Array              ## the row that is shown: the recorded one and what is left of the jump to it
var on := [true, true]                   ## the feet that are held
var spot := [Vector2.ZERO, Vector2.ZERO]
var foot_yaw := [0.0, 0.0]
var left := [0.3, 0.3]                   ## s until a foot in the air is down again
var air := [0.0, 0.0]                    ## s it has been in the air
var clip_speed := 0.0                    ## m/s of the recorded one
var at := -1.0
var jumps := 0                           ## for measuring

var low := [0.0, 0.0]                    ## m the ground under this foot is below that under the hips
var _tip := [0.0, 0.0]                   ## rad: a foot left behind rises farther onto its ball than the recorded one

var _gun := PackedFloat32Array([0, 0, 0, 0, 0, 0])      ## palm and barrel as last shown: they stay for whoever lays them aside softly (D-1996)
var _off: PackedFloat32Array
var _off_v: PackedFloat32Array
var _foot_off := [Vector2.ZERO, Vector2.ZERO]
var _foot_v := [Vector2.ZERO, Vector2.ZERO]
var _yaw_off := [0.0, 0.0]
var _there := [Vector2.INF, Vector2.INF]       ## where the recorded foot was a picture ago, and how fast it goes
var _there_v := [Vector2.ZERO, Vector2.ZERO]
var _since := 1.0
var _asked := Vector2.ZERO               ## the way ahead that was last looked for
var _acc := Vector2.ZERO
var _last_v := Vector2.ZERO
var _spin := 0.0
var _aim := 0.0
var _here := Vector2.ZERO
var _warp := 0.0
var _long := 1.0
var _rate := 1.0


static func ready() -> void:
	for b: String in [FREE, RIFLE, LOW]:
		_read(b)


static func has(which: String) -> bool:
	return not _read(which).is_empty()


static func _read(which: String) -> Dictionary:
	if _books.has(which):
		return _books[which]
	_books[which] = KvWarm.got("motion/" + which, _fetch.bind(which))
	return _books[which]


## From the disk. Touches nothing that others use: KvWarm does it in the background.
static func _fetch(which: String) -> Dictionary:
	var f := FileAccess.open(DIR + which + ".bin", FileAccess.READ)
	if f == null:
		return {}
	var h := f.get_buffer(32).to_int32_array()
	var b := {"_ring": h[0], "_n": h[1], "_w": h[2], "_qw": h[3], "_hz": float(h[7])}
	var w := h[2]
	b._scale = f.get_buffer(h[3] * 4).to_float32_array()
	b._clips = f.get_buffer(h[4] * 8).to_int32_array()
	b._order = f.get_buffer(h[6] * 4).to_int32_array()
	b._balls = f.get_buffer(h[5] * 8).to_int32_array()
	b._wide = f.get_buffer(h[5] * 4).to_float32_array()
	b._mid = f.get_buffer(h[5] * h[3] * 4).to_float32_array()
	var a := _full(f.get_buffer(h[1] * w * 2), w)
	b._a = a
	b._q = _full(f.get_buffer(h[1] * h[3] * 2), h[3])
	var of := PackedInt32Array()
	of.resize(h[1])
	var pace := PackedFloat32Array()
	pace.resize(h[4])
	var ways := PackedVector2Array()
	ways.resize(h[4])
	var clips: PackedInt32Array = b._clips
	for c in h[4]:
		var far := 0.0
		var to := Vector2.ZERO
		for i in clips[c * 2 + 1]:
			var o := (clips[c * 2] + i) * w
			far += Vector2(a[o], a[o + 1]).length()
			to += Vector2(a[o], a[o + 1])
			of[clips[c * 2] + i] = c
		pace[c] = log(maxf(far / clips[c * 2 + 1], 0.3))
		ways[c] = to.normalized()
	b._of = of
	b._pace = pace
	b._ways = ways
	return b


## Another set of movements from now on; what is shown goes over into it softly.
func use(which: String) -> void:
	if which == book:
		return
	var b := _read(which)
	if b.is_empty():
		return
	book = which
	for k: String in b:
		set(k, b[k])
	_other_book = at >= 0.0
	at = -1.0
	now.resize(_w)
	_off.resize(_w)
	_off_v.resize(_w)


## Half numbers to whole ones, by the picture code: in a blink instead of a second.
static func _full(b: PackedByteArray, w: int) -> PackedFloat32Array:
	var p := Image.create_from_data(w / 4, b.size() / (w * 2), false, Image.FORMAT_RGBAH, b)
	p.convert(Image.FORMAT_RGBAF)
	return p.get_data().to_float32_array()


## Takes over from feet that are somewhere.
func begin(pos: Vector3, facing: float, v: Vector3, s0: Vector3, s1: Vector3, y0: float, y1: float) -> void:
	at = -1.0
	use(FREE)
	_other_book = false
	heading = facing
	_aim = facing
	_spin = 0.0
	spot = [Vector2(s0.x, s0.z), Vector2(s1.x, s1.z)]
	foot_yaw = [y0, y1]
	on = [true, true]
	_acc = Vector2.ZERO
	_last_v = Vector2(v.x, v.z)
	now.resize(_w)
	now.fill(0.0)
	_off.resize(_w)
	_off.fill(0.0)
	_off_v.resize(_w)
	_off_v.fill(0.0)
	_foot_off = [Vector2.ZERO, Vector2.ZERO]
	_foot_v = [Vector2.ZERO, Vector2.ZERO]
	_yaw_off = [0.0, 0.0]
	_tip = [0.0, 0.0]
	low = [0.0, 0.0]
	at = -1.0
	_since = 1.0
	_warp = 0.0
	_long = 1.0


## A foot that is in the air already goes on from there.
func take(i: int, f: KvSteps.Foot, pos: Vector3) -> void:
	now[FEET + 6 * i + 3] = f.lift / leg
	now[FEET + 6 * i + 4] = f.roll
	on[i] = f.planted


## Looking is the dear part: two people a picture, the others a picture later (D-1981).
func _may_look() -> bool:
	if _looks_at != Engine.get_process_frames():
		_looks_at = Engine.get_process_frames()
		_lookers.clear()
	return _lookers.size() < 2 or get_instance_id() in _lookers


## `way`: where the hips should point.
func step(dt: float, pos: Vector3, way: float, velocity: Vector3) -> void:
	var p := Vector2(pos.x, pos.z)
	var v := Vector2(velocity.x, velocity.z)
	_acc = _acc.lerp((v - _last_v) / dt, 1.0 - exp(-14.0 * dt))
	_last_v = v
	_here = p
	_spin = lerpf(_spin, wrapf(way - _aim, -PI, PI) / dt, 1.0 - exp(-12.0 * dt))
	_aim = way
	var before := heading
	heading = lerp_angle(heading, way, 1.0 - exp(-11.0 * dt))
	heading = before + clampf(wrapf(heading - before, -PI, PI), -11.0 * dt, 11.0 * dt)
	# where they will be: speeding up or braking goes on for a moment, turning too
	var ahead: Array[Vector2] = []
	for s: float in AHEAD:
		var t := 0.18 * (1.0 - exp(-s / 0.18))
		ahead.append(v * s + (_acc * (s - t) * 0.18).limit_length(1.3 * s))
	_since += dt
	var sudden := ahead[2].distance_to(_asked) > 0.55 * leg
	var need := at < 0.0 or _rest() < 2.0 or _since > SEARCH * 1.8
	if need or (_since >= SEARCH or sudden and _since > 0.045) and _may_look():
		if get_instance_id() not in _lookers:
			_lookers.append(get_instance_id())
		_since = 0.0
		_asked = ahead[2]
		_look(p, v, ahead)
	# the recorded one goes on, a little faster or slower, as the body does
	var row := _row_at(at)
	var cv := Vector2(row[0], row[1]) * leg
	clip_speed = cv.length()
	var speed := v.length()
	if clip_speed > 0.35 and speed > 0.25:
		var more := speed / clip_speed            # quicker steps and longer ones: walking half and half, running mostly longer
		_rate = lerpf(_rate, clampf(pow(more, lerpf(0.5, 0.45, smoothstep(2.0, 4.0, speed))), 0.75, 1.28), 1.0 - exp(-12.0 * dt))
		_long = lerpf(_long, clampf(speed / (clip_speed * _rate), 0.6, 1.45), 1.0 - exp(-12.0 * dt))
		if more > 1.85:                           # nobody was recorded running backwards: the same steps, much quicker
			_rate = lerpf(_rate, minf(more / 1.05, 2.4), 1.0 - exp(-12.0 * dt))
			_long = minf(_long, 1.05)
		var mine := _in(v)
		var turn := wrapf(atan2(mine.x, mine.y) - atan2(cv.x, cv.y), -PI, PI)
		_warp = lerpf(_warp, clampf(turn, -0.9, 0.9) if absf(turn) < 1.5 else 0.0, 1.0 - exp(-10.0 * dt))
	else:
		_rate = lerpf(_rate, 1.0, 1.0 - exp(-12.0 * dt))
		_long = lerpf(_long, 1.0, 1.0 - exp(-12.0 * dt))
		_warp = lerpf(_warp, 0.0, 1.0 - exp(-10.0 * dt))
	at = _on(at, dt * _hz * _rate)
	row = _row_at(at)
	_fade(dt)
	for i in _w:
		now[i] = row[i] + _off[i]
	if armed():
		_gun = now.slice(GUN, GUN + 6)
	for i in 2:
		_foot(i, dt, p, row)


func _rest() -> float:
	return _last(at) - at if at < _ring else INF


## So many pictures on: a ring goes round, anything else ends.
func _on(from: float, by: float) -> float:
	if from < _ring:
		return minf(from + by, _last(from))
	var c := _of[int(from)]
	return _clips[c * 2] + fposmod(from + by - _clips[c * 2], float(_clips[c * 2 + 1]))


func _last(x: float) -> float:
	var c := _of[int(x)]
	return _clips[c * 2] + _clips[c * 2 + 1] - 1.001


## World → as the hips see it: x to the left, y ahead.
func _in(v: Vector2) -> Vector2:
	var c := cos(heading)
	var s := sin(heading)
	return Vector2(v.x * c - v.y * s, v.x * s + v.y * c)


func _out(v: Vector2) -> Vector2:
	var c := cos(heading)
	var s := sin(heading)
	return Vector2(v.x * c + v.y * s, -v.x * s + v.y * c)


func _row_at(x: float) -> PackedFloat32Array:
	var i := int(x)
	var k := x - i
	var out := _a.slice(i * _w, i * _w + _w)
	var c_ := _of[i]
	var b := (i + 1 if i + 1 < _clips[c_ * 2] + _clips[c_ * 2 + 1] else _clips[c_ * 2]) * _w
	for c in _w:
		out[c] += (_a[b + c] - out[c]) * k
	return out


## Where the recorded foot would be now, in the world.
func _told(i: int, p: Vector2, row: PackedFloat32Array) -> Vector2:
	var f := FEET + 6 * i
	var w := Vector2(row[f + 1], row[f + 2]) * leg
	w = w.rotated(-_warp)
	if _long != 1.0:                       # longer or shorter steps along the way that is gone
		var d := _in(_last_v)
		if d.length() > 0.2:
			d = d.normalized()
			w += d * w.dot(d) * (_long - 1.0)
	return p + _out(w)


func _foot(i: int, dt: float, p: Vector2, row: PackedFloat32Array) -> void:
	var f := FEET + 6 * i
	var there := _told(i, p, row)
	var told_yaw := heading + row[f + 5]
	var down := row[f] > 0.5
	var k := 2.0 / SOFT * 0.84
	var more := 0.0
	if on[i]:
		var gone := _apart(i, p)
		if gone.dot(_last_v) < 0.0:
			while more + maxf(row[f + 4], 0.0) < TIPTOE and _strained(i, gone.length(), maxf(row[f + 4], 0.0) + more):
				more += 0.05
	_tip[i] = lerpf(_tip[i], more, 1.0 - exp(-(34.0 if more > float(_tip[i]) else 12.0) * dt))
	if (_there[i] as Vector2).is_finite():
		_there_v[i] = (there - (_there[i] as Vector2)) / dt
	_there[i] = there
	if on[i]:
		var away := _apart(i, p)
		if not down or _strained(i, away.length(), maxf(TIPTOE, row[f + 4])) and _stays(i, away, maxf(TIPTOE, row[f + 4])) or there.distance_to(spot[i]) > (0.42 if on[1 - i] else 0.75) * leg:      # … or too far from the recorded place; the only one that holds you stays longer
			on[i] = false
			air[i] = 0.0
			_off[f + 3] -= now[f + 3]              # it rises from the ground, even if the recorded one is up already
			now[f + 3] = 0.0
			_foot_off[i] = spot[i] - there
			_foot_v[i] = -(_there_v[i] as Vector2)
			_yaw_off[i] = wrapf(foot_yaw[i] - told_yaw, -PI, PI)
	elif down and air[i] > 0.12 and ((_foot_off[i] as Vector2).length() < 0.16 * leg or air[i] > 0.3):
		var away := _apart(i, p)                # what was lifted because it was too far behind has to come along first
		on[i] = not (_strained(i, away.length() * 1.12, maxf(TIPTOE, row[f + 4])) and away.dot(_last_v) < 0.0)
	if on[i]:
		left[i] = 0.0
		var wrung := wrapf(told_yaw - foot_yaw[i], -PI, PI)            # who turns over a standing foot turns it on its ball
		if absf(wrung) > 0.55:
			foot_yaw[i] = wrapf(foot_yaw[i] + signf(wrung) * minf(absf(wrung) - 0.55, 14.0 * dt), -PI, PI)
		return
	if air[i] > 0.0:                          # a critically damped spring takes the rest of the difference away; not yet in the picture it leaves the ground
		var o: Vector2 = _foot_off[i]
		var ov: Vector2 = _foot_v[i]
		var e := exp(-k * dt)
		var j := ov + o * k
		_foot_off[i] = (o + j * dt) * e
		_foot_v[i] = (ov - j * k * dt) * e
		_yaw_off[i] *= exp(-9.0 * dt)
	air[i] += dt
	var s := there + (_foot_off[i] as Vector2) - p
	var far := s.length()                     # as far as the leg reaches with the foot that high, and softly up to there
	var most := _reaches(i, roll(i), maxf(row[f + 3], 0.0) + 0.05) - 0.04 * leg if s.dot(_last_v) < 0.0 else leg * FAR
	var from := most * lerpf(1.0, 0.85, smoothstep(0.0, 0.12, air[i]))
	if far > from:
		s *= (from + (most - from) * (1.0 - exp(-(far - from) / maxf(most - from, 0.001)))) / far
	spot[i] = p + s
	foot_yaw[i] = told_yaw + _yaw_off[i]
	left[i] = 0.5
	for n in 16:
		var x := int(_on(at, n))
		if at < _ring and int(at) + n > _last(at) or _a[x * _w + f] > 0.5:
			left[i] = n / _hz
			break


## From under its own hip joint to the foot: a foot left behind on the other side is farther than from the middle.
func _apart(i: int, p: Vector2) -> Vector2:
	return spot[i] - p - _out(Vector2(0.12 * leg * (1.0 - 2.0 * i), 0.0))


## Would this standing foot pull the hips down? Real people lift it before that.
func _strained(i: int, away: float, rolled: float) -> bool:
	return away > _reaches(i, rolled, 0.0)


## … and still in a tenth of a second? One that has just come down ahead comes nearer by itself, in a tight turn it doesn't.
func _stays(i: int, away: Vector2, rolled: float) -> bool:
	return away.dot(_last_v) < 0.0 or _strained(i, away.length() - 0.02 * leg, rolled) or _strained(i, (away - _last_v * 0.1 - _acc * 0.005).length(), rolled)


## m along the ground to where the foot may be: turned over its ball the ankle is higher and nearer.
func _reaches(i: int, rolled: float, up: float) -> float:
	var r := maxf(rolled, 0.0)
	var heel := 0.10 * cos(r) + 0.16 * sin(r)                      # the ankle above the ground, in legs
	var ahead := 0.16 * (1.0 - cos(r)) + 0.10 * sin(r)             # and nearer to them as it rolls over the ball
	var high := 1.1 * now[HIP + 1] - 0.02 + float(low[i]) / leg - heel - up      # the hips may give two hundredths
	return leg * minf(FAR, sqrt(maxf(1.0 - high * high, 0.0)) + ahead * _back(i))


## 1 = the foot is behind the body as its toes point, −1 = before it: there rolling over the ball takes the ankle farther away.
func _back(i: int) -> float:
	var a: Vector2 = spot[i] - _here
	return -a.normalized().dot(Vector2(sin(foot_yaw[i]), cos(foot_yaw[i]))) if a.length() > 0.02 else 1.0


func _fade(dt: float) -> void:
	var k := 2.0 / SOFT * 0.84
	var e := exp(-k * dt)
	for i in _w:
		var o := _off[i]
		var v := _off_v[i]
		if o == 0.0 and v == 0.0:
			continue
		var j := v + o * k
		_off[i] = (o + j * dt) * e
		_off_v[i] = (v - j * k * dt) * e


func _look(p: Vector2, v: Vector2, ahead: Array[Vector2]) -> void:
	var q := PackedFloat32Array()
	q.resize(_qw)
	var me := int(at) if at >= 0.0 else -1
	for i in 2:
		var w := _in(spot[i] - p) / leg
		q[6 * i] = w.x
		q[6 * i + 1] = maxf(now[FEET + 6 * i + 3], 0.0) if not on[i] else 0.0
		q[6 * i + 2] = w.y
		var g := _in(-v) / leg
		if on[i] or me < 0:
			q[6 * i + 3] = g.x
			q[6 * i + 5] = g.y
		else:
			for c in 3:
				q[6 * i + 3 + c] = _q[me * _qw + 6 * i + 3 + c] / _scale[6 * i + 3 + c]
	var g := _in(v) / leg
	q[12] = g.x
	q[13] = g.y
	var back := wrapf(_aim - heading, -PI, PI)
	for s in 3:
		var w := _in(ahead[s]) / leg
		var y := back * (1.0 - exp(-11.0 * float(AHEAD[s]))) + clampf(_spin * minf(float(AHEAD[s]), 0.25), -1.2, 1.2)
		q[14 + 4 * s] = w.x
		q[15 + 4 * s] = w.y
		q[16 + 4 * s] = sin(y)
		q[17 + 4 * s] = cos(y)
	for c in _qw:
		q[c] *= _scale[c]
	var best := INF
	var row := -1
	var steady := RING if _acc.length() < 0.8 and absf(back) < 0.2 and absf(_spin) < 0.4 and v.length() > 0.3 else 0.0
	if me >= 0 and _rest() > 3.0:                     # going on is worth something: every jump can be seen a little
		# … but not at the wrong speed: whoever walks faster and faster has to run at last
		var off := absf(log(maxf(v.length(), 0.3) / maxf(Vector2(_a[me * _w], _a[me * _w + 1]).length() * leg, 0.3))) if steady > 0.0 else 0.0
		best = maxf(_cost(q, me) + (steady if me < _ring else 0.0) - STAY * clampf(1.5 - 6.0 * off, 0.0, 1.0), 0.0) * lerpf(1.0, KEEP, clampf(1.5 - 6.0 * off, 0.0, 1.0))
		row = me
	var pace := log(maxf(v.length() / leg, 0.3))      # the right ring is the one of this speed: no jog for who walks fast
	if me >= 0 and _ring == 0 and steady > 0.0:       # all go round here: the one that is shown is measured like the others
		best += WRONG * pow(maxf(absf(_pace[_of[me]] - pace) - 0.12, 0.0), 2.0)
	# straight ahead means straight ahead, from the first step on: who sets off must not take the steps of somebody who goes askew (D-2003)
	var askew := PackedFloat32Array()
	askew.resize(_ways.size())
	if _ring == 0 and g.length() > 0.2:
		var to := _in(ahead[2]).normalized()
		for c in _ways.size():
			askew[c] = ASKEW * pow(maxf(absf(to.angle_to(_ways[c])) - 0.45, 0.0), 2.0)
		if me >= 0:
			best += askew[_of[me]]
	# the balls of like moments, nearest first; one that can't hold anything better isn't opened
	var k := _wide.size()
	var order := PackedVector2Array()
	order.resize(k)
	for b in k:
		var d := 0.0
		var o := b * _qw
		for c in 26:
			var x := q[c] - _mid[o + c]
			d += x * x
		order[b] = Vector2(sqrt(d) - _wide[b] * 0.8, b)
	order.sort()
	for o in order:
		if o.x > 0.0 and o.x * o.x >= best:
			break
		var b := int(o.y)
		var s := _balls[b * 2]
		for n in _balls[b * 2 + 1]:
			var x := _order[s + n]
			var base := x * _qw
			var d := steady if x < _ring else (WRONG * pow(maxf(absf(_pace[_of[x]] - pace) - 0.12, 0.0), 2.0) if steady > 0.0 else 0.0)
			d += askew[_of[x]]
			for c in 26:
				var e := q[c] - _q[base + c]
				d += e * e
				if d >= best:
					break
			if d < best:
				best = d
				row = x
	if row == me or me >= 0 and _of[row] == _of[me] and absi(row - me) < 7:
		return
	jumps += 1
	var old := now.duplicate()
	var first := me < 0 and not _other_book
	_other_book = false
	var from := at
	at = float(row)
	var new := _row_at(at)
	if me >= 0:                                       # not only the place but the speed goes on
		var was := _row_at(_on(from, 1.0))
		var goes := _row_at(from)
		var will := _row_at(_on(at, 1.0))
		for i in range(3, _w):
			_off_v[i] += clampf((was[i] - goes[i]) - (will[i] - new[i]), -0.4, 0.4) * _hz
	for i in range(0 if first else 3, FEET):
		_off[i] = old[i] - new[i] if not first else 0.0
	if armed():                                        # and the gun goes over from where it was, like hips and arms
		for i in 6:
			_off[GUN + i] = _gun[i] - new[GUN + i] if _gun[5] != 0.0 or _gun[3] != 0.0 else 0.0
	for s: int in ([] if first else [HIPS, CHEST, HEAD]):                # the same turn can be said in two ways: take the near one
		var d := 0.0
		for c in 4:
			d += old[s + c] * new[s + c]
		if d < 0.0:
			for c in 4:
				_off[s + c] = -old[s + c] - new[s + c]
				_off_v[s + c] = 0.0
	for i in 2:
		var f := FEET + 6 * i
		for c in [3, 4]:
			_off[f + c] = old[f + c] - new[f + c]
		var there := _told(i, p, new)
		_there[i] = Vector2.INF
		var ahead_ := _row_at(_on(at, 1.0))
		var w := (_told(i, p + v / _hz, ahead_) - there) * _hz
		if not on[i]:
			_foot_v[i] = (_foot_v[i] as Vector2) + (_there_v[i] as Vector2) - w
			_foot_off[i] = (spot[i] as Vector2) - there
			_yaw_off[i] = wrapf(foot_yaw[i] - heading - new[f + 5], -PI, PI)
		_there_v[i] = w


func _cost(q: PackedFloat32Array, x: int) -> float:
	var d := 0.0
	for c in 26:
		var e := q[c] - _q[x * _qw + c]
		d += e * e
	return d


func turn_of(s: int) -> Basis:
	return Basis(Quaternion(now[s], now[s + 1], now[s + 2], now[s + 3]).normalized())


func hip() -> Vector3:
	return Vector3(now[HIP] * leg, now[HIP + 1], now[HIP + 2] * leg)


func arm(i: int) -> Vector3:
	return Vector3(now[ARMS + 3 * i], now[ARMS + 3 * i + 1], now[ARMS + 3 * i + 2]).normalized()


func armed() -> bool:
	return book == RIFLE or book == LOW


## The palm at the trigger, from between the shoulders, m: x to the left, z where they look.
func palm() -> Vector3:
	return Vector3(_gun[0], _gun[1], _gun[2]) * leg


func barrel() -> Vector3:
	var w := Vector3(_gun[3], _gun[4], _gun[5])
	return w.normalized() if w.length() > 0.01 else Vector3.BACK


func lift(i: int) -> float:
	return maxf(now[FEET + 6 * i + 3], 0.0) * leg if not on[i] else 0.0


func roll(i: int) -> float:
	return now[FEET + 6 * i + 4] + float(_tip[i])
