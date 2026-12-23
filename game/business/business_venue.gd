class_name BusinessVenue
extends Node3D
## A business's ground floor and the wet street outside it (DR-070 part 2, D-1125), from the shared box kit. Every kind
## shares the shell (14 × 10 m, a door to the street, a sign over it) and gets its own fit-out:
##   garage     a car on a ramp, tool wall, tyres and oil drums, the roll-up door
##   tea_stall  a steel counter with burners and kettles, a few stools
##   cafe       counter and pastry case, tables and chairs, menu board
##   shop       clothes racks, mannequins, a mirror and a cutting table
##   courier    parcel shelves, a sorting table, delivery bikes
##   workshop   four machines along the back wall, workbenches
##   warehouse  tall racks of crates, a cold-room door, a pallet truck
## The fortify upgrades (DR-070 part 1) are visible: shutter housing and rails on the door, cameras in the corners, a
## false shelf hiding the back room, the escape exit (a steel door with a green sign), a safe by the counter.
## Across the street a row of shuttered fronts, a supplier's handcart and the delivery corner.

const C := preload("res://game/business/business_config.gd")

var kind := "garage"
var title := ""                          ## the sign over the door
var fortify := {}                        ## upgrade id → true
var palette: Greybox
var weather: Weather
var _batch: GreyboxBatch
var props := {}                          ## upgrade id → its Node3D (tests check they exist)


const SAFEHOUSES := ["loft", "boat", "basement"]   ## DR-076: the partners' hidden places use the same kit


func is_safehouse() -> bool:
	return kind in SAFEHOUSES


func build(lights := true) -> void:
	if is_safehouse():
		fortify["escape_exit"] = true   # the escape route always exists (and always works, AC4)
	palette = Greybox.new(self)
	_batch = GreyboxBatch.new(self, palette)
	_batch.occluders = false
	_shell()
	_street()
	match kind:
		"garage": _garage()
		"tea_stall": _food(false)
		"cafe": _food(true)
		"shop": _shop()
		"courier": _courier()
		"workshop": _workshop()
		"warehouse": _warehouse()
		"loft", "boat", "basement": _safehouse()
	_counter()
	BusinessDressing.dress(self, _batch)   # D-1584: the stock, tools and paperwork of the trade
	_fortify()
	_batch.finish()
	NightKit.roofs(self, [{"c": Vector3.ZERO, "w": C.W, "d": C.D, "top": C.CEIL + 0.4}])
	_ceiling()
	if not is_safehouse():
		_sign()
	if lights and DisplayServer.get_name() != "headless":
		_lighting()


static func indoors(p: Vector3) -> bool:
	return absf(p.x) < C.W * 0.5 and p.z < C.D * 0.5


# ---------------------------------------------------------------- the shell

func _wall(pos: Vector3, size: Vector3, mat := "plaster") -> void:
	_batch.box("shell", pos, size, mat)


func _wall_x(z: float, x0: float, x1: float, gaps: Array, mat := "plaster") -> void:
	var x := x0
	for g in gaps:
		if g[0] > x:
			_wall(Vector3((x + g[0]) * 0.5, C.CEIL * 0.5, z), Vector3(g[0] - x, C.CEIL, 0.3), mat)
		_wall(Vector3((g[0] + g[1]) * 0.5, C.CEIL - 0.35, z), Vector3(g[1] - g[0], 0.7, 0.3), mat)
		x = g[1]
	if x1 > x:
		_wall(Vector3((x + x1) * 0.5, C.CEIL * 0.5, z), Vector3(x1 - x, C.CEIL, 0.3), mat)


func _wall_z(x: float, z0: float, z1: float, gaps: Array, mat := "plaster") -> void:
	var z := z0
	for g in gaps:
		if g[0] > z:
			_wall(Vector3(x, C.CEIL * 0.5, (z + g[0]) * 0.5), Vector3(0.3, C.CEIL, g[0] - z), mat)
		_wall(Vector3(x, C.CEIL - 0.35, (g[0] + g[1]) * 0.5), Vector3(0.3, 0.7, g[1] - g[0]), mat)
		z = g[1]
	if z1 > z:
		_wall(Vector3(x, C.CEIL * 0.5, (z + z1) * 0.5), Vector3(0.3, C.CEIL, z1 - z), mat)


func _door_gap() -> Array:
	return [-3.6, 1.2] if kind == "garage" else [-1.4, 1.4]


