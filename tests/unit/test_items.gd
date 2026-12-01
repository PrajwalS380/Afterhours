extends "res://tests/test_case.gd"
## Loot, inventory, meds, armor and the new weapons (CBT-006/013/014, LC-004).

const PlayerScene := preload("res://game/actors/player.tscn")
const KESTREL := preload("res://game/data/weapons/kestrel_ar.tres")
const VESPER := preload("res://game/data/weapons/vesper9.tres")
const MAMBA := preload("res://game/data/weapons/mamba.tres")
const LONGSHOT := preload("res://game/data/weapons/longshot.tres")
const BREAKER := preload("res://game/data/weapons/breaker.tres")
const DT := 1.0 / 30.0

var _world: Node3D


func _reset() -> void:
	if _world:
		_world.free()
		await get_tree().physics_frame
	_world = Node3D.new()
	add_child(_world)
	var sb := StaticBody3D.new()
	sb.position = Vector3(0, -0.5, 0)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(200, 1, 200)
	cs.shape = b
	sb.add_child(cs)
	_world.add_child(sb)


func _body(team := 0, pos := Vector3.ZERO) -> PlayerBody:
	var p: PlayerBody = PlayerScene.instantiate()
	p.team = team
	_world.add_child(p)
	p.global_position = pos
	return p


func _tick(p: PlayerBody, n: int, buttons := 0, action := 0) -> void:
	for i in n:
		await get_tree().physics_frame
		var c := InputCommand.new()
		c.buttons = buttons
		c.action = action if i == 0 else 0
		p.apply_command(c, DT)


# ---- inventory (pure)

func test_ammo_limits_and_taking() -> void:
	var inv := Inventory.new()
	assert_eq(inv.add_ammo("rifle", 500), ItemTable.AMMO_LIMIT.rifle, "capped at the carry limit")
	assert_eq(inv.take_ammo("rifle", 30), 30)
	assert_eq(inv.ammo_count("rifle"), ItemTable.AMMO_LIMIT.rifle - 30)
	assert_eq(inv.take_ammo("shell", 5), 0, "nothing to take")


func test_med_carry_limits() -> void:
	var inv := Inventory.new()
	assert_eq(inv.add_med("medkit", 5), 2, "medkits: carry 2")
	assert_eq(inv.add_med("bandage", 4), 4)
	assert_true(inv.consume_med("bandage"))
	assert_eq(inv.med_count("bandage"), 3)


func test_reload_uses_reserve_and_stops_when_empty() -> void:
	var inv := Inventory.new()
	inv.add_ammo("rifle", 10)
	var w := WeaponState.new(KESTREL)
	w.inventory = inv
	w.ammo = 0
	w.start_reload()
	for i in 80:
		w.tick(false, DT)
	assert_eq(w.ammo, 10, "only 10 rounds were left")
	assert_eq(inv.ammo_count("rifle"), 0)
	w.ammo = 0
	w.start_reload()
	assert_false(w.is_reloading(), "can't reload with an empty reserve")


# ---- bodies

func test_weapon_slots_two_primaries_one_sidearm() -> void:
	await _reset()
	var p := _body()
	assert_eq(p.give_weapon(KESTREL), null)
	assert_eq(p.give_weapon(VESPER), null)
	assert_eq(p.give_weapon(MAMBA), null)
	assert_eq(p.weapons.size(), 3)
	assert_eq(p.weapons[2].data.slot, "sidearm", "sidearm stays last")
	p.current_slot = 0
	var dropped := p.give_weapon(LONGSHOT)
	assert_eq(dropped, KESTREL, "full primaries: the one in hand is swapped out")
	assert_eq(p.current_weapon().data, LONGSHOT)


func test_auto_pickup_rules() -> void:
	await _reset()
	var p := _body()
	p.give_weapon(KESTREL)
	await _tick(p, 2)
	LootItem.spawn(_world, "ammo_rifle", Vector3(0.5, 0, 0))
	LootItem.spawn(_world, "ammo_shell", Vector3(-0.5, 0, 0))   # no shotgun → leave it
	LootItem.spawn(_world, "bandage", Vector3(0, 0, 0.5))
	LootItem.spawn(_world, "vest_2", Vector3(0, 0, -0.5))
	LootItem.spawn(_world, "cash_bundle", Vector3(0.3, 0, 0.3))
	LootItem.spawn(_world, "mamba", Vector3(0.6, 0, 0.6))       # weapons need PICK UP
	await _tick(p, 2)
	assert_eq(p.inventory.ammo_count("rifle"), 30)
	assert_eq(p.inventory.ammo_count("shell"), 0)
	assert_eq(p.inventory.med_count("bandage"), 2)
	assert_eq(p.inventory.vest_level, 2)
	assert_eq(p.inventory.cash, 1000)
	assert_eq(p.weapons.size(), 1, "weapon not taken without PICK UP")
	assert_true(p.weapon_loot_in_reach() != null)
	await _tick(p, 1, InputCommand.Flag.INTERACT)
	assert_eq(p.weapons.size(), 2, "PICK UP takes the weapon")


