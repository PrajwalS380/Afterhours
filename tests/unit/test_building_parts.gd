extends "res://tests/test_case.gd"
## Window frames, doors, shutters, sunshades, stairs and rainwater pipes on the Harbour's buildings (D-1218).


func test_every_unit_builds() -> void:
	for id in BuildingParts.UNITS:
		var u := BuildingParts.unit(id)
		assert_true(u.has("solid"), "%s has solid parts" % id)
		var n := 0
		for s in u:
			n += (u[s][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		assert_true(n > 30 and n < 20000, "%s vertex count is sane (%d)" % [id, n])
	assert_true(BuildingParts.unit("win_case").has("glass"), "casement leaves are glazed")
	assert_true(BuildingParts.unit("win_slide").has("glass"), "sliding sashes are glazed")


func test_one_mesh_per_sector_in_the_right_place() -> void:
	var root := Node3D.new()
	add_child(root)
	var openings := [
		{"sector": "market", "pos": Vector3(10, 4, 0), "yaw": PI * 0.5, "door": false, "floor": 1, "style": "wall"},
		{"sector": "market", "pos": Vector3(10, 0, 0), "yaw": PI * 0.5, "door": true, "floor": 0, "style": "wall"},
		{"sector": "metro", "pos": Vector3(-50, 0, 0), "yaw": 0.0, "door": true, "floor": 0, "style": "station"}]
	var ramps := [{"sector": "market", "pos": Vector3(5, 0, 3), "side": 1.0}]
	var bld := [{"sector": "market", "c": Vector3(0, 0, 0), "w": 12.0, "d": 8.0, "height": 6.0, "roof_access": false}]
	var added := BuildingParts.add(root, openings, ramps, bld)
	var names := []
	for n: Node in added:
		names.append(n.name)
		assert_eq((n as GeometryInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow cost")
	assert_true("BuildingParts_market" in names, "pipes and bands merged per sector")
	for id in ["door_shutter", "stair_l"]:
		assert_true("BuildingParts_market_" + id in names, "%s drawn instanced" % id)
	assert_true("BuildingParts_metro_door_shutter" in names, "each sector draws its own")
	var win := root.find_child("BuildingParts_market_win_*", false, false) as MultiMeshInstance3D
	assert_true(win != null and win.multimesh.instance_count == 1, "one window copy")
	var b := BuildingParts.Batch.new()          # (headless runs don't keep MultiMesh buffers: read the batch)
	b.put("market", "win_case", Transform3D(Basis(Vector3.UP, openings[0].yaw), openings[0].pos))
	var at: Transform3D = b._inst["market"]["win_case"][0]
	assert_true(at.origin.is_equal_approx(Vector3(10, 4, 0)), "the window sits in its opening")
	assert_true((at.basis * Vector3.BACK).is_equal_approx(Vector3.RIGHT), "and faces out of the wall")
	var merged := root.get_node("BuildingParts_market") as MeshInstance3D
	var box := merged.mesh.get_aabb()
	assert_true(box.position.y > -0.3 and box.end.y < 6.5, "pipes and bands stay on the building")
	assert_true(merged.mesh.get_surface_count() <= 2, "one draw call for them (two with the shelf and clock glass)")
	assert_eq(BuildingParts.door_style(openings[2]), "door_shutter", "shops and stations get rolling shutters")
	assert_eq(BuildingParts.door_style({"sector": "apartments", "style": "wall"}), "door_wood", "homes get wooden doors")
	root.queue_free()


func test_the_map_records_every_opening_and_ramp() -> void:
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	assert_true(map.openings.size() > 100, "doors and windows are recorded (%d)" % map.openings.size())
	assert_true(map.ramps.size() > 5, "ramps are recorded (%d)" % map.ramps.size())
	var doors := 0
	for o: Dictionary in map.openings:
		if o.door:
			doors += 1
			assert_eq(o.floor, 0, "doors only on the ground floor")
	assert_true(doors > 10, "doors are recorded")
	map.queue_free()


func test_rooms_get_fans_tubes_and_wall_parts() -> void:
	for id in RoomParts.IDS:
		var m := BuildingParts.unit_mesh(id)
		assert_true(m != null and m.get_surface_count() > 0, "%s builds" % id)
	var lit := BuildingParts.unit_mesh("tube_on")
	var names := []
	for i in lit.get_surface_count():
		names.append(lit.surface_get_name(i))
	assert_true("tube_lamp" in names, "a lit tube glows")
	var placed := []
	var bd := {"sector": "apartments", "c": Vector3(0, 0, 0), "w": 16.0, "d": 12.0, "height": 9.0, "roof_access": false}
	RoomParts.place(func(sector: String, id: String, xf: Transform3D) -> void: placed.append([id, xf]), bd)
	var fans := placed.filter(func(p: Array) -> bool: return p[0] == "fan")
	assert_eq(fans.size(), 3, "a fan in every room")
	for p: Array in placed:
		var o: Vector3 = (p[1] as Transform3D).origin
		assert_true(absf(o.x) <= 8.0 and absf(o.z) <= 6.0, "%s inside the building" % p[0])
		if p[0] != "fan":
			var into: Vector3 = (p[1] as Transform3D).basis * Vector3.BACK
			assert_true(into.dot(-o.normalized()) > 0.0 or o.length() < 2.0, "%s faces into the room" % p[0])


func test_wall_wear_is_merged_and_breaks_at_doors() -> void:
	var b := BuildingParts.Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var bd := {"sector": "market", "c": Vector3(0, 0, 0), "w": 12.0, "d": 8.0, "height": 3.0, "roof_access": false}
	WallWear.add(b, bd, {Vector3i(0, 0, 4): true}, rng)
	assert_true(b._parts.has("market"), "wear goes into the sector's merged mesh (no extra draw calls)")
	var verts: PackedVector3Array = b._parts["market"]["solid"][0].duplicate()
	assert_true(verts.size() >= 30, "the plinth is drawn")
	assert_true(b._parts.has(WallWear.PAPER) and b._parts[WallWear.PAPER]["print"][0].size() > 12, "posters and moss are drawn (C-07: one printed mesh for all main buildings)")
	verts.append_array(b._parts[WallWear.PAPER]["print"][0])
	for v in verts:
		assert_true(v.y >= -0.01 and v.y < 2.6, "wear stays at street level")
		if absf(v.z - (4.0 + BuildingParts.FACE)) < 0.02 and v.y < 0.2:
			assert_true(absf(v.x) >= 1.19, "the plinth band and the moss stop at the door")


func test_fans_turn_and_tubes_can_flicker() -> void:
	var fan := BuildingParts.unit_mesh("fan")
	var spins := false
	for i in fan.get_surface_count():
		var m := fan.surface_get_material(i) as ShaderMaterial
		var v = m.get_shader_parameter("spin") if m else null
		if v != null and float(v) > 0.0:
			spins = true
	assert_true(spins, "the fan's material turns it")
	var still = PartKit.shared("solid").get_shader_parameter("spin")
	assert_true(still == null or float(still) == 0.0, "nothing else turns")
	var tube := BuildingParts.unit_mesh("tube_on")
	var flicker := false
	for i in tube.get_surface_count():
		var m := tube.surface_get_material(i) as ShaderMaterial
		if m and m.shader.resource_path.ends_with("tube_lamp.gdshader"):
			flicker = true
	assert_true(flicker, "lit tubes use the flicker shader")


func test_solid_walls_get_blind_windows_clear_of_openings() -> void:
	var u := BuildingParts.unit("win_blind")
	assert_true(u.size() >= 2, "a frame and a separate pane surface")
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	assert_true(map.blinds.size() > 50, "solid wall stretches get windows (%d)" % map.blinds.size())
	for b: Dictionary in map.blinds:
		for o: Dictionary in map.openings:
			if o.sector != b.sector or o.floor != b.floor or absf(o.yaw - b.yaw) > 0.01:
				continue
			var d: Vector3 = b.pos - o.pos
			if absf(d.y) > 2.0:
				continue
			assert_true(Vector2(d.x, d.z).length() > 1.2 or absf(d.y) > 2.0,
				"blind window clear of a real opening (%.2f m)" % Vector2(d.x, d.z).length())
	map.queue_free()


func test_market_stalls_stand_over_their_counters() -> void:
	for id in ["stall_veg", "stall_fruit"]:
		var m := BuildingParts.unit_mesh(id)
		var box := m.get_aabb()
		assert_true(box.position.x < -1.5 and box.end.x > 1.5 and box.position.z < -0.6 and box.end.z > 0.6,
			"%s covers the 3 x 1.2 m counter the map collides with" % id)
		assert_true(box.position.y > -0.05 and box.end.y < 3.0, "%s stands on the ground, roof under 3 m" % id)
		assert_true(absf(box.position.x) < 2.0 and absf(box.end.z) < 1.6, "%s stays near its counter" % id)
		var names := []
		for s in m.get_surface_count():
			names.append(m.surface_get_name(s))
		assert_true("solid" in names and "bulb" in names, "%s: one solid surface and the bulb" % id)
	# The counter box becomes collision only: it collides but draws nothing.
	var root := Node3D.new()
	add_child(root)
	var batch := GreyboxBatch.new(root, Greybox.new(root))
	batch.box("market", Vector3(0, 0.55, 0), Vector3(3, 1.1, 1.2), GreyboxBatch.INVISIBLE)
	batch.finish()
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	var shapes := root.find_children("*", "CollisionShape3D", true, false)
	assert_eq(meshes.size(), 0, "nothing drawn for a collision-only box")
	assert_eq(shapes.size(), 1, "but it still collides")
	root.queue_free()


func test_cargo_fills_the_box_it_stands_in_for() -> void:
	for id in CargoParts.IDS:
		var box := BuildingParts.unit_mesh(id).get_aabb()
		assert_true(box.position.y > -0.01 and box.end.y > 0.95 and box.end.y < 1.04, "%s fills the box's height" % id)
		for v in [box.position.x, box.position.z]:
			assert_true(v < -0.48 and v > -0.56, "%s fills the box's footprint (%.3f)" % [id, v])
		for v in [box.end.x, box.end.z]:
			assert_true(v > 0.48 and v < 0.56, "%s stays inside the box (%.3f)" % [id, v])


func test_parked_cars_are_the_real_cars_baked_into_one_mesh() -> void:
	for id in ["car_pikoo_red", "car_dabba_cream"]:
		var m := BuildingParts.unit_mesh(id)
		assert_true(m != null and m.get_surface_count() == 2, "%s: one solid surface and the glass" % id)
		var box := m.get_aabb()
		assert_true(box.size.z > 3.4 and box.size.z < 4.6, "%s is car length along z (%.2f)" % [id, box.size.z])
		assert_true(absf(box.position.y) < 0.06, "%s stands on its wheels (%.3f)" % [id, box.position.y])
		assert_true(box.size.x < 2.1, "%s fits the 1.9 m box it stands in (%.2f)" % [id, box.size.x])
	assert_true(ParkedCars.pick("fish_market", 0).begins_with("car_dabba"), "delivery vans at the fish market")
	assert_true(BuildingParts.unit_mesh("car_pikoo_red") != BuildingParts.unit_mesh("car_pikoo_white"), "each paint its own mesh")


func test_fish_counters_fill_their_box() -> void:
	var box := BuildingParts.unit_mesh("fish_counter").get_aabb()
	assert_true(box.position.x < -2.95 and box.end.x > 2.95 and box.position.z < -0.95 and box.end.z > 0.95,
		"the counter covers the 6 x 2 m box the map collides with")
	assert_true(box.position.y > -0.05 and box.end.y < 2.975, "on the ground; the tube lights' chains stop at the hall roof (D-1299)")
	assert_true(box.end.z < 1.2 and box.position.x > -3.2 and box.end.x < 3.3, "nothing sticks into the aisle")


func test_the_metro_train_is_built_part_by_part() -> void:
	var t := MetroTrain.build()
	add_child(t)
	var mi := t.get_node("Train") as MeshInstance3D
	var box := mi.mesh.get_aabb()
	assert_true(box.size.x > 55.0 and box.size.x < 60.0, "three cars, about 57 m (%.1f)" % box.size.x)
	assert_true(box.size.z < 3.3 and box.end.y < 5.4 and box.position.y > -0.05, "within the old 3.2 m gauge, on the rails")
	var names := []
	for s in mi.mesh.get_surface_count():
		names.append((mi.mesh as ArrayMesh).surface_get_name(s))
	for want in ["solid", "glass", "cabin_light", "head", "tail"]:
		assert_true(want in names, "has %s" % want)
	assert_eq(t.find_children("*", "OmniLight3D", true, false).size(), 3, "one saloon light a car")
	t.queue_free()
	var track := MetroTrain.track(60.0)
	assert_true(track.get_child_count() >= 1, "the track builds")
	track.free()


func test_the_metro_hall_has_a_void_over_the_tracks() -> void:
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	await get_tree().physics_frame
	var hall := HarbourMap.sector_center("metro") + Vector3(0, 0, -45)
	var space := map.get_world_3d().direct_space_state
	var over_track := PhysicsRayQueryParameters3D.create(hall + Vector3(5, 5.5, -13), hall + Vector3(5, 0.5, -13))
	var hit := space.intersect_ray(over_track)
	assert_true(hit.is_empty() or (hit.position as Vector3).y < 2.0, "nothing at first-floor level over the track")
	var mezzanine := PhysicsRayQueryParameters3D.create(hall + Vector3(5, 5.5, -2), hall + Vector3(5, 0.5, -2))
	hit = space.intersect_ray(mezzanine)
	assert_true(not hit.is_empty() and absf((hit.position as Vector3).y - 3.0) < 0.1, "the first floor is still there")
	for p: Dictionary in map.loot_points:
		var q: Vector3 = p.pos
		if absf(q.y - 3.0) < 0.1 and absf(q.x - hall.x) < 32.0 and q.z < hall.z - 17.0 + 7.6:
			assert_true(false, "no first-floor loot over the void (%s)" % q)
	map.queue_free()


func test_the_trawler_fits_its_berth_and_rides_the_swell() -> void:
	var t := Trawler.build()
	add_child(t)
	var hull := t.get_node("Hull") as MeshInstance3D
	var box := hull.mesh.get_aabb()
	assert_true(box.size.z > 8.5 and box.size.z < 9.8, "about 9 m long (%.2f)" % box.size.z)
	assert_true(box.size.x < 4.2, "within the old 4 m box, tyres and all (%.2f)" % box.size.x)
	assert_true(box.position.y < -0.6 and box.end.y > 4.0, "below the waterline and a mast above it")
	var y0 := t.position.y
	t._process(1.3)
	assert_true(absf(t.position.y - y0) > 0.001, "it bobs")
	t.queue_free()


func test_containers_get_frames_and_doors() -> void:
	for c in ["red", "blue", "green"]:
		var box := BuildingParts.unit_mesh("container_frame_" + c).get_aabb()
		assert_true(box.size.x > 6.0 and box.size.x < 6.25, "%s frame wraps the 6 m box (%.2f)" % [c, box.size.x])
		assert_true(box.size.z > 2.4 and box.size.z < 2.5 and absf(box.size.y - 2.6) < 0.02, "%s: 2.4 wide, 2.6 tall" % c)


func test_the_crane_is_dressed_around_its_collision() -> void:
	var cr := GantryCrane.build()
	add_child(cr)
	var mi := cr.get_node("Crane") as MeshInstance3D
	var box := mi.mesh.get_aabb()
	assert_true(box.position.y > -0.05 and box.end.y < 22.0, "from the yard to the machinery house on the deck (%.2f)" % box.end.y)
	assert_true(box.size.x > 29.0 and box.size.x < 31.0, "the 30 m deck (%.1f)" % box.size.x)
	assert_true(box.size.z > 39.0, "the rails run out along the yard")
	var names := []
	for s in mi.mesh.get_surface_count():
		names.append((mi.mesh as ArrayMesh).surface_get_name(s))
	assert_true("red_lamp" in names and "glass" in names, "aviation lamps and the cab's glass")
	cr.queue_free()


func test_heist_objects_stand_over_their_boxes() -> void:
	var sizes := {"payphone": Vector3(0.8, 2.0, 0.6), "vault_terminal": Vector3(0.6, 1.2, 0.4), "vault_door": Vector3(4.0, 3.0, 1.0)}
	for id: String in sizes:
		var box := BuildingParts.unit_mesh(id).get_aabb()
		var want: Vector3 = sizes[id]
		assert_true(box.size.x > want.x * 0.85 and box.size.x < want.x * 1.25, "%s width (%.2f)" % [id, box.size.x])
		assert_true(box.end.y > want.y * 0.85 and box.end.y < want.y * 1.15 and box.position.y > -0.02, "%s height (%.2f)" % [id, box.end.y])
	var door := BuildingParts.unit_mesh("vault_door")
	var names := []
	for s in door.get_surface_count():
		names.append(door.surface_get_name(s))
	assert_true("screen" in names, "the vault keypad is lit")


func test_fixtures_stand_over_their_boxes() -> void:
	# The fountain, the nightclub's bar and the metro kiosks are drawn part by part over the boxes the map collides
	# with (D-1244); each must cover its box and not stray far outside it.
	var sizes := {"fountain": Vector3(8.0, 1.2, 8.0), "bar_counter": Vector3(12.0, 1.2, 1.5), "metro_kiosk": Vector3(4.0, 2.0, 1.2)}
	for id: String in sizes:
		var box := BuildingParts.unit_mesh(id).get_aabb()
		var want: Vector3 = sizes[id]
		assert_true(box.size.x > want.x * 0.95 and box.size.x < want.x * 1.1, "%s width (%.2f)" % [id, box.size.x])
		assert_true(box.end.y > want.y * 0.95 and box.end.y < 3.4 and box.position.y > -0.02, "%s height (%.2f)" % [id, box.end.y])
	var names := []
	var fountain := BuildingParts.unit_mesh("fountain")
	for s in fountain.get_surface_count():
		names.append(fountain.surface_get_name(s))
	assert_true("water" in names and "stream" in names, "the fountain has water and falling streams")
	# With the realistic map you wade into the fountain: the basin floor is below the water, the wall still stops you.
	var was := Greybox.force_realism
	Greybox.force_realism = true
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	Greybox.force_realism = was
	await get_tree().physics_frame
	var ids := map.models.map(func(m: Dictionary) -> String: return m.id)
	for id: String in sizes:
		assert_true(id in ids, "%s is placed" % id)
	var c := HarbourMap.sector_center("market")
	var space := map.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3(2, 5, 2), c + Vector3(2, -1, 2)))
	assert_true(not hit.is_empty() and (hit.position as Vector3).y < 0.5, "the basin floor is under the water")
	hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3(6, 0.8, 0), c + Vector3(2, 0.8, 0)))
	assert_true(not hit.is_empty(), "the basin wall still blocks")
	map.queue_free()