func _shell() -> void:
	var hx := C.W * 0.5
	var hz := C.D * 0.5
	_batch.box("ground", Vector3(0, -0.5, 0), Vector3(C.W + 0.6, 1, C.D + 0.6), "tile" if kind != "garage" and kind != "warehouse" and kind != "workshop" else "shop_floor")
	_batch.box("shell", Vector3(0, C.CEIL + 0.2, 0), Vector3(C.W + 0.6, 0.4, C.D + 0.6), "plaster" if kind in ["cafe", "tea_stall", "shop"] else "station")
	_wall_x(-hz, -hx, hx, [], "timber" if kind == "boat" else ("wall" if kind == "basement" else "plaster"))
	var g := _door_gap()
	# The street front: the door, and a shop window to its right (a low wall and glass above) except the garage.
	if kind == "garage" or is_safehouse():
		_wall_x(hz, -hx, hx, [g], "timber" if kind == "boat" else "warehouse")
	else:
		_wall_x(hz, -hx, hx, [g, [2.4, 6.0]], "warehouse")
		_batch.box("shell", Vector3(4.2, 0.45, hz), Vector3(3.6, 0.9, 0.3), "warehouse")
		var glass := BoxMesh.new()
		glass.size = Vector3(3.6, 2.0, 0.04)
		NightKit.mesh(self, glass, NightKit.rain_glass() if DisplayServer.get_name() != "headless" else NightKit.paint(Color(0.5, 0.6, 0.7, 0.3)), Vector3(4.2, 1.9, hz + 0.05))
		_look("biz_shop_window", Vector3(4.2, 0.9, hz + 0.05), 0.0, BusinessParts.window_frame)   # D-1415
	var inner := "timber" if kind == "boat" else ("wall" if kind == "basement" else "plaster")
	_wall_z(-hx, -hz, hz, [[C.BACK_DOOR.z - 0.6, C.BACK_DOOR.z + 0.6]] if fortify.get("escape_exit", false) else [], inner)
	_wall_z(hx, -hz, hz, [], inner)
	# A skirting band and a painted dado so the walls read as a real room.
	for z in [-hz + 0.17, hz - 0.17]:
		_batch.box("trim", Vector3(0, 0.06, z), Vector3(C.W - 0.4, 0.12, 0.04), "timber", Vector3.ZERO, false)
	# A step down to the pavement.
	_batch.box("street", Vector3(0, -0.06, hz + 0.6), Vector3(C.W + 4, 0.12, 1.2), "station")


func _street() -> void:
	var hz := C.D * 0.5
	_batch.box("street", Vector3(0, -0.5, 10.0), Vector3(40, 1, 7.0), "road" if kind != "boat" else "pier")   # the road (a jetty for the boat), z 6.5 … 13.5
	if kind == "boat":   # the canal under the jetty, on both sides
		_batch.box("water", Vector3(-C.W * 0.5 - 6.0, -1.2, 0), Vector3(12, 0.2, C.D + 0.6), "water", Vector3.ZERO, false)
		_batch.box("water", Vector3(C.W * 0.5 + 6.0, -1.2, 0), Vector3(12, 0.2, C.D + 0.6), "water", Vector3.ZERO, false)
	_batch.box("street", Vector3(0, 0.0, 6.0), Vector3(40, 0.18, 1.0), "station")          # near kerb
	_batch.box("street", Vector3(0, 0.0, 14.75), Vector3(40, 0.18, 2.5), "station")        # far pavement
	# Across the street: a row of shuttered fronts (brick above), the delivery corner lit.
	_batch.box("across", Vector3(0, 4.5, 16.5), Vector3(40, 9, 0.6), "warehouse")
	for x in [-14.0, -9.5, 1.5, 6.0, 10.5]:   # D-1415: padlocked roller shutters over the shop fronts
		_look("biz_across_shutter", Vector3(x, 0.09, 16.2), PI, func(k: PartKit) -> void: HeistModeParts.closed_shutter(k, 3.2, 2.7))
	_look("biz_customer_door", Vector3(C.DROP.x, 0.09, 16.2), PI, LaneGarage.chawl_door)   # the customer's door (D-1415)
	# The supplier's handcart and sacks (collect spot on the far side), and the business's van.
	_batch.box("street", Vector3(-4.0, 0.55, 14.6), Vector3(1.6, 0.7, 1.0), GreyboxBatch.HIDDEN + "stall")
	_batch.box("street", Vector3(-4.0, 1.05, 14.6), Vector3(1.2, 0.3, 0.7), GreyboxBatch.HIDDEN + "crate")
	_look("biz_handcart", Vector3(-4.0, 0.09, 14.6), 0.0, func(k: PartKit) -> void:   # D-1411: the supplier's cart and crate
		FightParts.hand_cart(k)
		k.push(Transform3D(Basis(Vector3.UP, 0.04), Vector3(0, 0.24, 0)))
		PrisonParts.crate(k, Vector3(1.2, 0.55, 0.7))
		k.pop()
		k.push(Transform3D(Basis(Vector3.UP, -0.2), Vector3(0.15, 0.81, 0)))
		PrisonParts.crate(k, Vector3(0.6, 0.3, 0.5))
		k.pop())
	_batch.box("street", Vector3(5.0, 1.0, 11.6), Vector3(2.0, 1.9, 3.6), GreyboxBatch.HIDDEN + "boat")          # a white van, back doors toward the shop
	if DisplayServer.get_name() != "headless":   # D-1411: the parked Dabba van over its box
		var van := MeshInstance3D.new()
		van.name = "VanLook"
		van.mesh = ParkedCars.mesh("car_dabba_white")
		van.position = Vector3(5.0, 0.09, 11.6)
		van.rotation.y = PI
		add_child(van)
	# Neighbours' walls either side of the shop (a boat has the canal there instead, and a rail).
	if kind != "boat":
		_batch.box("street", Vector3(-C.W * 0.5 - 6.0, 4.0, 0), Vector3(12, 8, C.D + 0.6), "warehouse")
		_batch.box("street", Vector3(C.W * 0.5 + 6.0, 4.0, 0), Vector3(12, 8, C.D + 0.6), "warehouse")
		for x in [-11.6, -8.6, 8.8, 11.9]:   # D-1584: the neighbours are shops too, shut for the night
			_look("biz_across_shutter", Vector3(x, 0.0, hz + 0.32), 0.0, func(k: PartKit) -> void: HeistModeParts.closed_shutter(k, 3.2, 2.7))
		for x in [-10.1, 10.35]:
			_look("biz_next_door", Vector3(x, 0.0, hz + 0.32), 0.0, BusinessDressing.neighbour)
	else:
		for x in [-C.W * 0.5 - 0.4, C.W * 0.5 + 0.4]:
			_batch.box("street", Vector3(x, 1.0, 0), Vector3(0.1, 2.0, C.D + 0.6), GreyboxBatch.HIDDEN + "iron")
			_look("biz_boat_rail", Vector3(x, 0, 0), PI * 0.5 * signf(x), func(k: PartKit) -> void: BusinessParts.boat_rail(k, C.D + 0.6))   # D-1426
	if kind != "boat":
		_batch.box("shell", Vector3(0, C.CEIL + 2.2, hz - 0.2), Vector3(C.W + 0.6, 3.6, 0.4), "warehouse")   # the floor above
	else:   # a houseboat: a low cabin roof with a rail, a white hull band, mooring posts on the jetty
		_batch.box("shell", Vector3(0, C.CEIL + 0.55, 0), Vector3(C.W + 1.0, 0.3, C.D + 1.0), "timber", Vector3.ZERO, false)
		_look("biz_hull_band", Vector3(0, 0, hz + 0.2), 0.0, func(k: PartKit) -> void: BusinessParts.hull_band(k, C.W + 0.6))   # D-1426
		for x in [-5.0, 5.0]:
			_batch.box("street", Vector3(x, 0.5, 7.0), Vector3(0.3, 1.0, 0.3), GreyboxBatch.HIDDEN + "timber")
			_look("biz_mooring_post", Vector3(x, 0, 7.0), x * 0.2, BusinessParts.mooring_post)
	if fortify.get("escape_exit", false):   # the alley behind the exit
		_batch.box("street", Vector3(-C.W * 0.5 - 1.2, -0.5, C.BACK_DOOR.z), Vector3(2.4, 1, 3.0), "floor")


