extends Node
## Dev tool: builds the Harbour map headless and reports size, timings and navigation health.
## godot --headless --path . res://tests/tools/map_check.tscn

func _ready() -> void:
	var t := Time.get_ticks_msec()
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	var built := Time.get_ticks_msec() - t
	var shapes := 0
	var meshes := 0
	for n in map.find_children("*", "CollisionShape3D", true, false):
		shapes += 1
	for n in map.find_children("*", "MeshInstance3D", true, false):
		meshes += 1
	print("MAP built in %d ms: %d collision shapes, %d mesh draws, %d nav polygons, %d loot points" % [
		built, shapes, meshes, map.navigation_mesh.get_polygon_count(), map.loot_points.size()])
	var nav := map.get_navigation_map()
	for i in 200:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(nav) > 0 and NavigationServer3D.map_get_closest_point(nav, HarbourMap.INSERTIONS[0]) != Vector3.ZERO:
			break
	var ok := 0
	var tried := 0
	for a in HarbourMap.INSERTIONS:
		for target in map.extraction_points.values():
			tried += 1
			var from := NavigationServer3D.map_get_closest_point(nav, a)
			var to := NavigationServer3D.map_get_closest_point(nav, target)
			var path := BotBrain.find_path(nav, from, to)
			if path.size() > 1 and path[path.size() - 1].distance_to(to) < 1.5:
				ok += 1
	print("MAP paths insertion→extraction: %d / %d reachable" % [ok, tried])
	get_tree().quit()
