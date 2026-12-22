extends "res://tests/test_case.gd"
## CBT-014: swipe-to-drop and the in-match inventory screen.

const PlayerScene := preload("res://game/actors/player.tscn")
const KESTREL := preload("res://game/data/weapons/kestrel_ar.tres")
const DT := 1.0 / 30.0

var _world: Node3D


func _setup() -> void:
	_world = Node3D.new()
	add_child(_world)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 1, 20)
	cs.shape = box
	sb.add_child(cs)
	sb.position = Vector3(0, -0.5, 0)
	_world.add_child(sb)
	await get_tree().physics_frame


func _body(team: int, pos: Vector3) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.team = team
	_world.add_child(b)
	b.global_position = pos
	b.give_weapon(KESTREL)
	return b


func _loot() -> Array:
	return get_tree().get_nodes_in_group("loot").filter(func(n: Node) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion())


func _tick(b: PlayerBody, action := 0) -> void:
	await get_tree().physics_frame
	var c := InputCommand.new()
	c.yaw = b.rotation.y
	c.action = action
	b.apply_command(c, DT)


func test_drop_action_survives_the_network() -> void:
	for id in InputCommand.DROP_ITEMS:
		var c := InputCommand.new()
		c.action = InputCommand.drop_action(id)
		assert_eq(InputCommand.drop_item_of(InputCommand.from_bytes(c.to_bytes()).action), id)
	assert_eq(InputCommand.drop_action("kestrel_ar"), InputCommand.Action.NONE, "only stackable items")
	assert_eq(InputCommand.drop_item_of(InputCommand.Action.THROW_FRAG), "")


func test_drop_puts_the_stack_in_front_and_a_teammate_can_take_it() -> void:
	await _setup()
	var me := _body(0, Vector3.ZERO)
	me.inventory.add_med("bandage", 3)
	me.inventory.add_ammo("rifle", 90)
	await _tick(me, InputCommand.drop_action("bandage"))
	assert_eq(me.inventory.med_count("bandage"), 0, "AC3: dropped")
	var l: Array = _loot()
	assert_eq(l.size(), 1)
	assert_eq((l[0] as LootItem).item_id, "bandage")
	assert_eq((l[0] as LootItem).count(), 3, "the whole stack")
	assert_near((l[0] as LootItem).global_position.distance_to(me.global_position), PlayerBody.DROP_DISTANCE, 0.1)
	await _tick(me)
	assert_eq(me.inventory.med_count("bandage"), 0, "the dropper doesn't grab it straight back")
	# L-242: the wait is counted in physics ticks (4 s of game time), never the wall clock, so sims replay the same.
	var left := (l[0] as LootItem).no_pickup_until_tick - Engine.get_physics_frames()
	assert_true(left > 0 and left <= int(ceil(PlayerBody.DROP_NO_PICKUP_MS / 1000.0 * Engine.physics_ticks_per_second)),
		"blocked for the next %d ticks" % left)
	var mate := _body(0, (l[0] as LootItem).global_position)
	await _tick(mate)
	assert_eq(mate.inventory.med_count("bandage"), 3, "a teammate picks it up")
	_world.free()


func test_only_the_authority_drops_and_water_loses_it() -> void:
	await _setup()
	var me := _body(0, Vector3.ZERO)
	me.inventory.add_ammo("rifle", 60)
	me.authority = false
	await _tick(me, InputCommand.drop_action("ammo_rifle"))
	assert_eq(me.inventory.ammo_count("rifle"), 60, "a predicted body never drops (server decides)")
	me.authority = true
	me.global_position = Vector3(0, 0, -9.6)   # at the edge; the drop spot is past the floor
	me.rotation.y = 0.0
	assert_eq(me.drop_item("ammo_rifle"), 60)
	assert_eq(me.inventory.ammo_count("rifle"), 0)
	assert_eq(_loot().size(), 0, "edge case: dropped into the water is lost")
	_world.free()


func test_inventory_screen_lists_everything_and_swipe_drops() -> void:
	await _setup()
	var me := _body(0, Vector3.ZERO)
	me.inventory.add_ammo("rifle", 45)
	me.inventory.add_throwable("frag", 2)
	me.inventory.vest_level = 2
	var rows := InventoryPanel.rows_for(me)
	var texts := rows.map(func(r: Array) -> String: return r[0])
	assert_true(texts[0].begins_with(KESTREL.display_name), "weapons first")
	assert_true(texts.has("Rifle rounds ×45") and texts.has("Frag grenade ×2") and texts.has("Vest level 2"), str(texts))
	var panel := InventoryPanel.new()
	panel.body = me
	add_child(panel)
	var asked := []
	panel.drop_requested.connect(func(id: String) -> void: asked.append(id))
	var frag_row: Control = null
	for c in panel.find_children("*", "PanelContainer", true, false):
		if (c as Control).find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Frag grenade ×2"):
			frag_row = c
	assert_true(frag_row != null, "AC4: the row is there")
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = Vector2(20, 10)
	frag_row.gui_input.emit(down)
	var move := InputEventMouseMotion.new()
	move.position = Vector2(20 + InventoryPanel.SWIPE_PX + 5, 12)
	frag_row.gui_input.emit(move)
	assert_eq(asked, ["frag"], "AC3: swipe drops")
	panel.free()
	_world.free()


func test_no_room_is_said_once_per_item() -> void:
	await _setup()
	var me := _body(0, Vector3.ZERO)
	me.inventory.add_med("bandage", 99)              # up to the carry limit
	var full := me.inventory.med_count("bandage")
	LootItem.spawn(_world, "bandage", Vector3(0.3, 0, 0), 2)
	var told: Array = []
	me.pickup_full.connect(func(id: String) -> void: told.append(id))
	await _tick(me)
	await _tick(me)
	await _tick(me)
	assert_eq(told, ["bandage"], "said once, not every frame")
	assert_eq(me.inventory.med_count("bandage"), full, "nothing taken")
	assert_eq(_loot().size(), 1, "it stays on the ground")
	assert_true(CombatHud.full_text("bandage").begins_with("No room for "), CombatHud.full_text("bandage"))
	assert_true(CombatHud.full_text("bandage").ends_with("open the bag to drop something"))
	_world.free()
