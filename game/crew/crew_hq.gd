class_name CrewHQ
extends RoomView
## The crew's HQ (DR-013, Stage A cut): a rented garage in the Chawl Lanes that is the crew's menu. Five stations and
## the shutter, each opening a feature (the lobby maps them, like the hideout's objects):
##   planning table → tonight's plan (crew page until DR-015) · evidence wall → the evidence board ·
##   armoury → lockers (open with the crew bank, Stage B) · workbench → try weapons and attachments ·
##   trophy shelf → what the crew has earned. The page around it has a Back button (the shutter is behind you).
## Upgrade levels change the place you see (AC5): 1 garage (rusted shutter, bare bulbs, 2 lockers),
## 2 warehouse (steel shutter, LED work lights, 4 lockers, bigger), 3 dock building, 4 fort annex (bigger again).
## In Stage A every crew is level 1 (upgrades are paid from the crew bank, DR-018, Stage B); the variants exist and
## are tested so the bank only has to set the number. Nothing here is sold for real money (AC4).

const STATIONS := ["planning", "evidence", "armoury", "workbench", "trophies"]
const LEVEL_NAMES := ["", "Garage", "Warehouse", "Dock building", "Fort annex"]

var level := 1
var crew_name := ""
var emblem := 0                                 ## 0..7 (crew emblem_1..8)
var lockers := 0                                ## how many lockers this level has (counted while building)
var _bulbs: Array[OmniLight3D] = []
var _flicker_at := 0.0


static func size_for(lvl: int) -> Vector3:
	match clampi(lvl, 1, 4):
		1: return Vector3(7.0, 3.4, 6.0)
		2: return Vector3(10.0, 4.6, 8.0)
		3: return Vector3(12.0, 5.2, 9.0)
	return Vector3(14.0, 6.0, 10.0)


static func emblem_color(i: int) -> Color:
	var colors := [Color("e2483d"), Color("3d8be2"), Color("e2b23d"), Color("4fc27a"), Color("a45ee2"),
		Color("e27a3d"), Color("3dc8c8"), Color("e8e8e8")]
	return colors[posmod(i, colors.size())]


func object_names() -> Dictionary:
	return {"planning": tr_s("Planning table"), "evidence": tr_s("Evidence wall"), "armoury": tr_s("Armoury"),
		"workbench": tr_s("Workbench"), "trophies": tr_s("Trophy shelf")}


func object_icons() -> Dictionary:
	return {"planning": "map", "evidence": "search", "armoury": "gun", "workbench": "tools", "trophies": "trophy"}


func visited_key() -> String:
	return "hq_visited"


func level_name() -> String:
	return tr_s(LEVEL_NAMES[clampi(level, 1, 4)])


func _tick(_dt: float) -> void:
	# A bare bulb on a tired wire flickers now and then (not with reduced motion and flashes).
	if level != 1 or reduced or _bulbs.is_empty():
		return
	if _t > _flicker_at:
		_flicker_at = _t + 4.0 + fmod(_t * 7.3, 5.0)
		_bulbs[0].light_energy = 0.4
	elif _t > _flicker_at - 3.9:
		_bulbs[0].light_energy = 1.5


