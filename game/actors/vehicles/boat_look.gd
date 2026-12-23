class_name BoatLook
extends VehicleLook
## How a boat looks (SYS-D3, D-1170), built part by part (realism pass, D-1214) from its VehicleData. Fictional, no
## real maker's lines. Everything code-made with PartKit:
##   • hull: stations from the flat transom to a raked bow, each a real cross-section — on the speedboat a deep V
##     with two spray strakes a side, a chine flat and flared topsides; on the dinghy a round bilge in overlapping
##     planks (each plank's lower edge tucked under the one above). Painted in bands with crisp edges: antifouling
##     below the waterline, a black boot stripe, white topsides, a coloured sheer stripe; a rubbing strip with a
##     steel insert round the sheer, a stem band and keel strip, a bow eye;
##   • speedboat: a cockpit liner with a non-slip floor and a gunwale cap, a crowned foredeck with an anchor locker
##     hatch and a bow rail on stanchions, split consoles with a wrap-round windscreen in an aluminium frame, gauges,
##     compass, wheel and throttle, helm seats on pedestals and a rear bench with piping, speakers, cleats, grab
##     rails, a fuel filler, a boarding ladder and a stern light mast;
##   • dinghy: the plank-lined inside with ribs, floorboards, three thwarts with knees, oarlocks and a pair of oars,
##     a breasthook and coiled painter at the bow, a portable fuel tank with its hose, a fender over the side;
##   • outboard motor: transom clamp bracket, swivel and tilt tubes, two-piece cowl with a parting line, a side
##     stripe and vents, a foil-shaped leg, anti-ventilation plate, gearcase, skeg and trim tab, and a three-blade
##     propeller that spins; it steers with the boat and tilts up out of the water when nobody is driving; a tiller
##     on the dinghy, control cables on the speedboat;
##   • navigation lights while the engine runs: red to port, green to starboard, white at the stern and masthead;
##   • a foam wake behind the stern and spray at the bow when moving fast;
##   • it rides the waves: bobs, pitches and rolls (Waves, the same function the server has), the bow lifts when it
##     planes and it leans into turns; a sunk boat settles under the surface and disappears.
## Draw calls: hull (solid + glass + lamps), motor, prop; a close-up layer for small parts within 14 m.

const STATIONS := 40
const ANTIFOUL := Color(0.2, 0.07, 0.06)
const TOPSIDE := Color(0.88, 0.88, 0.85)
const BOOT := Color(0.05, 0.05, 0.06)
const LINER := Color(0.8, 0.8, 0.77)
const NONSLIP := Color(0.58, 0.59, 0.57)
const RUBBER := Color(0.04, 0.04, 0.045)
const STEEL := Color(0.8, 0.81, 0.82)
const CUSHION := Color(0.86, 0.84, 0.78)
const WOOD := Color(0.46, 0.31, 0.17)
const WOOD_DARK := Color(0.3, 0.19, 0.1)
const MOTOR := Color(0.06, 0.06, 0.07)
const MOTOR_LOW := Color(0.15, 0.15, 0.16)
const INSIDE := Color(0.5, 0.56, 0.56)      ## the dinghy's weathered inside paint
const CREAM := Color(0.85, 0.82, 0.7)
const GLASS := Color(0.3, 0.38, 0.42, 0.32)

var paint: Color
var _speed := true
var _L := 0.0
var _stern := 0.0                 ## sheer height at the transom and at the bow
var _bow := 0.0
var _wl := 0.0                    ## the painted waterline
var _deck := 0.0
var _fore := 0.72                 ## where the speedboat's foredeck starts (0 = stern … 1 = bow)
var _wake: CPUParticles3D
var _spray: CPUParticles3D
var _sink := 0.0
var _nav: Array[StandardMaterial3D] = []
var _motor: Node3D
var _prop: Node3D
var _tilt_up := 1.0               ## 1 = motor tilted out of the water (nobody driving)


static func build(d: VehicleData) -> VehicleLook:
	var l := BoatLook.new()
	l.name = "Look"
	l.data = d
	l._build()
	return l


func _build() -> void:
	paint = data.paint
	_speed = data.length > 5.0
	_L = data.length
	for p in data.body_profile:      # the profile's highest points at either end
		if p.x < 0.0:
			_stern = maxf(_stern, p.y)
		else:
			_bow = maxf(_bow, p.y)
	_wl = data.draft + 0.06
	_deck = data.draft + 0.08
	_body_mat = StandardMaterial3D.new()          # kept for VehicleLook's damage code
	_head_mat = _glow_mat(Color(1.0, 0.97, 0.9))
	_tail_mat = _glow_mat(Color(1.0, 0.97, 0.9))
	var port := _glow_mat(Color(1.0, 0.08, 0.05))
	var stbd := _glow_mat(Color(0.1, 1.0, 0.3))
	_nav = [port, stbd]
	var with_fine := Greybox.use_realism() or OS.get_name() != "Android"
	var k := PartKit.new(with_fine)
	k.custom_mats = {"head": _head_mat, "tail": _tail_mat, "port": port, "stbd": stbd}
	k.solid_mat = finish("boat:" + data.id, {"waterline": _wl, "dirt": 0.0, "body": Vector4(-_L * 0.5, _L * 0.5, 0.0, 0.0)})
	var key := "boat:%s:%s" % [data.id, paint.to_html()]
	if not PartKit.cached(key):
		_hull(k)
		_hull_fittings(k)
		if _speed:
			_cockpit(k)
			_consoles(k)
			_seats(k)
		else:
			_dinghy_inside(k)
		_boat_lights(k)
	k.commit(self, "Hull", 200.0, key)
	_build_motor(with_fine)
	_wake_fx()
	set_engine(false)


# ------------------------------------------------------------------------------------------------ the shape


## Station f (0 = transom … 1 = bow tip) → z.
func _z(f: float) -> float:
	return lerpf(_L * 0.5, -_L * 0.5, f)


## Half the beam at the sheer: full aft, curving in to a point at the bow (the dinghy's transom is a little narrower).
func _hw(f: float) -> float:
	var hw := data.width * 0.5
	if _speed:
		if f < 0.55:
			return hw
		return hw * sqrt(maxf(0.0, 1.0 - pow((f - 0.55) / 0.45, 2.0)))
	if f < 0.5:
		return hw * (0.84 + 0.16 * sin(f / 0.5 * PI * 0.5))
	return hw * sqrt(maxf(0.0, 1.0 - pow((f - 0.5) / 0.5, 2.0)))


func _keel(f: float) -> float:
	return 0.04 + pow(maxf(0.0, f - 0.6) / 0.4, 1.6) * (_bow * 0.55)


func _sheer(f: float) -> float:
	return lerpf(_stern, _bow, f * f)


## Half a cross-section (x ≥ 0), keel to sheer.
func _curve(f: float) -> PackedVector2Array:
	var hw := maxf(_hw(f), 0.012)
	var k := _keel(f)
	var s := _sheer(f)
	var c := PackedVector2Array()
	if _speed:
		var ch := k + (s - k) * 0.26
		var d := ch - k
		c.append_array(PackedVector2Array([Vector2(0, k), Vector2(hw * 0.26, k + d * 0.27), Vector2(hw * 0.52, k + d * 0.53),
			Vector2(hw * 0.78, ch), Vector2(hw * 0.87, ch + 0.012), Vector2(hw * 0.92, ch + (s - ch) * 0.28),
			Vector2(hw * 0.97, ch + (s - ch) * 0.64), Vector2(hw, s)]))
	else:
		for i in 9:
			var a := PI * 0.5 * i / 8.0
			c.append(Vector2(hw * pow(sin(a), 0.75), k + (s - k) * (1.0 - cos(a))))
	return c


