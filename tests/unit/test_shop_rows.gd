extends "res://tests/test_case.gd"
## D-1196 / D-1280: shop-house rows along the Harbour's roads. They are real (solid on the server too), so they must
## stay off the roads and out of everything already built, leave alleys into the sectors, come out the same for a
## seed, and add only a little loot.

var _map: HarbourMap


func _built() -> HarbourMap:
	if _map == null:
		_map = HarbourMap.new()
		add_child(_map)
		_map.build(2026)
	return _map


func _footprint(b: Dictionary) -> Rect2:
	var c: Vector3 = b.c
	return Rect2(c.x - b.w * 0.5, c.z - b.d * 0.5, b.w, b.d)


func test_rows_line_the_roads() -> void:
	var m := _built()
	assert_true(m.shop_rows.rows.size() >= 60, "rows along every road (got %d)" % m.shop_rows.rows.size())
	assert_true(m.shop_rows.units >= 250, "a few hundred houses (got %d)" % m.shop_rows.units)
	var share := float(m.shop_rows.open_units) / m.shop_rows.units
	assert_true(share > 0.2 and share < 0.5, "about a third of the shops are open (got %.2f)" % share)


func test_rows_stay_off_roads_and_out_of_other_buildings() -> void:
	var m := _built()
	var shops := m.buildings.filter(func(b: Dictionary) -> bool: return b.get("shop", false))
	var others := m.buildings.filter(func(b: Dictionary) -> bool: return not b.get("shop", false))
	assert_eq(shops.size(), m.shop_rows.units)
	for s: Dictionary in shops:
		var r := _footprint(s).grow(-0.05)
		for road: float in [-100.0, 100.0]:
			assert_false(r.intersects(Rect2(road - 9.0, -300, 18.0, 600)), "off the north–south road and its pavement")
			assert_false(r.intersects(Rect2(-300, road - 9.0, 600, 18.0)), "off the east–west road and its pavement")
		for o: Dictionary in others:
			assert_false(r.intersects(_footprint(o)), "clear of the %s building at %s" % [o.sector, o.c])
		assert_true(absf(s.c.x) < 300.0 and s.c.z < HarbourMap.WATER_Z - 10.0, "inside the map, off the quay")


func test_rows_leave_alleys() -> void:
	var m := _built()
	var by_run := {}
	for r: Dictionary in m.shop_rows.rows:
		var key := "%s/%d" % [r.run, int(r.side)]
		if not by_run.has(key):
			by_run[key] = []
		by_run[key].append(r)
	for key in by_run:
		var rows: Array = by_run[key]
		for i in range(1, rows.size()):
			var gap: float = rows[i].a0 - rows[i - 1].a1
			assert_true(gap >= 6.0, "an alley at least 6 m wide between rows (%s: %.1f m)" % [key, gap])
		for r: Dictionary in rows:
			assert_true(r.units >= 2 and r.units <= 5, "2–5 houses a row")


func test_lanes_fill_the_yards_and_leave_ways_through() -> void:
	# L-518: every city sector has houses inside it, clear of the buildings' doors, never closing a sector off.
	var m := _built()
	var by_sector := {}
	for r: Dictionary in m.shop_rows.rows:
		if not r.lane:
			continue
		var c := (r.rect as Rect2).get_center()
		var s := HarbourMap.sector_at(Vector3(c.x, 0, c.y))
		by_sector[s] = int(by_sector.get(s, 0)) + int(r.units)
		for b: Dictionary in m.buildings:
			if not b.get("shop", false):
				assert_false(r.rect.grow(2.9).intersects(_footprint(b)), "a way past the %s building" % b.sector)
		for p: Vector3 in HarbourMap.INSERTIONS + m.extraction_points.values():
			assert_false(r.rect.grow(3.0).has_point(Vector2(p.x, p.z)), "clear of where people land and leave")
	for s in ["market", "nightclub", "rooftops", "apartments", "metro", "fish_market"]:
		assert_true(int(by_sector.get(s, 0)) >= 8, "%s has %d houses inside" % [s, int(by_sector.get(s, 0))])
	print("LANE HOUSES ", by_sector)


func test_loot_only_in_open_shops_and_not_much() -> void:
	var m := _built()
	var shut: Array[Rect2] = []
	for s: Dictionary in m.buildings:
		if s.get("shop", false) and int(s.rooms) == 0:
			shut.append(_footprint(s))
	var in_rows := 0
	for lp: Dictionary in m.loot_points:
		var p: Vector3 = lp.pos
		for r in shut:
			assert_false(r.grow(-0.2).has_point(Vector2(p.x, p.z)), "no loot inside a shuttered house")
		for s: Dictionary in m.buildings:
			if s.get("shop", false) and _footprint(s).has_point(Vector2(p.x, p.z)):
				in_rows += 1
	assert_true(in_rows <= m.shop_rows.open_units, "at most one thing per open shop")
	assert_true(in_rows < 90, "a little loot, not a flood (got %d)" % in_rows)