func _build() -> void:
	var prof: Dictionary = Graphics.profile()
	var env := NightKit.environment("steady rain", prof)
	env.fog_enabled = false
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)
	var r := size_for(level)
	var hx := r.x / 2.0
	var hz := r.z / 2.0
	var big := level >= 2
	# Shell: oil-stained concrete floor, brick (or plastered block, bigger levels) walls, corrugated roof sheets.
	var slab := NightKit.dry_concrete(Color(0.34, 0.33, 0.32) if not big else Color(0.42, 0.42, 0.43))
	slab.set_shader_parameter("puddles", 0.0)   # D-1587: worn, never wet, under a roof
	_add(_box(Vector3(r.x, 0.1, r.z)), slab, Vector3(0, -0.05, 0))
	var wall: Material = NightKit.brick(Color(0.42, 0.24, 0.17), 0.0, false) if not big else NightKit.plaster(Color(0.62, 0.64, 0.6), 0.0, 0.15)
	_add(_box(Vector3(r.x, r.y, 0.2)), wall, Vector3(0, r.y / 2.0, -hz))
	_add(_box(Vector3(0.2, r.y, r.z)), wall, Vector3(-hx, r.y / 2.0, 0))
	_add(_box(Vector3(0.2, r.y, r.z)), wall, Vector3(hx, r.y / 2.0, 0))
	var roof := NightKit.paint(Color(0.35, 0.33, 0.3), 0.7, 0.5) if not big else NightKit.paint(Color(0.5, 0.52, 0.55), 0.5, 0.7)
	for k in int(r.x / 1.2):
		_add(_box(Vector3(1.15, 0.03, r.z)), roof, Vector3(-hx + 0.6 + k * 1.2, r.y + 0.02 * (k % 2), 0))
	for k in 3:
		_add(_box(Vector3(r.x, 0.18, 0.12)), NightKit.paint(Color(0.2, 0.2, 0.2), 0.6, 0.6), Vector3(0, r.y - 0.1, -hz + (k + 0.5) * r.z / 3.0))
	for s in [Vector3(1.2, 0.01, 0.8), Vector3(0.7, 0.01, 1.1)]:   # oil stains
		_add(_box(s), NightKit.paint(Color(0.06, 0.06, 0.07), 0.15, 0.2), Vector3(0.6 - s.x, 0.006, 0.4 + s.z * 0.5))

	# The shutter (front wall, right): rusted at level 1, painted steel later; half up, rain outside.
	var sh_w := 2.6 if not big else 3.6
	var sh_x := hx - sh_w / 2.0 - 0.4
	var sh_mat := NightKit.paint(Color(0.45, 0.26, 0.16), 0.9, 0.4) if not big else NightKit.paint(Color(0.55, 0.58, 0.6), 0.45, 0.8)
	_look("hq_shutter_%d" % int(big), Vector3(sh_x, 0, hz), func(k: PartKit) -> void: CrewParts.roller_shutter(k, sh_w, not big))   # D-1453
	_add(_box(Vector3(r.x - sh_w - 0.4, r.y, 0.2)), wall, Vector3(-hx + (r.x - sh_w - 0.4) / 2.0, r.y / 2.0, hz))
	_add(_box(Vector3(0.4, r.y, 0.2)), wall, Vector3(hx - 0.2, r.y / 2.0, hz))
	_add(_box(Vector3(sh_w, r.y - 2.45, 0.2)), wall, Vector3(sh_x, 2.45 + (r.y - 2.45) / 2.0, hz))
	var street := NightKit.street_lamp(_world, Vector3(sh_x + 1.5, 0, hz + 4.0), NightKit.SODIUM, 5.5, -1.0, 0.7)
	(street.light as OmniLight3D).light_energy = 2.6
	_add(_box(Vector3(sh_w + 4.0, 0.08, 6.0)), NightKit.wet_road(0.7), Vector3(sh_x, -0.04, hz + 3.1))

	# Planning table in the middle: a city map with pins, a chai glass, a torch.
	var tbl := Vector3(-0.3, 0.0, 0.2)
	var pin := emblem_color(emblem)
	_look("hq_table_%d" % posmod(emblem, 8), tbl, func(k: PartKit) -> void: CrewParts.planning_table(k, pin))   # D-1453
	hotspots["planning"] = tbl + Vector3(0, 0.9, 0)

	# Evidence wall (back wall, left): cork board, pinned cards, red thread between them.
	var ev := Vector3(0.1, 1.6, -hz + 0.12)
	var pins := [Vector3(-0.8, 0.35, 0), Vector3(-0.1, 0.45, 0), Vector3(0.7, 0.3, 0), Vector3(-0.5, -0.3, 0), Vector3(0.4, -0.35, 0)]
	_look("hq_evidence", ev, func(k: PartKit) -> void: CrewParts.evidence_board(k, pins, [[0, 1], [1, 2], [1, 4], [0, 3]]))   # D-1453
	hotspots["evidence"] = ev

	# Armoury (back wall, right): steel lockers with padlocks; 2 at level 1, 4 from level 2.
	lockers = 2 if not big else 4
	var arm := Vector3(hx - (0.6 if not big else 1.6) - lockers * 0.32, 0.95, -hz + 0.35)
	for k in lockers:
		var at := arm + Vector3(k * 0.62, 0, 0)
		var num := k
		_look("hq_locker_%d" % (k % 3), at - Vector3(0, 0.95, 0), func(kit: PartKit) -> void: CrewParts.locker(kit, num))   # D-1453
	_omni(Color(1.0, 0.8, 0.55) if not big else NightKit.LED, 0.9, 3.0, arm + Vector3((lockers - 1) * 0.31, 1.4, 1.0))
	hotspots["armoury"] = arm + Vector3((lockers - 1) * 0.31, 0.5, 0.3)

	# Workbench (left wall): a heavy bench, a vice, tools on a pegboard, a weapon in pieces under a lamp.
	var wb := Vector3(-hx + 0.55, 0.0, 0.9)
	_look("hq_workbench", wb, CrewParts.workbench)   # D-1453
	_omni(Color(1.0, 0.85, 0.65), 0.9, 2.5, wb + Vector3(0.2, 1.6, 0.2), bool(prof.get("shadows", false)))
	hotspots["workbench"] = wb + Vector3(0.1, 1.0, 0.2)

	# Trophy shelf (left wall, back): wooden shelf; empty spots until jobs earn trophies (AC8).
	# On the back wall, left of the evidence wall, up high (clear of the planning table from the door).
	var tr := Vector3(-hx * 0.62, 1.9, -hz + 0.2)
	_look("hq_trophies", tr, CrewParts.trophy_shelf)   # D-1453
	hotspots["trophies"] = tr + Vector3(0, 0.3, 0.1)

	# The crew's name sprayed on the back wall in its emblem colour.
	if crew_name != "":
		var tag := Label3D.new()
		tag.text = crew_name.to_upper()
		tag.font_size = 120
		tag.pixel_size = 0.006
		tag.modulate = emblem_color(emblem)
		tag.outline_size = 0
		tag.position = Vector3(0.1, 2.75 if not big else 3.4, -hz + 0.12)
		_world.add_child(tag)

	# What makes it theirs (D-1587): the sofa corner, rug, radio, helmets, banner, neon, bulbs and stock.
	var tint := emblem_color(emblem)
	_look("hq_den_%d_%d" % [level, posmod(emblem, 8)], Vector3.ZERO, func(k: PartKit) -> void: CrewDen.build(k, r, level, tint))
	_omni(tint.lightened(0.3), 0.7, 2.6, Vector3(0.1, 2.45 if not big else 3.05, -hz + 0.6))   # the neon's glow on the wall
	if level >= 2:
		_rides(r)

	# Lights: bare bulbs on wires at level 1, LED work lights from level 2.
	var spots := [Vector3(-0.3, r.y - 0.6, 0.2), Vector3(-hx + 2.0, r.y - 0.7, -hz + 1.2)]
	if big:
		spots.append(Vector3(hx - 1.5, r.y - 0.6, -hz + 1.2))
	for p in spots:
		if big:
			_look("hq_led", p, CrewParts.led_batten)   # D-1453
			_bulbs.append(_omni(Color(1.0, 0.95, 0.88), 2.4, r.x * 0.8, p - Vector3(0, 0.2, 0), bool(prof.get("shadows", false))))
		else:
			_look("hq_bulb", p, CrewParts.bare_bulb)   # D-1453
			_bulbs.append(_omni(Color(1.0, 0.84, 0.64), 1.9, 6.0, p - Vector3(0, 0.1, 0), bool(prof.get("shadows", false))))

	_cam = Camera3D.new()
	_cam.fov = 72.0
	_world.add_child(_cam)
	_home_eye = eye(Vector3(hx - 1.0, 1.75, hz - 0.8), Vector3(-hx * 0.35, 0.95, -hz * 0.45))
	var weather := Weather.new()
	weather.camera = _cam
	weather.environment = env
	weather.indoors = true
	_world.add_child(weather)