func test_sector_lamps_are_lamp_posts_lit_in_their_colour() -> void:
	# Each sector light stands on a cast-iron post whose lantern glass glows in the light's own colour (D-1245).
	var id := FixtureParts.lamp_id(Color("3de0ff"))
	assert_true(FixtureParts.is_fixture(id), "lamp posts are fixtures")
	var mesh := BuildingParts.unit_mesh(id)
	var box := mesh.get_aabb()
	assert_true(box.end.y > 6.3 and box.end.y < 6.9 and box.size.x < 0.8, "a 6 m post with its lantern (%s)" % box)
	var lens: Material = null
	for s in mesh.get_surface_count():
		if mesh.surface_get_name(s) == "lens":
			lens = mesh.surface_get_material(s)
	assert_true(lens is StandardMaterial3D and (lens as StandardMaterial3D).emission.b > 0.8, "the lantern glows cyan")


func test_the_sea_wall_and_pier_railings_are_built_in_bays() -> void:
	# The sea wall in 5 m bays and the pier's railings in 2 m bays, over the same collision (D-1246).
	var quay := BuildingParts.unit_mesh("quay_wall").get_aabb()
	assert_true(absf(quay.size.x - 5.0) < 0.05 and quay.end.y > 1.15 and quay.end.y < 1.25, "a 5 m bay of quay (%s)" % quay)
	assert_true(quay.position.y < -1.3, "the quay face runs down into the sea")
	var rail := BuildingParts.unit_mesh("pier_rail").get_aabb()
	assert_true(absf(rail.size.x - 2.05) < 0.1 and absf(rail.end.y - 1.0) < 0.05, "a 2 m bay of railing (%s)" % rail)
	assert_true(BuildingParts.unit_mesh("pier_rail_pile").get_aabb().position.y < -3.0, "piles stand in the sea")
	var was := Greybox.force_realism
	Greybox.force_realism = true
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	Greybox.force_realism = was
	var bays := map.models.filter(func(m: Dictionary) -> bool: return (m.id as String).begins_with("quay_wall"))
	var rails := map.models.filter(func(m: Dictionary) -> bool: return (m.id as String).begins_with("pier_rail"))
	assert_eq(bays.size(), 106 + 11, "the whole sea wall is built")
	assert_eq(rails.size(), 34, "both sides and the end of the pier")
	map.queue_free()


