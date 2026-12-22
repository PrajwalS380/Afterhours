class_name ClockDial
## A tower clock's ironwork over its lit face (D-1447, D-1449; origin at the face's centre, +z towards the viewer,
## built for a 3 m radius: scale the node for a smaller dial):
## a moulded bezel, two chapter rings with the sixty minute ticks between them, Roman numerals built from strokes and
## turned to the centre, a centre boss, a spade hour hand with a counterweight tail and a long pointed minute hand
## stopped where it is told (`hours` on the 12-hour dial, `minutes`).
static func build(k: PartKit, hours: float, minutes: float) -> void:
	var iron := Color(0.08, 0.075, 0.065)
	var gilt := Color(0.55, 0.42, 0.18)
	k.torus("paint", iron, Vector3(0, 0, 0.02), Vector3.BACK, 3.06, 0.13, 48, 8)
	k.torus("metal", gilt, Vector3(0, 0, 0.1), Vector3.BACK, 3.0, 0.035, 48, 6)
	for r: float in [2.22, 2.92]:
		k.torus("paint", iron, Vector3(0, 0, 0.06), Vector3.BACK, r, 0.025, 48, 4)
	for m in 60:
		var a := -m * TAU / 60.0
		var b := Basis(Vector3.BACK, a)
		var long := m % 5 == 0
		k.box("paint", iron, b * Vector3(0, 2.84 if long else 2.87, 0.06), Vector3(0.06 if long else 0.03, 0.14 if long else 0.08, 0.03), b)
	var glyphs := ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	for h in 12:
		var a := -h * TAU / 12.0
		var b := Basis(Vector3.BACK, a)
		var g: String = glyphs[h]
		var widths := {"I": 0.11, "V": 0.3, "X": 0.32}
		var total := 0.0
		for ch in g:
			total += float(widths[ch])
		var x := -total * 0.5
		for ch in g:
			var w: float = widths[ch]
			var cx := x + w * 0.5
			var c := b * Vector3(cx, 2.55, 0.07)
			match ch:
				"I":
					k.box("paint", iron, c, Vector3(0.06, 0.44, 0.03), b)
				"V":
					for sd: float in [-1.0, 1.0]:
						var bb := b * Basis(Vector3.BACK, -sd * 0.3)
						k.box("paint", iron, c + b * Vector3(sd * 0.065, 0, 0), Vector3(0.055, 0.46, 0.03), bb)
				"X":
					for sd: float in [-1.0, 1.0]:
						k.box("paint", iron, c, Vector3(0.055, 0.5, 0.03), b * Basis(Vector3.BACK, sd * 0.5))
			for sd: float in [-1.0, 1.0]:   # serifs top and bottom
				k.box("paint", iron, c + b * Vector3(0, sd * 0.23, 0), Vector3(w * 0.9, 0.035, 0.03), b)
			x += w
	# hands: built pointing up, then turned
	var hour_a := -hours * TAU / 12.0
	var min_a := -minutes * TAU / 60.0
	k.push(Transform3D(Basis(Vector3.BACK, hour_a), Vector3(0, 0, 0.14)))
	k.box("paint", iron, Vector3(0, 0.75, 0), Vector3(0.14, 1.5, 0.04))
	k.plate("paint", iron, Vector3(0, 1.45, 0), Vector3.RIGHT, Vector3.UP, PackedVector2Array([Vector2(0, -0.1),
		Vector2(0.26, 0.14), Vector2(0.08, 0.22), Vector2(0, 0.48), Vector2(-0.08, 0.22), Vector2(-0.26, 0.14)]), 0.04)
	k.torus("paint", iron, Vector3(0, 1.0, 0), Vector3.BACK, 0.12, 0.025, 16, 4)
	k.box("paint", iron, Vector3(0, -0.35, 0), Vector3(0.12, 0.7, 0.04))
	k.blob("paint", iron, Vector3(0, -0.72, 0), Vector3(0.16, 0.12, 0.025), Basis.IDENTITY, 0.6)
	k.pop()
	k.push(Transform3D(Basis(Vector3.BACK, min_a), Vector3(0, 0, 0.2)))
	k.box("paint", iron, Vector3(0, 1.1, 0), Vector3(0.09, 2.2, 0.035))
	k.plate("paint", iron, Vector3(0, 2.2, 0), Vector3.RIGHT, Vector3.UP, PackedVector2Array([Vector2(-0.08, 0),
		Vector2(0.08, 0), Vector2(0, 0.45)]), 0.035)
	k.torus("paint", iron, Vector3(0, 1.4, 0), Vector3.BACK, 0.09, 0.02, 16, 4)
	k.box("paint", iron, Vector3(0, -0.4, 0), Vector3(0.06, 0.8, 0.035))
	k.blob("paint", iron, Vector3(0, -0.82, 0), Vector3(0.12, 0.09, 0.02), Basis.IDENTITY, 0.6)
	k.pop()
	k.cyl("metal", gilt, Vector3(0, 0, 0.1), Vector3(0, 0, 0.3), 0.14, 0.1, 20)     # centre boss
	k.blob("metal", gilt, Vector3(0, 0, 0.31), Vector3(0.08, 0.08, 0.05), Basis.IDENTITY, 1.0)