# ---------------------------------------------------------------- the fit-outs

func _garage() -> void:
	var c := C.CAR
	_batch.box("ramp", Vector3(c.x, 0.08, c.z), Vector3(2.6, 0.16, 5.0), GreyboxBatch.HIDDEN + "iron")
	_look("biz_car_ramp", Vector3(c.x, 0, c.z), 0.0, BusinessParts.car_ramp)   # D-1425
	# D-1380: the real Pikoo on the ramp, nose to the back wall (the boxes only collide).
	_batch.box("car", Vector3(c.x, 0.75, c.z), Vector3(1.8, 0.9, 3.8), GreyboxBatch.HIDDEN + "car")
	_batch.box("car", Vector3(c.x, 1.45, c.z + 0.3), Vector3(1.6, 0.55, 2.0), GreyboxBatch.HIDDEN + "car")
	if DisplayServer.get_name() != "headless":
		var d := (load("res://game/data/vehicles/pikoo.tres") as VehicleData).duplicate() as VehicleData
		d.paint = Color(0.3, 0.32, 0.36)
		var car := VehicleLook.build(d)
		car.position = Vector3(c.x, 0.16, c.z)
		add_child(car)
		for b in car._beams:
			b.visible = false
	# Tool wall, bench, tyres, oil drums.
	_batch.box("bench", Vector3(3.8, 0.85, -4.45), Vector3(5.0, 0.1, 0.8), GreyboxBatch.HIDDEN + "timber")
	_batch.box("bench", Vector3(3.8, 0.42, -4.45), Vector3(4.9, 0.84, 0.7), GreyboxBatch.HIDDEN + "iron")
	_look("biz_garage_bench", Vector3(3.8, 0, -4.45), 0.0, BusinessParts.garage_bench)   # D-1380
	_batch.box("tyres", Vector3(6.3, 0.15, 4.0), Vector3(0.65, 0.22, 0.65), GreyboxBatch.HIDDEN + "rope")   # soft when shot
	_look("biz_tyres", Vector3(6.3, 0, 4.0), 0.0, func(k: PartKit) -> void: BusinessParts.tyre_stack(k, 6))
	for i in 2:
		var x: float = [5.4, 6.2][i]
		_batch.box("drums", Vector3(x, 0.45, -2.6), Vector3(0.6, 0.9, 0.6), GreyboxBatch.HIDDEN + "iron")
		_look("biz_drum_%d" % i, Vector3(x, 0, -2.6), i * 1.3, func(k: PartKit) -> void: LaneGarage.oil_drum(k, Color(0.4, 0.07, 0.05), i))
	_batch.box("floor_oil", Vector3(c.x + 0.3, 0.005, c.z - 0.5), Vector3(1.4, 0.01, 1.1), "road", Vector3.ZERO, false)