func test_bikes_park_clear_of_doors_and_lamps() -> void:
	# D-1282: motorbikes on the pavement, nose to the road; never across a shop door or against a lamp post.
	var m := _built()
	assert_true(m.shop_rows.bikes >= 60, "plenty of parked bikes (got %d)" % m.shop_rows.bikes)
	var lamps: Array = HarbourMap.street_lamp_spots()
	for b: Dictionary in m.shop_rows.bike_spots:
		var p: Vector3 = b.pos
		var along: Vector3 = b.along
		var across := Vector3(along.z, 0, along.x)
		for l: Array in lamps:
			var f: Vector3 = l[0]
			assert_true(Vector2(f.x - p.x, f.z - p.z).length() >= 1.6, "clear of the lamp at %s" % f)
		for o: Dictionary in m.openings:
			if not o.door or not str(o.get("style", "")).begins_with("shop"):
				continue
			var d: Vector3 = o.pos - p
			d.y = 0.0
			if absf(d.dot(across)) < 2.5:
				assert_true(absf(d.dot(along)) >= 1.4 or o.style == "shop_shut", "not across the open door at %s" % o.pos)
		var c := p.dot(across)   # the bike's coordinate across its road
		var lane := false
		for run: Array in ShopRows.lane_runs():
			lane = lane or absf(absf(c - float(run[1])) - 5.0) < 1.2
		assert_true(lane or minf(absf(c - 100.0), absf(c + 100.0)) > 8.0, "on the pavement, not the road (%s)" % p)


func test_open_shops_have_racks_and_a_counter_clear_of_door_and_loot() -> void:
	var m := _built()
	var placed: Array = []
	var put := func(_sector: String, id: String, xf: Transform3D) -> void: placed.append([id, xf])
	var opens := 0
	for b: Dictionary in m.buildings:
		if not b.get("shop", false):
			continue
		placed.clear()
		RoomParts.place(put, b)
		if int(b.rooms) == 0:
			assert_eq(placed.size(), 0, "a shut shop has nothing drawn inside")
			continue
		opens += 1
		var racks := placed.filter(func(p: Array) -> bool: return (p[0] as String).begins_with("rack_"))
		var counters := placed.filter(func(p: Array) -> bool: return p[0] == "counter")
		assert_eq(racks.size(), 4, "two bays down each side wall")
		assert_eq(counters.size(), 1, "one counter")
		var r := _footprint(b).grow(0.01)
		for p: Array in racks + counters:
			var at: Vector3 = (p[1] as Transform3D).origin
			assert_true(r.has_point(Vector2(at.x, at.z)), "fittings stand inside the shop")
		# The counter is clear of the shop's front door and the loot in the shop.
		var c: Vector3 = (counters[0][1] as Transform3D).origin
		var c_mid := c + (counters[0][1] as Transform3D).basis.z * RoomParts.COUNTER_DEEP * 0.5
		for o: Dictionary in m.openings:
			if o.get("style", "") == "shop" and o.door and (o.pos as Vector3).distance_to(c) < 6.0:
				var d := Vector2(o.pos.x - c_mid.x, o.pos.z - c_mid.z).length()
				assert_true(d > 1.6, "the counter leaves the door clear (%.2f m)" % d)
		for l: Dictionary in m.loot_points:
			if r.has_point(Vector2(l.pos.x, l.pos.z)):
				for p: Array in racks + counters:
					var xf: Transform3D = p[1]
					var deep := RoomParts.COUNTER_DEEP if p[0] == "counter" else RoomParts.RACK_DEEP
					var mid := xf.origin + xf.basis.z * deep * 0.5
					var half_long := (RoomParts.COUNTER_LONG if p[0] == "counter" else RoomParts.RACK_BAY) * 0.5
					var rel: Vector3 = xf.basis.inverse() * (l.pos - mid)
					assert_false(absf(rel.x) < half_long + 0.3 and absf(rel.z) < deep * 0.5 + 0.3,
						"loot is not inside a rack or the counter")
	assert_eq(opens, m.shop_rows.open_units)


func test_same_seed_same_rows() -> void:
	var a := _built()
	var b := HarbourMap.new()
	add_child(b)
	b.build(2026)
	assert_eq(b.shop_rows.units, a.shop_rows.units)
	assert_eq(str(b.shop_rows.rows[7]), str(a.shop_rows.rows[7]))
	b.free()
	_map.free()
	_map = null
