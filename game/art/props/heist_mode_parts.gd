class_name HeistModeParts
extends RefCounted
## The HEIST mode's props as real things (D-1375), built part by part with PartKit and cached. Each keeps the footprint
## of the box it replaces, so the rules, the layout and the phone's mirror are unchanged.


## The vault's strongroom cabinet (origin on the floor, open toward +z; was a 2.4 x 2.0 x 0.9 box centred at
## z -0.6): thick steel walls and back, a heavy door swung open on the right on three hinges, a spoked handwheel and
## a combination dial on its face, round locking bolts along its edge. The glowing loot shelves are the room's.
static func vault_safe(k: PartKit) -> void:
	var steel := Color(0.18, 0.2, 0.22)
	var dark := Color(0.06, 0.065, 0.07)
	var bright := Color(0.55, 0.56, 0.58)
	var hw := 1.2
	var z0 := -1.05
	var z1 := -0.15
	k.box("metal_dark", steel, Vector3(0, 1.0, z0 + 0.05), Vector3(2.4, 2.0, 0.1))                 # back
	for sx: float in [-1.0, 1.0]:
		k.box("metal_dark", steel, Vector3(sx * (hw - 0.07), 1.0, (z0 + z1) * 0.5), Vector3(0.14, 2.0, z1 - z0))
	k.box("metal_dark", steel, Vector3(0, 1.95, (z0 + z1) * 0.5), Vector3(2.4, 0.1, z1 - z0))
	k.box("metal_dark", steel, Vector3(0, 0.05, (z0 + z1) * 0.5), Vector3(2.4, 0.1, z1 - z0))
	k.box("metal_dark", dark, Vector3(0, 1.0, z0 + 0.11), Vector3(2.1, 1.8, 0.01))                 # inside, darker
	# the face frame round the opening
	k.box("metal", bright.darkened(0.3), Vector3(0, 1.95, z1 + 0.01), Vector3(2.4, 0.1, 0.03))
	k.box("metal", bright.darkened(0.3), Vector3(0, 0.05, z1 + 0.01), Vector3(2.4, 0.1, 0.03))
	for sx: float in [-1.0, 1.0]:
		k.box("metal", bright.darkened(0.3), Vector3(sx * (hw - 0.07), 1.0, z1 + 0.01), Vector3(0.14, 2.0, 0.03))
	# the door, hinged at the right front edge, swung ~100 degrees open (its face toward +x)
	var hinge := Vector3(hw, 0, z1)
	k.push(Transform3D(Basis(Vector3.UP, deg_to_rad(-100.0)), hinge))
	var dw := 2.2
	k.box("metal_dark", steel.lightened(0.05), Vector3(-dw * 0.5, 1.0, 0.11), Vector3(dw, 1.86, 0.2))
	k.box("metal", bright.darkened(0.2), Vector3(-dw * 0.5, 1.0, 0.215), Vector3(dw - 0.2, 1.66, 0.01))   # face plate
	for y: float in [0.35, 1.0, 1.65]:   # bolts along the free edge
		k.cyl("metal_bright", bright, Vector3(-dw - 0.02, y, 0.11), Vector3(-dw - 0.12, y, 0.11), 0.045, -1.0, 12)
	for y: float in [0.3, 1.0, 1.7]:   # hinges
		k.cyl("metal_dark", dark, Vector3(0.03, y - 0.12, 0.05), Vector3(0.03, y + 0.12, 0.05), 0.05, -1.0, 12)
	var wc := Vector3(-dw * 0.55, 1.1, 0.24)
	k.torus("metal_bright", bright, wc + Vector3(0, 0, 0.12), Vector3(0, 0, 1), 0.24, 0.022, 28, 8)   # handwheel
	k.cyl("metal_bright", bright, wc, wc + Vector3(0, 0, 0.13), 0.05, -1.0, 12)
	for i in 4:
		var a := i * PI * 0.5 + 0.4
		var tip := wc + Vector3(cos(a) * 0.24, sin(a) * 0.24, 0.12)
		k.cyl("metal_bright", bright, wc + Vector3(0, 0, 0.12), tip, 0.014, -1.0, 6)
		k.blob("metal_bright", bright, tip + Vector3(cos(a), sin(a), 0) * 0.03, Vector3(0.026, 0.026, 0.026), Basis(), 1.0, 8, 6)
	var dc := Vector3(-dw * 0.55, 1.55, 0.24)
	k.cyl("metal", Color(0.12, 0.12, 0.12), dc, dc + Vector3(0, 0, 0.04), 0.075, 0.07, 24)        # combination dial
	k.cyl("metal_bright", bright, dc + Vector3(0, 0, 0.04), dc + Vector3(0, 0, 0.07), 0.03, 0.028, 12)
	for i in 10:
		var a := i * TAU / 10.0
		k.box("metal_bright", bright, dc + Vector3(cos(a) * 0.06, sin(a) * 0.06, 0.041), Vector3(0.004, 0.012, 0.002))
	k.pop()


