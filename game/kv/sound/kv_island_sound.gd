class_name KvIslandSound
extends Node3D
## What the island itself sounds like (AD-3): single waves on the nearest shore, over a sea without any beat; the nearest palms,
## as the wind takes them; and indoors, what wind and rain do to an old house. Nothing in it has a period one could hear: loops
## are even and of lengths that don't fit to each other, and everything that stands out comes by chance, each time from elsewhere.
##   setup(shore, far) once · weather(wind, wet, hush) and hear(eye, roof, walls, dt) in each picture

const PALMS_FAR := 26.0                  ## m
const CELL := 30.0
const EVERY := 0.35                      ## s between two looks at what is near
const SHORE_FAR := 90.0
const LENGTHS := ["palms_0", "palms_1", "palms_0"]
const SILENT := -60.0
const APART := 9.0                       ## m between two waves, and from the steady sea: one sound in one place

var shore: KvShoreLook
var far: KvFar
var rooms := KvRoomSound.new()
var wind := 3.0
var wet := 0.0
var hush := 0.0                          ## 0…1: time stands still
var gust := 0.0                          ## 0…1, how the wind comes and goes
var last := {}                           ## for tests: what was heard last, name → s
var _palms: Array = []                   ## [{player, at, db}]
var _bare := Vector3.INF                 ## the next palm, that has no rustle of its own: here a dry leaf drags
var _leaf := AudioStreamPlayer3D.new()
var _bed := AudioStreamPlayer3D.new()
var _waves: Array[AudioStreamPlayer3D] = []
var _small: Array[AudioStreamPlayer3D] = []
var _wave_in := 1.0
var _leaf_in := 3.0
var _creak_in := 5.0
var _drip_in := 2.0
var _look_in := 0.0
var _said := {}                          ## name → the number before
var _t := 0.0
var _rng := RandomNumberGenerator.new()

static var _cells := {}                  ## Vector2i → [the heads of the palms there]


static func palms() -> Dictionary:
	if _cells.is_empty() and KvGroundPlan.wanted:
		for q: Array in KvGrowth.all():
			if q[0] == KvGrowth.PALM:
				var at := Vector3(q[1], float(q[2]) + 5.5 * float(q[5]), q[3])
				(_cells.get_or_add(Vector2i(floori(at.x / CELL), floori(at.z / CELL)), []) as Array).append(at)
	return _cells


func setup(shore_: KvShoreLook, far_: KvFar, wide: bool) -> void:
	shore = shore_
	far = far_
	name = "IslandSound"
	if wide:
		KvGrounds.warm()
		palms()
		for i in LENGTHS.size():
			var p := _player(2.6, PALMS_FAR + 6.0)
			p.stream = KvGrounds.loop(LENGTHS[i])
			_palms.append({"player": p, "at": Vector3.INF, "db": SILENT})
	_bed = _dress(_bed, 10.0, SHORE_FAR)
	_bed.stream = KvGrounds.loop("sea_bed")
	_leaf = _dress(_leaf, 2.2, PALMS_FAR)
	for i in 2:
		_waves.append(_player(8.0, SHORE_FAR))
	for i in 3:
		_small.append(_player(1.6, 14.0))


func _player(size: float, most: float) -> AudioStreamPlayer3D:
	return _dress(AudioStreamPlayer3D.new(), size, most)


func _dress(v: AudioStreamPlayer3D, size: float, most: float) -> AudioStreamPlayer3D:
	v.bus = KvSound.REST
	v.unit_size = size
	v.max_distance = most
	v.volume_db = SILENT
	if v.get_parent() == null:
		add_child(v)
	return v


func _ready() -> void:
	KvSound.bus(KvSound.REST)
	_rng.randomize()


## `wind_` m/s, `wet_` 0…1 how much rain falls, `hush_` 0…1.
func weather(wind_: float, wet_: float, hush_: float) -> void:
	wind = wind_
	wet = wet_
	hush = hush_


func hear(eye: Vector3, roof: float, walls: float, dt: float, not_these: Array[RID] = []) -> void:
	_t += dt
	if shore.surf.playing:                   # its one wave came every 6.5 s. Here each is another one
		shore.surf.stop()
	gust = clampf(0.5 + 0.32 * sin(_t * 0.41) + 0.27 * sin(_t * 0.97 + 1.3) + 0.20 * sin(_t * 1.73 + 4.0), 0.0, 1.0)
	var strong := clampf(wind / 16.0, 0.0, 1.0)
	var inside := roof * smoothstep(0.35, 0.9, walls)
	_look_in -= dt
	var look := _look_in <= 0.0
	if look:
		_look_in = EVERY
	_near_palms(eye, strong, inside, look, dt)
	_sea(eye, strong, inside, dt)
	_house(eye, strong, inside, dt)
	rooms.step(dt, get_world_3d().direct_space_state, eye, not_these)
	rooms.on(KvStepSound.BUS)
	rooms.on(KvSound.REST)


func _still(v: AudioStreamPlayer3D, db: float, dt: float, fast := 3.0) -> void:
	v.volume_db = lerpf(v.volume_db, db, 1.0 - exp(-fast * dt))
	if v.volume_db < SILENT + 2.0 and db <= SILENT:
		v.stop()
	elif not v.playing:
		v.play(_rng.randf() * v.stream.get_length())      # each time from another place in it


# ---------------------------------------------------------------- palms

