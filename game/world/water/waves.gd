class_name Waves
extends RefCounted
## Water (SYS-D3, D-1170): one wave function for the server and every phone (AC1). Pure maths on position and time,
## so the same place at the same moment has the same height everywhere. Boats float on a fixed surface for
## gameplay (their drive model never reads the waves); only the look bobs, pitches and rolls on the waves, so a
## phone whose clock is a little off can never be corrected by the server for it.

const SEA_Y := -1.3                  ## the Harbour's still-water surface (the water plane's top)
## [heading (deg), wavelength (m), amplitude (m), speed (m/s)]: a long swell from the sea, two shorter chops.
const TRAINS := [[170.0, 22.0, 0.09, 4.2], [140.0, 9.0, 0.04, 2.6], [205.0, 5.5, 0.025, 2.0]]


## Where there is deep water (x, z rectangles), set by the map (SYS-D3 swimming); empty = no water anywhere.
static var areas: Array[Rect2] = []


static func is_water(x: float, z: float) -> bool:
	for r in areas:
		if r.has_point(Vector2(x, z)):
			return true
	return false


## Height above SEA_Y at (x, z) at time t (s).
static func height(x: float, z: float, t: float) -> float:
	var h := 0.0
	for w: Array in TRAINS:
		var a := deg_to_rad(float(w[0]))
		var k := TAU / float(w[1])
		h += float(w[2]) * sin(k * (x * sin(a) + z * cos(a)) - k * float(w[3]) * t)
	return h


## The highest any wave can reach (for tests and looks).
static func max_height() -> float:
	var s := 0.0
	for w: Array in TRAINS:
		s += float(w[2])
	return s


## The time the waves run on: the server's clock when the phone has it, otherwise this phone's own clock.
static func now() -> float:
	var c: NightClock = NightClock.current
	if c != null and c.synced():
		return fmod(c.server_now(Time.get_ticks_msec()) / 1000.0, 3600.0)
	return fmod(Time.get_unix_time_from_system(), 3600.0)