func _food(cafe: bool) -> void:
	# The kitchen line along the back: burners, kettles, a steel splashback.
	# D-1380: modelled kitchen line, tables and chairs; the boxes only collide now.
	_batch.box("kitchen", Vector3(-2.0, 0.45, -4.4), Vector3(6.0, 0.9, 0.8), GreyboxBatch.HIDDEN + "iron")
	_look("biz_splashback", Vector3(-2.0, 1.6, -4.84), 0.0, func(k: PartKit) -> void: BusinessParts.splashback(k, 6.0, 1.4))   # D-1425
	_batch.box("kitchen", Vector3(1.4, 1.25, -4.4), Vector3(1.2, 0.7, 0.6), GreyboxBatch.HIDDEN + "iron")   # the urns
	_look("biz_kitchen", Vector3(-2.0, 0, -4.4), 0.0, BusinessParts.kitchen_line)
	var tables := [Vector3(-4.5, 0, 1.6), Vector3(-4.5, 0, -1.4), Vector3(-1.6, 0, 3.2), Vector3(0.2, 0, -1.6)] if cafe \
		else [Vector3(-4.5, 0, 1.6), Vector3(-1.6, 0, 3.2)]
	var n := 0
	for p in tables:
		_batch.box("tables", p + Vector3(0, 0.74, 0), Vector3(1.0 if cafe else 1.6, 0.06, 1.0 if cafe else 0.6), GreyboxBatch.HIDDEN + "timber")
		_batch.box("tables", p + Vector3(0, 0.37, 0), Vector3(0.1, 0.74, 0.1), GreyboxBatch.HIDDEN + "iron")
		_look("biz_cafe_table" if cafe else "biz_stall_table", p, 0.0, BusinessParts.cafe_table if cafe else BusinessParts.stall_table)
		for d in [Vector3(-0.8, 0, 0), Vector3(0.8, 0, 0)]:
			_batch.box("chairs", p + d + Vector3(0, 0.22, 0), Vector3(0.36, 0.44, 0.36), GreyboxBatch.HIDDEN + "timber")
			var yaw := (PI * 0.5 if d.x < 0.0 else -PI * 0.5) + (n % 3 - 1) * 0.15   # facing the table, not quite square
			if cafe:
				_look("biz_cafe_chair", p + d, yaw, BusinessParts.cafe_chair)
			else:
				var red := n % 2 == 0
				_look("biz_chair_red" if red else "biz_chair_white", p + d, yaw,
					func(k: PartKit) -> void: BusinessParts.plastic_chair(k, Color(0.55, 0.06, 0.05) if red else Color(0.8, 0.8, 0.76)))
			n += 1
	if cafe:
		_look("biz_pastry_case", Vector3(5.5, 0, 0.1), 0.0, BusinessParts.pastry_case)   # D-1380
		_look("biz_menu", Vector3(3.5, 2.5, -4.8), 0.0, BusinessParts.menu_board)
	else:
		_look("biz_awning", Vector3(0, C.CEIL - 0.5, C.D * 0.5 + 0.8), 0.0, func(k: PartKit) -> void:   # D-1425
			k.push(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12.0)), Vector3.ZERO))
			BusinessParts.awning(k, 5.0, 1.4)
			k.pop())


func _shop() -> void:
	for i in 3:   # three racks: cuts, colours, trims (the match game's pieces) — D-1381: real rails of clothes
		var z := -3.6 + i * 2.2
		for e in [-0.85, 0.85]:
			_batch.box("racks", Vector3(-5.0, 0.78, z + e), Vector3(0.06, 1.56, 0.06), GreyboxBatch.HIDDEN + "iron")
		_look("biz_rack_%d" % i, Vector3(-5.0, 0, z), 0.0, func(k: PartKit) -> void: BusinessParts.clothes_rack(k, i * 3))
	for p in [Vector3(-1.0, 0, -3.5), Vector3(1.0, 0, -3.5)]:   # mannequins
		_batch.box("mannequins", p + Vector3(0, 0.05, 0), Vector3(0.5, 0.1, 0.5), GreyboxBatch.HIDDEN + "iron")
		_batch.box("mannequins", p + Vector3(0, 1.2, 0), Vector3(0.44, 0.8, 0.26), GreyboxBatch.HIDDEN + "awning")
		var col := Color(0.06, 0.12, 0.3) if p.x < 0 else Color(0.5, 0.08, 0.05)
		_look("biz_mannequin_l" if p.x < 0 else "biz_mannequin_r", p, 0.0, func(k: PartKit) -> void: BusinessParts.mannequin(k, col))
	_look("biz_mirror", Vector3(6.84, 0, -2.5), -PI * 0.5, BusinessParts.shop_mirror)   # D-1425
	_batch.box("cutting", Vector3(2.4, 0.42, -3.6), Vector3(1.9, 0.84, 0.9), GreyboxBatch.HIDDEN + "timber")
	_look("biz_cutting", Vector3(2.4, 0, -3.6), 0.0, BusinessParts.cutting_table)


