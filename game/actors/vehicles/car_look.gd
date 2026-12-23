class_name CarLook
extends VehicleLook
## A car built part by part (realism pass, D-1213), from its VehicleData side profiles plus a per-model style.
## Fictional Indian-street cars: the Pikoo hatch, the Saranga sedan, the Dabba van and the Garuda SUV (D-1369). Everything code-made
## with PartKit:
##   • body: cross-sections along the length that follow the side profile, rounded in plan at both ends, with a
##     shoulder crease, a little tumblehome, and real wheel-arch openings (the body lifts over each wheel), black
##     arch lips; the cabin is hollow (door cards, floor, sills) so you can see in;
##   • glasshouse: tinted glass all round with a painted roof, A/C pillars in paint and a blacked-out B pillar, rubber
##     seals along the belt, a headliner and pillar trims inside; roof rails or an antenna by model;
##   • front: headlamps with real depth behind one clear cover (car_lamp.gdshader, C-16), a grille (mesh,
##     slats or chrome bars by model) with a fictional badge, a bumper with an air dam and fog lamps, a number plate,
##     two wipers on the cowl; rear: tail lamps, reflectors, a hatch or boot lid with shut lines, a spoiler on the
##     hatch, a plate in its recess, an exhaust tip, a rear wiper on the hatch;
##   • sides: door shut lines, handles, mirrors with indicator repeaters, a fuel flap, sill trims; a sliding-door
##     rail on the van;
##   • inside: dashboard with an instrument hood and a centre screen, a steering wheel on its column (right-hand
##     drive), front seats with headrests, a rear bench, a gear lever, an interior mirror, sun visors;
##   • wheels: tyres with tread blocks and a sidewall, alloy (5-spoke / multi-spoke) or steel rims with a cover, lug
##     nuts, a vented disc and a caliper that steers but doesn't spin.
## Draw calls: the body (solid + glass + lamps), each wheel; a close-up layer for small parts within 14 m.

const STYLE := {
	"pikoo": {"rear": "hatch", "grille": "mesh", "rim": "five", "cladding": true, "spoiler": true, "antenna": true},
	"saranga": {"rear": "boot", "grille": "bars", "rim": "multi", "chrome": true, "antenna": true},
	"dabba": {"rear": "van", "grille": "slats", "rim": "steel", "rails": true, "sliding": true},
	"garuda": {"rear": "hatch", "grille": "bars", "rim": "five", "cladding": true, "rails": true, "chrome": true,
		"spoiler": true},   # the intro's black SUV (D-1369)
}
const P_BODY := 0.22                 ## squareness of the body sections (lower = boxier)
const SIDES := 32                    ## points round a body section
const STEP := 0.05                   ## metres between sections

var style: Dictionary
var paint: Color
var _amber_mat: StandardMaterial3D
var _lamp_mat: ShaderMaterial        ## this car's headlamps (car_lamp.gdshader)
var _wrecked := false

const CARD_IN := 0.047               ## the door cards are this far inside the paint
const BLACK := Color(0.03, 0.03, 0.032)
const TRIM := Color(0.06, 0.06, 0.065)
const INTERIOR := Color(0.09, 0.085, 0.08)
const SEAT := Color(0.12, 0.11, 0.1)
const CHROME := Color(0.85, 0.86, 0.88)
const GLASS := Color(0.04, 0.06, 0.07, 0.5)


static func V(f: float, y: float, s := 0.0) -> Vector3:
	return Vector3(s, y, -f)


func _build() -> void:
	style = STYLE.get(data.id, STYLE.saranga)
	paint = data.paint
	_body_mat = StandardMaterial3D.new()          # kept for VehicleLook's damage code
	_head_mat = _glow_mat(Color(1.0, 0.96, 0.88))
	_tail_mat = _glow_mat(Color(1.0, 0.04, 0.02))
	_amber_mat = _glow_mat(Color(1.0, 0.5, 0.05))
	_amber_mat.emission_energy_multiplier = 0.05
	var with_fine := Greybox.use_realism() or OS.get_name() != "Android"
	_prepare()
	_lamp_mat = ShaderMaterial.new()
	_lamp_mat.shader = preload("res://game/art/shaders/car_lamp.gdshader")
	var unit := _lamp_unit(1.0)
	_lamp_mat.set_shader_parameter("centre", (unit.c as Vector3) + (unit.b as Basis) * V(0.02, 0.0))
	_lamp_mat.set_shader_parameter("lean", unit.lean)
	var lamps := {"head": _head_mat, "tail": _tail_mat, "amber": _amber_mat, "carglass": _car_glass(), "lamp": _lamp_mat}
	var k := PartKit.new(with_fine)
	k.custom_mats = lamps
	k.solid_mat = _finish()
	var key := "car:%s:%s:body" % [data.id, paint.to_html()]
	if not PartKit.cached(key):
		_body(k)
		_glasshouse(k)
		_front(k)
		_back(k)
		_sides(k)
		_inside(k)
	k.commit(self, "Body", 160.0, key)
	_build_car_wheels(with_fine)
	_build_cockpit(with_fine)
	if Greybox.use_realism():
		for s: float in [-1.0, 1.0]:
			var b := SpotLight3D.new()
			b.light_color = Color(1.0, 0.95, 0.85)
			b.spot_range = LIGHT_RANGE
			b.spot_angle = 28.0
			b.spot_attenuation = 1.2
			b.light_energy = 3.0
			b.shadow_enabled = false
			b.position = V(_x1 - 0.08, _head_y, s * (data.width * 0.5 - 0.22))
			b.rotation.x = deg_to_rad(-6.0)
			add_child(b)
			_beams.append(b)
	set_engine(false)


## The body's surface with this model's measures: where the wheels throw their spray and where the doors shut.
func _finish() -> ShaderMaterial:
	var lines := [_door_f, _door_b] if style.get("sliding", false) else [_door_f, _door_b, _door_r]
	return finish("car:" + data.id, {"body": Vector4(-_x1, -_x0, _edges(data.body_profile, 0.0).x, data.width * 0.5),
		"wheels": Vector3(-_wx[0], -_wx[1], _arch_r),
		"shut": Vector4(-lines[0], -lines[1], -lines[-1], lines.size()),
		"shut_y": Vector2(_bp(_door_b, -0.75).y, _bp(_door_b, _belt_a(_door_b)).y)})


func set_engine(on: bool) -> void:
	super.set_engine(on)
	_lamp_mat.set_shader_parameter("on", 1.0 if on else 0.0)


# ------------------------------------------------------------------------------------------------ the shape

var _x0 := 0.0                        ## rear end (profile x)
var _x1 := 0.0                        ## front end
var _cab0 := 0.0                      ## the cabin's rear and front ends
var _cab1 := 0.0
var _roof0 := 0.0                     ## the flat roof's ends
var _roof1 := 0.0
var _arch_r := 0.0
var _wx := []                         ## wheel stations (profile x)
var _head_y := 0.7
var _door_f := 0.0                    ## front door's front edge, B pillar, rear door's rear edge
var _door_b := 0.0
var _door_r := 0.0


func _prepare() -> void:
	_x0 = INF
	_x1 = -INF
	for p in data.body_profile:
		_x0 = minf(_x0, p.x)
		_x1 = maxf(_x1, p.x)
	_cab0 = INF
	_cab1 = -INF
	var top := -INF
	for p in data.cabin_profile:
		_cab0 = minf(_cab0, p.x)
		_cab1 = maxf(_cab1, p.x)
		top = maxf(top, p.y)
	_roof0 = INF
	_roof1 = -INF
	for p in data.cabin_profile:
		if p.y > top - 0.12:
			_roof0 = minf(_roof0, p.x)
			_roof1 = maxf(_roof1, p.x)
	_arch_r = data.wheel_radius + 0.07
	_wx = [data.wheelbase * 0.5, -data.wheelbase * 0.5]
	var e := _edges(data.body_profile, _x1 - 0.12)
	_head_y = lerpf(e.x, e.y, 0.72)
	_door_f = minf(_cab1 - 0.05, _wx[0] - _arch_r - 0.03)
	_door_r = maxf(_cab0 + 0.45, _wx[1] + _arch_r + 0.03) if style.rear != "van" else _wx[1] + _arch_r + 0.03
	_door_b = lerpf(_door_r, _door_f, 0.5) + 0.05


## Lowest and highest y of a closed profile at x.
static func _edges(profile: PackedVector2Array, x: float) -> Vector2:
	var lo := INF
	var hi := -INF
	for i in profile.size():
		var a := profile[i]
		var b := profile[(i + 1) % profile.size()]
		if (a.x - x) * (b.x - x) <= 0.0 and absf(b.x - a.x) > 1e-6:
			var y := lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
			lo = minf(lo, y)
			hi = maxf(hi, y)
	return Vector2(lo, hi) if lo < INF else Vector2(0.3, 0.3)