static func _cum(c: PackedVector2Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for i in range(1, c.size()):
		out.append(out[i - 1] + c[i].distance_to(c[i - 1]))
	return out


static func _point(c: PackedVector2Array, cum: PackedFloat32Array, s: float) -> Vector2:
	for i in range(1, c.size()):
		if s <= cum[i] or i == c.size() - 1:
			var seg := maxf(cum[i] - cum[i - 1], 1e-6)
			return c[i - 1].lerp(c[i], clampf((s - cum[i - 1]) / seg, 0.0, 1.0))
	return c[c.size() - 1]


## Arc length where the curve (rising) first reaches height y.
static func _s_at_y(c: PackedVector2Array, cum: PackedFloat32Array, y: float) -> float:
	if y <= c[0].y:
		return 0.0
	for i in range(1, c.size()):
		if y <= c[i].y:
			var dy := maxf(c[i].y - c[i - 1].y, 1e-6)
			return lerpf(cum[i - 1], cum[i], (y - c[i - 1].y) / dy)
	return cum[cum.size() - 1]


## n points along the curve between arc lengths sa and sb, keeping its corners (chine, strakes) sharp.
static func _band(c: PackedVector2Array, cum: PackedFloat32Array, sa: float, sb: float, n: int) -> PackedVector2Array:
	var ts := [sa]
	for i in range(1, c.size() - 1):
		if cum[i] > sa + 1e-4 and cum[i] < sb - 1e-4:
			ts.append(cum[i])
	ts.append(maxf(sb, sa))
	while ts.size() < n:
		var bi := 0
		var bl := -1.0
		for i in ts.size() - 1:
			if ts[i + 1] - ts[i] > bl:
				bl = ts[i + 1] - ts[i]
				bi = i
		ts.insert(bi + 1, (ts[bi] + ts[bi + 1]) * 0.5)
	var out := PackedVector2Array()
	for i in n:
		out.append(_point(c, cum, ts[mini(i, ts.size() - 1)]))
	return out


## Push points along the curve's outward normal by d0 at the first point … d1 at the last (negative = inward).
static func _offset(p: PackedVector2Array, d0: float, d1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		var a := p[maxi(i - 1, 0)]
		var b := p[mini(i + 1, p.size() - 1)]
		var t := (b - a)
		if t.length_squared() < 1e-10:
			t = Vector2(0, 1)
		t = t.normalized()
		var n := Vector2(t.y, -t.x)
		out.append(p[i] + n * lerpf(d0, d1, float(i) / maxf(p.size() - 1, 1)))
	return out


## A clinker plank's section: its first point on the plank below (the lap's edge face, in shadow), the next standing
## `lip` proud, then easing back to the hull at its top, where the plank above laps over it (D-1544).
static func _lap(p: PackedVector2Array, lip: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		var a := p[maxi(i - 1, 0)]
		var b := p[mini(i + 1, p.size() - 1)]
		var t := (b - a)
		if t.length_squared() < 1e-10:
			t = Vector2(0, 1)
		t = t.normalized()
		var n := Vector2(t.y, -t.x)
		var d := 0.0 if i == 0 else lip * (1.0 - float(i - 1) / maxf(p.size() - 2, 1))
		out.append(p[i] + n * d)
	return out


## The hull's x at height y, station f.
func _x_at(f: float, y: float) -> float:
	var c := _curve(f)
	var cum := _cum(c)
	return _point(c, cum, _s_at_y(c, cum, y)).x


static func _stations(a: float, b: float, n: int, ease := false) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in n + 1:
		var t := float(i) / n
		out.append(lerpf(a, b, sin(t * PI * 0.5) if ease else t))
	return out


## One side's band of the skin as a grid; `pick(f, c, cum)` returns the 2D points for that station.
func _skin(k: PartKit, bucket: String, col: Color, fs: PackedFloat32Array, pick: Callable, side: float, inward := false) -> void:
	var rows := []
	for f in fs:
		var c := _curve(f)
		var pts: PackedVector2Array = pick.call(f, c, _cum(c))
		var r := []
		for p in pts:
			r.append(Vector3(side * p.x, p.y, _z(f)))
		rows.append(r)
	var want := Vector3(side, -0.4, 0) * (-1.0 if inward else 1.0)
	k.grid(bucket, col, rows, false, false, func(_p: Vector3) -> Vector3: return want)


# ------------------------------------------------------------------------------------------------ hull


func _hull(k: PartKit) -> void:
	var fs := _stations(0.0, 1.0, STATIONS, true)
	for side: float in [-1.0, 1.0]:
		if _speed:
			# bands by height: antifouling, boot stripe, topsides, sheer stripe, topsides
			var cols := [ANTIFOUL, BOOT, TOPSIDE, paint, TOPSIDE]
			for b in 5:
				var lo_i := b
				_skin(k, "paint", cols[b], fs, func(f: float, c: PackedVector2Array, cum: PackedFloat32Array) -> PackedVector2Array:
					var s := _sheer(f)
					var ys := [-INF, _wl, _wl + 0.05, s - 0.17, s - 0.07, INF]
					var lo := ys[lo_i] as float
					var hi := ys[lo_i + 1] as float
					for j in lo_i:                       # keep the bands in order where they crowd together
						lo = maxf(lo, ys[j])
					hi = maxf(hi, lo)
					return _band(c, cum, _s_at_y(c, cum, lo), _s_at_y(c, cum, hi), 10), side)
		else:
			# overlapping planks (clinker): each plank's lower edge laps 7 mm proud over the top of the one below, which
			# runs on 2 cm under it. D-1544: the old laps ran the other way and stopped dead at the seam, so from above
			# you looked into an open crack along every seam and the light inside showed as broken bright dashes.
			var cuts := [0.0, 0.22, 0.42, 0.62, 0.82, 1.0]
			var cols := [ANTIFOUL, ANTIFOUL.darkened(0.2), paint, paint, CREAM]
			for b in 5:
				var a0: float = cuts[b]
				var a1: float = cuts[b + 1]
				_skin(k, "paint", cols[b], fs, func(_f: float, c: PackedVector2Array, cum: PackedFloat32Array) -> PackedVector2Array:
					var L := cum[cum.size() - 1]
					var top := minf(L * a1 + (0.02 if a1 < 1.0 else 0.0), L)
					if a0 <= 0.0:
						return _offset(_band(c, cum, 0.0, top, 5), 0.0, 0.0)
					var pts := PackedVector2Array([_band(c, cum, L * a0 - 0.004, L * a0, 2)[0]])
					pts.append_array(_band(c, cum, L * a0, top, 5))
					return _lap(pts, 0.007), side)
			# the inside, painted
			_skin(k, "paint_matte", INSIDE, fs, func(_f: float, c: PackedVector2Array, cum: PackedFloat32Array) -> PackedVector2Array:
				return _offset(_band(c, cum, 0.0, cum[cum.size() - 1], 12), -0.014, -0.014), side, true)
	_transom(k)


## The flat stern: white (painted plank colours on the dinghy), antifouling and boot stripe across its foot.
func _transom(k: PartKit) -> void:
	var c := _curve(0.0)
	var outline := PackedVector2Array()
	for i in range(c.size() - 1, -1, -1):
		outline.append(Vector2(-c[i].x, c[i].y))
	for i in range(1, c.size()):
		outline.append(c[i])
	var z := _L * 0.5
	k.plate("paint", TOPSIDE if _speed else paint, Vector3(0, 0, z - 0.012), Vector3.RIGHT, Vector3.UP, outline, 0.03)
	var bands := [[-1.0, _wl, ANTIFOUL]]
	if _speed:
		bands.append([_wl, _wl + 0.05, BOOT])
		bands.append([_stern - 0.17, _stern - 0.07, paint])
	for b: Array in bands:
		var rect := PackedVector2Array([Vector2(-5, b[0]), Vector2(5, b[0]), Vector2(5, b[1]), Vector2(-5, b[1])])
		for poly in Geometry2D.intersect_polygons(outline, rect):
			k.plate("paint", b[2], Vector3(0, 0, z + 0.006), Vector3.RIGHT, Vector3.UP, poly, 0.004)
	# scupper drains just above the waterline
	k.fine = true
	for s: float in [-1.0, 1.0]:
		k.annulus("rubber", BOOT, Vector3(s * data.width * 0.3, _wl + 0.12, z + 0.01), Vector3.BACK, 0.012, 0.022, 0.008, 14)
	k.fine = false


## Rubbing strip, stem band, keel strip, strakes, bow eye, cleats, grab rails.
func _hull_fittings(k: PartKit) -> void:
	var fs := _stations(0.0, 0.985, 30, true)
	var rub := PackedVector3Array()
	var ins := PackedVector3Array()
	for i in fs.size():
		var f := fs[i]
		rub.append(Vector3(-(_hw(f) + 0.012), _sheer(f) - 0.025, _z(f)))
		ins.append(Vector3(-(_hw(f) + 0.034), _sheer(f) - 0.025, _z(f)))
	for i in range(fs.size() - 1, -1, -1):
		var f := fs[i]
		rub.append(Vector3(_hw(f) + 0.012, _sheer(f) - 0.025, _z(f)))
		ins.append(Vector3(_hw(f) + 0.034, _sheer(f) - 0.025, _z(f)))
	if _speed:
		k.tube("rubber", RUBBER, rub, 0.026, 8)
		k.fine = true
		k.tube("metal_bright", STEEL, ins, 0.007, 6)
		k.fine = false
	else:
		k.tube("wood", WOOD, rub, 0.024, 6)                       # the wooden gunwale rail
	# keel strip and stem band
	var keel := PackedVector3Array()
	for f in _stations(0.02, 1.0, 24):
		keel.append(Vector3(0, _keel(f) - 0.006, _z(f) - (0.008 if f > 0.98 else 0.0)))
	for i in range(1, 6):
		var y := lerpf(_keel(1.0), _bow - 0.03, i / 5.0)
		keel.append(Vector3(0, y, -_L * 0.5 - 0.008))
	k.tube("metal_bright" if _speed else "paint_matte", STEEL if _speed else BOOT, keel, 0.014, 6)
	if _speed:          # spray strakes, two a side
		for side: float in [-1.0, 1.0]:
			for vi in [1, 2]:
				var path := PackedVector3Array()
				for f in _stations(0.04, 0.9, 20):
					var p := _curve(f)[vi]
					path.append(Vector3(side * (p.x + 0.004), p.y - 0.006, _z(f)))
				k.tube("paint", ANTIFOUL, path, 0.013, 4)
	k.torus("metal_bright", STEEL, Vector3(0, _keel(1.0) + 0.16, -_L * 0.5 - 0.03), Vector3.RIGHT, 0.028, 0.008, 14, 6)
	# cleats: stern pair, midships pair, bow
	for side: float in [-1.0, 1.0]:
		for f: float in [0.04, 0.46]:
			_cleat(k, Vector3(side * (_hw(f) - 0.03), _sheer(f) + 0.012, _z(f)))
	_cleat(k, Vector3(0, _bow + (0.05 if _speed else 0.012), _z(0.95)))
	if _speed:          # C-16: fenders hung over both sides on their lines, a mooring line coiled on the foredeck
		for side: float in [-1.0, 1.0]:
			for f: float in [0.13, 0.4, 0.62]:
				var top := Vector3(side * (_hw(f) + 0.045), _sheer(f) - 0.02, _z(f))
				var c := top + Vector3(side * 0.045, -0.33, 0)
				k.lathe("plastic_gloss", Color(0.03, 0.06, 0.12), c + Vector3(0, -0.2, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.05, 0.0), Vector2(0.078, 0.06),
					Vector2(0.08, 0.2), Vector2(0.078, 0.34), Vector2(0.05, 0.4), Vector2(0.022, 0.43), Vector2(0.022, 0.46), Vector2(0.0, 0.46)]), 16)
				for y: float in [-0.13, 0.13]:
					k.torus("plastic_gloss", Color(0.6, 0.6, 0.56), c + Vector3(0, y, 0), Vector3.UP, 0.079, 0.006, 16, 4)
				k.tube("fabric", Color(0.5, 0.47, 0.4), PackedVector3Array([c + Vector3(0, 0.25, 0), top, Vector3(side * (_hw(f) - 0.03), _sheer(f) + 0.02, _z(f))]), 0.007, 6)
		for n in 5:
			k.torus("fabric", Color(0.5, 0.47, 0.4) * (0.85 + 0.06 * n), Vector3(0.0, _sheer(0.88) + 0.075 + n * 0.014, _z(0.86)) + Vector3(sin(n * 2.1), 0, cos(n * 2.1)) * 0.012, Vector3.UP, 0.13 - n * 0.006, 0.0085, 26, 6)
		k.tube("fabric", Color(0.5, 0.47, 0.4), PackedVector3Array([Vector3(0.12, _sheer(0.88) + 0.075, _z(0.86)), Vector3(0.09, _sheer(0.9) + 0.07, _z(0.91)), Vector3(0.0, _bow + 0.09, _z(0.95))]), 0.0085, 6)
	if _speed:          # grab rails on the gunwale by the rear bench
		for side: float in [-1.0, 1.0]:
			var a := Vector3(side * (_hw(0.1) - 0.03), _sheer(0.1) + 0.012, _z(0.1))
			var b := Vector3(side * (_hw(0.24) - 0.03), _sheer(0.24) + 0.012, _z(0.24))
			k.tube("metal_bright", STEEL, PackedVector3Array([a, a + Vector3(0, 0.07, -0.03), b + Vector3(0, 0.07, 0.03), b]), 0.011, 8)


func _cleat(k: PartKit, at: Vector3) -> void:
	k.blob("metal_bright", STEEL, at + Vector3(0, 0.012, 0), Vector3(0.016, 0.012, 0.035), Basis(), 0.5)
	k.blob("metal_bright", STEEL, at + Vector3(0, 0.032, 0), Vector3(0.012, 0.01, 0.07), Basis(), 0.7)
	k.bolt(at + Vector3(0, 0.002, 0.045), Vector3.UP, 0.005, STEEL)
	k.bolt(at + Vector3(0, 0.002, -0.045), Vector3.UP, 0.005, STEEL)


# ------------------------------------------------------------------------------------------------ speedboat


## Liner, non-slip floor, gunwale cap, foredeck with hatch, bulkhead, bow rail, speakers, ladder, filler, mast.
func _cockpit(k: PartKit) -> void:
	var fs := _stations(0.0, _fore, 16)
	var inner := {}                               # station → liner points (2D), reused below
	for side: float in [-1.0, 1.0]:
		_skin(k, "paint", LINER, fs, func(f: float, c: PackedVector2Array, cum: PackedFloat32Array) -> PackedVector2Array:
			var p := _offset(_band(c, cum, _s_at_y(c, cum, _deck), cum[cum.size() - 1], 6), -0.05, -0.05)
			inner[f] = p
			return p, side, true)
		var cap := []
		for f in fs:
			var c := _curve(f)
			var o := c[c.size() - 1]
			var i2: Vector2 = (inner[f] as PackedVector2Array)[5]
			cap.append([Vector3(side * o.x, o.y, _z(f)), Vector3(side * (o.x + i2.x) * 0.5, o.y + 0.012, _z(f)),
				Vector3(side * i2.x, i2.y, _z(f))])
		k.grid("paint", TOPSIDE, cap, false, false, func(_p: Vector3) -> Vector3: return Vector3.UP)
	var floor_rows := []
	for f in fs:
		var x: float = (inner[f] as PackedVector2Array)[0].x
		floor_rows.append([Vector3(-x, _deck, _z(f)), Vector3(0, _deck, _z(f)), Vector3(x, _deck, _z(f))])
	k.grid("paint_matte", NONSLIP, floor_rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.UP)
	# foredeck, crowned
	var deck_rows := []
	for f in _stations(_fore, 1.0, 14):
		var hw := maxf(_hw(f), 0.012)
		var r := []
		for i in 11:
			var x := lerpf(-hw, hw, i / 10.0)
			r.append(Vector3(x, _sheer(f) + 0.05 * (1.0 - pow(x / hw, 2.0)), _z(f)))
		deck_rows.append(r)
	k.grid("paint", TOPSIDE, deck_rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.UP)
	# the bulkhead closing the cockpit under the foredeck
	var ip: PackedVector2Array = inner[fs[fs.size() - 1]]
	var hwf := _hw(_fore)
	var bh := PackedVector2Array([Vector2(-ip[0].x, _deck), Vector2(ip[0].x, _deck)])
	for i in 9:
		var x := lerpf(ip[5].x, -ip[5].x, i / 8.0)
		bh.append(Vector2(x, _sheer(_fore) + 0.05 * (1.0 - pow(x / hwf, 2.0))))
	k.plate("paint", LINER, Vector3(0, 0, _z(_fore) - 0.01), Vector3.RIGHT, Vector3.UP, bh, 0.02)
	# anchor locker hatch with hinges and a latch
	var hz := _z(0.86)
	var hy := _sheer(0.86) + 0.05
	k.blob("paint", TOPSIDE.darkened(0.04), Vector3(0, hy + 0.004, hz), Vector3(0.22, 0.012, 0.18), Basis(), 0.2)
	k.fine = true
	for s: float in [-1.0, 1.0]:
		k.cyl("metal_bright", STEEL, Vector3(s * 0.12 - 0.03, hy + 0.012, hz + 0.18), Vector3(s * 0.12 + 0.03, hy + 0.012, hz + 0.18), 0.007, -1.0, 8)
	k.blob("metal_bright", STEEL, Vector3(0, hy + 0.016, hz - 0.17), Vector3(0.03, 0.006, 0.012), Basis(), 0.5)
	k.fine = false
	# bow rail on stanchions
	var rail := PackedVector3Array()
	var rf := _stations(_fore + 0.06, 0.975, 12)
	for i in rf.size():
		var f := rf[i]
		rail.append(Vector3(-(maxf(_hw(f) - 0.07, 0.0)), _sheer(f) + 0.33, _z(f)))
	for i in range(rf.size() - 2, -1, -1):
		var f := rf[i]
		rail.append(Vector3(maxf(_hw(f) - 0.07, 0.0), _sheer(f) + 0.33, _z(f)))
	k.tube("metal_bright", STEEL, rail, 0.013, 8)
	for f in [rf[0], rf[4], rf[8]]:
		for s: float in [-1.0, 1.0]:
			var x := s * maxf(_hw(f) - 0.07, 0.0)
			var y0 := _sheer(f) + 0.05 * (1.0 - pow(x / _hw(f), 2.0))
			k.cyl("metal_bright", STEEL, Vector3(x, y0, _z(f)), Vector3(x, _sheer(f) + 0.33, _z(f)), 0.011, -1.0, 8)
			k.lathe("metal_bright", STEEL, Vector3(x, y0, _z(f)), Vector3.UP, PackedVector2Array([Vector2(0.03, 0),
				Vector2(0.028, 0.008), Vector2(0.014, 0.02), Vector2(0, 0.02)]), 12)
	# speakers in the liner by the rear bench
	for s: float in [-1.0, 1.0]:
		var f := 0.2
		var x := _x_at(f, _deck + 0.42) - 0.052
		k.annulus("plastic_gloss", MOTOR, Vector3(s * x, _deck + 0.42, _z(f)), Vector3(s, 0, 0), 0.055, 0.075, 0.012, 20)
		k.cyl("polymer", Color(0.1, 0.1, 0.11), Vector3(s * (x + 0.004), _deck + 0.42, _z(f)), Vector3(s * (x - 0.002), _deck + 0.42, _z(f)), 0.056, -1.0, 20)
	# fuel filler on the gunwale, boarding ladder on the transom
	k.annulus("metal_bright", STEEL, Vector3(-(_hw(0.08) - 0.025), _sheer(0.08) + 0.016, _z(0.08)), Vector3.UP, 0.0, 0.032, 0.006, 16)
	var lx := data.width * 0.3
	var lz := _L * 0.5 + 0.045
	for s: float in [-1.0, 1.0]:
		k.tube("metal_bright", STEEL, PackedVector3Array([Vector3(lx + s * 0.11, _stern + 0.01, lz - 0.08),
			Vector3(lx + s * 0.11, _stern + 0.1, lz - 0.04), Vector3(lx + s * 0.11, _stern + 0.08, lz),
			Vector3(lx + s * 0.11, _wl - 0.2, lz)]), 0.011, 8)
	for i in 3:
		k.cyl("metal_bright", STEEL, Vector3(lx - 0.11, _wl - 0.12 + i * 0.25, lz), Vector3(lx + 0.11, _wl - 0.12 + i * 0.25, lz), 0.013, -1.0, 8)
	# stern light mast
	var mz := _L * 0.5 - 0.3
	k.cyl("metal_bright", STEEL, Vector3(-0.55, _deck + 0.2, mz), Vector3(-0.55, data.draft + 1.92, mz), 0.016, -1.0, 10)
	k.lathe("metal_bright", STEEL, Vector3(-0.55, _deck + 0.2, mz), Vector3.UP, PackedVector2Array([Vector2(0.04, 0),
		Vector2(0.035, 0.02), Vector2(0.02, 0.05), Vector2(0, 0.05)]), 12)


## The middle of the steering wheel: low enough to see over (C-16; it stood level with the driver's chin).
func _helm() -> Vector3:
	return Vector3(0.48, _deck + 0.9, 0.27)


## D-1606: at the helm, both hands on the wheel; in the small boat, the right hand on the tiller behind.
func seating(seat: int, v: Vehicle) -> Dictionary:
	var out := _sit(data.seats[seat], 0.05, _deck, 0.36)
	if seat == 0 and _speed:
		var wc := _helm()
		var ax := Vector3(0, 0.55, 1).normalized()
		for i in 2:
			out.hands[i] = wc + Basis(ax, clampf(v.steer * 2.0, -0.9, 0.9)) * Vector3(-0.17 if i == 0 else 0.17, 0.0, 0.0)
			out.bars[i] = Basis(ax, clampf(v.steer * 2.0, -0.9, 0.9)) * Vector3(0, 0.88, -0.48)
	elif seat == 0 and _motor:
		out.hands[1] = _motor.transform * Vector3(0, 0.23, -0.6)
		out.bars[1] = (_motor.transform.basis * Vector3(0, -0.1, -1)).normalized()
	out.grip = 1.0 if seat == 0 else 0.0
	return out


## Split consoles: rounded bodies, sloped dash, gauges, compass, wheel, throttle, wrap-round windscreens.
func _consoles(k: PartKit) -> void:
	var z0 := -0.05
	for side: float in [-1.0, 1.0]:
		var cx := side * 0.5
		var helm := side > 0.0
		k.blob("paint", TOPSIDE, Vector3(cx, _deck + 0.43, z0), Vector3(0.36, 0.43, 0.3), Basis(), 0.18)
		k.blob("paint", paint, Vector3(cx, _deck + 0.09, z0), Vector3(0.365, 0.03, 0.305), Basis(), 0.18)   # toe band
		var dash_b := Basis(Vector3.RIGHT, 0.32)
		var dash_c := Vector3(cx, _deck + 0.87, z0 + 0.06)
		k.box("polymer", MOTOR, dash_c, Vector3(0.66, 0.03, 0.42), dash_b)
		var up := dash_b * Vector3.UP
		if helm:
			for gx: float in [-0.14, -0.02, 0.1]:         # three gauges, on the sloped face (C-16: they were sunk in it, out of sight)
				var g := dash_c + dash_b * Vector3(gx, 0.017, -0.05)
				k.push(Transform3D(Basis().scaled(Vector3.ONE * 1.18), g * (1.0 - 1.18)))
				k.annulus("chrome", STEEL, g, up, 0.038, 0.048, 0.01, 20)
				k.cyl("plastic_gloss", Color(0.03, 0.03, 0.035), g - up * 0.004, g + up * 0.002, 0.039, -1.0, 20)
				k.fine = true
				var gu := dash_b * Vector3.FORWARD                 # C-16: a printed scale, lit from behind once the engine runs
				var gr := Vector3.RIGHT
				for q in 9:
					var a := deg_to_rad(-120.0 + q * 30.0)
					var d := gr * sin(a) + gu * cos(a)
					k.plate("head" if q % 2 == 0 else "plastic_gloss", Color(0.8, 0.8, 0.76), g + up * 0.0026 + d * 0.031, d, d.cross(up), PackedVector2Array([Vector2(-0.004, -0.0007), Vector2(0.004, -0.0007), Vector2(0.004, 0.0007), Vector2(-0.004, 0.0007)]), 0.0006)
				k.cyl("plastic_gloss", MOTOR, g, g + up * 0.006, 0.006, -1.0, 10)
				k.box("plastic_gloss", Color(0.95, 0.4, 0.1), g + up * 0.004 + dash_b * Vector3(0.012, 0, 0.006),
					Vector3(0.028, 0.002, 0.004), dash_b * Basis(Vector3.UP, 0.6))
				k.fine = false
				k.pop()
			# an echo sounder on a bracket (C-16): a lit screen with the sea floor drawn in bars, three keys
			var es := dash_c + dash_b * Vector3(0.24, 0.09, -0.12)
			var eb := Basis(Vector3.RIGHT, 1.15)
			k.blob("polymer", MOTOR, es, Vector3(0.085, 0.018, 0.062), eb, 0.25)
			k.cyl("metal_dark", MOTOR, es - up * 0.03, dash_c + dash_b * Vector3(0.24, 0, -0.12), 0.014, 0.022, 10)
			k.box("plastic_gloss", Color(0.01, 0.015, 0.02), es + eb * Vector3(-0.012, 0.0185, 0), Vector3(0.12, 0.002, 0.09), eb)
			for q in 14:
				var tall := 0.012 + 0.012 * absf(sin(q * 0.7)) + 0.006 * sin(q * 2.3)
				k.box("stbd", Color(0.1, 0.5, 0.2), es + eb * Vector3(-0.066 + q * 0.0083, 0.0198, 0.04 - tall * 0.5), Vector3(0.0062, 0.0008, tall), eb)
			for q in 3:
				k.blob("rubber", Color(0.2, 0.2, 0.2), es + eb * Vector3(0.065, 0.0185, -0.028 + q * 0.028), Vector3(0.009, 0.004, 0.007), eb, 0.4, 8, 5)
			# the wheel on its column, facing the driver
			var wc := _helm()
			var ax := Vector3(0, 0.55, 1).normalized()
			k.cyl("polymer", MOTOR, dash_c + Vector3(0.02, 0.0, 0.12), wc - ax * 0.03, 0.03, 0.022, 10)
			k.torus("rubber", MOTOR, wc, ax, 0.17, 0.014, 28, 8)
			var fr := PartKit.frame_for(ax)
			for i in 3:
				var a := TAU * i / 3.0 + PI * 0.5
				var d := (fr[0] as Vector3) * cos(a) + (fr[1] as Vector3) * sin(a)
				k.tube("metal_bright", STEEL, PackedVector3Array([wc + d * 0.03, wc + d * 0.16 - ax * 0.01]), 0.008, 6)
			k.lathe("chrome", STEEL, wc - ax * 0.01, ax, PackedVector2Array([Vector2(0.04, 0), Vector2(0.038, 0.02),
				Vector2(0.02, 0.035), Vector2(0, 0.037)]), 14)
			# throttle box on the outboard side
			var tb := Vector3(cx + 0.34, _deck + 0.74, z0 + 0.18)
			k.blob("polymer", MOTOR, tb, Vector3(0.04, 0.07, 0.08), Basis(), 0.3)
			k.tube("chrome", STEEL, PackedVector3Array([tb + Vector3(0.04, 0.02, 0), tb + Vector3(0.06, 0.12, -0.06)]), 0.01, 8)
			k.blob("polymer", MOTOR, tb + Vector3(0.06, 0.13, -0.065), Vector3(0.05, 0.022, 0.022), Basis(), 0.5)
			# compass
			var cp := dash_c + dash_b * Vector3(-0.26, 0.015, -0.12)
			k.cyl("polymer", MOTOR, cp, cp + up * 0.02, 0.045, -1.0, 16)
			k.lathe("glass", GLASS, cp + up * 0.02, up, PackedVector2Array([Vector2(0.042, 0), Vector2(0.035, 0.025),
				Vector2(0.018, 0.038), Vector2(0, 0.042)]), 16)
		else:
			# a glovebox door on the passenger side
			k.fine = true
			k.box("polymer", Color(0.75, 0.75, 0.72), Vector3(cx, _deck + 0.5, z0 + 0.3), Vector3(0.42, 0.28, 0.01))
			k.box("chrome", STEEL, Vector3(cx, _deck + 0.6, z0 + 0.31), Vector3(0.1, 0.015, 0.012))
			k.fine = false
		# wrap-round windscreen: bottom on the console's front edge, raked back, its outer end curving aft
		var inner_x := cx - side * 0.34
		var outer_x := cx + side * 0.36
		var h := 0.42
		var bot := PackedVector3Array()
		var top := PackedVector3Array()
		for i in 11:
			var t := i / 10.0
			var wrap := pow(t, 3.0) * 0.28
			var x := lerpf(inner_x, outer_x, t)
			var b := Vector3(x, _deck + 0.86, z0 - 0.26 + wrap)
			bot.append(b)
			top.append(b + Vector3(-side * wrap * 0.15, h, h * 0.55))
		var rows := []
		for j in 5:
			var r := []
			for i in 11:
				r.append(bot[i].lerp(top[i], j / 4.0))
			rows.append(r)
		k.grid("glass", GLASS, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3(0, 0.3, -1))
		k.tube("metal", Color(0.62, 0.63, 0.65), top, 0.011, 6)                    # aluminium frame
		k.tube("rubber", RUBBER, bot, 0.009, 6)
		k.tube("metal", Color(0.62, 0.63, 0.65), PackedVector3Array([bot[10], top[10]]), 0.011, 6)
		k.tube("metal", Color(0.62, 0.63, 0.65), PackedVector3Array([bot[0], top[0]]), 0.009, 6)


## Helm seats on pedestals, the rear bench with backrest, all with piping.
func _seats(k: PartKit) -> void:
	var pipe := paint.darkened(0.1)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.48
		var z := 0.6
		k.annulus("metal_bright", STEEL, Vector3(x, _deck + 0.006, z), Vector3.UP, 0.0, 0.13, 0.012, 20)
		k.cyl("metal_bright", STEEL, Vector3(x, _deck, z), Vector3(x, _deck + 0.28, z), 0.035, -1.0, 12)
		k.blob("polymer", MOTOR, Vector3(x, _deck + 0.29, z), Vector3(0.2, 0.02, 0.18), Basis(), 0.3)
		k.blob("leather", CUSHION, Vector3(x, _deck + 0.36, z), Vector3(0.26, 0.07, 0.24), Basis(), 0.3)
		var bb := Basis(Vector3.RIGHT, 0.15)
		k.blob("leather", CUSHION, Vector3(x, _deck + 0.66, z + 0.25), Vector3(0.26, 0.24, 0.07), bb, 0.3)
		k.blob("leather", paint, Vector3(x, _deck + 0.66, z + 0.27), Vector3(0.265, 0.12, 0.055), bb, 0.3)   # side panel band
		k.fine = true
		var ring := PartKit.ring(Vector3(x, _deck + 0.405, z), Vector3.RIGHT, Vector3.BACK, 0.255, 0.235, 24, 0.0, 0.3)
		ring.append(ring[0])
		k.tube("leather", pipe, PackedVector3Array(ring), 0.006, 5, false)
		k.fine = false
	# rear bench
	var bz := 2.15
	var f := (_L * 0.5 - bz) / _L
	var hx := _x_at(f, _deck + 0.3) - 0.08
	k.blob("paint", LINER, Vector3(0, _deck + 0.14, bz), Vector3(hx, 0.14, 0.3), Basis(), 0.15)
	k.blob("leather", CUSHION, Vector3(0, _deck + 0.33, bz), Vector3(hx - 0.02, 0.07, 0.3), Basis(), 0.25)
	var back := Basis(Vector3.RIGHT, 0.2)
	k.blob("leather", CUSHION, Vector3(0, _deck + 0.6, bz + 0.37), Vector3(hx - 0.04, 0.22, 0.07), back, 0.25)
	k.blob("leather", paint, Vector3(0, _deck + 0.6, bz + 0.39), Vector3(hx - 0.03, 0.1, 0.055), back, 0.25)
	k.fine = true
	for i in 3:                                         # stitched seams between the cushions
		var sx := lerpf(-hx, hx, (i + 1) / 4.0)
		k.cyl("leather", pipe, Vector3(sx, _deck + 0.4, bz - 0.29), Vector3(sx, _deck + 0.4, bz + 0.29), 0.005, -1.0, 4)
	var ring2 := PartKit.ring(Vector3(0, _deck + 0.375, bz), Vector3.RIGHT, Vector3.BACK, hx - 0.025, 0.29, 32, 0.0, 0.25)
	ring2.append(ring2[0])
	k.tube("leather", pipe, PackedVector3Array(ring2), 0.006, 5, false)
	k.fine = false


# ------------------------------------------------------------------------------------------------ dinghy


## Ribs, floorboards, thwarts with knees, stringers, oarlocks and oars, breasthook, painter, fuel tank, fender.
func _dinghy_inside(k: PartKit) -> void:
	# ribs: one piece side to side, following the inside of the planking
	for f in _stations(0.08, 0.86, 10):
		var c := _curve(f)
		var cum := _cum(c)
		var p := _offset(_band(c, cum, 0.0, cum[cum.size() - 1], 10), -0.026, -0.026)
		var path := PackedVector3Array()
		for i in range(p.size() - 1, -1, -1):
			path.append(Vector3(-p[i].x, p[i].y, _z(f)))
		for i in range(1, p.size()):
			path.append(Vector3(p[i].x, p[i].y, _z(f)))
		k.tube("wood", WOOD_DARK, path, 0.014, 4)
	# floorboards
	var fy := _keel(0.4) + 0.1
	for x: float in [-0.14, 0.0, 0.14]:
		var za := _z(0.1)
		var zb := _z(0.72)
		k.box("wood", WOOD.lightened(0.05 * (1 + int(x * 10) % 2)), Vector3(x, fy, (za + zb) * 0.5), Vector3(0.12, 0.018, za - zb))
	# stringers (risers) that carry the thwarts
	var ty := _deck + 0.47
	for s: float in [-1.0, 1.0]:
		var path := PackedVector3Array()
		for f in _stations(0.05, 0.85, 14):
			path.append(Vector3(s * (_x_at(f, ty - 0.04) - 0.03), ty - 0.04, _z(f)))
		k.tube("wood", WOOD, path, 0.016, 4)
	# thwarts with knees
	for z: float in [-0.75, 0.35, 1.5]:
		var f := (_L * 0.5 - z) / _L
		var hx := _x_at(f, ty) - 0.03
		k.box("wood", WOOD, Vector3(0, ty, z), Vector3(hx * 2.0, 0.045, 0.26))
		k.fine = true
		for s: float in [-1.0, 1.0]:
			k.plate("wood", WOOD_DARK, Vector3(s * (hx - 0.005), ty + 0.02, z), Vector3(-s, 0, 0), Vector3.UP,
				PackedVector2Array([Vector2(0, 0), Vector2(0.12, 0), Vector2(0, 0.14)]), 0.03)
			k.bolt(Vector3(s * (hx - 0.06), ty + 0.024, z), Vector3.UP, 0.005)
		k.fine = false
	# oarlocks by the middle thwart, oars resting on the thwarts
	var oz := 0.35 + 0.28
	var of := (_L * 0.5 - oz) / _L
	for s: float in [-1.0, 1.0]:
		var x := s * (_hw(of) + 0.005)
		var y := _sheer(of) + 0.01
		k.cyl("metal_dark", MOTOR_LOW, Vector3(x, y - 0.05, oz), Vector3(x, y + 0.02, oz), 0.012, -1.0, 8)
		var horn := PackedVector3Array()
		for i in 9:
			var a := PI * i / 8.0
			horn.append(Vector3(x, y + 0.02 + sin(a) * 0.05, oz + cos(a) * 0.05))
		k.tube("metal_dark", MOTOR_LOW, horn, 0.007, 6, false)
		var ox := s * 0.3
		var oy := ty + 0.04
		k.cyl("wood", WOOD.lightened(0.15), Vector3(ox, oy, -1.25), Vector3(ox, oy, 1.1), 0.02, -1.0, 8)
		k.blob("wood", WOOD.lightened(0.15), Vector3(ox, oy, 1.32), Vector3(0.075, 0.008, 0.24), Basis(), 0.6)
		k.cyl("wood", WOOD_DARK, Vector3(ox, oy, -1.25), Vector3(ox, oy, -1.4), 0.016, -1.0, 8)          # grip
		k.cyl("leather", Color(0.55, 0.45, 0.3), Vector3(ox, oy, 0.25), Vector3(ox, oy, 0.5), 0.023, -1.0, 8)   # leather sleeve
	# breasthook at the bow, painter coiled on it
	var bf := 0.9
	var bhw := _hw(bf)
	k.plate("wood", WOOD, Vector3(0, _sheer(bf) - 0.01, _z(bf)), Vector3.RIGHT, Vector3.FORWARD,
		PackedVector2Array([Vector2(-bhw, 0), Vector2(bhw, 0), Vector2(0, (_z(bf) + _L * 0.5) * 0.98)]), 0.03)
	for i in 3:
		k.torus("fabric", Color(0.75, 0.68, 0.5), Vector3(0, _sheer(bf) + 0.015 + i * 0.012, _z(bf) - 0.12), Vector3.UP, 0.1 - i * 0.012, 0.008, 20, 5)
	# portable fuel tank with hose and primer bulb
	var tk := Vector3(-0.32, fy + 0.12, 1.72)
	k.blob("polymer", Color(0.75, 0.1, 0.06), tk, Vector3(0.17, 0.11, 0.24), Basis(), 0.25)
	k.cyl("polymer", MOTOR, tk + Vector3(0, 0.1, -0.12), tk + Vector3(0, 0.13, -0.12), 0.03, -1.0, 12)
	var hose := PackedVector3Array([tk + Vector3(0.05, 0.11, 0.18), tk + Vector3(0.12, 0.2, 0.3), Vector3(-0.05, _stern + 0.02, _L * 0.5 - 0.15),
		Vector3(0, _stern + 0.08, _L * 0.5 + 0.06)])
	k.tube("rubber", MOTOR, hose, 0.008, 6)
	k.blob("rubber", MOTOR, (hose[1] + hose[2]) * 0.5, Vector3(0.022, 0.022, 0.045), Basis(Vector3.UP, 0.6), 0.8)
	# a fender hanging over the side
	var fz := 0.0
	var fx := _hw(0.5) + 0.07
	k.tube("fabric", Color(0.85, 0.85, 0.82), PackedVector3Array([Vector3(fx - 0.08, _sheer(0.5) + 0.01, fz), Vector3(fx, _sheer(0.5) - 0.02, fz),
		Vector3(fx, _sheer(0.5) - 0.12, fz)]), 0.005, 4)
	k.blob("rubber", Color(0.8, 0.8, 0.78), Vector3(fx, _sheer(0.5) - 0.32, fz), Vector3(0.07, 0.2, 0.07), Basis(), 0.8)


# ------------------------------------------------------------------------------------------------ lights


func _boat_lights(k: PartKit) -> void:
	var f := 0.86
	for s: float in [-1.0, 1.0]:
		var p := Vector3(s * (_hw(f) + 0.03), _sheer(f) - 0.07, _z(f))
		k.blob("polymer", MOTOR, p, Vector3(0.022, 0.032, 0.07), Basis(), 0.4)
		k.blob("port" if s < 0.0 else "stbd", Color.WHITE, p + Vector3(s * 0.012, 0.0, -0.012), Vector3(0.014, 0.024, 0.045), Basis(), 0.5)
	var mast := Vector3(-0.55, data.draft + 1.98, _L * 0.5 - 0.3) if _speed else Vector3(0.0, data.draft + 0.95, _L * 0.5 - 0.3)
	if not _speed:
		k.cyl("metal_bright", STEEL, Vector3(0, _stern, _L * 0.5 - 0.3), mast - Vector3(0, 0.05, 0), 0.012, -1.0, 8)
	k.cyl("polymer", MOTOR, mast - Vector3(0, 0.06, 0), mast - Vector3(0, 0.02, 0), 0.035, -1.0, 12)
	k.lathe("head", Color.WHITE, mast - Vector3(0, 0.02, 0), Vector3.UP, PackedVector2Array([Vector2(0.03, 0),
		Vector2(0.028, 0.05), Vector2(0.015, 0.07), Vector2(0, 0.075)]), 12)
	k.blob("tail", Color.WHITE, Vector3(-0.3 if _speed else 0.25, _stern - 0.06, _L * 0.5 + 0.02), Vector3(0.05, 0.025, 0.012), Basis(), 0.4)


# ------------------------------------------------------------------------------------------------ outboard


## The outboard on its own pivot (it steers and tilts) with the propeller on its own node (it spins).
func _build_motor(with_fine: bool) -> void:
	var sc := 1.0 if _speed else 0.62
	_motor = Node3D.new()
	_motor.name = "Motor"
	_motor.position = Vector3(0, _stern + 0.02, _L * 0.5 + 0.015)
	_motor.rotation = motor_pose(0.0, _tilt_up)        # a boat nobody is driving has its motor tilted up
	add_child(_motor)
	var yp := 0.08 - _motor.position.y            # anti-ventilation plate height in the motor's frame
	var zl := 0.16 * sc + 0.06                     # the leg's line, aft of the transom
	var yt := yp - 0.13 * sc                       # gearcase centre line
	var key := "boatmotor:%s" % data.id
	var k := PartKit.new(with_fine)
	if not PartKit.cached(key):
		# clamp bracket over the transom, swivel and tilt tubes
		for s: float in [-1.0, 1.0]:
			k.plate("metal_dark", MOTOR_LOW, Vector3(s * 0.09 * sc, 0, 0), Vector3.BACK, Vector3.UP, PackedVector2Array([
				Vector2(-0.1, 0.03), Vector2(0.12 * sc, 0.03), Vector2(0.14 * sc, -0.32 * sc), Vector2(0.04, -0.32 * sc),
				Vector2(0.025, -0.03), Vector2(-0.1, -0.03)]), 0.014)
		k.cyl("chrome", STEEL, Vector3(-0.13 * sc, 0.0, 0.08), Vector3(0.13 * sc, 0.0, 0.08), 0.018, -1.0, 10)
		k.cyl("metal_dark", MOTOR_LOW, Vector3(0, -0.3 * sc, zl - 0.07 * sc), Vector3(0, 0.04, zl - 0.07 * sc), 0.032 * sc, -1.0, 12)
		if not _speed:       # clamp screws with T handles inside the transom
			for s: float in [-1.0, 1.0]:
				var cs := Vector3(s * 0.09 * sc, -0.12, -0.1)
				k.cyl("metal_bright", STEEL, cs, cs + Vector3(0, 0, 0.1), 0.008, -1.0, 8)
				k.cyl("metal_bright", STEEL, cs - Vector3(0.035, 0, 0), cs + Vector3(0.035, 0, 0), 0.006, -1.0, 6)
		# the leg: a foil from under the cowl down to the anti-ventilation plate
		var leg := PackedVector3Array([Vector3(0, 0.02, zl), Vector3(0, (yp + 0.02) * 0.5, zl + 0.01), Vector3(0, yp + 0.01, zl + 0.03)])
		k.loft("paint", MOTOR, leg, [Vector4(0.075 * sc, 0.15 * sc, 0.6, 0), Vector4(0.045 * sc, 0.12 * sc, 0.6, 0),
			Vector4(0.04 * sc, 0.12 * sc, 0.6, 0)], Vector3.RIGHT, 14)
		k.plate("paint", MOTOR, Vector3(0, yp, zl), Vector3.RIGHT, Vector3.BACK, PackedVector2Array([Vector2(-0.12 * sc, -0.12 * sc),
			Vector2(0.12 * sc, -0.12 * sc), Vector2(0.13 * sc, 0.12 * sc), Vector2(0.06 * sc, 0.2 * sc), Vector2(-0.06 * sc, 0.2 * sc),
			Vector2(-0.13 * sc, 0.12 * sc)]), 0.01)
		k.cyl("paint", MOTOR, Vector3(0, yp, zl + 0.02), Vector3(0, yt, zl + 0.02), 0.04 * sc, 0.035 * sc, 10)
		k.lathe("paint", MOTOR, Vector3(0, yt, zl + 0.16 * sc), Vector3.FORWARD, PackedVector2Array([Vector2(0.0, 0.0),
			Vector2(0.045 * sc, 0.02 * sc), Vector2(0.056 * sc, 0.08 * sc), Vector2(0.05 * sc, 0.2 * sc), Vector2(0.03 * sc, 0.28 * sc),
			Vector2(0.0, 0.31 * sc)]), 14)
		k.plate("paint", MOTOR, Vector3(0, yt - 0.04 * sc, zl), Vector3.BACK, Vector3.UP, PackedVector2Array([Vector2(-0.08 * sc, 0),
			Vector2(0.1 * sc, 0), Vector2(0.08 * sc, -0.13 * sc), Vector2(0.02 * sc, -0.15 * sc)]), 0.012)       # skeg
		k.fine = true
		k.plate("cast", Color(0.6, 0.6, 0.6), Vector3(0, yp - 0.006, zl + 0.14 * sc), Vector3.BACK, Vector3.UP,
			PackedVector2Array([Vector2(0, 0), Vector2(0.06 * sc, 0), Vector2(0.06 * sc, -0.03 * sc), Vector2(0, -0.02 * sc)]), 0.01)   # trim tab
		for s: float in [-1.0, 1.0]:      # water intake slots on the gearcase
			for i in 4:
				k.box("polymer", Color(0.01, 0.01, 0.01), Vector3(s * 0.046 * sc, yt + 0.035 * sc, zl - 0.06 * sc + i * 0.022 * sc),
					Vector3(0.006, 0.03 * sc, 0.008 * sc))
		k.fine = false
		# cowl: lower pan, top cowl, parting line, side stripe, vents, telltale
		var zc := zl + 0.04 * sc
		k.blob("plastic_gloss", MOTOR_LOW, Vector3(0, 0.09 * sc, zc), Vector3(0.2, 0.11, 0.3) * sc, Basis(), 0.35)
		k.blob("plastic_gloss", MOTOR, Vector3(0, 0.34 * sc, zc + 0.01 * sc), Vector3(0.21, 0.2, 0.32) * sc, Basis(), 0.35)
		var ring := PartKit.ring(Vector3(0, 0.19 * sc, zc + 0.005 * sc), Vector3.RIGHT, Vector3.BACK, 0.212 * sc, 0.318 * sc, 28, 0.0, 0.35)
		ring.append(ring[0])
		k.tube("chrome", STEEL, PackedVector3Array(ring), 0.005 * sc, 5, false)
		for s: float in [-1.0, 1.0]:
			k.plate("plastic_gloss", paint, Vector3(s * 0.207 * sc, 0.33 * sc, zc), Vector3.BACK * s, Vector3.UP, PackedVector2Array([
				Vector2(-0.24 * sc, -0.02 * sc), Vector2(0.22 * sc, 0.06 * sc), Vector2(0.24 * sc, 0.1 * sc), Vector2(-0.22 * sc, 0.02 * sc)]), 0.004)
		k.fine = true
		for i in 4:
			k.box("polymer", Color(0.01, 0.01, 0.01), Vector3(0, 0.5 * sc, zc + 0.1 * sc + i * 0.035 * sc), Vector3(0.18 * sc, 0.012, 0.012 * sc))
		k.cyl("chrome", STEEL, Vector3(0.1 * sc, 0.06 * sc, zc - 0.29 * sc), Vector3(0.1 * sc, 0.06 * sc, zc - 0.31 * sc), 0.006, -1.0, 6)
		k.fine = false
		if _speed:           # control cables into the transom
			for s: float in [-0.04, 0.04]:
				k.tube("rubber", MOTOR, PackedVector3Array([Vector3(s, 0.04, zc - 0.29), Vector3(s, 0.02, -0.05), Vector3(s + 0.1, -0.1, -0.12)]), 0.012, 6)
		else:                # tiller arm with a twist grip and a kill-switch cord
			var t0 := Vector3(0, 0.12 * sc, zc - 0.3 * sc)
			var t1 := Vector3(0, 0.2, -0.55)
			k.tube("plastic_gloss", MOTOR, PackedVector3Array([t0, t0.lerp(t1, 0.6) + Vector3(0, 0.02, 0), t1]), 0.02, 8)
			k.cyl("rubber", MOTOR_LOW, t1, t1 + (t1 - t0).normalized() * 0.12, 0.024, -1.0, 10)
			k.fine = true
			k.tube("fabric", Color(0.85, 0.12, 0.08), PackedVector3Array([t0.lerp(t1, 0.5) + Vector3(0.02, 0, 0),
				t0.lerp(t1, 0.7) + Vector3(0.04, -0.06, 0), t0.lerp(t1, 0.85) + Vector3(0.03, -0.02, 0)]), 0.003, 4, false)
			k.fine = false
	k.commit(_motor, "Body", 160.0, key)
	# the propeller: hub, cone, three twisted blades
	_prop = Node3D.new()
	_prop.name = "Prop"
	_prop.position = Vector3(0, yt, zl + 0.16 * sc)
	_motor.add_child(_prop)
	var pk := PartKit.new(with_fine)
	var pkey := "boatprop:%s" % data.id
	var pc := STEEL if _speed else Color(0.15, 0.15, 0.16)
	var fin := "metal_bright" if _speed else "metal_dark"
	if not PartKit.cached(pkey):
		pk.lathe(fin, pc, Vector3.ZERO, Vector3.BACK, PackedVector2Array([Vector2(0.04 * sc, 0), Vector2(0.038 * sc, 0.07 * sc),
			Vector2(0.024 * sc, 0.1 * sc), Vector2(0.0, 0.115 * sc)]), 14)
		for b in 3:
			var phi := TAU * b / 3.0
			var rows := []
			for ri in 7:
				var r := lerpf(0.035, 0.16, ri / 6.0) * sc
				var chord := 0.1 * sc * sin(lerpf(0.5, 2.9, ri / 6.0))
				var beta := atan(0.3 / (TAU * maxf(r, 0.01)))          # pitch angle
				var er := Vector3(cos(phi), sin(phi), 0)
				var et := Vector3(-sin(phi), cos(phi), 0)
				var along := et * cos(beta) + Vector3.BACK * sin(beta)
				var thick := -et * sin(beta) + Vector3.BACK * cos(beta)
				var row := []
				for j in 10:
					var a := TAU * j / 10.0
					row.append(er * r + along * cos(a) * chord * 0.5 + thick * sin(a) * 0.005 * sc + Vector3.BACK * (0.035 * sc + r * 0.1))
				rows.append(row)
			pk.grid(fin, pc, rows, true)
	pk.commit(_prop, "Body", 60.0, pkey)


# ------------------------------------------------------------------------------------------------ running


func set_engine(on: bool) -> void:
	_engine_on = on
	_head_mat.emission_energy_multiplier = 3.0 if on else 0.0
	_tail_mat.emission_energy_multiplier = 2.0 if on else 0.0
	for m in _nav:
		m.emission_energy_multiplier = 3.0 if on else 0.0


func _wake_fx() -> void:
	_wake = _foam(36, 2.6, Vector2(1.4, 1.4))
	_wake.position = Vector3(0, data.draft + 0.02, data.length * 0.5 + 0.3)
	_wake.direction = Vector3(0, 0, 1)
	_wake.spread = 25.0
	_spray = _foam(20, 0.7, Vector2(0.5, 0.5))
	_spray.position = Vector3(0, data.draft + 0.25, -data.length * 0.5 + 0.6)
	_spray.direction = Vector3(0, 0.6, -0.4)
	_spray.spread = 60.0
	_spray.initial_velocity_min = 2.0
	_spray.initial_velocity_max = 4.0
	_spray.gravity = Vector3(0, -9.8, 0)


func _foam(n: int, life: float, sz: Vector2) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	var q := QuadMesh.new()
	q.size = sz
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.85, 0.9, 0.95, 0.5)
	m.albedo_texture = VehicleLook._puff()
	q.material = m
	p.mesh = q
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