func _courier() -> void:
	var shelf_i := 0
	for x in [-5.5, -3.3, -1.1]:   # parcel shelves along the back, drawn part by part (D-1411)
		_batch.box("shelves", Vector3(x, 1.2, -4.5), Vector3(1.8, 2.4, 0.5), GreyboxBatch.HIDDEN + "iron")
		var si := shelf_i
		_look("biz_parcel_shelf_%d" % si, Vector3(x, 0, -4.5), 0.0, func(k: PartKit) -> void: BusinessParts.parcel_shelf(k, 11 + si * 5))
		shelf_i += 1
	_batch.box("sorting", Vector3(-1.5, 0.85, 0.2), Vector3(3.0, 0.08, 1.2), GreyboxBatch.HIDDEN + "timber")
	_batch.box("sorting", Vector3(-1.5, 0.42, 0.2), Vector3(2.9, 0.84, 1.1), GreyboxBatch.HIDDEN + "iron")
	_look("biz_sorting_table", Vector3(-1.5, 0, 0.2), 0.0, BusinessParts.sorting_table)
	for z in [-1.5, 0.0, 1.5]:   # delivery bikes parked along the east wall (D-1380: real Tez bikes with a parcel box)
		_batch.box("bikes", Vector3(6.2, 0.55, z), Vector3(0.25, 0.7, 1.6), GreyboxBatch.HIDDEN + "iron")
		_look("biz_bike_box", Vector3(6.2, 0.8, z + 0.55), 0.0, BusinessParts.bike_box)   # D-1426
		if DisplayServer.get_name() != "headless":
			var d := (load("res://game/data/vehicles/tez.tres") as VehicleData).duplicate() as VehicleData
			d.paint = Color(0.5, 0.08, 0.05)
			var bike := VehicleLook.build(d)
			bike.position = Vector3(6.2, 0, z)
			add_child(bike)
			for b in bike._beams:
				b.visible = false


func _workshop() -> void:
	var names := {"press": Vector3(1.2, 1.8, 1.0), "lathe": Vector3(1.8, 1.1, 0.8), "saw": Vector3(1.2, 1.0, 1.0), "drill": Vector3(0.7, 1.9, 0.7)}
	for id in names:
		var at: Vector3 = C.FIX_SPOTS[id]
		var sz: Vector3 = names[id]
		_batch.box("machines", Vector3(at.x, sz.y * 0.5, -4.35), sz, GreyboxBatch.HIDDEN + "iron")
		_look("biz_machine_" + id, Vector3(at.x, 0, -4.35), 0.0, func(k: PartKit) -> void: BusinessParts.machine(k, id))   # D-1383
		_look("biz_safety_mat", Vector3(at.x, 0.0, -3.6), 0.0, func(k: PartKit) -> void: BusinessParts.safety_mat(k, 1.6, 0.8))   # D-1426
	for z in [0.4, 2.4]:
		_batch.box("benches", Vector3(-3.0, 0.85, z), Vector3(3.0, 0.08, 1.0), GreyboxBatch.HIDDEN + "timber")
		_batch.box("benches", Vector3(-3.0, 0.42, z), Vector3(2.9, 0.84, 0.9), GreyboxBatch.HIDDEN + "iron")
		_look("biz_workbench", Vector3(-3.0, 0, z), PI * 0.5, LaneGarage.workbench)
	for i in 4:
		_batch.box("stock", Vector3(-6.2, 0.3 + i * 0.6, -1.2), Vector3(0.9, 0.55, 1.2), GreyboxBatch.HIDDEN + "crate", Vector3.ZERO, i == 0)
		_look("biz_stock_crate", Vector3(-6.2, 0.025 + i * 0.6, -1.2), 0.0, func(k: PartKit) -> void: PrisonParts.crate(k, Vector3(0.9, 0.55, 1.2)))