## The body at station x: Vector3(bottom, top, half width). The bottom lifts over each wheel (the arch).
func _sec(x: float) -> Vector3:
	var e := _edges(data.body_profile, clampf(x, _x0 + 0.005, _x1 - 0.005))
	var lo := e.x
	for wx: float in _wx:
		var d := absf(x - wx)
		if d < _arch_r:
			lo = maxf(lo, data.wheel_radius + sqrt(_arch_r * _arch_r - d * d))
	lo = minf(lo, e.y - 0.08)
	var hw := data.width * 0.5
	var round_len := 0.3
	var u := maxf((x - (_x1 - round_len)) / round_len, ((_x0 + round_len) - x) / round_len)
	if u > 0.0:
		hw *= 1.0 - 0.13 * u * u              # rounded corners in plan view
	return Vector3(lo, e.y, hw)


## A point on the body surface: station x, angle a (0 = right side middle, PI/2 = top, -PI/2 = bottom).
func _bp(x: float, a: float, out := 0.0) -> Vector3:
	var s := _sec(x)
	var mid := (s.x + s.y) * 0.5
	var hh := (s.y - s.x) * 0.5
	var cs := cos(a)
	var sn := sin(a)
	var px := signf(cs) * pow(absf(cs), P_BODY) * s.z
	var py := mid + signf(sn) * pow(absf(sn), P_BODY) * hh
	px *= lerpf(1.0, 0.95, smoothstep(mid, s.y, py))                     # tumblehome toward the top
	var crease := s.y - minf(0.16, hh * 0.6)
	px += signf(px) * 0.009 * exp(-pow((py - crease) / 0.022, 2.0)) * smoothstep(0.3, 0.6, absf(cs))
	var n := Vector3(signf(px) * pow(absf(cs), 0.6), signf(sn) * pow(absf(sn), 0.6), 0.0).normalized()
	return Vector3(px, py, -x) + n * out


func _in_cabin(x: float) -> bool:
	return x > _cab0 + 0.02 and x < _cab1 - 0.02


## Where the glass meets the body top at station x: the angle on the body ring and the point.
func _belt_a(x: float) -> float:
	return acos(clampf(pow(0.9, 1.0 / P_BODY), 0.0, 1.0))


func _stations(a: float, b: float, step := STEP) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := maxi(2, int(ceil((b - a) / step)) + 1)
	for i in n:
		out.append(lerpf(a, b, float(i) / (n - 1)))
	return out


func _body(k: PartKit) -> void:
	var ae := _belt_a(0.0)
	# hood/nose and boot/tail: closed sections; the cabin: open-topped (a U), with door cards inside
	var front := _stations(_cab1 - 0.02, _x1 - 0.004)
	var rear := _stations(_x0 + 0.004, _cab0 + 0.02)
	var mid := _stations(_cab0 + 0.02, _cab1 - 0.02)
	for pi in 2:
		var part: PackedFloat32Array = front if pi == 0 else rear
		var is_front := pi == 0
		var rows := []
		for x in part:
			var r := []
			for i in SIDES:
				r.append(_bp(x, TAU * i / SIDES))
			rows.append(r)
		k.grid("paint", paint, rows, true)
		# the open end toward the cabin: the firewall / rear bulkhead (dark), and the far end's cap
		var inner_end: Array = rows[0] if is_front else rows[rows.size() - 1]
		var outer_end: Array = rows[rows.size() - 1] if is_front else rows[0]
		k.fan("paint", INTERIOR, PackedVector3Array(inner_end), _centre_of(rows[1] if is_front else rows[rows.size() - 2]))
		k.fan("paint", paint, PackedVector3Array(outer_end), _centre_of(rows[rows.size() - 2] if is_front else rows[1]))
	var outer := []
	var inner := []
	var n_u := 26
	for x in mid:
		var r := []
		var ri := []
		for i in n_u:
			var a := lerpf(PI - ae, TAU + ae, float(i) / (n_u - 1))
			r.append(_bp(x, a))
			ri.append(_bp(x, a, -0.045))
		outer.append(r)
		inner.append(ri)
	k.grid("paint", paint, outer, false)
	var c := Vector3(0, 0.6, 0)
	k.grid("fabric", INTERIOR, inner, false, false, func(p: Vector3) -> Vector3: return Vector3(-p.x, c.y - p.y, 0.0))
	# door tops: a padded trim from the paint over to the door card, both sides
	for side: int in [0, n_u - 1]:
		var strip := []
		for j in mid.size():
			strip.append([outer[j][side], (outer[j][side] + inner[j][side]) * 0.5 + Vector3(0, 0.012, 0), inner[j][side]])
		k.grid("rubber", BLACK, strip, false, false, func(_p: Vector3) -> Vector3: return Vector3.UP)
	# arch lips and sill trims
	for wx: float in _wx:
		for s: float in [-1.0, 1.0]:
			var pts := PackedVector3Array()
			for i in 15:
				var x: float = wx - _arch_r + 2.0 * _arch_r * i / 14.0
				var sc := _sec(x)
				pts.append(Vector3(s * (sc.z * 0.985), sc.x + 0.006, -x))
			k.tube("polymer" if style.get("cladding", false) else "paint", BLACK if style.get("cladding", false) else paint.darkened(0.1),
				pts, 0.016 if style.get("cladding", false) else 0.007, 8)
	for s: float in [-1.0, 1.0]:
		var sill := PackedVector3Array()
		for x in _stations(_wx[1] + _arch_r + 0.01, _wx[0] - _arch_r - 0.01, 0.1):
			var sc := _sec(x)
			sill.append(Vector3(s * sc.z * 0.97, sc.x + 0.03, -x))
		k.tube("polymer", BLACK if style.get("cladding", false) else TRIM, sill, 0.028, 8)
	# under: a dark floor pan, a muffler and its pipe
	var u := _edges(data.body_profile, 0.0).x            # D-1550: from the body's own foot; a tall SUV's hung below it
	k.box("metal_dark", Color(0.05, 0.05, 0.05), V((_x0 + _x1) * 0.5, u - 0.01, 0.0), Vector3(data.width * 0.72, 0.02, (_x1 - _x0) * 0.8))
	k.cyl("heat", Color(0.25, 0.22, 0.2), V(_x0 + 0.5, u - 0.05, 0.3), V(_x0 + 0.1, u - 0.05, 0.32), 0.06, -1.0, 14)
	k.cyl("heat", Color(0.3, 0.26, 0.22), V(_x0 + 0.5, u - 0.04, 0.3), V(0.6, u - 0.03, 0.05), 0.025, -1.0, 8)
	k.fine = true                                        # C-16: what a low camera sees: ribs, tank, straps, brake lines, a tow hook
	for i in 6:
		k.box("metal_dark", Color(0.08, 0.08, 0.082), V(lerpf(_wx[1] + 0.4, _wx[0] - 0.4, i / 5.0), u - 0.028, 0.0), Vector3(data.width * 0.68, 0.018, 0.05))
	for s: float in [-1.0, 1.0]:
		k.box("metal_dark", Color(0.09, 0.09, 0.092), V((_x0 + _x1) * 0.5, u - 0.034, s * data.width * 0.27), Vector3(0.06, 0.03, (_x1 - _x0) * 0.72))
	k.blob("polymer", Color(0.035, 0.035, 0.037), V(_wx[1] + 0.42, u - 0.06, -0.22), Vector3(0.27, 0.055, 0.2), Basis(), 0.35)
	for t: float in [-0.12, 0.12]:
		k.box("metal", Color(0.22, 0.22, 0.22), V(_wx[1] + 0.42, u - 0.117, -0.22 + t), Vector3(0.025, 0.004, 0.42))
	k.tube("metal", Color(0.3, 0.27, 0.2), PackedVector3Array([V(_wx[0] - 0.2, u - 0.03, -0.42), V(0.0, u - 0.03, -0.44), V(_wx[1] + 0.2, u - 0.03, -0.4)]), 0.004, 5)
	k.torus("metal_dark", Color(0.12, 0.12, 0.12), V(_x1 - 0.32, u - 0.03, 0.34), Vector3.RIGHT, 0.028, 0.007, 16, 6)
	k.fine = false
	# the running gear seen under the sills: a beam between the rear wheels, lower arms and an anti-roll bar in front,
	# and a damper up from each into its arch
	var hub_y: float = data.wheel_radius
	var tr := data.track * 0.5 - 0.09
	k.cyl("metal_dark", Color(0.07, 0.07, 0.075), V(_wx[1], hub_y, -tr), V(_wx[1], hub_y, tr), 0.035, -1.0, 10)
	k.cyl("metal_dark", Color(0.07, 0.07, 0.075), V(_wx[0] - 0.12, hub_y - 0.03, -tr), V(_wx[0] - 0.12, hub_y - 0.03, tr), 0.011, -1.0, 8)
	for s: float in [-1.0, 1.0]:
		k.cyl("metal_dark", Color(0.09, 0.09, 0.095), V(_wx[0], hub_y - 0.05, s * tr), V(_wx[0] - 0.05, u + 0.02, s * tr * 0.45), 0.02, -1.0, 8)
		for wx: float in _wx:
			k.cyl("metal_dark", Color(0.12, 0.12, 0.125), V(wx - 0.02, hub_y - 0.02, s * (tr - 0.02)), V(wx - 0.04, hub_y + _arch_r - 0.04, s * (tr - 0.08)), 0.022, -1.0, 8)


