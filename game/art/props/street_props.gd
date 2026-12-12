class_name StreetProps
extends RefCounted
## Indian street props that Poly Haven doesn't have (realism pass, D-1217), built part by part with PartKit and
## shared per id. Fictional: no brand names, no real lettering (sign boards carry abstract painted shapes).
##   • lpg_cylinder: the red domestic gas cylinder: foot ring with vents, welded body seam, shoulder, valve guard
##     with carry openings, valve, regulator with its knob, a coiled orange hose;
##   • ac_unit: an outdoor AC unit on wall brackets: rounded case, fan grille rings and spokes over a dark fan, side
##     fins, service valve cover, insulated pipes taped white running up the wall, a drain pipe;
##   • food_cart: a street-food cart: steel-topped wooden frame, two spoked bicycle wheels and a stand, a glass
##     display box in an aluminium frame, a small gas cylinder and stove with a kadhai, stacked plates, a handle,
##     a tarp canopy on four poles;
##   • shop_sign_a / shop_sign_b: a painted board on wall brackets with abstract painted shapes and a tube light;
##   • meter_box: an electric meter box with a window and dial, a fuse, wires looping up the wall.
## Wall props (ac_unit, shop signs, meter_box) are built with their back on the wall 0.6 m behind the origin (local
## −z), matching where HarbourDressing._along puts things; their height is built in.

const IDS := ["lpg_cylinder", "ac_unit", "food_cart", "shop_sign_a", "shop_sign_b", "meter_box"]
const WALL := ["ac_unit", "shop_sign_a", "shop_sign_b", "meter_box"]
const BACK := -0.6                     ## local z of the wall face

const STEEL := Color(0.62, 0.63, 0.65)
const DARK := Color(0.04, 0.04, 0.045)
const OFFWHITE := Color(0.84, 0.84, 0.8)
const WOOD := Color(0.42, 0.28, 0.16)


static func is_wall(id: String) -> bool:
	return id in WALL


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = id
	var k := PartKit.new(Greybox.use_realism() or OS.get_name() != "Android")
	var key := "prop:" + id
	if not PartKit.cached(key):
		match id:
			"lpg_cylinder":
				_lpg(k, Vector3.ZERO)
			"ac_unit":
				_ac(k)
			"food_cart":
				k.push(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))   # its length along the wall
				_cart(k)
				k.pop()
			"shop_sign_a":
				_sign(k, Color(0.75, 0.15, 0.1), Color(0.98, 0.85, 0.2))
			"shop_sign_b":
				_sign(k, Color(0.12, 0.3, 0.6), Color(0.95, 0.95, 0.92))
			_:
				_meter(k)
	k.commit(root, "Body", 45.0, key)
	return root


static func _sc(a: PackedVector2Array, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in a:
		out.append(v * s)
	return out


static func _lpg(k: PartKit, at: Vector3, s := 1.0) -> void:
	var red := Color(0.72, 0.08, 0.06)
	k.lathe("paint", red, at, Vector3.UP, _sc(PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.15, 0.07)]), s), 22, 0.0, false)   # foot ring
	k.lathe("paint", red, at + Vector3(0, 0.07, 0) * s, Vector3.UP, _sc(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.12, 0.005),
		Vector2(0.155, 0.03), Vector2(0.16, 0.08), Vector2(0.16, 0.42), Vector2(0.15, 0.48), Vector2(0.11, 0.53),
		Vector2(0.05, 0.555), Vector2(0.0, 0.56)]), s), 22)
	k.torus("paint", red.darkened(0.15), at + Vector3(0, 0.32, 0) * s, Vector3.UP, 0.161 * s, 0.004 * s, 28, 4)   # body seam
	# valve guard: a collar with two carry openings
	k.lathe("paint", red, at + Vector3(0, 0.6, 0) * s, Vector3.UP, _sc(PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.078, 0.1),
		Vector2(0.074, 0.1)]), s), 18, 0.0, false)
	for side: float in [-1.0, 1.0]:
		k.box("paint", DARK, at + Vector3(side * 0.077, 0.67, 0) * s, Vector3(0.006, 0.03, 0.07) * s)
	k.cyl("metal_bright", Color(0.8, 0.68, 0.35), at + Vector3(0, 0.62, 0) * s, at + Vector3(0, 0.66, 0) * s, 0.018 * s, -1.0, 10)   # valve
	k.blob("plastic_gloss", Color(0.85, 0.85, 0.82), at + Vector3(0.0, 0.69, 0.0) * s, Vector3(0.035, 0.022, 0.035) * s, Basis(), 0.4)   # regulator
	k.cyl("plastic_gloss", DARK, at + Vector3(0, 0.71, 0) * s, at + Vector3(0, 0.725, 0) * s, 0.02 * s, -1.0, 12)
	k.fine = true
	for i in 6:                                              # vents in the foot ring
		var a := TAU * i / 6.0
		k.box("paint", DARK, at + Vector3(cos(a) * 0.15, 0.035, sin(a) * 0.15) * s, Vector3(0.03, 0.02, 0.03) * s)
	k.fine = false
	var hose := PackedVector3Array()
	for i in 16:
		var a := i * 0.5
		hose.append(at + Vector3(0.03 + cos(a) * (0.06 + i * 0.012), 0.69 - i * 0.04, sin(a) * (0.06 + i * 0.012)) * s)
	k.tube("rubber", Color(0.9, 0.45, 0.1), hose, 0.007 * s, 6)