## Motor angle for a steer value: positive steer turns the boat left, so the leg swings to push the stern right.
func motor_pose(steer: float, tilt_up: float) -> Vector3:
	return Vector3(-1.25 * tilt_up, -steer, 0)


## Every frame: the waves under the hull, planing and leaning, the wake, the lights, the motor, sinking.
func animate(v: Vehicle, delta: float) -> void:
	_show_damage(v)
	_show_hurt(v)
	var running := v.driver() != null and not v.lost
	if running != _engine_on:
		set_engine(running)
	_tilt_up = move_toward(_tilt_up, 0.0 if running else 1.0, delta * 0.8)
	_motor.rotation = motor_pose(v.steer, _tilt_up)
	if running:
		_prop.rotation.z += (6.0 + absf(v.speed) * 4.0) * signf(v.speed if absf(v.speed) > 0.1 else 1.0) * delta
	var t := Waves.now()
	var g := v.global_transform
	var L := data.length * 0.45
	var W := data.width * 0.45
	var bow := g * Vector3(0, 0, -L)
	var stern := g * Vector3(0, 0, L)
	var port := g * Vector3(-W, 0, 0)
	var stbd := g * Vector3(W, 0, 0)
	var hb := Waves.height(bow.x, bow.z, t)
	var hs := Waves.height(stern.x, stern.z, t)
	var hp := Waves.height(port.x, port.z, t)
	var hr := Waves.height(stbd.x, stbd.z, t)
	var plane := clampf(absf(v.speed) / maxf(data.max_speed, 1.0), 0.0, 1.0)
	var turn := v.speed * tan(v.steer) / maxf(data.wheelbase, 0.5)
	var lean := clampf(turn * 0.05, -0.18, 0.18)
	var target := Vector3(atan2(hb - hs, L * 2.0) + plane * 0.07, 0, atan2(hp - hr, W * 2.0) * 0.8 + lean)
	_tilt = _tilt.lerp(target, clampf(delta * 4.0, 0.0, 1.0))
	if v.lost:
		_sink = minf(_sink + delta * 0.35, 2.5)
		visible = _sink < 2.5
	rotation = Vector3(_tilt.x, 0, _tilt.z)
	position.y = (hb + hs + hp + hr) * 0.25 - _sink + plane * 0.08
	var moving := absf(v.speed) > 1.0 and not v.lost
	_wake.emitting = moving
	_spray.emitting = absf(v.speed) > 6.0 and not v.lost
