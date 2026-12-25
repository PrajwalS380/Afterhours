extends Node3D
## Measures where one can walk on the ground floor of the lane and writes it for KvRooms.
##   godot --headless --path . res://tests/tools/kv_rooms_bake.tscn

const UP := 0.33                         ## m a foot goes up from one cell to the next


func _ready() -> void:
	var bits := await measure(self)
	var f := FileAccess.open(KvRooms.FILE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"free": Marshalls.raw_to_base64(bits)}) + "\n")
	f.close()
	print("ROOMS written, %d bytes" % bits.size())
	get_tree().quit()


static func measure(at: Node) -> PackedByteArray:
	var lane := KvLane.new()
	lane.lamps = false
	at.add_child(lane)
	await at.get_tree().physics_frame
	await at.get_tree().physics_frame
	var space := at.get_viewport().find_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.3
	body.height = 1.3
	q.shape = body
	q.collision_mask = 1
	var bits := PackedByteArray()
	bits.resize(ceili(KvRooms.SIZE.x * KvRooms.SIZE.y / 8.0))
	# From the street on, cell by cell, up and down as far as a foot goes: floors lie up to 0.9 m over the street.
	var seen := {}
	var todo: Array = []
	for x in range(8, KvRooms.SIZE.x - 8):
		var c := KvRooms.cell(Vector2(KvRooms.FROM.x + x * KvRooms.STEP, 0.0))
		seen[c] = true
		todo.append([c, KvShelters.world(KvRooms.FROM + Vector2(c) * KvRooms.STEP, lane.plan).y])
	while not todo.is_empty():
		var now: Array = todo.pop_front()
		var c: Vector2i = now[0]
		bits[(c.y * KvRooms.SIZE.x + c.x) >> 3] |= 1 << ((c.y * KvRooms.SIZE.x + c.x) & 7)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if seen.has(n) or n.x < 0 or n.y < 0 or n.x >= KvRooms.SIZE.x or n.y >= KvRooms.SIZE.y:
				continue
			var p := KvShelters.world(KvRooms.FROM + Vector2(n) * KvRooms.STEP, lane.plan)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, now[1] + UP, p.z), Vector3(p.x, now[1] - UP, p.z), 1))
			if hit.is_empty() or hit.normal.y < 0.6 or hit.position.y > p.y + 1.15:
				continue
			q.transform = Transform3D(Basis(), hit.position + Vector3(0, 0.42 + 0.65, 0))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			seen[n] = true
			todo.append([n, hit.position.y])
	lane.queue_free()
	return bits