static func _centre_of(row: Array) -> Vector3:
	var c := Vector3.ZERO
	for p: Vector3 in row:
		c += p
	return c / maxf(row.size(), 1.0)


# ------------------------------------------------------------------------------------------------ glasshouse

## Glass at station x, a from 0 (right belt) over the roof to PI (left belt).
func _gp(x: float, a: float, out := 0.0) -> Vector3:
	var ae := _belt_a(x)
	var base := _bp(x, ae)
	var cab := _edges(data.cabin_profile, clampf(x, _cab0 + 0.002, _cab1 - 0.002))
	var top := maxf(cab.y, base.y + 0.002)
	var hb := absf(base.x)
	var ht := hb - minf(0.16, (top - base.y) * 0.32)
	var cs := cos(a)
	var sn := sin(a)
	var sv := pow(absf(sn), 0.35)
	var px := signf(cs) * pow(absf(cs), 0.42) * lerpf(hb, ht, sv)
	var py := base.y + sv * (top - base.y)
	var n := Vector3(signf(cs) * pow(absf(cs), 0.5) * 0.8, sv + 0.2, 0.0).normalized()
	return Vector3(px, py, -x) + n * out


func _glass_rows(x0: float, x1: float, a0: float, a1: float, out: float, n_a := 18, step := STEP) -> Array:
	var rows := []
	for x in _stations(x0, x1, step):
		var r := []
		for i in n_a:
			r.append(_gp(x, lerpf(a0, a1, float(i) / (n_a - 1)), out))
		rows.append(r)
	return rows


## A patch of the glasshouse in paint (or trim), outside and (dark) inside.
func _shell(k: PartKit, finish: String, col: Color, x0: float, x1: float, a0: float, a1: float, inside := true) -> void:
	k.grid(finish, col, _glass_rows(x0, x1, a0, a1, 0.006, 8), false, false, func(p: Vector3) -> Vector3:
		return Vector3(p.x, p.y - 0.6, 0.0))
	if inside:
		k.grid("fabric", Color(0.16, 0.15, 0.14), _glass_rows(x0, x1, a0, a1, -0.012, 8), false, false,
			func(p: Vector3) -> Vector3: return Vector3(-p.x, 0.6 - p.y, 0.0))


## D-1515: the A pillar, a little slimmer than D-1335 made it at the roof and narrowing to the cowl: a constant angle round
## the glasshouse fanned out into a broad wedge at its foot, where the section is widest.
func _a_pillar(k: PartKit, s: float, pillar: float) -> void:
	for layer in 2:
		var out := 0.006 if layer == 0 else -0.012
		var rows := []
		var xs := _stations(_roof1 - 0.02, _cab1 - 0.03, STEP)
		for xi in xs.size():
			var t := float(xi) / maxf(1.0, xs.size() - 1)     # 0 at the roof, 1 at the cowl
			var wide := lerpf(0.17, 0.085, smoothstep(0.0, 1.0, t))
			var a0 := pillar - wide if s == 0.0 else PI - pillar
			var a1 := pillar if s == 0.0 else PI - pillar + wide
			var r := []
			for i in 8:
				r.append(_gp(xs[xi], lerpf(a0, a1, float(i) / 7.0), out))
			rows.append(r)
		if layer == 0:
			k.grid("paint", paint, rows, false, false, func(p: Vector3) -> Vector3: return Vector3(p.x, p.y - 0.6, 0.0))
		else:
			k.grid("fabric", Color(0.16, 0.15, 0.14), rows, false, false,
				func(p: Vector3) -> Vector3: return Vector3(-p.x, 0.6 - p.y, 0.0))


## D-1547: a van's rear screen stands almost upright, its foot and head only a few centimetres apart in length. Parts
## placed on it by length (made for a sloping screen) missed it or lay over it, so on these the place is a share of its rise.
func _upright() -> bool:
	return _roof0 - _cab0 < 0.15


## Length at share t (0 foot, 1 roof) up the rear screen.
func _screen(t: float) -> float:
	return lerpf(_cab0 + 0.002, _roof0, t)