## The crew's rides, parked inside: two bikes from the warehouse up, a car as well from the dock building (D-1587).
func _rides(r: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var parked := [["tez", Vector3(-r.x * 0.5 + 1.1, 0, r.z * 0.5 - 1.3), 2.0, emblem_color(emblem).darkened(0.35)],
		["tez", Vector3(-r.x * 0.5 + 2.3, 0, r.z * 0.5 - 1.2), 2.1, Color(0.1, 0.1, 0.11)]]
	if level >= 3:
		parked = [["tez", Vector3(-r.x * 0.5 + 1.2, 0, r.z * 0.5 - 2.6), 1.9, emblem_color(emblem).darkened(0.35)],
			["pikoo", Vector3(-r.x * 0.5 + 3.6, 0, r.z * 0.5 - 1.6), 1.75, Color(0.16, 0.19, 0.23)]]
	for ride: Array in parked:
		var d := (load("res://game/data/vehicles/%s.tres" % ride[0]) as VehicleData).duplicate() as VehicleData
		d.paint = ride[3]
		var look := VehicleLook.build(d)
		look.position = ride[1]
		look.rotation.y = ride[2]
		_world.add_child(look)
		for b in look._beams:
			b.visible = false


## A cached part-built look at `at` in the room (D-1453).
func _look(key: String, at: Vector3, build: Callable) -> void:
	var n := Node3D.new()
	n.name = key.to_pascal_case()
	n.position = at
	_world.add_child(n)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(n, "Look", 40.0, key)