## An office desk (origin on the floor, top at 0.9; was a 1.4 x 0.9 x 0.7 box): a laminate top with an edge band,
## a drawer pedestal on the left, a modesty panel, steel legs on the right, a monitor, a keyboard and a mouse.
static func office_desk(k: PartKit) -> void:
	var top := Color(0.28, 0.2, 0.13)
	var grey := Color(0.16, 0.16, 0.17)
	k.box("wood", top, Vector3(0, 0.88, 0), Vector3(1.4, 0.04, 0.7))
	k.box("polymer", Color(0.05, 0.05, 0.05), Vector3(0, 0.88, 0.352), Vector3(1.4, 0.04, 0.006))   # edge band
	k.box("paint_matte", grey, Vector3(-0.48, 0.43, 0), Vector3(0.42, 0.86, 0.66))                 # pedestal
	for i in 3:
		var y := 0.17 + i * 0.26
		k.box("paint_matte", grey.lightened(0.08), Vector3(-0.48, y, 0.334), Vector3(0.4, 0.23, 0.01))
		k.box("metal", Color(0.5, 0.5, 0.5), Vector3(-0.48, y + 0.06, 0.345), Vector3(0.14, 0.014, 0.014))
	k.box("paint_matte", grey, Vector3(0.2, 0.55, -0.32), Vector3(0.9, 0.6, 0.02))                 # modesty panel
	for sz: float in [-0.3, 0.3]:
		k.box("metal_dark", grey.darkened(0.3), Vector3(0.66, 0.43, sz), Vector3(0.04, 0.86, 0.04))
	k.box("metal_dark", grey.darkened(0.3), Vector3(0.66, 0.06, 0), Vector3(0.04, 0.04, 0.64))
	# monitor: a stand, a thin bezel, a dark screen
	k.box("polymer", Color(0.04, 0.04, 0.045), Vector3(0.15, 0.905, -0.2), Vector3(0.22, 0.01, 0.16))
	k.box("polymer", Color(0.04, 0.04, 0.045), Vector3(0.15, 1.0, -0.24), Vector3(0.05, 0.2, 0.03))
	k.box("polymer", Color(0.04, 0.04, 0.045), Vector3(0.15, 1.17, -0.22), Vector3(0.56, 0.34, 0.03))
	k.box("plastic_gloss", Color(0.01, 0.012, 0.015), Vector3(0.15, 1.175, -0.204), Vector3(0.53, 0.3, 0.002))
	k.box("polymer", Color(0.07, 0.07, 0.075), Vector3(0.15, 0.91, 0.12), Vector3(0.44, 0.02, 0.14))   # keyboard
	k.blob("polymer", Color(0.07, 0.07, 0.075), Vector3(0.48, 0.915, 0.14), Vector3(0.03, 0.016, 0.05), Basis(), 0.6, 8, 6)