static func _ac(k: PartKit) -> void:
	var z := BACK + 0.08 + 0.15           # case centre: 8 cm off the wall on its brackets
	var y := 2.4
	k.blob("plastic_gloss", OFFWHITE, Vector3(0, y, z), Vector3(0.4, 0.28, 0.15), Basis(), 0.12)
	var fc := Vector3(-0.08, y, z + 0.15)
	k.cyl("polymer", Color(0.08, 0.08, 0.09), fc - Vector3(0, 0, 0.02), fc + Vector3(0, 0, 0.002), 0.2, -1.0, 28)   # the dark fan well
	for r: float in [0.06, 0.1, 0.14, 0.18, 0.21]:
		k.torus("plastic_gloss", OFFWHITE.darkened(0.1), fc + Vector3(0, 0, 0.006), Vector3.BACK, r, 0.004, 32, 4)
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		k.cyl("plastic_gloss", OFFWHITE.darkened(0.1), fc + Vector3(0, 0, 0.006), fc + Vector3(cos(a) * 0.21, sin(a) * 0.21, 0.006), 0.004, -1.0, 4)
	k.blob("polymer", Color(0.2, 0.2, 0.22), fc - Vector3(0, 0, 0.012), Vector3(0.04, 0.04, 0.01), Basis(), 0.5)   # fan hub
	k.box("plastic_gloss", OFFWHITE.darkened(0.06), Vector3(0.3, y - 0.1, z + 0.152), Vector3(0.12, 0.14, 0.004))   # valve cover
	k.fine = true
	for i in 10:                                              # side fins
		k.box("metal", Color(0.55, 0.56, 0.57), Vector3(0.401, y - 0.2 + i * 0.04, z), Vector3(0.004, 0.006, 0.26))
	k.fine = false
	for sx: float in [-0.3, 0.3]:                              # wall brackets (L-shaped)
		k.box("metal_dark", Color(0.3, 0.3, 0.3), Vector3(sx, y - 0.3, BACK + 0.17), Vector3(0.03, 0.025, 0.34))
		k.box("metal_dark", Color(0.3, 0.3, 0.3), Vector3(sx, y - 0.45, BACK + 0.015), Vector3(0.03, 0.32, 0.03))
		k.cyl("metal_dark", Color(0.3, 0.3, 0.3), Vector3(sx, y - 0.58, BACK + 0.03), Vector3(sx, y - 0.31, BACK + 0.32), 0.01, -1.0, 6)
		k.bolt(Vector3(sx, y - 0.55, BACK + 0.032), Vector3.BACK, 0.006)
	# insulated pipes from the valves up the wall, taped white
	var p1 := PackedVector3Array([Vector3(0.34, y - 0.12, z + 0.1), Vector3(0.48, y - 0.12, z + 0.05), Vector3(0.5, y - 0.05, BACK + 0.04),
		Vector3(0.5, y + 0.6, BACK + 0.04), Vector3(0.5, y + 1.4, BACK + 0.04)])
	k.tube("fabric", Color(0.9, 0.9, 0.86), p1, 0.022, 8)
	var drain := PackedVector3Array([Vector3(0.2, y - 0.28, z - 0.02), Vector3(0.22, y - 0.34, z - 0.05), Vector3(0.24, y - 0.5, BACK + 0.12),
		Vector3(0.24, y - 1.6, BACK + 0.1)])
	k.tube("polymer", Color(0.2, 0.25, 0.22), drain, 0.008, 6)


static func _wheel(k: PartKit, c: Vector3, r: float) -> void:
	k.torus("rubber", DARK, c, Vector3.RIGHT, r, 0.022, 30, 8)
	k.torus("metal_bright", STEEL, c, Vector3.RIGHT, r - 0.025, 0.008, 30, 5)
	k.cyl("metal", STEEL, c - Vector3(0.05, 0, 0), c + Vector3(0.05, 0, 0), 0.025, -1.0, 10)
	for i in 18:
		var a := TAU * i / 18.0
		var side := 0.04 if i % 2 == 0 else -0.04
		k.cyl("metal_bright", STEEL, c + Vector3(side, 0, 0), c + Vector3(0, sin(a) * (r - 0.03), cos(a) * (r - 0.03)), 0.0018, -1.0, 4)