func _warehouse() -> void:
	for z in [-2.0, 0.6]:   # two tall racks, aisles between (the guard round goes around them)
		for x in [-5.5, -1.8, 1.9]:
			_batch.box("racks", Vector3(x, 1.7, z), Vector3(0.1, 3.4, 0.9), GreyboxBatch.HIDDEN + "iron")
		_look("biz_racking", Vector3(-1.8, 0, z), 0.0, BusinessParts.pallet_racking)   # D-1381
		for k in 6:   # cartons on pallets below, totes or cartons above (D-1411)
			var cx := -5.0 + k * 1.3
			_batch.box("crates", Vector3(cx, 0.5, z), Vector3(1.0, 1.0, 0.8), GreyboxBatch.HIDDEN + "crate")
			_look("biz_cartons", Vector3(cx, 0, z), PI * float(k % 2), func(kk: PartKit) -> void:
				kk.push(Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), Vector3.ZERO))
				CargoParts.build(kk, "cargo_cartons")
				kk.pop())
			if k % 2 == 0:
				_look("biz_totes", Vector3(cx, 1.65, z), 0.0, func(kk: PartKit) -> void: BusinessParts.tote_stack(kk, Vector3(1.0, 0.7, 0.8)))
			else:
				_look("biz_top_parcels", Vector3(cx, 1.65, z), 0.0, func(kk: PartKit) -> void:
					BusinessParts.parcel(kk, Vector3(-0.22, 0, 0), Vector3(0.5, 0.45, 0.6), 0.05, 3)
					BusinessParts.parcel(kk, Vector3(0.27, 0, 0.05), Vector3(0.42, 0.6, 0.5), -0.08, 4)
					BusinessParts.parcel(kk, Vector3(-0.2, 0.45, 0), Vector3(0.4, 0.22, 0.45), 0.2, 5))
	_look("biz_cold_door", Vector3(6.9, 0, -1.2), -PI * 0.5, BusinessParts.cold_door)   # the cold-room door (D-1425)
	_batch.box("pallet", Vector3(4.5, 0.15, 3.6), Vector3(1.2, 0.3, 1.0), GreyboxBatch.HIDDEN + "timber")
	_look("biz_pallet", Vector3(4.5, 0, 3.6), 0.0, BusinessParts.pallet_truck)


## The partners' safehouse (DR-076): two armoury racks (each partner's own), the shared stash, the two-key vault
## door, cots, and a planning table. No decorating, nothing to idle at (AC8).
func _safehouse() -> void:
	for side in [-1.0, 1.0]:   # armoury racks on the side walls, one each
		var x: float = 6.55 * side
		var rz := 2.4 if side > 0.0 else 0.95   # D-1584: the west rack stood across the escape exit
		_batch.box("armoury", Vector3(x, 1.3, rz), Vector3(0.3, 1.8, 2.0), GreyboxBatch.HIDDEN + "timber")
		# D-1384: a plank rack with four of the game's own guns standing in it, muzzles up
		_look("biz_gun_rack", Vector3(x, 0, rz), 0.0 if side < 0.0 else PI, BusinessParts.gun_rack)
		if DisplayServer.get_name() != "headless":
			var ids := ["kestrel_ar", "breaker", "longshot", "mamba"]
			for k in 4:
				var gun := GunLook.build(ids[k])
				gun.basis = Basis(Vector3.BACK, -0.08 * side) * Basis(Vector3.RIGHT, PI * 0.5)   # muzzle up, leaning to the wall
				gun.position = Vector3(x - 0.06 * side, 0.86, rz - 0.68 + k * 0.45)
				add_child(gun)
	for k in 5:   # the stash: crates and duffels at the back
		_batch.box("stash", Vector3(-5.6 + (k % 3) * 1.05, 0.4 + (k / 3) * 0.8, -4.3), Vector3(0.95, 0.75, 0.8), GreyboxBatch.HIDDEN + "crate", Vector3.ZERO, k < 3)
		_look("biz_stash_crate", Vector3(-5.6 + (k % 3) * 1.05, 0.025 + (k / 3) * 0.8, -4.3), PI * float(k % 2), func(kk: PartKit) -> void:
			PrisonParts.crate(kk, Vector3(0.95, 0.75, 0.8)))   # D-1411
	# The two-key vault door in the back wall: steel, two key slots that glow.
	_batch.box("vault", Vector3(C.RAID_EVIDENCE.x, 1.1, -4.8), Vector3(1.6, 2.2, 0.2), GreyboxBatch.HIDDEN + "safe")
	_look("biz_vault_door", Vector3(C.RAID_EVIDENCE.x, 0, -4.86), 0.0, BusinessParts.vault_door)
	for dx in [-0.35, 0.35]:
		var slot := BoxMesh.new()
		slot.size = Vector3(0.12, 0.2, 0.04)
		NightKit.mesh(self, slot, NightKit.glow_mat(Color(1.0, 0.7, 0.3), 2.0), Vector3(C.RAID_EVIDENCE.x + dx, 1.2, -4.68))
	for z in [-1.6, -0.4]:   # two cots
		_batch.box("cots", Vector3(-5.6, 0.35, z), Vector3(1.9, 0.12, 0.8), GreyboxBatch.HIDDEN + "awning")
		_look("biz_cot", Vector3(-5.6, 0, z), 0.0, BusinessParts.army_cot)
	_look("biz_city_map", C.COUNTER + Vector3(0, 1.07, -0.9), 0.0, BusinessParts.city_map)   # a city map on the table (D-1426)
	if kind == "boat":   # portholes along the hull
		for x in [-4.0, 0.0]:
			_look("biz_porthole", Vector3(x, 2.0, -4.85), 0.0, BusinessParts.porthole)   # D-1448