## A steel staff locker (origin on the floor; was a 0.9 x 2.0 x 0.6 box, front +z): two tall doors with vent
## louvres top and bottom, a name-card slot, a turn handle and a padlock hasp, on a plinth, a slight sloped top.
static func staff_locker(k: PartKit) -> void:
	var body := Color(0.2, 0.25, 0.28)
	var dark := Color(0.05, 0.05, 0.055)
	k.box("paint", body, Vector3(0, 1.0, 0), Vector3(0.9, 1.9, 0.6))
	k.box("metal_dark", dark, Vector3(0, 0.04, 0.0), Vector3(0.86, 0.08, 0.56))
	k.box("paint", body.darkened(0.08), Vector3(0, 1.97, -0.02), Vector3(0.92, 0.04, 0.62))
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.222
		k.box("paint", body.lightened(0.04), Vector3(x, 1.0, 0.302), Vector3(0.43, 1.84, 0.006))
		for vy: float in [1.75, 0.3]:
			for i in 5:
				k.box("metal_dark", dark, Vector3(x, vy + i * 0.025, 0.306), Vector3(0.26, 0.008, 0.004))
		k.box("metal", Color(0.6, 0.6, 0.58), Vector3(x, 1.55, 0.307), Vector3(0.1, 0.05, 0.003))   # name card
		k.box("plastic_gloss", Color(0.85, 0.83, 0.75), Vector3(x, 1.55, 0.309), Vector3(0.085, 0.035, 0.001))
		var hx := x - sx * 0.15
		k.cyl("metal_bright", Color(0.6, 0.6, 0.6), Vector3(hx, 1.05, 0.306), Vector3(hx, 1.05, 0.33), 0.02, -1.0, 10)
		k.box("metal_bright", Color(0.6, 0.6, 0.6), Vector3(hx, 1.05, 0.335), Vector3(0.016, 0.07, 0.012))
	k.box("metal", Color(0.5, 0.42, 0.2), Vector3(0.07, 0.98, 0.33), Vector3(0.035, 0.045, 0.016))   # padlock
	k.torus("metal", Color(0.55, 0.55, 0.55), Vector3(0.07, 1.01, 0.33), Vector3(0, 0, 1), 0.013, 0.003, 10, 4)


## A bullet CCTV camera on a wall arm (origin at the camera body's centre, looking +z; was a 0.25 x 0.2 x 0.45 box):
## a white housing with a sunshade hood, a dark glass front, an arm up to the ceiling plate and a cable loop.
static func cctv(k: PartKit) -> void:
	var white := Color(0.62, 0.62, 0.6)
	k.loft("plastic_gloss", white, PackedVector3Array([Vector3(0, 0, -0.2), Vector3(0, 0, 0.0), Vector3(0, 0, 0.2)]),
		[Vector4(0.08, 0.08, 0.8, 0.0), Vector4(0.085, 0.085, 0.8, 0.0), Vector4(0.08, 0.08, 0.8, 0.0)], Vector3.RIGHT, 16)
	k.box("plastic_gloss", white, Vector3(0, 0.09, 0.05), Vector3(0.19, 0.012, 0.36))   # sunshade
	k.cyl("plastic_gloss", Color(0.02, 0.02, 0.025), Vector3(0, 0, 0.2), Vector3(0, 0, 0.206), 0.07, -1.0, 16)
	k.cyl("plastic_gloss", Color(0.05, 0.08, 0.12), Vector3(0, 0.0, 0.206), Vector3(0, 0.0, 0.21), 0.035, -1.0, 16)   # lens
	k.cyl("plastic_gloss", white, Vector3(0, 0.08, -0.08), Vector3(0, 0.38, -0.08), 0.022, -1.0, 8)   # arm
	k.blob("plastic_gloss", white, Vector3(0, 0.07, -0.08), Vector3(0.04, 0.03, 0.04), Basis(), 0.7, 10, 6)   # joint
	k.cyl("plastic_gloss", white, Vector3(0, 0.38, -0.08), Vector3(0, 0.4, -0.08), 0.07, -1.0, 16)   # ceiling plate
	k.tube("rubber", Color(0.03, 0.03, 0.03), PackedVector3Array([Vector3(0, -0.02, -0.2), Vector3(0, -0.08, -0.26),
		Vector3(0.03, 0.1, -0.12), Vector3(0.02, 0.38, -0.1)]), 0.005, 5, false)