func _near_palms(eye: Vector3, strong: float, inside: float, look: bool, dt: float) -> void:
	if _palms.is_empty():
		return
	if look:
		var near := nearest(eye, _palms.size() + 1)
		_bare = near.pop_back() if near.size() > _palms.size() else Vector3.INF
		for p: Dictionary in _palms:         # who is still near keeps its voice; the others get a new place once they are silent
			p.wants = near.has(p.at)
			if p.wants:
				near.erase(p.at)
		for p: Dictionary in _palms:
			if not p.wants and not near.is_empty() and (not p.at.is_finite() or p.player.volume_db < -48.0):
				p.at = near.pop_front()
				p.wants = true
				p.player.global_position = p.at
				p.player.pitch_scale = _rng.randf_range(0.90, 1.10)
				p.player.volume_db = SILENT
	for i in _palms.size():
		var p: Dictionary = _palms[i]
		if not p.at.is_finite():
			continue
		var own := clampf(gust + 0.25 * sin(_t * (0.7 + 0.2 * i) + i * 2.1), 0.0, 1.0)      # a gust reaches one after the other
		var db := lerpf(-30.0, -7.0, sqrt(strong)) + lerpf(-7.0, 2.0, own) - 11.0 * inside
		_still(p.player, db if p.get("wants", false) and hush < 0.9 else SILENT, dt, 2.2)
	_leaf_in -= dt * (0.3 + 1.6 * strong) * (0.4 + gust)
	if _leaf_in <= 0.0:
		_leaf_in = _rng.randf_range(2.5, 9.0)
		if _bare.is_finite() and hush < 0.5 and not _leaf.playing and _palms.all(func(p: Dictionary) -> bool: return p.at != _bare):
			_once(_leaf, "leaf", 3, _bare + Vector3(0, -1.5, 0), lerpf(-20.0, -8.0, strong) - 11.0 * inside)


## The heads of the nearest palms, nearest first, and not two that stand side by side.
static func nearest(eye: Vector3, most: int) -> Array:
	var all := []
	var c := Vector2i(floori(eye.x / CELL), floori(eye.z / CELL))
	for i in range(-1, 2):
		for j in range(-1, 2):
			for at: Vector3 in palms().get(c + Vector2i(i, j), []):
				if at.distance_to(eye) < PALMS_FAR:
					all.append(at)
	all.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(eye) < b.distance_squared_to(eye))
	var out := []
	for at: Vector3 in all:
		if out.size() < most and out.all(func(o: Vector3) -> bool: return o.distance_to(at) > 4.0):
			out.append(at)
	return out


# ---------------------------------------------------------------- the sea

func _sea(eye: Vector3, strong: float, inside: float, dt: float) -> void:
	var at: Vector3 = shore.surf.global_position if shore.surf.is_inside_tree() else Vector3.INF
	var away := at.distance_to(eye) if at.is_finite() else INF
	var gone := far != null and far.run_out > 0.3      # it has run out: no wave anywhere
	_bed.global_position = at if at.is_finite() else Vector3.ZERO
	_bed.pitch_scale = lerpf(0.95, 1.08, strong)
	_still(_bed, lerpf(-22.0, -11.0, strong) - 8.0 * inside if away < SHORE_FAR and not gone and hush < 0.9 else SILENT, dt, 2.0)
	_wave_in -= dt
	if _wave_in > 0.0:
		return
	_wave_in = lerpf(4.6, 2.1, strong) * _rng.randf_range(0.55, 1.6)
	if away > SHORE_FAR or gone or hush > 0.5:
		return
	for i in _waves.size():
		var v := _waves[i]
		if not v.playing:
			var along := (at - eye).cross(Vector3.UP)      # it breaks somewhere along the coast, each to its own side of the nearest shore
			along = along.normalized() if along.length() > 0.5 else Vector3.RIGHT
			_once(v, "wave", 4, at + along * (1.0 if i == 0 else -1.0) * _rng.randf_range(APART, 26.0), lerpf(-15.0, -3.0, strong) + _rng.randf_range(-6.0, 1.0) - 8.0 * inside, 0.80, 1.16)
			return


# ---------------------------------------------------------------- old houses

func _house(eye: Vector3, strong: float, inside: float, dt: float) -> void:
	if inside < 0.5 or hush > 0.5:
		return
	_creak_in -= dt * strong * (0.5 + gust)
	_drip_in -= dt * wet
	if _creak_in <= 0.0:
		_creak_in = _rng.randf_range(2.5, 9.0)
		_over(eye, "creak", 4, lerpf(-16.0, -7.0, strong))
	if _drip_in <= 0.0:
		_drip_in = _rng.randf_range(0.7, 5.0)
		_over(eye, "drip", 4, -14.0)


## Somewhere round you: a beam overhead, a leak in the next corner.
func _over(eye: Vector3, what: String, many: int, db: float) -> void:
	for v: AudioStreamPlayer3D in _small:
		if not v.playing:
			var a := _rng.randf() * TAU
			_once(v, what, many, eye + Vector3(sin(a), 0, cos(a)) * _rng.randf_range(1.8, 5.5) + Vector3.UP * (1.4 if what == "creak" else -1.4), db + _rng.randf_range(-5.0, 2.0))
			return


## One of its kind, never the one before.
func _once(v: AudioStreamPlayer3D, what: String, many: int, at: Vector3, db: float, low := 0.88, high := 1.12) -> void:
	var n := _rng.randi() % (many - 1)
	if n >= int(_said.get(what, many)):
		n += 1
	_said[what] = n
	last[what] = _t
	v.stream = KvGrounds.sound("%s_%d" % [what, n])
	v.global_position = at
	v.volume_db = db
	v.pitch_scale = _rng.randf_range(low, high)
	v.play()