func test_the_boundary_wall_is_built_in_bays_facing_the_map() -> void:
	# The 6 m boundary wall in 5 m precast bays with wire on top, face flush with the collision (D-1247).
	var bay := BuildingParts.unit_mesh("perimeter_wall").get_aabb()
	assert_true(bay.size.x > 4.95 and bay.size.x < 5.3 and bay.end.y > 6.0 and bay.end.y < 6.6, "a 5 m bay with wire on top (%s)" % bay)
	var was := Greybox.force_realism
	Greybox.force_realism = true
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	Greybox.force_realism = was
	var bays := map.models.filter(func(m: Dictionary) -> bool: return (m.id as String).begins_with("perimeter_wall"))
	assert_eq(bays.size(), 120 + 2 * 114, "north wall and both side walls up to the shore")
	for m: Dictionary in bays:
		var face: Vector3 = (m.xf as Transform3D) * Vector3(0, 0, 0.5)
		assert_true(absf(face.x) <= 300.01 and face.z >= -300.01, "the face is on the map's edge (%s)" % face)
	map.queue_free()


func test_windows_get_ac_units_and_grilles_but_never_a_grille_you_can_see_through() -> void:
	# Outdoor AC units under some windows and steel grilles over some blind ones (D-1252).
	var counts := {"win_ac": 0, "win_grille": 0, "win_box": 0, "win_box_b": 0, "": 0}
	for i in 200:
		var p := Vector3(i * 3.7, 1.0 + (i % 4) * 3.0, -i * 2.3)
		counts[BuildingParts.window_extra(p, false)] += 1
		assert_true(BuildingParts.window_extra(p, true) in ["win_ac", ""], "no grille or box over a real window")
		if p.y < 2.0:
			assert_true(not BuildingParts.window_extra(p, false).begins_with("win_box"), "no box at head height on the ground floor")
	assert_true(counts.win_ac > 30 and counts.win_ac < 90, "about three in ten get an AC (%d)" % counts.win_ac)
	assert_true(counts.win_grille > 15 and counts.win_grille < 80, "about two in ten blind ones a grille (%d)" % counts.win_grille)
	assert_true(counts.win_box + counts.win_box_b > 10 and counts.win_box + counts.win_box_b < 70, "and a box grille (%d)" % (counts.win_box + counts.win_box_b))
	for id in ["win_box", "win_box_b"]:
		var box := BuildingParts.unit_mesh(id).get_aabb()
		assert_true(box.end.z > BuildingParts.FACE + 0.4 and box.end.z < BuildingParts.FACE + 0.55, "%s stands out under the sunshade (%s)" % [id, box])
		assert_true(box.end.y < BuildingParts.WIN_H + 0.12, "%s stays under the sunshade" % id)
	var ac := BuildingParts.unit_mesh("win_ac").get_aabb()
	assert_true(ac.end.y < 0.0 and ac.end.z > BuildingParts.FACE + 0.2, "the AC hangs under the sill, off the wall (%s)" % ac)
	var grille := BuildingParts.unit_mesh("win_grille").get_aabb()
	assert_true(grille.size.x > BuildingParts.WIN_W and grille.size.y > BuildingParts.WIN_H, "the grille covers the window")


