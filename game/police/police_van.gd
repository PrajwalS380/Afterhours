class_name PoliceVan
extends Node3D
## The patrol van suspects are booked into (DR-058, D-1095): a boxy van body, a dark window band and a light bar whose
## red and blue lamps take turns, lighting the wet street around it (AC10). Built from code like the greybox maps.

const FLASH_S := 0.45                 ## each colour's turn on the light bar
const RED := Color("ff2a3d")
const BLUE := Color("2a6bff")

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
	g.box("VanBody", Vector3(0, 1.15, 0), Vector3(2.1, 1.9, 5.2), "boat")
	g.box("VanWindows", Vector3(0, 1.65, -0.4), Vector3(2.14, 0.55, 3.6), "safe")
	g.box("VanStripe", Vector3(0, 0.95, 0), Vector3(2.14, 0.22, 5.24), "container_blue")
	for side in [-1, 1]:
		for z in [-1.7, 1.7]:
			g.box("Wheel", Vector3(side * 0.95, 0.38, z), Vector3(0.3, 0.76, 0.76), "safe")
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
		lamp.position = Vector3(-0.4 + 0.8 * i, 2.2, -1.6)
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


func lit_lamp() -> int:
	return int(_t / FLASH_S) % 2