static func _cart(k: PartKit) -> void:
	var top := 0.88
	var L := 1.7
	var W := 0.85
	# frame and steel-topped tray with a raised lip
	k.box("wood", WOOD, Vector3(0, top - 0.06, 0), Vector3(W, 0.08, L))
	k.box("metal_bright", STEEL, Vector3(0, top - 0.015, 0), Vector3(W + 0.02, 0.01, L + 0.02))
	for s: float in [-1.0, 1.0]:
		k.box("metal_bright", STEEL, Vector3(s * (W * 0.5 + 0.01), top + 0.02, 0), Vector3(0.01, 0.06, L + 0.02))
	k.box("metal_bright", STEEL, Vector3(0, top + 0.02, L * 0.5 + 0.01), Vector3(W + 0.02, 0.06, 0.01))
	# two bicycle wheels under the middle, a stand at each end
	for s: float in [-1.0, 1.0]:
		_wheel(k, Vector3(s * (W * 0.5 - 0.02), 0.34, 0.1), 0.33)
		for e: float in [-1.0, 1.0]:
			k.cyl("metal_dark", Color(0.25, 0.25, 0.26), Vector3(s * (W * 0.5 - 0.06), top - 0.1, e * (L * 0.5 - 0.08)),
				Vector3(s * (W * 0.5 - 0.06), 0.0, e * (L * 0.5 - 0.08)), 0.016, -1.0, 8)
	k.cyl("metal_dark", Color(0.25, 0.25, 0.26), Vector3(-W * 0.5, 0.34, 0.1), Vector3(W * 0.5, 0.34, 0.1), 0.018, -1.0, 8)   # axle
	# handle at the back
	k.tube("metal_bright", STEEL, PackedVector3Array([Vector3(-0.3, top - 0.05, L * 0.5), Vector3(-0.3, top + 0.05, L * 0.5 + 0.25),
		Vector3(0.3, top + 0.05, L * 0.5 + 0.25), Vector3(0.3, top - 0.05, L * 0.5)]), 0.014, 8)
	# glass display box on the front half, in an aluminium frame
	var bz := -0.4
	var bs := Vector3(W - 0.12, 0.42, 0.7)
	k.box("glass", Color(0.75, 0.85, 0.9, 0.25), Vector3(0, top + bs.y * 0.5, bz), bs)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("metal", Color(0.7, 0.7, 0.72), Vector3(sx * bs.x * 0.5, top + bs.y * 0.5, bz + sz * bs.z * 0.5), Vector3(0.02, bs.y, 0.02))
	k.box("metal", Color(0.7, 0.7, 0.72), Vector3(0, top + bs.y, bz), Vector3(bs.x + 0.02, 0.02, bs.z + 0.02))
	for i in 3:                                             # stacked snacks inside
		k.blob("paint_matte", Color(0.85, 0.6, 0.25).darkened(i * 0.1), Vector3(-0.15 + i * 0.15, top + 0.05, bz), Vector3(0.06, 0.04, 0.2), Basis(), 0.6)
	# stove on its small cylinder, a kadhai on top; stacked steel plates
	_lpg(k, Vector3(0.22, top, 0.42), 0.45)
	k.cyl("metal_dark", DARK, Vector3(-0.18, top, 0.42), Vector3(-0.18, top + 0.08, 0.42), 0.11, 0.12, 16)
	k.torus("metal_dark", DARK, Vector3(-0.18, top + 0.085, 0.42), Vector3.UP, 0.08, 0.008, 18, 4)
	k.lathe("metal", Color(0.3, 0.3, 0.3), Vector3(-0.18, top + 0.09, 0.42), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0),
		Vector2(0.08, 0.012), Vector2(0.14, 0.05), Vector2(0.165, 0.09), Vector2(0.16, 0.092)]), 22, 0.0, false)
	for s: float in [-1.0, 1.0]:
		k.torus("metal", Color(0.3, 0.3, 0.3), Vector3(-0.18 + s * 0.17, top + 0.09, 0.42), Vector3.FORWARD, 0.022, 0.005, 12, 4)
	for i in 6:
		k.cyl("metal_bright", STEEL, Vector3(0.25, top + i * 0.006, 0.05), Vector3(0.25, top + i * 0.006 + 0.004, 0.05), 0.12, 0.13, 20)
	# canopy: a tarp on four poles, sloping back
	var poles := [Vector3(-W * 0.5, 0, -L * 0.5), Vector3(W * 0.5, 0, -L * 0.5), Vector3(-W * 0.5, 0, L * 0.5), Vector3(W * 0.5, 0, L * 0.5)]
	for p: Vector3 in poles:
		var h := 2.05 if p.z < 0.0 else 1.9
		k.cyl("metal", Color(0.5, 0.5, 0.52), Vector3(p.x, top, p.z), Vector3(p.x, h, p.z), 0.012, -1.0, 6)
	var rows := []
	for j in 7:
		var t := j / 6.0
		var r := []
		for i in 9:
			var u := i / 8.0
			var zz := lerpf(-L * 0.5 - 0.15, L * 0.5 + 0.15, u)
			var sag := 0.04 * sin(u * PI) * (1.0 - absf(t - 0.5) * 2.0)
			r.append(Vector3(lerpf(-W * 0.5 - 0.15, W * 0.5 + 0.15, t), lerpf(2.06, 1.9, u) - sag, zz))
		rows.append(r)
	k.grid("fabric", Color(0.15, 0.35, 0.6), rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.UP)
	k.grid("fabric", Color(0.12, 0.28, 0.5), rows, false, true, func(_p: Vector3) -> Vector3: return Vector3.UP)