func _glasshouse(k: PartKit) -> void:
	var up := _upright()
	k.grid("carglass", GLASS, _glass_rows(_screen(1.0) if up else _cab0 + 0.01, _cab1 - 0.01, 0.0, PI, 0.0, 24), false, false,
		func(p: Vector3) -> Vector3: return Vector3(p.x, p.y - 0.6, 0.0))
	if up:
		k.grid("carglass", GLASS, _glass_rows(_screen(0.0), _screen(1.0), 0.0, PI, 0.0, 24, (_roof0 - _cab0) / 6.0), false, false,
			func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1))
	var pillar := 0.66                                   # where the side meets the roof / screens
	# roof, A pillars, B pillars (black), the rear quarter / C pillars
	if up:
		_shell(k, "paint", paint, _screen(0.9), _roof0, pillar, PI - pillar, false)
	_shell(k, "paint", paint, _roof0 if up else _roof0 - 0.06, _roof1 + 0.04, pillar, PI - pillar)
	for s: float in [0.0, 1.0]:
		_a_pillar(k, s, pillar)                                                       # A pillar (D-1515)
		var b0 := 0.0 if s == 0.0 else PI - pillar
		var b1 := pillar if s == 0.0 else PI
		_shell(k, "plastic_gloss", BLACK, _door_b - 0.05, _door_b + 0.05, b0, b1)       # B pillar
		var c_len := 0.32 if style.rear == "hatch" else (0.2 if style.rear == "boot" else 0.1)
		if style.rear != "boot":
			if up:
				_shell(k, "paint", paint, _screen(0.0), _roof0, b0, b1, false)     # its edge round the screen: one skin
			_shell(k, "paint", paint, _roof0 if up else _cab0 + 0.03, _roof0 + c_len, b0, b1)            # C pillar (a hatch's is broad)
		else:
			# D-1523: a saloon's small quarter glass behind the rear door, framed in black: the C pillar was one solid
			# wedge of paint from the door to the rear screen, far bulkier than a real saloon's.
			var q0 := lerpf(_cab0, _roof0, 0.78)
			var q1 := _roof0 + c_len
			var band0 := b0 if s == 0.0 else PI - pillar
			var band1 := pillar if s == 0.0 else PI - pillar + 0.16
			if s == 0.0:
				band0 = pillar - 0.16
			_shell(k, "paint", paint, _cab0 + 0.03, q0, b0, b1)                        # the C pillar's foot
			_shell(k, "paint", paint, q0 - 0.01, q1, band0, band1)                      # its band along the roof
			_shell(k, "plastic_gloss", BLACK, q0 - 0.012, q0 + 0.022, b0, b1, false)   # the glass's rear seal
			_shell(k, "plastic_gloss", BLACK, q1 - 0.04, q1, b0, b1)                    # the division bar
	# The rear screen (D-1294): a black ceramic band round its foot and the heater's fine lines across it, which is
	# how you see that it is glass at all.
	_shell(k, "plastic_gloss", BLACK, _screen(0.0) if up else _cab0 + 0.01, _screen(0.1) if up else _cab0 + 0.06, pillar, PI - pillar, false)
	# D-1548: the rubber the rear glass sits in, from its lowest edge down into the body: there was an open slit there.
	var foot := _screen(0.0) if up else _cab0 + 0.01
	var lip := []
	var sunk := []
	for i in 21:
		var p := _gp(foot, PI * i / 20.0, 0.004)
		lip.append(p)
		sunk.append(Vector3(p.x, _bp(foot, _belt_a(foot)).y - 0.004, p.z + 0.004))
	k.grid("rubber", BLACK, [sunk, lip], false, false, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1))
	# D-1335: the windscreen's black ceramic frit along its top, both A pillars and its foot, and a thin black
	# surround above each side window. It ties the glass to the body: without it the A pillar read as a loose stick
	# beside glass you could hardly see.
	_shell(k, "plastic_gloss", BLACK, _roof1 - 0.01, _roof1 + 0.05, pillar, PI - pillar, false)              # top
	_shell(k, "plastic_gloss", BLACK, _cab1 - 0.075, _cab1 - 0.02, pillar, PI - pillar, false)               # foot
	_shell(k, "plastic_gloss", BLACK, _roof1 + 0.02, _cab1 - 0.03, pillar, pillar + 0.07, false)            # A pillar edges
	_shell(k, "plastic_gloss", BLACK, _roof1 + 0.02, _cab1 - 0.03, PI - pillar - 0.07, PI - pillar, false)
	for s: float in [0.0, 1.0]:
		var w0 := pillar - 0.05 if s == 0.0 else PI - pillar
		var w1 := pillar if s == 0.0 else PI - pillar + 0.05
		_shell(k, "plastic_gloss", BLACK, _roof0 + 0.02, _roof1 + 0.02, w0, w1, false)
	k.fine = true
	for i in 7:
		var x := _screen(lerpf(0.2, 0.8, i / 6.0)) if up else lerpf(_cab0 + 0.09, _roof0 - 0.1, i / 6.0)
		var heater := PackedVector3Array()
		for j in 9:
			heater.append(_gp(x, lerpf(pillar + 0.12, PI - pillar - 0.12, j / 8.0), 0.002))
		k.tube("metal_dark", Color(0.1, 0.07, 0.05), heater, 0.0011, 4, false)
	k.fine = false
	# seals round the glass edges along the roof
	for a: float in [pillar, PI - pillar]:
		var seal := PackedVector3Array()
		for x in _stations(_roof0 if up else _roof0 - 0.05, _roof1 + 0.03, 0.1):
			seal.append(_gp(x, a, 0.008))
		k.tube("rubber", BLACK, seal, 0.006, 6)
	if style.get("rails", false):
		for s: float in [-1.0, 1.0]:
			var rail := PackedVector3Array()
			for x in _stations(_roof0 + 0.05, _roof1 - 0.05, 0.15):
				var p := _gp(x, PI * 0.5 - s * 0.7, 0.02)
				rail.append(p + Vector3(0, 0.035, 0))
			k.tube("metal", Color(0.3, 0.31, 0.33), rail, 0.014, 8)
			for x: float in [_roof0 + 0.08, (_roof0 + _roof1) * 0.5, _roof1 - 0.08]:
				var p := _gp(x, PI * 0.5 - s * 0.7, 0.01)
				k.blob("polymer", BLACK, p + Vector3(0, 0.02, 0), Vector3(0.018, 0.022, 0.04), Basis(), 0.3)
	if style.get("antenna", false):
		var p := _gp(_roof0 + 0.12, PI * 0.5, 0.004)
		k.blob("polymer", BLACK, p + Vector3(0, 0.025, 0), Vector3(0.025, 0.03, 0.07), Basis(), 0.6)    # shark fin
	# wipers parked along the screen's foot (D-1308): a pivot cap, the arm out across the glass with its spring bump,
	# and the blade lying on the glass beside it (rubber edge, metal spine). The blade used to stand out square to
	# the arm, which on the van's upright screen put it in the air in front of the glass.
	var ws := _cab1 - 0.08
	for s: float in [-0.45, 0.15]:
		var a0 := PI * 0.5 + s * 0.4
		var root := _gp(ws, a0, 0.01)
		var tip := _gp(ws - 0.05, a0 - 0.85, 0.016)
		k.blob("polymer", BLACK, root, Vector3(0.018, 0.012, 0.018), Basis(), 0.5)
		k.tube("metal_dark", BLACK, PackedVector3Array([root, root.lerp(tip, 0.35) + Vector3(0, 0.01, 0), tip]), 0.005, 6)
		var blade := PackedVector3Array()
		var spine := PackedVector3Array()
		for j in 7:
			var a := lerpf(a0 + 0.08, a0 - 0.95, j / 6.0)
			blade.append(_gp(ws - 0.07, a, 0.006))
			spine.append(_gp(ws - 0.07, a, 0.012))
		k.tube("rubber", BLACK, blade, 0.0045, 5)
		k.tube("metal_dark", BLACK, spine, 0.004, 5)
	# cowl grille below the screen
	k.box("polymer", BLACK, V(_cab1 - 0.02, _edges(data.body_profile, _cab1).y + 0.01), Vector3(data.width * 0.8, 0.02, 0.08))


# ------------------------------------------------------------------------------------------------ front and back
## A patch on the front wing's side round the headlamp's height, from d0 to d1 behind the nose, tall h0 then h1 (halves).
func _wing_patch(k: PartKit, finish: String, col: Color, s: float, d0: float, d1: float, h0: float, h1: float, out: float) -> void:
	var rows := []
	for i in 7:
		var u := i / 6.0
		var x := _x1 - 0.004 - lerpf(d0, d1, u)
		var sc := _sec(x)
		var h := lerpf(h0, h1, u * u)
		var row := []
		for j in 5:
			var y := minf(_head_y + lerpf(-h, h, j / 4.0) + 0.02 * u, sc.y - 0.012)
			var v := clampf(absf(y - (sc.x + sc.y) * 0.5) / ((sc.y - sc.x) * 0.5), 0.0, 1.0)
			var a := asin(pow(v, 1.0 / P_BODY)) * signf(y - (sc.x + sc.y) * 0.5)
			row.append(_bp(x, a if s > 0.0 else PI - a, out))
		if s < 0.0:
			row.reverse()
		rows.append(row)
	k.grid(finish, col, rows, false)


## Where the nose is (length) at height y, half a width of s across.
func _front_face(y: float, s: float) -> float:
	var x := _x1 - 0.004
	while x > _cab1:
		var sc := _sec(x)
		var cs := pow(clampf(s / (sc.z * 0.95), 0.0, 1.0), 1.0 / P_BODY)
		if absf(y - (sc.x + sc.y) * 0.5) <= pow(sqrt(1.0 - cs * cs), P_BODY) * (sc.y - sc.x) * 0.5:
			return x
		x -= 0.004
	return _cab1


## Where the rear face is (length) at height y, half a width of s across: the body rounds over toward its sides.
func _rear_face(y: float, s: float) -> float:
	var x := _x0 + 0.004
	while x < _cab0:
		var sc := _sec(x)
		var cs := pow(clampf(s / (sc.z * 0.95), 0.0, 1.0), 1.0 / P_BODY)
		var rise := pow(sqrt(1.0 - cs * cs), P_BODY) * (sc.y - sc.x) * 0.5
		if absf(y - (sc.x + sc.y) * 0.5) <= rise:
			return x
		x += 0.004
	return _cab0


## The headlamp's middle, its turn and lean: on the nose at its own slope, inside its corner (D-1549).
func _lamp_unit(s: float) -> Dictionary:
	var mid := _sec(_x1 - 0.004).z - 0.155
	var f0 := _front_face(_head_y - 0.05, mid)
	var f1 := _front_face(_head_y + 0.05, mid)
	var lean := atan2(f0 - f1, 0.1)
	return {"c": V((f0 + f1) * 0.5, _head_y, s * mid), "b": Basis(Vector3.RIGHT, lean), "lean": lean}


