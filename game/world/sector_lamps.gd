class_name SectorLamps
extends RefCounted
## Real sodium lamps inside the Harbour sectors (LC-002 realism, D-1157). The dressing (HarbourDressing) gives the
## sectors photoscanned materials and props; at night what sells a wet street is light pooling on the ground and
## lighting the walls, and inside the sectors there was only one lamp each.
##   • Screens on Medium/High only (Greybox.realistic); servers, tests and sims never build them. Nothing collides.
##   • The phone lights each 100 m ground piece with at most 8 lamps. The pieces along the roads are already full, so
##     each sector's lamps stay on the side with spare slots (LAMP_SIDE): their light never reaches past the sector
##     centre. Checked by tests/unit/test_sector_lamps.gd. No shadows. They go dark with their sector in a power cut.
##   • Market Square gets none (every ground piece there already has 8+); the Metro hall none (its low ceiling
##     turned them into glare in the comparison renders, 2026-12-11).

const RANGE := 20.0
const ENERGY := 5.0
const POLE_SCALE := 2.3
## Offsets from each sector centre: in aisles and open yards, clear of buildings.
const LAMPS := {
	"containers": [Vector3(-67.5, 0, 40), Vector3(-30, 0, 40), Vector3(37.5, 0, 40)],
	"fish_market": [Vector3(-30, 0, 20), Vector3(30, 0, 20)],
	"warehouses": [Vector3(-70, 0, -22), Vector3(0, 0, -50), Vector3(70, 0, -24)],
	"apartments": [Vector3(-28, 0, -45), Vector3(-28, 0, 40), Vector3(-75, 0, 0)],
	"rooftops": [Vector3(25, 0, -30), Vector3(25, 0, 25), Vector3(75, 0, 5)],
	"nightclub": [Vector3(35, 0, -15), Vector3(60, 0, 20), Vector3(30, 0, 50)],
}
## Which way from the centre each sector's lamps must stay.
const LAMP_SIDE := {"containers": Vector3(0, 0, 1), "fish_market": Vector3(0, 0, 1), "warehouses": Vector3(0, 0, -1),
	"apartments": Vector3(-1, 0, 0), "rooftops": Vector3(1, 0, 0), "nightclub": Vector3(1, 0, 0)}


## Adds every sector's lamps under one node. `sector_lights`: the map's sector id → Array of lights (power cuts).
static func add_all(map: Node3D, sector_lights: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "SectorLamps"
	map.add_child(root)
	var d := DocksDressing.new()
	for id: String in LAMPS:
		var c := HarbourMap.sector_center(id)
		for at: Vector3 in LAMPS[id]:
			var yaw := atan2(LAMP_SIDE[id].x, LAMP_SIDE[id].z)
			var light := _pole(d, root, c + at, yaw)
			if sector_lights.has(id):
				(sector_lights[id] as Array).append(light)
	return root


static func _pole(d: DocksDressing, root: Node3D, p: Vector3, yaw: float) -> OmniLight3D:
	var head := p + Vector3(0.35, 0, 0).rotated(Vector3.UP, yaw - PI * 0.5) + Vector3(0, 3.78 * POLE_SCALE - 0.23, 0)
	var pole := d._model(root, "street_lamp_01", p, yaw, POLE_SCALE)
	if pole:
		for g in pole.find_children("*", "GeometryInstance3D", true, false):
			var gi := g as GeometryInstance3D
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gi.visibility_range_end = HarbourMap.LAMP_DETAIL_M   # like the street lamps
			gi.visibility_range_end_margin = 10.0
			gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		var bulb := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 0.06, 0.35)
		bulb.mesh = bm
		var glow := StandardMaterial3D.new()
		glow.albedo_color = DocksDressing.SODIUM
		glow.emission_enabled = true
		glow.emission = DocksDressing.SODIUM
		glow.emission_energy_multiplier = 14.0
		bulb.material_override = glow
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bulb.position = head
		root.add_child(bulb)
	var l := OmniLight3D.new()
	l.position = head - Vector3(0, 0.4, 0)
	l.light_color = DocksDressing.SODIUM
	l.light_energy = ENERGY
	l.omni_range = RANGE
	l.omni_attenuation = 0.9
	l.shadow_enabled = false
	root.add_child(l)
	return l
