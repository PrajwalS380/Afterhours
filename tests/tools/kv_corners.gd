extends Node3D
## Places where somebody stood still with the stick full over (the robot's list, AD-1): from a hand's breadth around each, sixteen ways.
##   godot --headless --fixed-fps 30 --path . res://tests/tools/kv_corners.tscn [-- --at "3.3,2.5,-0.8;…"]
## Says for each place how many of the ways lead nowhere within a second. A plain wall stops about one way in six.

const PLACES := "3.3,2.5,-0.8;8.9,2.6,-0.5;7.1,2.6,-1.3;18.0,2.9,-0.9;17,2.9,-0.9;21,2.9,2.1;27.7,3.1,-0.9;33.2,3.2,-1.3;59.0,3.9,-1.1;52.1,3.7,-9.0;3.4,2.2,1.5;22.4,2.9,1.3;38.4,3.3,1.3;40.8,3.4,1.3;54.2,3.8,1.1"


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var lane := KvLane.new()
	lane.quarter = true
	lane.bare = true
	lane.lamps = false
	add_child(lane)
	var ways := KvWays.of(lane.plan)
	var all := []
	for p: String in str(a.get("at", PLACES)).split(";"):
		var f := p.split_floats(",")
		for j in 5:
			for w in 16:
				var b: PlayerBody = KvWalker.PlayerScene.instantiate()
				b.pace = KvPace.new()
				b.ways = ways
				add_child(b)
				b.collision_mask &= ~b.collision_layer | 1
				var o: Vector2 = [Vector2.ZERO, Vector2(0.2, 0), Vector2(-0.2, 0), Vector2(0, 0.2), Vector2(0, -0.2)][j]
				b.global_position = Vector3(f[0] + o.x, lane.plan.level(f[0] + o.x, f[2] + o.y) + 0.05, f[2] + o.y)
				all.append({"b": b, "p": p, "yaw": w * TAU / 16.0, "from": Vector3.ZERO})
	for i in 50:
		await get_tree().physics_frame
		for q: Dictionary in all:
			var c := InputCommand.new()
			c.tick = i
			c.yaw = q.yaw
			if i == 20:
				q.from = q.b.global_position
			if i >= 20:
				c.move = Vector2(0, 1)
			q.b.apply_command(c, 1.0 / 30.0)
	var by := {}
	var none := 0
	for q: Dictionary in all:
		var d: Vector3 = q.b.global_position - q.from
		if Vector2(d.x, d.z).length() < 0.25:
			by[q.p] = int(by.get(q.p, 0)) + 1
			if a.has("list"):
				var n := []
				for k in q.b.get_slide_collision_count():
					var k_: KinematicCollision3D = q.b.get_slide_collision(k)
					n.append("%s %s" % [k_.get_normal().snapped(Vector3.ONE * 0.01), k_.get_position().snapped(Vector3.ONE * 0.01)])
				print(q.p, " yaw %3d at %s moved %.2f floor %s: %s" % [rad_to_deg(q.yaw), q.b.global_position.snapped(Vector3.ONE * 0.01), d.length(), q.b.is_on_floor(), n])
			none += 1
	for p: String in by:
		print("CORNER %-16s %2d of 80 ways lead nowhere" % [p, by[p]])
	print("CORNERS ", none, " of ", all.size())
	get_tree().quit()