func _front(k: PartKit) -> void:
	var e := _edges(data.body_profile, _x1 - 0.12)       # behind the nose's rounding, which put a tall SUV's bumper over its grille
	var nose := _x1 + 0.005
	var w := data.width * 0.5
	# headlamp units: a chrome bowl, the lamp (lights), a projector lens, a DRL strip, a clear cover
	# D-1549: seated on the nose at its own slope and inside its corner, half as deep, with the lamp carried round the
	# corner onto the wing. The unit used to be a square box standing 7 cm off the nose and 5 cm out past the wing.
	for s: float in [-1.0, 1.0]:
		# C-16: one clear cover; the bowls, the projector, the bulb and the light guide behind it have depth (car_lamp.gdshader).
		var unit := _lamp_unit(s)
		var c: Vector3 = unit.c
		var b: Basis = unit.b
		k.blob("plastic_gloss", Color(0.05, 0.05, 0.055), c, Vector3(0.155, 0.066, 0.02), b, 0.25)   # housing
		k.blob("lamp", Color.WHITE, c + b * V(0.022, 0.0, 0.0), Vector3(0.158, 0.068, 0.016), b, 0.25, 28, 12)
		# the wing part: a dark patch on the body's own side, tapering back, with the amber side repeater in it
		_wing_patch(k, "plastic_gloss", Color(0.05, 0.05, 0.055), s, 0.0, 0.142, 0.056, 0.026, 0.004)
		_wing_patch(k, "amber", Color(1, 0.6, 0.1), s, 0.012, 0.13, 0.044, 0.019, 0.007)
	# grille between the lamps, with a fictional badge
	var g := V(nose - 0.02, _head_y - 0.03, 0.0)
	var gw := w - 0.45
	# a recessed dark opening in a surround, so the bars stand proud of the dark behind them
	k.box("polymer", Color(0.015, 0.015, 0.017), g + V(-0.01, 0, 0), Vector3(gw * 1.95, 0.1, 0.03))
	for t: float in [-1.0, 1.0]:
		k.blob("plastic_gloss", BLACK, g + V(0.012, t * 0.054, 0.0), Vector3(gw, 0.01, 0.022), Basis(), 0.3)          # top and foot of the surround
		k.blob("plastic_gloss", BLACK, g + V(0.012, 0.0, t * gw), Vector3(0.022, 0.058, 0.014), Basis(), 0.3)          # ends
	k.fine = true
	match str(style.grille):
		"mesh":
			for i in 13:
				for j in 3:
					k.blob("polymer", Color(0.1, 0.1, 0.1), g + V(0.015, -0.03 + j * 0.03, -gw * 0.9 + i * gw * 1.8 / 12.0 + (0.01 if j % 2 == 1 else 0.0)),
						Vector3(0.006, 0.01, 0.012), Basis(), 0.5, 6, 4)
		"bars":
			for j in 3:
				k.box("chrome", CHROME, g + V(0.02, -0.03 + j * 0.03), Vector3(gw * 1.9, 0.008, 0.012))
		_:
			for j in 4:
				k.box("polymer", Color(0.14, 0.14, 0.15), g + V(0.02, -0.035 + j * 0.023), Vector3(gw * 1.9, 0.006, 0.014))
	k.fine = false
	k.torus("chrome", CHROME, g + V(0.035, 0.0), FWD3(), 0.028, 0.005, 20, 6)                 # badge ring
	k.blob("chrome", CHROME, g + V(0.036, 0.0), Vector3(0.006, 0.02, 0.012), Basis(), 0.4)     # badge mark
	# bumper: a band across the nose, an air dam with mesh, fog lamps in pods, the number plate
	var by := e.x + 0.12
	_bumper(k, e.x, nose + 0.05, _wx[0] + _arch_r + 0.015)
	k.blob("polymer", BLACK, V(nose + 0.035, by - 0.03, 0.0), Vector3(w * 0.52, 0.045, 0.025), Basis(), 0.3)
	k.fine = true
	for i in 16:
		k.box("polymer", Color(0.1, 0.1, 0.1), V(nose + 0.058, by - 0.03, -w * 0.48 + i * w * 0.96 / 15.0), Vector3(0.006, 0.07, 0.004))
	k.fine = false
	for s: float in [-1.0, 1.0]:
		var f := V(nose + 0.02, by - 0.02, s * (_sec(nose - 0.05).z - 0.14))
		k.blob("polymer", BLACK, f, Vector3(0.07, 0.04, 0.03), Basis(), 0.35)
		k.blob("head", Color.WHITE, f + V(0.025, 0, 0), Vector3(0.025, 0.025, 0.01), Basis(), 1.0, 12, 6)
		k.torus("chrome", CHROME, f + V(0.03, 0, 0), FWD3(), 0.027, 0.003, 16, 5)           # fog lamp bezel
	_plate(k, V(nose + 0.07, by + 0.04, 0.0), true)
	# bonnet shut lines: across the nose above the lamps, and down both shoulders to the screen
	k.fine = true
	var bx := _x1 - 0.1
	var across := PackedVector3Array()
	for i in 11:
		across.append(_bp(bx, PI * 0.5 + (i - 5) * 0.17, 0.002))
	k.tube("rubber", BLACK, across, 0.0022, 4)
	for s: float in [-1.0, 1.0]:
		var line := PackedVector3Array()
		for x: float in _stations(_cab1 + 0.03, bx, 0.1):
			line.append(_bp(x, PI * 0.5 - s * 0.85, 0.002))
		k.tube("rubber", BLACK, line, 0.0022, 4)
	k.fine = false


## A moulded bumper (C-16): one skin from wheel arch to wheel arch round the car's end, bulging in the middle, tucked in at
## its foot and under the lamps, a black lip along the foot. `end` = its furthest point, `arch` where it stops (lengths).
## It was a rounded box stuck on the nose.
func _bumper(k: PartKit, foot: float, end: float, arch: float) -> void:
	var w := data.width * 0.5
	for part in 2:
		var prof := [Vector2(0.0, -0.055), Vector2(0.012, -0.03), Vector2(0.03, -0.022), Vector2(0.05, -0.024)] if part == 0 else [Vector2(0.05, -0.026), Vector2(0.062, -0.006), Vector2(0.09, 0.0),
			Vector2(0.13, 0.0), Vector2(0.165, -0.004), Vector2(0.185, -0.01), Vector2(0.196, -0.018), Vector2(0.201, -0.03), Vector2(0.203, -0.1)]
		var rows := []
		for p: Vector2 in prof:
			var row := []
			for i in 41:
				var t := -PI * 0.5 + PI * i / 40.0
				var sn := signf(sin(t)) * pow(absf(sin(t)), 0.28)
				var cs := pow(maxf(cos(t), 0.0), 0.28)
				var side := (_sec(lerpf(arch, end - signf(end) * 0.12, cs)).z + 0.012) * 1.0
				row.append(V(lerpf(arch, end + signf(end) * p.y, cs), foot + p.x, sn * (minf(side, w + 0.008) + p.y * 0.55)))
			rows.append(row)
		k.grid("polymer" if part == 0 else "paint", BLACK if part == 0 else paint, rows, false, false, func(q: Vector3) -> Vector3: return Vector3(q.x, 0.0, q.z - V(arch, 0).z))


func _back(k: PartKit) -> void:
	var tail := _x0 - 0.005
	var e := _edges(data.body_profile, _x0 + 0.03)
	var w := data.width * 0.5
	var ty := lerpf(e.x, e.y, 0.7)
	var hatch_lo := e.x + 0.22
	e.x = _edges(data.body_profile, _x0 + 0.12).x        # the bumper goes by the body's own foot, as at the front
	for s: float in [-1.0, 1.0]:
		var c := V(tail + 0.06, ty, s * (_sec(tail + 0.08).z - 0.1))
		# D-1546: the lamp in sections, standing a little proud of a black bezel: the red tail and brake lamp on the outer
		# two thirds, and on the inner third the amber indicator over the white reverse lamp (one red block under red
		# glass read as a single orange slab, the reverse lamp buried inside it); all above the bumper's top
		k.blob("polymer", BLACK, c + V(0.012, 0, 0), Vector3(0.104, 0.08, 0.05), Basis(), 0.3)    # bezel
		k.blob("tail", Color(1, 0.1, 0.05), c + V(0.0, 0.02, s * 0.03), Vector3(0.068, 0.055, 0.05), Basis(), 0.3)
		k.blob("amber", Color(1, 0.6, 0.1), c + V(0.002, 0.045, -s * 0.07), Vector3(0.029, 0.026, 0.049), Basis(), 0.3)
		k.blob("plastic_gloss", Color(0.86, 0.86, 0.84), c + V(0.002, 0.002, -s * 0.07), Vector3(0.029, 0.015, 0.049), Basis(), 0.3)   # reverse lamp
		k.blob("plastic_gloss", Color(0.5, 0.03, 0.02), V(tail - 0.02, e.x + 0.12, s * (_sec(tail + 0.05).z - 0.14)), Vector3(0.05, 0.015, 0.01), Basis(), 0.4)   # reflector
	# rear bumper, plate recess, exhaust tip
	_bumper(k, e.x - 0.02, tail - 0.045, _wx[1] - _arch_r - 0.015)
	# The plate on the boot lid between the tail lamps, in its recess with a lamp over it (D-1294: it sat inside the
	# bumper, hidden).
	k.box("paint", paint.darkened(0.15), V(tail - 0.005, ty + 0.035, 0.0), Vector3(0.36, 0.11, 0.02))
	_plate(k, V(tail - 0.018, ty + 0.035, 0.0), false)
	k.box("chrome", CHROME, V(tail - 0.02, ty + 0.095, 0.0), Vector3(0.12, 0.012, 0.02))                   # plate lamp
	k.box("plastic_gloss", Color(0.95, 0.95, 0.9), V(tail - 0.02, ty + 0.089, 0.0), Vector3(0.09, 0.002, 0.014))
	k.lathe("metal_bright", Color(0.7, 0.7, 0.72), V(tail + 0.08, _edges(data.body_profile, 0.0).x - 0.05, 0.32), Vector3(0, 0, 1), PackedVector2Array([
		Vector2(0.022, 0.0), Vector2(0.025, 0.05), Vector2(0.025, 0.1), Vector2(0.019, 0.1)]), 14, 0.0, false)
	# hatch / boot shut lines, a spoiler and rear wiper on a hatch, badge
	k.fine = true
	# D-1547: a U on the rear face itself: down inside each lamp and across above the bumper. The two sides were set at a
	# fixed width outside the lamps, where the shoulders round in, so they stood in the air like thin rods.
	var hw := _sec(_x0 + 0.03).z - 0.225
	var top_y := _edges(data.body_profile, _cab0 + 0.01).y - 0.03
	var shut := PackedVector3Array()
	for i in 15:
		var y := lerpf(top_y, hatch_lo, i / 14.0)
		shut.append(V(_rear_face(y, hw) - 0.002, y, hw))
	for i in range(14, -1, -1):
		var y := lerpf(top_y, hatch_lo, i / 14.0)
		shut.append(V(_rear_face(y, hw) - 0.002, y, -hw))
	k.tube("rubber", BLACK, shut, 0.003, 4)
	k.fine = false
	k.box("chrome", CHROME, V(tail - 0.01, ty + 0.035, 0.36), Vector3(0.14, 0.016, 0.006))                  # name strip, right of the plate
	if style.get("spoiler", false):
		var sx := _roof0 - 0.03
		var top := _gp(sx, PI * 0.5).y
		k.blob("paint", paint, V(sx - 0.03, top + 0.004, 0.0), Vector3(w - 0.22, 0.016, 0.085), Basis(Vector3.RIGHT, -0.12), 0.3)
		k.blob("tail", Color(1, 0.1, 0.05), V(sx - 0.1, top - 0.004, 0.0), Vector3(0.12, 0.006, 0.008), Basis(), 0.5)   # 3rd brake lamp
	if style.rear != "boot":
		var r := _gp(_screen(0.08) if _upright() else _cab0 + 0.08, PI * 0.5, 0.01)
		k.tube("metal_dark", BLACK, PackedVector3Array([r, r + (Vector3(0.36, 0.05, 0.02) if _upright() else Vector3(0.28, -0.12, 0.05))]), 0.006, 6)
	else:
		# a boot lid: shut line across the deck, a small lip
		k.fine = true
		var bl := PackedVector3Array()
		for i in 9:
			bl.append(_bp(_cab0 - 0.05, PI * 0.5 + (i - 4) * 0.35, 0.002))
		k.tube("rubber", BLACK, bl, 0.0025, 4)
		k.fine = false