func test_better_armor_replaces_and_drops_old() -> void:
	await _reset()
	var p := _body()
	p.inventory.vest_level = 1
	LootItem.spawn(_world, "vest_3", Vector3(0.3, 0, 0))
	await _tick(p, 2)
	assert_eq(p.inventory.vest_level, 3)
	var dropped := get_tree().get_nodes_in_group("loot").filter(func(n): return n.item_id == "vest_1")
	assert_eq(dropped.size(), 1, "old vest left on the ground")


func test_bandage_heals_with_cap_and_takes_time() -> void:
	await _reset()
	var p := _body()
	p.inventory.add_med("bandage", 3)
	p.vitals.health = 50.0
	await _tick(p, 1, 0, InputCommand.Action.USE_BANDAGE)
	assert_eq(p.using_med, "bandage")
	await _tick(p, int(3.0 * 30) + 2)
	assert_near(p.vitals.health, 65.0, 0.01)
	p.vitals.health = 70.0
	await _tick(p, 1, 0, InputCommand.Action.USE_BANDAGE)
	await _tick(p, int(3.0 * 30) + 2)
	assert_near(p.vitals.health, 75.0, 0.01, "bandages only heal up to 75")
	assert_false(p.can_use_med("bandage"), "at the cap a bandage would do nothing")


func test_shooting_interrupts_a_med() -> void:
	await _reset()
	var p := _body()
	p.give_weapon(KESTREL)
	p.inventory.add_med("medkit", 1)
	p.vitals.health = 30.0
	await _tick(p, 1, 0, InputCommand.Action.USE_MEDKIT)
	await _tick(p, 20)
	await _tick(p, 1, InputCommand.Flag.FIRE)
	assert_eq(p.using_med, "")
	assert_near(p.vitals.health, 30.0, 0.01)
	assert_eq(p.inventory.med_count("medkit"), 1, "interrupted med isn't used up")


func test_adrenaline_heals_over_time() -> void:
	await _reset()
	var p := _body()
	p.inventory.add_med("adrenaline", 1)
	p.vitals.health = 40.0
	await _tick(p, 1, 0, InputCommand.Action.USE_ADRENALINE)
	await _tick(p, int(4.0 * 30) + 2)
	assert_true(p.vitals.health < 45.0, "heals gradually, not at once")
	await _tick(p, 15 * 30)
	assert_near(p.vitals.health, 80.0, 0.5)


func test_helmet_reduces_headshot_damage() -> void:
	await _reset()
	var shooter := _body(1, Vector3(0, 0, 10))
	var target := _body(0, Vector3(0, 0, 0))
	target.inventory.helmet_level = 3
	shooter.give_weapon(KESTREL)
	await _tick(shooter, 3)
	var d := (target.global_position + Vector3(0, 1.66, 0) - shooter.eye_position()).normalized()
	for i in 10:
		await get_tree().physics_frame
		var c := InputCommand.new()
		c.tick = 50 + i
		c.yaw = atan2(-d.x, -d.z)
		c.pitch = asin(d.y)
		c.buttons = InputCommand.Flag.ADS | (InputCommand.Flag.FIRE if i == 9 else 0)
		shooter.apply_command(c, DT)
	assert_near(target.vitals.health, 100.0 - 66.0 * 0.45, 0.5, "L3 helmet absorbs 55% of a headshot")


func test_longshot_one_shot_headshot_without_helmet() -> void:
	assert_true(DamageRules.damage_for(LONGSHOT, "head", 50.0) >= 100.0)
	assert_true(DamageRules.damage_for(LONGSHOT, "head", 50.0, 0, 1) < 100.0, "any helmet saves you")


func test_breaker_fires_nine_pellets_and_is_deadly_close() -> void:
	await _reset()
	var shooter := _body(1, Vector3(0, 0, 4))
	var target := _body(0, Vector3(0, 0, 0))
	shooter.give_weapon(BREAKER)
	var pellets := []
	shooter.shot_fired.connect(func(r: Dictionary) -> void: pellets.append(r))
	await _tick(shooter, 3)
	var d := (target.global_position + Vector3(0, 1.2, 0) - shooter.eye_position()).normalized()
	for i in 2:
		await get_tree().physics_frame
		var c := InputCommand.new()
		c.yaw = atan2(-d.x, -d.z)
		c.pitch = asin(d.y)
		c.buttons = InputCommand.Flag.FIRE if i == 1 else 0
		shooter.apply_command(c, DT)
	assert_eq(pellets.size(), 9)
	assert_true(target.vitals.health <= 30.0 or not target.is_alive(), "a close shotgun blast nearly downs (hp %.0f)" % target.vitals.health)


func test_mamba_fires_fast() -> void:
	var w := WeaponState.new(MAMBA)
	var shots := 0
	for i in 30:
		shots += w.tick(true, DT)
	assert_between(shots, 14, 16, "900 rpm ≈ 15 shots per second")