static func _sign(k: PartKit, field: Color, ink: Color) -> void:
	var y := 3.0
	var z := BACK + 0.06
	k.box("paint", field, Vector3(0, y, z), Vector3(2.4, 0.6, 0.04))
	k.box("metal", Color(0.4, 0.4, 0.42), Vector3(0, y, z), Vector3(2.44, 0.64, 0.03))           # frame
	# abstract painted shapes (no real lettering): a round emblem and a row of blocky strokes
	k.cyl("paint", ink, Vector3(-0.9, y, z + 0.021), Vector3(-0.9, y, z + 0.024), 0.2, -1.0, 24)
	k.cyl("paint", field, Vector3(-0.9, y, z + 0.024), Vector3(-0.9, y, z + 0.026), 0.12, -1.0, 24)
	for i in 7:
		var h := 0.24 if i % 3 != 1 else 0.16
		k.box("paint", ink, Vector3(-0.45 + i * 0.2, y + (0.04 if i % 2 == 0 else 0.0), z + 0.022), Vector3(0.11, h, 0.004))
	k.box("paint", ink, Vector3(0.15, y - 0.2, z + 0.022), Vector3(1.4, 0.04, 0.004))           # underline stroke
	# brackets and a tube light above
	for sx: float in [-0.9, 0.9]:
		k.box("metal_dark", Color(0.25, 0.25, 0.27), Vector3(sx, y + 0.36, BACK + 0.15), Vector3(0.03, 0.03, 0.3))
	k.cyl("plastic_gloss", Color(0.95, 0.97, 1.0), Vector3(-0.6, y + 0.4, BACK + 0.28), Vector3(0.6, y + 0.4, BACK + 0.28), 0.014, -1.0, 8)
	k.box("metal", Color(0.85, 0.85, 0.85), Vector3(0, y + 0.42, BACK + 0.28), Vector3(1.24, 0.02, 0.04))
	k.fine = true
	for sx: float in [-1.15, 1.15]:
		k.bolt(Vector3(sx, y + 0.26, z + 0.021), Vector3.BACK, 0.007)
		k.bolt(Vector3(sx, y - 0.26, z + 0.021), Vector3.BACK, 0.007)
	k.fine = false


static func _meter(k: PartKit) -> void:
	var y := 1.6
	var z := BACK + 0.08
	k.box("paint_matte", Color(0.55, 0.57, 0.55), Vector3(0, y, z), Vector3(0.32, 0.42, 0.16))
	k.box("glass", Color(0.7, 0.8, 0.85, 0.3), Vector3(0, y + 0.06, z + 0.081), Vector3(0.18, 0.16, 0.004))
	k.box("plastic_gloss", Color(0.92, 0.92, 0.88), Vector3(0, y + 0.06, z + 0.07), Vector3(0.16, 0.14, 0.01))   # meter face
	k.box("plastic_gloss", DARK, Vector3(0, y + 0.09, z + 0.076), Vector3(0.09, 0.025, 0.002))                 # display
	k.box("polymer", DARK, Vector3(0, y - 0.13, z + 0.08), Vector3(0.08, 0.06, 0.02))                          # fuse carrier
	k.box("paint_matte", Color(0.55, 0.57, 0.55).darkened(0.15), Vector3(0.161, y, z + 0.05), Vector3(0.004, 0.03, 0.05))   # hinge side
	for i in 3:                                                # wires looping up the wall
		var x := -0.08 + i * 0.08
		var w := PackedVector3Array([Vector3(x, y + 0.21, z - 0.02), Vector3(x + 0.02, y + 0.5, BACK + 0.03), Vector3(x - 0.1 + i * 0.1, y + 1.2, BACK + 0.05),
			Vector3(x - 0.3 + i * 0.2, y + 2.4, BACK + 0.04)])
		k.tube("rubber", DARK, w, 0.006, 5)