## A number plate: white, a thin black border, characters as blocks (no real registration).
func _plate(k: PartKit, c: Vector3, front: bool) -> void:
	var d := 1.0 if front else -1.0
	k.box("plastic_gloss", Color(0.92, 0.92, 0.9), c, Vector3(0.34, 0.08, 0.006))
	k.fine = true
	var ink := Color(0.03, 0.03, 0.032)          # "KV" is no Indian state's code: Kalapur's own (C-16)
	k.words("polymer", ink, {"pikoo": "KV 07 Q 4416", "saranga": "KV 02 M 9083", "dabba": "KV 11 T 3527", "garuda": "KV 01 X 0007"}.get(data.id, "KV 05 K 6120"),
		c + Vector3(0, 0, -d * 0.0042), Vector3.LEFT * d, Vector3.UP, 0.036)
	for t: float in [-1.0, 1.0]:
		k.box("polymer", ink, c + Vector3(0, t * 0.0365, -d * 0.003), Vector3(0.33, 0.0022, 0.002))
		k.box("polymer", ink, c + Vector3(t * 0.164, 0, -d * 0.003), Vector3(0.0022, 0.073, 0.002))
		k.cyl("metal_dark", Color(0.2, 0.2, 0.2), c + Vector3(t * 0.15, 0, -d * 0.003), c + Vector3(t * 0.15, 0, -d * 0.0055), 0.005, -1.0, 8)
	k.fine = false


static func FWD3() -> Vector3:
	return Vector3(0, 0, -1)


# ------------------------------------------------------------------------------------------------ sides

func _sides(k: PartKit) -> void:
	# The doors' shut lines are pressed into the paint by its surface (C-16); they were black threads laid on it.
	for s: float in [-1.0, 1.0]:
		# handles on each door, a little below the belt
		# (D-1308: the front door's handle was on the rear door's front edge, so the front door had none.)
		var first := true
		for x: float in ([_door_b + 0.12, _door_r + 0.12] if not style.get("sliding", false) else [_door_b + 0.12, _door_b - 0.14]):
			var p := _bp(x, _belt_a(x) - 0.5, 0.004)
			p.x = s * absf(p.x)
			k.box("rubber", BLACK, p + Vector3(-s * 0.002, 0, 0), Vector3(0.006, 0.035, 0.15))
			k.blob("chrome" if style.get("chrome", false) else "paint", CHROME if style.get("chrome", false) else paint,
				p + Vector3(s * 0.008, 0, 0), Vector3(0.012, 0.016, 0.07), Basis(), 0.35)
			if first:                     # the key lock just behind the front door's handle
				k.fine = true
				var lk := p + Vector3(-s * 0.002, 0, 0.1)
				k.cyl("chrome", CHROME, lk, lk + Vector3(s * 0.007, 0, 0), 0.009, 0.008, 12)
				k.cyl("metal_dark", BLACK, lk + Vector3(s * 0.007, 0, 0), lk + Vector3(s * 0.0078, 0, 0), 0.0045, -1.0, 8)
				k.fine = false
			first = false
		# rubbing strip along the doors (D-1308): a black rubber band, a chrome inlay on chrome models; broken at
		# each shut line so the doors still open as separate panels.
		var spans := [[_door_r + 0.015, _door_b - 0.015], [_door_b + 0.015, _door_f - 0.015]]
		for sp: Array in spans:
			var strip := PackedVector3Array()
			var inlay := PackedVector3Array()
			for x in _stations(sp[0], sp[1], 0.08):
				var a := 0.0                      # half way up the body side
				var p := _bp(x, a, 0.006)
				strip.append(Vector3(s * absf(p.x), p.y, p.z))
				var q := _bp(x, a, 0.0125)
				inlay.append(Vector3(s * absf(q.x), q.y, q.z))
			k.tube("rubber", BLACK, strip, 0.0085, 6)
			if style.get("chrome", false):
				k.tube("chrome", CHROME, inlay, 0.0022, 4)
		# side indicator repeater on the front wing, behind the wheel arch
		var rx: float = _wx[0] - _arch_r * 0.55
		var rp := _bp(rx, 0.02, 0.003)
		rp.x = s * absf(rp.x)
		k.blob("chrome" if style.get("chrome", false) else "polymer", CHROME if style.get("chrome", false) else BLACK,
			rp, Vector3(0.005, 0.017, 0.036), Basis(), 0.45)
		k.blob("amber", Color(1, 0.6, 0.1), rp + Vector3(s * 0.003, 0, 0), Vector3(0.004, 0.012, 0.029), Basis(), 0.45)
		# door mirror: arm, housing, glass, an indicator repeater
		var m := _bp(_door_f - 0.1, _belt_a(0.0) - 0.1, 0.0)
		m.x = s * absf(m.x)
		var arm_end := m + Vector3(s * 0.12, 0.08, 0.02)
		k.tube("polymer", BLACK, PackedVector3Array([m, m + Vector3(s * 0.05, 0.05, 0), arm_end]), 0.014, 6)
		k.blob("paint", paint, arm_end + Vector3(s * 0.05, 0.02, 0.02), Vector3(0.075, 0.05, 0.035), Basis(), 0.35)
		k.blob("carglass", GLASS, arm_end + Vector3(s * 0.05, 0.02, 0.058), Vector3(0.068, 0.043, 0.003), Basis(), 0.3)
		k.blob("amber", Color(1, 0.6, 0.1), arm_end + Vector3(s * 0.06, 0.0, -0.012), Vector3(0.05, 0.006, 0.01), Basis(), 0.5)
		if style.get("chrome", false):
			var belt := PackedVector3Array()
			for x in _stations(_cab0 + 0.1, _cab1 - 0.1, 0.12):
				var p := _bp(x, _belt_a(x), 0.004)
				belt.append(Vector3(s * absf(p.x), p.y + 0.004, p.z))
			k.tube("chrome", CHROME, belt, 0.005, 6)
	# fuel flap (left rear quarter)
	var fx: float = (_x0 + _wx[1]) * 0.5 + 0.1 if style.rear != "van" else _wx[1] + _arch_r + 0.2
	var fp := _bp(fx, 0.35, 0.002)
	fp.x = -absf(fp.x)
	k.fine = true
	k.torus("rubber", BLACK, fp, Vector3.LEFT, 0.06, 0.002, 20, 3)
	# the flap itself, a hair proud of the panel, with a finger notch at its back edge (D-1308)
	k.blob("paint", paint, fp + Vector3(-0.0015, 0, 0), Vector3(0.0025, 0.057, 0.057), Basis(), 0.9)
	k.blob("polymer", BLACK, fp + Vector3(-0.002, 0, 0.05), Vector3(0.002, 0.014, 0.006), Basis(), 0.5)
	k.fine = false
	if style.get("sliding", false):
		for s: float in [-1.0, 1.0]:
			var rail := PackedVector3Array()
			for x in _stations(_door_r - 0.1, _door_b, 0.1):
				var p := _bp(x, _belt_a(x) - 0.12, 0.004)
				rail.append(Vector3(s * absf(p.x), p.y, p.z))
			k.tube("metal_dark", TRIM, rail, 0.008, 6)