func test_the_training_range_is_dressed_on_screens() -> void:
	# The range's crates, low walls, tunnel, platform and boundary are drawn part by part on screens (D-1255);
	# headless it stays plain boxes and the collision is the same either way.
	var was := Greybox.force_realism
	Greybox.force_realism = true
	var range_scene: Node = load("res://game/scenes/training/training_range.tscn").instantiate()
	add_child(range_scene)
	Greybox.force_realism = was
	await get_tree().physics_frame
	var looks := range_scene.find_children("*Look*", "MeshInstance3D", true, false)
	assert_true(looks.size() >= 7 + 2 + 6, "crates, tunnel walls and the platform's facings (%d)" % looks.size())
	assert_true(range_scene.get_node_or_null("PerimeterBays") != null, "the boundary in precast bays")
	var dressed := 0
	for body in range_scene.find_children("*", "StaticBody3D", true, false):
		for ch in body.get_children():
			if ch is CollisionShape3D:
				if body.find_children("Look*", "MeshInstance3D", false, false).size() > 0:
					dressed += 1
				break
	assert_true(dressed >= 7 + 2 + 1, "every dressed box still collides (%d)" % dressed)
	# D-1268: the eight marker posts, the ramp, the tunnel's roof and the rack table are fittings part by part too.
	assert_true(dressed >= 7 + 2 + 1 + 8 + 3, "the marker posts, ramp, roof and table are dressed too (%d)" % dressed)
	range_scene.queue_free()


