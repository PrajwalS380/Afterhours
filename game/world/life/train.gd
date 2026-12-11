class_name Train
extends Node3D
## City life (SYS-W11, D-1166): the local train. Four coaches in a fictional livery (AC4: maroon and cream, no
## real railway's name or logo) cross an elevated line on a fixed timetable. The timetable is worked out from the
## server's clock (NightClock, AC3), so every phone sees the same train in the same place at the same moment; before
## the clock has synced, the phone's own clock stands in.
## Stations (D-1185): with `station_x` set, every pass brakes into the station (the train's middle stops at
## station_x), waits DWELL seconds with its doors open, then pulls away — the same for every phone. People get on
## and off only while it waits at a station (`stopping()` → at_station); the ride itself is a short scene
## (TrainRide), not free roam.
## Two draw calls for the whole train (painted body; lit windows and lamps), no shadows, no real lights.

const PERIOD := 150.0                  ## s between passes; they alternate direction
const SPEED := 16.0                    ## m/s through the hub (about 58 km/h)
const COACHES := 4
const COACH := Vector3(19.4, 3.5, 3.0)  ## length, height, width of one coach
const GAP := 0.6                       ## between coaches
const LENGTH := COACHES * (COACH.x + GAP)
const BRAKE := 1.6                     ## m/s² slowing into and leaving a station
const DWELL := 20.0                    ## s at the platform, doors open
const DOOR_MARGIN := 2.0               ## doors open this long after stopping and close this long before leaving

var line_x := Vector2(-150.0, 150.0)   ## where the line enters and leaves the view (x)
var tracks := {1: Vector3.ZERO, -1: Vector3.ZERO}   ## dir → the track's centre (y = rail top, z = track); x unused
var station_x := NAN                   ## NAN = no station on this stretch (the train runs straight through)
var time_source: Callable              ## () → seconds; empty = the server clock (or this phone's clock)
var body: MeshInstance3D
var lamps: MeshInstance3D


func _ready() -> void:
	_build()
	_place(now_s())


func _process(_delta: float) -> void:
	_place(now_s())


## The time the timetable runs on, in seconds.
func now_s() -> float:
	if time_source.is_valid():
		return float(time_source.call())
	return clock_now()


## The shared clock in seconds (server time once synced, else this phone's).
static func clock_now() -> float:
	var c: NightClock = NightClock.current
	if c != null and c.synced():
		return c.server_now(Time.get_ticks_msec()) / 1000.0
	return Time.get_unix_time_from_system()


## Where the train is at time t: {index, dir (+1 east / −1 west), head_x}, or {} while no train is on the line.
func pass_at(t: float) -> Dictionary:
	return timetable(t, line_x) if is_nan(station_x) else stopping(t, line_x, station_x)


## The timetable with one station stop: {index, dir, head_x, speed, at_station, doors_open, leaves_in}, or {}.
static func stopping(t: float, line: Vector2, stop_x: float) -> Dictionary:
	var k := floori(t / PERIOD)
	var s := t - k * PERIOD
	var dir := 1 if posmod(k, 2) == 0 else -1
	var total := (line.y - line.x) + LENGTH
	var d_stop := (stop_x + LENGTH * 0.5 - line.x) if dir > 0 else (line.y - (stop_x - LENGTH * 0.5))
	var tb := SPEED / BRAKE
	var b := SPEED * tb * 0.5
	var t1 := (d_stop - b) / SPEED
	var d := 0.0
	var v := SPEED
	var at_station := false
	var leaves_in := 0.0
	if s < t1:
		d = s * SPEED
	elif s < t1 + tb:
		var u := s - t1
		d = d_stop - b + SPEED * u - BRAKE * u * u * 0.5
		v = SPEED - BRAKE * u
	elif s < t1 + tb + DWELL:
		d = d_stop
		v = 0.0
		at_station = true
		leaves_in = t1 + tb + DWELL - s
	elif s < t1 + tb * 2.0 + DWELL:
		var u := s - (t1 + tb + DWELL)
		d = d_stop + BRAKE * u * u * 0.5
		v = BRAKE * u
	else:
		d = d_stop + b + (s - (t1 + tb * 2.0 + DWELL)) * SPEED
	if d > total:
		return {}
	var doors := at_station and leaves_in > DOOR_MARGIN and leaves_in < DWELL - DOOR_MARGIN
	return {"index": k, "dir": dir, "head_x": line.x + d if dir > 0 else line.y - d, "speed": v,
		"at_station": at_station, "doors_open": doors, "leaves_in": leaves_in}


## Seconds until the next train's doors open at the station (0 while they are open).
static func next_doors_in(t: float, line: Vector2, stop_x: float) -> float:
	var k := floori(t / PERIOD)
	for i in 3:
		var kk := k + i
		var dir := 1 if posmod(kk, 2) == 0 else -1
		var d_stop := (stop_x + LENGTH * 0.5 - line.x) if dir > 0 else (line.y - (stop_x - LENGTH * 0.5))
		var tb := SPEED / BRAKE
		var opens := kk * PERIOD + (d_stop - SPEED * tb * 0.5) / SPEED + tb + DOOR_MARGIN
		var closes := opens + DWELL - DOOR_MARGIN * 2.0
		if t < closes:
			return maxf(0.0, opens - t)
	return PERIOD