# ------------------------------------------------------------------------------------------------ inside

## Where the dashboard and the steering wheel are (right-hand drive, in front of seat 0).
func _cockpit() -> Dictionary:
	var belt := _edges(data.body_profile, (_cab0 + _cab1) * 0.5).y
	var dx := _cab1 - 0.32
	if style.rear == "van":                       # C-18: its driver sits over the front wheels: the dash low and close under the screen
		dx = _cab1 + 0.05
		belt = _edges(data.body_profile, _cab1).y - 0.15
	var seat0: Vector3 = data.seats[0] if data.seats.size() > 0 else Vector3(0.36, 0.55, -0.05)
	return {"dx": dx, "belt": belt, "tilt": Basis(Vector3.RIGHT, deg_to_rad(64.0)),
		"hub": Vector3(seat0.x, belt + 0.025, -minf(-seat0.z + 0.5, dx - 0.18 - 0.1))}   # in front of the seat, clear of the dash


## D-1606: the driver's hands at ten to two… quarter to three on the rim, going round with it as far as arms do before
## they shift their grip; feet by the pedals.
func seating(seat: int, v: Vehicle) -> Dictionary:
	# hips low enough for the crown to clear the lining: people slide down a little in a low car
	var s: Vector3 = data.seats[seat]
	s.y = minf(s.y, _roof_at(s.z + 0.15) - 0.05 - 0.05 - 0.865)
	if seat != 0:
		return _sit(s, 0.2, floor_height(), 0.5 if seat == 1 else 0.36)
	if _seat_at.is_empty():
		_prepare()                                # a second car of a model reuses the meshes without measuring the cabin
		_seat_at = _cockpit()
	var at := _seat_at
	var out := _sit(s, 0.2, floor_height(), minf(0.6, at.dx - 0.04 + s.z))
	var turn := Basis(Vector3.UP, clampf(v.steer * 5.0, -1.0, 1.0))
	for i in 2:
		var hand := -1.0 if i == 0 else 1.0
		out.hands[i] = (at.hub as Vector3) + (at.tilt as Basis) * (turn * Vector3(hand * 0.183, 0.0, -0.02))
		out.bars[i] = (at.tilt as Basis) * (turn * Vector3(-hand * 0.1, 0.0, -1.0)).normalized()     # thumbs up the rim
	out.grip = 1.0
	var wide := (at.hub as Vector3) + (at.tilt as Basis) * Vector3(0.183, 0, 0)
	while out.recline > -0.2 and ((out.hips as Vector3) + Basis(Vector3.RIGHT, out.recline) * Vector3(0.2, 0.52, 0)).distance_to(wide) > 0.57:
		out.recline -= 0.04                       # a wheel further off: the back comes forward to keep the elbows bent
	return out


## The roof's height above `z` (vehicle space, + = back).
func _roof_at(z: float) -> float:
	var p := data.cabin_profile
	for i in p.size() - 1:
		if -z <= p[i].x and -z >= p[i + 1].x:
			return lerpf(p[i].y, p[i + 1].y, (p[i].x + z) / (p[i].x - p[i + 1].x))
	return 9.0


var _seat_at := {}


