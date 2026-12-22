class_name PoliceVan
extends Node3D
## The patrol van suspects are booked into (DR-058, D-1095): a boxy van body, a dark window band and a light bar whose
## red and blue lamps take turns, lighting the wet street around it (AC10). Built from code like the greybox maps.

const FLASH_S := 0.45                 ## each colour's turn on the light bar
const RED := Color("ff2a3d")
const BLUE := Color("2a6bff")
const LOOK_SCALE := 1.18              ## the Dabba van scaled to the van's box (D-1429)

var with_lights := true
var _lamps: Array[MeshInstance3D] = []
var _glow: Array[OmniLight3D] = []
var _t := 0.0


## Builds the van at `pos`, its nose pointing along `facing_deg` (degrees around Y; 0 = north, -Z).
func build(palette: Greybox, pos: Vector3, facing_deg := 0.0) -> void:
	position = pos
	rotation_degrees.y = facing_deg
	var g := Greybox.new(self)
	g.realistic = palette.realistic
	var boxes: Array[StaticBody3D] = [g.box("VanBody", Vector3(0, 1.15, 0), Vector3(2.1, 1.9, 5.2), "boat"),
		g.box("VanWindows", Vector3(0, 1.65, -0.4), Vector3(2.14, 0.55, 3.6), "safe"),
		g.box("VanStripe", Vector3(0, 0.95, 0), Vector3(2.14, 0.22, 5.24), "container_blue")]
	for side in [-1, 1]:
		for z in [-1.7, 1.7]:
			boxes.append(g.box("Wheel", Vector3(side * 0.95, 0.38, z), Vector3(0.3, 0.76, 0.76), "safe"))
	var bar_y := 2.2
	if g.realistic and DisplayServer.get_name() != "headless":
		# D-1429: the Dabba van, scaled up to the box, in a fictional police livery; the boxes only collide.
		for b in boxes:
			for ch in b.get_children():
				if ch is MeshInstance3D:
					(ch as MeshInstance3D).visible = false
		var d := (load("res://game/data/vehicles/dabba.tres") as VehicleData).duplicate() as VehicleData
		d.paint = Color(0.78, 0.79, 0.78)
		var look := VehicleLook.build(d)
		look.scale = Vector3.ONE * LOOK_SCALE
		add_child(look)
		for beam in look._beams:
			beam.visible = false
		var k := PartKit.new()
		if not PartKit.cached("police_livery"):
			livery(k)
		k.commit(self, "Livery", 60.0, "police_livery")
		bar_y = 1.9 * LOOK_SCALE + 0.14
	for i in 2:
		var lamp := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.7, 0.16, 0.3)
		lamp.mesh = mesh
		var m := StandardMaterial3D.new()
		m.albedo_color = RED if i == 0 else BLUE
		m.emission_enabled = true
		m.emission = m.albedo_color
		lamp.material_override = m
		lamp.position = Vector3(-0.4 + 0.8 * i, bar_y, -1.6)
		add_child(lamp)
		_lamps.append(lamp)
		if with_lights:
			var l := OmniLight3D.new()
			l.light_color = m.albedo_color
			l.omni_range = 11.0
			l.position = lamp.position + Vector3(0, 0.4, 0)
			add_child(l)
			_glow.append(l)
	_flash(0)


func _process(dt: float) -> void:
	_t += dt
	_flash(int(_t / FLASH_S) % 2)


## Lamp `on` bright, the other dim (also used by tests).
func _flash(on: int) -> void:
	for i in _lamps.size():
		(_lamps[i].material_override as StandardMaterial3D).emission_energy_multiplier = 4.0 if i == on else 0.3
		if i < _glow.size():
			_glow[i].light_energy = 3.0 if i == on else 0.0