## A cached PartKit look at `at`, turned `yaw` (D-1380).
func _look(key: String, at: Vector3, yaw: float, build: Callable) -> void:
	_look_in(self, key, at, yaw, build)


func _look_in(parent: Node3D, key: String, at: Vector3, yaw: float, build: Callable) -> Node3D:
	var n := Node3D.new()
	n.name = key.to_pascal_case()
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(n, "Look", 40.0, key)
	return n


## The counter (or desk) where the day's work is picked: the player stands at COUNTER, facing the back.
func _counter() -> void:
	var at := C.COUNTER + Vector3(0, 0, -0.9)
	var top := "timber" if kind in ["cafe", "shop", "tea_stall", "loft", "boat", "basement"] else "iron"
	_batch.box("counter", at + Vector3(0, 0.5, 0), Vector3(2.6, 1.0, 0.7), GreyboxBatch.HIDDEN + ("stall" if top == "timber" else "iron"))
	var wood := top == "timber"   # D-1380: framed panels, a till, a ledger and a phone
	_look("biz_counter_wood" if wood else "biz_counter_steel", at, 0.0, func(k: PartKit) -> void: BusinessParts.counter(k, wood))


# ---------------------------------------------------------------- fortifications (visible, AC4)

func _prop(id: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Fortify_" + id
	add_child(n)
	props[id] = n
	return n


func _fortify() -> void:
	var hz := C.D * 0.5
	var g := _door_gap()
	# D-1384: every fortification is a modelled thing now (same places, same reads).
	if fortify.get("shutters", false):
		var n := _prop("shutters")
		var w: float = g[1] - g[0]
		_look_in(n, "biz_shutter_%d" % roundi(w * 10.0), Vector3((g[0] + g[1]) * 0.5, 0, hz), 0.0,
			func(k: PartKit) -> void: BusinessParts.shutter(k, w, C.CEIL - 0.85))
	if fortify.get("cameras", false):
		var n := _prop("cameras")
		for p in [Vector3(-6.6, C.CEIL - 0.3, -4.6), Vector3(6.6, C.CEIL - 0.3, 4.6), Vector3(1.8, C.CEIL + 0.1, hz + 0.45)]:
			var cam := Node3D.new()
			n.add_child(cam)
			cam.look_at_from_position(p, Vector3(0, 0.8, 0) if p.z < 4.9 else Vector3(0, 0.5, 10.0))
			var body := _look_in(cam, "heist_cctv", Vector3.ZERO, PI, HeistModeParts.cctv)   # its lens is +z
			body.scale = Vector3.ONE * 0.8
			var led := SphereMesh.new()
			led.radius = 0.012
			led.height = 0.024
			NightKit.mesh(cam, led, NightKit.glow_mat(Color(1.0, 0.1, 0.1), 4.0), Vector3(0.05, 0.05, -0.12))
	if fortify.get("hidden_room", false):
		var n := _prop("hidden_room")
		_look_in(n, "biz_false_shelf", Vector3(6.6, 0, -3.6), 0.0, BusinessParts.false_shelf)
		var slit := BoxMesh.new()
		slit.size = Vector3(0.02, 2.2, 0.02)
		NightKit.mesh(n, slit, NightKit.glow_mat(Color(1.0, 0.8, 0.5), 1.2), Vector3(6.78, 1.15, -2.79))
	if fortify.get("escape_exit", false):
		var n := _prop("escape_exit")
		_look_in(n, "biz_exit_door", C.BACK_DOOR + Vector3(-0.05, 0, 0), 0.0, BusinessParts.exit_door)
		_look_in(n, "biz_exit_sign", C.BACK_DOOR + Vector3(0.2, 2.45, 0), 0.0, BusinessParts.exit_sign)   # D-1448
	if fortify.get("trap", false):   # a tripwire inside the door, with a warning sign (never a hidden harm)
		var n := _prop("trap")
		var wire := BoxMesh.new()
		wire.size = Vector3((g[1] - g[0]) + 0.4, 0.015, 0.015)
		NightKit.mesh(n, wire, NightKit.glow_mat(Color(1.0, 0.85, 0.2), 1.5), Vector3((g[0] + g[1]) * 0.5, 0.25, hz - 1.0))
		_look_in(n, "biz_warning", Vector3(g[1] + 0.5, 1.6, hz + 0.2), 0.0, BusinessParts.warning_plate)   # D-1448
	if fortify.get("safe", false):
		var n := _prop("safe")
		_look_in(n, "biz_safe", C.COUNTER + Vector3(2.4, 0, -1.6), 0.0, BusinessParts.floor_safe)


# ---------------------------------------------------------------- sign and light

## A clean painted ceiling under the slab (the concrete shader reads as damp up there).
func _ceiling() -> void:
	var c := BoxMesh.new()
	c.size = Vector3(C.W, 0.02, C.D)
	var warm := kind in ["cafe", "tea_stall", "shop", "loft", "boat"]
	NightKit.mesh(self, c, NightKit.paint(Color(0.78, 0.74, 0.66) if warm else Color(0.42, 0.44, 0.46), 0.9), Vector3(0, C.CEIL - 0.01, 0))


func _sign() -> void:
	var hz := C.D * 0.5
	var g := _door_gap()
	_look("biz_signboard", Vector3((g[0] + g[1]) * 0.5, C.CEIL + 0.5, hz + 0.15), 0.0, func(k: PartKit) -> void: BusinessParts.signboard(k, 5.2))   # D-1448
	var l := Label3D.new()
	l.name = "Sign"
	l.text = title.replace(" (practice)", "").to_upper()
	l.font_size = 64
	l.pixel_size = 0.0055
	l.modulate = Color(1.0, 0.82, 0.5) if kind in ["cafe", "tea_stall", "shop"] else Color(0.6, 0.9, 1.0)
	l.outline_size = 0
	l.position = Vector3((g[0] + g[1]) * 0.5, C.CEIL + 0.5, hz + 0.33)
	add_child(l)


func _lighting() -> void:
	var env := NightKit.environment("heavy rain")
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	NightKit.moonlight(self, 0.73, Color("8ea4c8"))   # stronger than before C-10 because the moon stands lower: the ground gets the same
	# The moon is behind the shop, so its front is lit by what the wet road and the wall across throw back from the lamps
	# (a wall takes no more than 8 lamps on a phone, and this one had them already).
	var bounce := DirectionalLight3D.new()
	bounce.name = "Bounce"
	bounce.light_color = Color("ffd2a4")
	bounce.light_energy = 0.4
	bounce.light_specular = 0.0
	bounce.rotation_degrees = Vector3(-35, 15, 0)
	bounce.directional_shadow_max_distance = 0.1   # Graphics turns shadows on for every sun and moon; light off a road has none
	add_child(bounce)
	weather = Weather.new()
	weather.environment = env
	weather.auto_lightning = false
	add_child(weather)
	# Inside: warm pendants over a cafe, cooler tubes in a garage or warehouse.
	var warm := kind in ["cafe", "tea_stall", "shop", "loft", "boat"]
	var spots := [Vector3(-4.0, 0, -2.0), Vector3(0.5, 0, -2.0), Vector3(4.5, 0, -2.0), Vector3(-4.0, 0, 2.5), Vector3(0.5, 0, 2.5), Vector3(4.5, 0, 2.5)]
	for i in spots.size():
		var p: Vector3 = spots[i]
		var l := OmniLight3D.new()
		l.light_color = Color("ffe2bd") if warm else Color("e2f0ff")
		l.light_energy = 1.9 if warm else 1.9
		l.omni_range = 6.0
		l.shadow_enabled = i < 2
		l.position = p + Vector3(0, C.CEIL - 0.5, 0)
		add_child(l)
	# The fittings themselves, all six as one mesh (D-1468): enamel pendants or tube battens.
	# They cast no shadow: each light sits just under its own shade, which would black out the ceiling in a hard square.
	var fit := _look_in(self, "biz_ceiling_lights_warm" if warm else "biz_ceiling_lights_cool", Vector3.ZERO, 0.0,
		func(k: PartKit) -> void: BusinessParts.ceiling_lights(k, spots, C.CEIL, warm))
	for g: GeometryInstance3D in fit.find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The street: sodium lamps on the far pavement, the delivery corner's porch light, the sign's glow.
	for x in [-11.0, -1.0, 9.0]:   # a warm white like the lamps in Harbour, so brick stays brick and not red
		NightKit.street_lamp(self, Vector3(x, 0, 15.4), Color("ffc58a"), 9.0, -1.0)
	for x in [-10.5, 10.5]:   # D-1584: a bulb over each neighbour's shutter
		var bulb := OmniLight3D.new()
		bulb.light_color = Color("ffcf94")
		bulb.light_energy = 1.4
		bulb.omni_range = 6.0
		bulb.position = Vector3(x, 3.1, C.D * 0.5 + 1.2)
		add_child(bulb)
	var porch := OmniLight3D.new()
	porch.light_color = Color("ffe0b0")
	porch.light_energy = 1.6
	porch.omni_range = 4.5
	porch.position = C.DROP + Vector3(0, 2.8, 0.8)
	add_child(porch)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.82, 0.5) if kind in ["cafe", "tea_stall", "shop"] else Color(0.6, 0.9, 1.0)
	glow.light_energy = 1.2
	glow.omni_range = 5.0
	glow.position = Vector3(0, C.CEIL + 0.5, C.D * 0.5 + 1.2)
	add_child(glow)