static func timetable(t: float, line: Vector2) -> Dictionary:
	var k := floori(t / PERIOD)
	var s := t - k * PERIOD
	var d := s * SPEED
	if d > (line.y - line.x) + LENGTH:
		return {}
	var dir := 1 if posmod(k, 2) == 0 else -1
	return {"index": k, "dir": dir, "head_x": line.x + d if dir > 0 else line.y - d}


## Seconds until the next train enters the line (0 while one is passing).
static func next_in(t: float, line: Vector2) -> float:
	if not timetable(t, line).is_empty():
		return 0.0
	return (floori(t / PERIOD) + 1) * PERIOD - t


func _place(t: float) -> void:
	var p := pass_at(t)
	visible = not p.is_empty()
	if p.is_empty():
		return
	var dir: int = p.dir
	var track: Vector3 = tracks.get(dir, Vector3.ZERO)
	position = Vector3(float(p.head_x), track.y, track.z)
	rotation.y = 0.0 if dir > 0 else PI          # the train is built heading +x


## The coaches, built heading +x with the head at x = 0 and the rest behind (−x).
func _build() -> void:
	var paint := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var maroon := Color(0.36, 0.07, 0.08)
	var cream := Color(0.78, 0.72, 0.58)
	var grey := Color(0.22, 0.23, 0.25)
	var dark := Color(0.06, 0.06, 0.07)
	var lit := Color(0.62, 0.72, 0.62)              # tube lights inside, seen through dirty glass
	var w := COACH.z
	for i in COACHES:
		var cx := -(COACH.x * 0.5) - i * (COACH.x + GAP)
		_box(paint, Vector3(cx, 0.75, 0), Vector3(COACH.x - 0.2, 1.1, 2.4), dark)               # bogies and frame
		for bx in [-1.0, 1.0]:
			for wx in [-1.0, 1.0]:                                                            # wheels on each bogie
				_box(paint, Vector3(cx + bx * 6.8 + wx * 1.1, 0.45, 0), Vector3(0.9, 0.9, w - 0.2), dark)
		_box(paint, Vector3(cx, 1.75, 0), Vector3(COACH.x, 1.1, w), maroon)                  # lower body
		_box(paint, Vector3(cx, 2.85, 0), Vector3(COACH.x, 1.1, w), cream)                   # window band
		_box(paint, Vector3(cx, 3.55, 0), Vector3(COACH.x, 0.3, w - 0.1), maroon)            # cant rail
		_box(paint, Vector3(cx, 3.85, 0), Vector3(COACH.x - 0.3, 0.3, w - 0.5), grey)        # roof
		for side in [-1.0, 1.0]:
			var z: float = side * (w * 0.5 + 0.01)
			var x := cx - COACH.x * 0.5 + 1.2
			var k := 0
			while x < cx + COACH.x * 0.5 - 1.0:
				if k % 5 == 2:                                                               # an open door: lit inside
					_box(glow, Vector3(x + 0.7, 2.15, z), Vector3(1.4, 2.1, 0.02), lit * 0.75)
					x += 1.9
				else:
					_box(glow, Vector3(x + 0.45, 2.9, z), Vector3(0.9, 0.7, 0.02), lit)
					x += 1.25
				k += 1
		if i < COACHES - 1:                                                                  # the bellows between coaches
			_box(paint, Vector3(cx - COACH.x * 0.5 - GAP * 0.5, 2.2, 0), Vector3(GAP + 0.1, 2.6, 2.0), dark)
	# Head: a dark cab window, the destination board and two head lamps. Tail: two red lamps.
	_box(glow, Vector3(0.01, 2.9, 0), Vector3(0.02, 0.8, 2.2), Color(0.12, 0.14, 0.16))
	_box(glow, Vector3(0.02, 3.45, 0), Vector3(0.02, 0.22, 1.2), Color(1.0, 0.6, 0.15))
	var tail_x := -LENGTH + GAP
	for z in [-0.95, 0.95]:
		_box(glow, Vector3(0.03, 1.55, z), Vector3(0.04, 0.3, 0.3), Color(1.4, 1.35, 1.2))
		_box(glow, Vector3(tail_x - 0.03, 1.55, z), Vector3(0.04, 0.25, 0.25), Color(1.2, 0.08, 0.05))
	var pm := StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.roughness = 0.35                                # wet paint
	pm.metallic = 0.2
	pm.emission_enabled = true                         # a faint spill from the city so the shape reads at night
	pm.emission = Color(0.05, 0.045, 0.04)
	var gm := StandardMaterial3D.new()
	gm.vertex_color_use_as_albedo = true
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(1.05, 1.05, 1.05)
	body = _mi(paint, pm, "Coaches")
	lamps = _mi(glow, gm, "Lights")


func _mi(st: SurfaceTool, mat: Material, n: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


static func _box(st: SurfaceTool, pos: Vector3, size: Vector3, c: Color) -> void:
	var m := BoxMesh.new()
	m.size = size
	var arr := m.get_mesh_arrays()
	var cols := PackedColorArray()
	cols.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cols.fill(c)
	arr[Mesh.ARRAY_COLOR] = cols
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.append_from(am, 0, Transform3D(Basis(), pos))