func test_shop_signs_spell_their_names() -> void:
	# Shop signs (D-1256): every letter of every name is in the font, the runs light exactly the font's pixels, the
	# fish market's doors all carry its name, and each board builds into a mesh.
	for spec: Array in FixtureParts.SIGNS:
		var text: String = spec[0]
		var lit := 0
		for ch in text:
			assert_true(ch == " " or FixtureParts.FONT.has(ch), "the font has '%s'" % ch)
			for row: String in FixtureParts.FONT.get(ch, []):
				lit += row.count("#")
		var in_runs := 0
		for run: Array in FixtureParts.letter_runs(text):
			in_runs += int(run[2])
		assert_eq(in_runs, lit, "%s lights every pixel once" % text)
	assert_eq(FixtureParts.sign_for(Vector3(35, 0, 190), "fish_market"), 0, "the fish market's own name")
	for i in FixtureParts.SIGNS.size():
		assert_true(FixtureParts.is_fixture("shop_sign_%d" % i), "sign %d is a fixture" % i)
		var mesh := BuildingParts.unit_mesh("shop_sign_%d" % i)
		assert_true(mesh != null and mesh.get_surface_count() >= 2, "sign %d builds" % i)


func test_sign_letters_are_drawn_not_pixels() -> void:
	# D-1553: every letter on a shop board, the station and the metro has smooth strokes inside its cell, and the
	# lettering keeps every triangle at any distance.
	for text: String in ["SODIUM BAY", "BANDAR METRO 1"] + FixtureParts.SIGNS.map(func(s: Array) -> String: return s[0]):
		for ch in text:
			if ch == " ":
				continue
			var lines := FixtureParts.strokes(ch)
			assert_true(not lines.is_empty(), "'%s' has strokes" % ch)
			for line: PackedVector2Array in lines:
				for p in line:
					assert_true(p.x > -0.3 and p.x < 4.6 and p.y > -0.1 and p.y < 6.1, "'%s' stays in its cell" % ch)
	var k := PartKit.new(false)
	FixtureParts.build(k, "shop_sign_2")
	assert_true("ink" in k.keep_whole, "lettering is never simplified")


