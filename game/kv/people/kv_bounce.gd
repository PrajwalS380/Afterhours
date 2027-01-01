class_name KvBounce
extends RefCounted
## Something with weight on a soft spring (chapter 74): a pack on the back, a gun on its strap, shoulders, a head. It stays
## behind when what carries it starts, goes on when that stops, and swings out. Nothing here is a repeated movement: it is
## only ever driven by how the body really moves.

var hz := 3.0                            ## how often it swings in a second, left alone
var soft := 0.22                         ## how much of the swing is lost: 0 never ends, 1 no swing at all
var most := 0.04                         ## m: farther it can't
var o := Vector3.ZERO                    ## m, in the world: where it is, seen from where it belongs
var v := Vector3.ZERO
var _last := Vector3.INF
var _went := Vector3.ZERO


func _init(hz_ := 3.0, soft_ := 0.22, most_ := 0.04) -> void:
	hz = hz_
	soft = soft_
	most = most_


## `at`: the place it hangs from, in the world.
func step(dt: float, at: Vector3) -> Vector3:
	if dt <= 0.0:
		return o
	if not _last.is_finite() or _last.distance_to(at) > 1.0:      # put somewhere else
		_last = at
		_went = Vector3.INF
		o = Vector3.ZERO
		v = Vector3.ZERO
		return o
	var goes := (at - _last) / dt
	_last = at
	if not _went.is_finite():
		_went = goes
	v -= (goes - _went).limit_length(2.5)
	_went = goes
	var w := TAU * hz
	var parts := ceili(minf(dt, 0.1) / 0.006)      # small parts: a slow phone swings like a fast one
	var h := minf(dt, 0.1) / parts
	for _i in parts:
		v += (-o * w * w - v * 2.0 * soft * w) * h
		o += v * h
	var far := o.length()
	if far > most * 0.6:                     # the straps hold it: softly, no wall
		var to := most * (0.6 + 0.4 * (1.0 - exp(-(far - most * 0.6) / (most * 0.4))))
		o *= to / far
		v *= 0.9
	return o


## At once, as by a shot or a landing.
func push(way: Vector3) -> void:
	v += way