## The parts of the cockpit that move (D-1605): the steering wheel turns with the front wheels and the instruments show
## the speed and the revs. Only drawn from near.
func _build_cockpit(with_fine: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_prepare()
	var at := _cockpit()
	var pivot := Node3D.new()
	pivot.name = "SteeringWheel"
	pivot.position = at.hub
	pivot.basis = at.tilt
	add_child(pivot)
	_steering = Node3D.new()
	pivot.add_child(_steering)
	var k := PartKit.new(with_fine)
	if not PartKit.cached("car_steering_wheel"):
		CarDash.steering_wheel(k)
	k.commit(_steering, "WheelLook", CarDash.NEAR_M, "car_steering_wheel")
	_dials = CarDash.cluster(V(at.dx - 0.13, at.belt + 0.083, (at.hub as Vector3).x), V(at.dx - 0.1865, at.belt - 0.117, 0.0))
	add_child(_dials)


var _steering: Node3D
var _dials: MeshInstance3D
var _revs := 0.0

func _inside(k: PartKit) -> void:
	var belt := _edges(data.body_profile, (_cab0 + _cab1) * 0.5).y
	var w := data.width * 0.5
	# floor and a transmission tunnel
	k.box("fabric", Color(0.07, 0.07, 0.07), V((_cab0 + _cab1) * 0.5, 0.36, 0.0), Vector3(data.width * 0.84, 0.03, _cab1 - _cab0 - 0.1))
	k.blob("fabric", Color(0.07, 0.07, 0.07), V((_cab0 + _cab1) * 0.5 + 0.3, 0.42, 0.0), Vector3(0.1, 0.07, 0.6), Basis(), 0.4)
	var at := _cockpit()
	CarDash.dashboard(k, at.dx, at.belt, w, (at.hub as Vector3).x, (_cab0 + _cab1) * 0.5 if style.rear != "van" else -data.seats[0].z - 0.12)
	CarDash.column(k, at.hub, (at.tilt as Basis) * Vector3.UP)
	for s: float in [-1.0, 1.0]:
		CarDash.door_card(k, s * (w * 0.985 - CARD_IN), s, _door_b, minf(_door_f, at.dx - 0.2), belt)
	# seats: front two with headrests, a rear bench
	for i in data.seats.size():
		var st: Vector3 = data.seats[i]
		var front := i < 2
		var sw := 0.25 if front else (w - 0.15 if i == 2 else 0.0)
		if not front and i > 2:
			continue
		var cx := st.x if front else 0.0
		if front:
			CarDash.seat(k, Vector3(cx, st.y, st.z), signf(cx), SEAT)
			continue
		k.blob("fabric", SEAT, Vector3(cx, st.y - 0.05, st.z + 0.02), Vector3(sw, 0.07, 0.25), Basis(), 0.3)
		k.blob("fabric", SEAT, Vector3(cx, st.y + 0.3, st.z + 0.24), Vector3(sw, 0.3, 0.07), Basis(Vector3.RIGHT, 0.18), 0.3)
		for s: float in [-1.0, 0.0, 1.0]:
			k.blob("fabric", SEAT, Vector3(s * (w - 0.35), st.y + 0.65, st.z + 0.32), Vector3(0.11, 0.07, 0.05), Basis(), 0.4)
	# interior mirror, sun visors
	var top := _edges(data.cabin_profile, _roof1 - 0.05).y
	k.blob("polymer", BLACK, V(_roof1 - 0.06, top - 0.09, 0.0), Vector3(0.11, 0.03, 0.01), Basis(), 0.3)
	CarDash.garland(k, V(_roof1 - 0.07, top - 0.115, 0.0))
	for s: float in [-1.0, 1.0]:
		k.blob("fabric", Color(0.2, 0.19, 0.18), V(_roof1 - 0.12, top - 0.05, s * 0.33), Vector3(0.17, 0.012, 0.08), Basis(Vector3.RIGHT, -0.2), 0.3)


# ------------------------------------------------------------------------------------------------ wheels

func _build_car_wheels(with_fine: bool) -> void:
	var r := data.wheel_radius
	var half_wb := data.wheelbase * 0.5
	var t := maxf(data.track * 0.5, data.width * 0.5 - 0.11)
	var spots := [Vector3(-t, r, -half_wb), Vector3(t, r, -half_wb), Vector3(-t, r, half_wb), Vector3(t, r, half_wb)]
	for p: Vector3 in spots:
		var side := signf(p.x)
		var pivot := Node3D.new()                 # steers (front) about y
		pivot.position = p
		add_child(pivot)
		var spin := Node3D.new()                  # rolls about x (VehicleLook.animate turns child 0)
		spin.name = "Spin"
		pivot.add_child(spin)
		var kw := PartKit.new(with_fine)
		kw.solid_mat = finish("carwheel", {"is_wheel": 1.0})
		var key := "carwheel:%s:%d" % [data.id, int(side)]
		if not PartKit.cached(key):
			_wheel(kw, side)
		kw.commit(spin, "Wheel", 120.0, key)
		var kc := PartKit.new(with_fine)
		var ckey := "carcaliper:%s:%d" % [data.id, int(side)]
		if not PartKit.cached(ckey):
			kc.blob("cast", Color(0.55, 0.12, 0.08) if data.id == "pikoo" else Color(0.35, 0.35, 0.36),
				Vector3(-side * 0.02, r * 0.45, -r * 0.2), Vector3(0.022, 0.06, 0.035), Basis(Vector3.RIGHT, 0.6), 0.3)
		kc.commit(pivot, "Caliper", 60.0, ckey)
		_wheels.append(pivot)


## One wheel about its axle (x). Tyre with sidewall and tread blocks, rim by style, nuts, a vented disc behind.
func _wheel(k: PartKit, side: float) -> void:
	var r := data.wheel_radius
	var tw := 0.19
	var out := Vector3(side, 0, 0)               # the outer face
	var rim_r := r * 0.66
	# tyre: a turned profile (bead → sidewall bulge → shoulder → tread → back), open in the middle
	var prof := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var y := lerpf(-tw * 0.5, tw * 0.5, t)
		var bulge := 1.0 - pow(absf(t * 2.0 - 1.0), 6.0)
		prof.append(Vector2(lerpf(rim_r + 0.01, r, pow(bulge, 0.25)), y))
	k.lathe("rubber", BLACK, Vector3.ZERO, Vector3.RIGHT, prof, 36, 0.0, false)
	k.fine = true
	# D-1524: a road tyre's tread: four ribs split by three straight grooves round the tyre, with thin cuts across
	# (the inner ribs offset half a block). Two rows of big square blocks with wide gaps read as off-road knobblies.
	var pitch := TAU * r / 40.0
	for i in 40:                                 # tread blocks
		for j: float in [-0.34, -0.115, 0.115, 0.34]:
			var shoulder := absf(j) > 0.2
			var a := TAU * (i + (0.0 if shoulder else 0.5)) / 40.0
			var c := Vector3(j * tw, sin(a) * (r + 0.0015), cos(a) * (r + 0.0015))
			k.box("rubber", Color(0.04, 0.04, 0.042), c, Vector3(tw * (0.2 if shoulder else 0.19), 0.004,
				pitch - (0.009 if shoulder else 0.004)), Basis(Vector3.RIGHT, PI * 0.5 - a))
	for q in 2:                                  # raised lettering round the wall: a made-up maker, the size opposite
		var text: String = ["KAVERI RADIAL", "185/65 R%d 88H" % roundi(rim_r * 2.0 / 0.0254)][q]
		for i in text.length():
			var a := (PI * 0.5 + q * PI) - (i - (text.length() - 1) * 0.5) * 0.026 / (r * 0.86)
			var up := Vector3(0, sin(a), -side * cos(a))        # reads clockwise from outside
			var along := up.cross(out)
			k.words("rubber", Color(0.1, 0.1, 0.105), text[i], out * _wall_at(prof, r * 0.86) + up * (r * 0.845), along, up, 0.026)
	for i in 72:                                 # the fine ribs at the wall's edge
		var a := TAU * i / 72.0
		k.box("rubber", Color(0.05, 0.05, 0.055), out * (_wall_at(prof, r * 0.93) + 0.0005) + Vector3(0, sin(a), cos(a)) * (r * 0.93), Vector3(0.002, 0.0022, 0.013), Basis(Vector3.RIGHT, PI * 0.5 - a))
	k.fine = false
	# rim barrel and lip
	k.lathe("metal", Color(0.5, 0.5, 0.52), Vector3.ZERO, Vector3.RIGHT, PackedVector2Array([Vector2(rim_r, -tw * 0.45),
		Vector2(rim_r - 0.006, -tw * 0.3), Vector2(rim_r - 0.006, tw * 0.3), Vector2(rim_r + 0.012, tw * 0.44),
		Vector2(rim_r + 0.006, tw * 0.47), Vector2(rim_r - 0.012, tw * 0.45)]) if side > 0.0 else PackedVector2Array([
		Vector2(rim_r - 0.012, -tw * 0.45), Vector2(rim_r + 0.006, -tw * 0.47), Vector2(rim_r + 0.012, -tw * 0.44),
		Vector2(rim_r - 0.006, -tw * 0.3), Vector2(rim_r - 0.006, tw * 0.3), Vector2(rim_r, tw * 0.45)]), 32, 0.0, false)
	var face := out * tw * 0.36
	match str(style.rim):
		"steel":
			k.lathe("plastic_gloss", Color(0.6, 0.6, 0.62), face, out, PackedVector2Array([Vector2(rim_r - 0.005, 0.0),
				Vector2(rim_r * 0.8, 0.02), Vector2(rim_r * 0.4, 0.03), Vector2(0.0, 0.034)]), 28)       # wheel cover
			k.fine = true
			for i in 10:
				var a := TAU * i / 10.0
				k.box("plastic_gloss", Color(0.2, 0.2, 0.22), face + out * 0.024 + Vector3(0, sin(a), cos(a)) * rim_r * 0.62,
					Vector3(0.004, 0.012, 0.05), Basis(Vector3.RIGHT, PI * 0.5 - a))
			k.fine = false
		_:
			var n := 5 if str(style.rim) == "five" else 10
			k.annulus("cast", Color(0.62, 0.63, 0.65), face, out, rim_r * 0.84, rim_r, 0.025, 32)
			for i in n:
				var a := TAU * i / n
				var d := Vector3(0, sin(a), cos(a))
				var hw := 0.028 if n == 5 else 0.012
				var sp := PackedVector3Array([face + out * 0.02 + d * 0.06, face + out * 0.012 + d * rim_r * 0.55, face + d * rim_r * 0.88])
				var t := d.cross(out).normalized()
				k.loft("cast", Color(0.62, 0.63, 0.65), sp, [Vector4(hw, 0.012, 0.4, 0), Vector4(hw * 0.85, 0.011, 0.4, 0),
					Vector4(hw * 1.2, 0.01, 0.4, 0)], t, 8)
			k.lathe("cast", Color(0.62, 0.63, 0.65), face, out, PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.07, 0.024),
				Vector2(0.0, 0.03)]), 20)                                                                  # hub
			k.lathe("plastic_gloss", Color(0.08, 0.08, 0.09), face + out * 0.03, out, PackedVector2Array([Vector2(0.03, 0.0),
				Vector2(0.03, 0.003), Vector2(0.0, 0.006)]), 16)                                            # centre cap
	k.fine = true
	for i in 4:                                    # lug nuts
		var a := TAU * i / 4.0 + PI * 0.25
		k.lathe("metal_bright", Color(0.7, 0.7, 0.72), face + out * 0.024 + Vector3(0, sin(a), cos(a)) * 0.05, out,
			PackedVector2Array([Vector2(0.009, 0.0), Vector2(0.009, 0.01), Vector2(0.005, 0.014), Vector2(0.0, 0.014)]), 6)
	k.fine = false
	# brake disc behind the spokes
	k.annulus("metal", Color(0.4, 0.38, 0.36), out * 0.01, out, 0.06, rim_r * 0.78, 0.022, 32)


## How far out a tyre's wall stands at radius `at`.
static func _wall_at(prof: PackedVector2Array, at: float) -> float:
	for i in prof.size() - 1:
		var p := prof[i]
		var q := prof[i + 1]
		if p.x <= at and q.x > at:
			return -lerpf(p.y, q.y, (at - p.x) / (q.x - p.x)) + 0.0015
	return 0.096


## Tinted, mirror-like window glass you can still see the seats through (shared by every car).
static func _car_glass() -> ShaderMaterial:
	if _mats.has("carglass"):
		return _mats["carglass"]
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/art/shaders/car_glass.gdshader")
	m.set_shader_parameter("soft_tex", NightKit.noise(0.02, 256))
	_mats["carglass"] = m
	return m


## The wreck: everything darkened and dulled.
func animate(v: Vehicle, delta: float) -> void:
	super.animate(v, delta)
	if _dials:
		_steering.rotation.y = v.steer * 5.0
		var kmh := absf(v.speed) * 3.6
		var gear := clampi(int(kmh / 28.0), 0, 4)               # five gears: the revs climb, drop at each change, climb again
		var want := 0.0 if not _engine_on else 0.13 + clampf((kmh - gear * 28.0) / 36.0, 0.0, 1.0) * 0.6 + gear * 0.02
		_revs = lerpf(_revs, want, clampf(delta * 7.0, 0.0, 1.0))
		_dials.set_instance_shader_parameter("kmh", kmh)
		_dials.set_instance_shader_parameter("revs", _revs)
		_dials.set_instance_shader_parameter("lit", 1.0 if _engine_on else 0.0)
	_show_hurt(v)
	if v.health <= 0.0 and not _wrecked:
		_wrecked = true
		for m in find_children("*", "MeshInstance3D", true, false):
			(m as GeometryInstance3D).set_instance_shader_parameter("tint", Color(0.08, 0.07, 0.065, 0.8))