## The fictional police livery over the scaled van (D-1429; van space, nose to −z): a blue-and-white chequer band
## down both sides with a red pinstripe over it, a crest disc on each front door, a reflective rear chevron panel, a
## light bar base on roof bars, a push bar on the nose, and a rear step with grab handles.
static func livery(k: PartKit) -> void:
	var s := LOOK_SCALE
	var blue := Color(0.03, 0.1, 0.4)
	var white := Color(0.85, 0.86, 0.84)
	var half := 0.86 * s + 0.004
	for side: float in [-1.0, 1.0]:
		var n := 16
		var z0 := -1.85 * s
		var step := 3.7 * s / n
		for i in n:
			for row in 2:
				var col := blue if (i + row) % 2 == 0 else white
				k.box("paint", col, Vector3(side * half, (0.62 + row * 0.12) * s, z0 + (i + 0.5) * step), Vector3(0.006, 0.12 * s, step))
		k.box("paint", Color(0.55, 0.03, 0.03), Vector3(side * half, 0.88 * s, 0), Vector3(0.006, 0.025, 3.7 * s))
		k.cyl("paint", blue, Vector3(side * half, 0.95 * s, -0.95 * s), Vector3(side * (half + 0.004), 0.95 * s, -0.95 * s), 0.14, -1.0, 16)
		k.torus("paint", Color(0.6, 0.45, 0.1), Vector3(side * (half + 0.005), 0.95 * s, -0.95 * s), Vector3.RIGHT, 0.12, 0.012, 16, 4)
	for i in 8:   # the rear chevrons
		var x := -0.7 * s + i * 0.2 * s
		k.box("paint", Color(0.6, 0.04, 0.03) if i % 2 == 0 else Color(0.6, 0.45, 0.0), Vector3(x, 0.5 * s, 2.165 * s + 0.004),
			Vector3(0.12 * s, 0.22 * s, 0.004), Basis(Vector3.BACK, 0.6))
	var roof := 1.9 * s
	for z: float in [-1.6 - 0.25, -1.6 + 0.25]:   # roof bars under the light bar
		k.box("metal", Color(0.08, 0.08, 0.08), Vector3(0, roof + 0.02, z), Vector3(1.5, 0.04, 0.05))
	k.box("metal", Color(0.06, 0.06, 0.06), Vector3(0, roof + 0.05, -1.6), Vector3(1.7, 0.05, 0.34))
	k.box("plastic_gloss", Color(0.85, 0.85, 0.85), Vector3(0, roof + 0.14, -1.6), Vector3(0.08, 0.12, 0.28))   # siren horn between the lenses
	var nose := -2.18 * s
	for x: float in [-0.35, 0.35]:   # push bar
		k.cyl("metal", Color(0.05, 0.05, 0.05), Vector3(x, 0.35, nose + 0.05), Vector3(x, 0.35, nose - 0.12), 0.03, -1.0, 8)
	k.cyl("metal", Color(0.05, 0.05, 0.05), Vector3(-0.5, 0.25, nose - 0.13), Vector3(0.5, 0.25, nose - 0.13), 0.035, -1.0, 8)
	k.cyl("metal", Color(0.05, 0.05, 0.05), Vector3(-0.5, 0.6, nose - 0.13), Vector3(0.5, 0.6, nose - 0.13), 0.035, -1.0, 8)
	for x: float in [-0.5, 0.5]:
		k.cyl("metal", Color(0.05, 0.05, 0.05), Vector3(x, 0.25, nose - 0.13), Vector3(x, 0.6, nose - 0.13), 0.035, -1.0, 8)
	k.box("metal", Color(0.12, 0.12, 0.12), Vector3(0, 0.3, 2.2 * s + 0.1), Vector3(1.2, 0.05, 0.25))   # rear step
	for x: float in [-0.75, 0.75]:
		k.cyl("metal", Color(0.4, 0.4, 0.4), Vector3(x * s, 0.9 * s, 2.17 * s + 0.04), Vector3(x * s, 1.5 * s, 2.17 * s + 0.04), 0.015, -1.0, 6)


func lit_lamp() -> int:
	return int(_t / FLASH_S) % 2