func test_no_ac_unit_hangs_over_a_shop_board() -> void:
	# D-1553: the unit under a first-floor window hangs at the board's height.
	var boards: Array[Transform3D] = [Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(10, 0, 5))]
	assert_true(BuildingParts._over_board(Vector3(10, 3.9, 5), boards), "right over the shop")
	assert_false(BuildingParts._over_board(Vector3(10, 6.9, 5), boards), "a floor higher is clear")
	assert_false(BuildingParts._over_board(Vector3(10, 3.9, 10), boards), "further along the wall is clear")
	assert_false(BuildingParts._over_board(Vector3(16, 3.9, 5), boards), "another wall is clear")


func test_merged_shop_windows_keep_their_rooms() -> void:
	# D-1554: a shop row merges its window frames, but each pane stays an instance with the room shader. Merged into
	# the row's mesh it lost that material and every window was a blank white board.
	var b := BuildingParts.Batch.new()
	for i in 3:
		b.put("shops_t", "win_blind", Transform3D(Basis(), Vector3(i * 2.6, 3.9, 0)))
	var root := Node3D.new()
	var panes := 0
	for n: Node in b.finish(root):
		if n is MultiMeshInstance3D:
			var mm := (n as MultiMeshInstance3D).multimesh
			assert_true(mm.mesh.surface_get_material(0) is ShaderMaterial, "a pane has the room behind it")
			panes += mm.instance_count
		elif n is MeshInstance3D:
			var mesh := (n as MeshInstance3D).mesh as ArrayMesh
			for s in mesh.get_surface_count():
				assert_true(mesh.surface_get_name(s) != "pane", "no pane is merged")
	assert_eq(panes, 3, "one pane a window")
	root.free()
