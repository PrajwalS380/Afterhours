extends "res://tests/test_case.gd"
## Hand-to-hand combat (DR-019 part 1, D-1114): strike timings and stamina, the block and the guard break, a jab
## cutting a heavy short, the grapple through a block, the dodge, knockouts instead of deaths, only authority bodies
## deciding hits, and bot fighters finishing a duel with the better one winning more often.

const PlayerScene := preload("res://game/actors/player.tscn")
const DT := 1.0 / 30.0


func _fighter(pos: Vector3, team: int, facing: Vector3) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.team = team
	add_child(b)
	b.global_position = pos
	b.rotation.y = atan2(-facing.x, -facing.z)
	b.melee = MeleeState.new(b)
	return b


func _pair() -> Array:
	var a := _fighter(Vector3(0, 0.05, 0), 0, Vector3(0, 0, -1))
	var b := _fighter(Vector3(0, 0.05, -1.3), 1, Vector3(0, 0, 1))
	await get_tree().physics_frame
	return [a, b]


func _cmd(b: PlayerBody, buttons := 0) -> InputCommand:
	var c := InputCommand.new()
	c.yaw = b.rotation.y
	c.buttons = buttons
	return c


## Holds `buttons` on a for one tick, then plays `ticks` ticks of a (empty) and b (b_buttons held).
func _play(a: PlayerBody, b: PlayerBody, buttons: int, ticks: int, b_buttons := 0) -> void:
	a.apply_command(_cmd(a, buttons), DT)
	b.apply_command(_cmd(b, b_buttons), DT)
	for i in ticks:
		a.apply_command(_cmd(a), DT)
		b.apply_command(_cmd(b, b_buttons), DT)


func _free(list: Array) -> void:
	for n in list:
		n.free()


func test_light_strike_lands_after_its_windup_and_costs_stamina() -> void:
	var p: Array = await _pair()
	var a: PlayerBody = p[0]
	var b: PlayerBody = p[1]
	a.apply_command(_cmd(a, InputCommand.Flag.FIRE), DT)
	assert_eq(a.melee.phase, MeleeState.Phase.WINDUP)
	assert_eq(a.melee.stamina, MeleeConfig.STAMINA_MAX - MeleeConfig.STRIKES.light.stamina)
	assert_eq(b.vitals.health, 100.0, "nothing during the wind-up")
	for i in 5:
		a.apply_command(_cmd(a), DT)
	assert_eq(b.vitals.health, 100.0 - MeleeConfig.STRIKES.light.damage)
	assert_eq(a.melee.stats.landed, 1)
	for i in 15:
		a.apply_command(_cmd(a), DT)
	assert_true(a.melee.free_to_act(), "back to ready after recovering")
	_free(p)


func test_block_soaks_and_an_empty_bar_breaks_the_guard() -> void:
	var p: Array = await _pair()
	var a: PlayerBody = p[0]
	var b: PlayerBody = p[1]
	_play(a, b, InputCommand.Flag.FIRE, 20, InputCommand.Flag.ADS)
	assert_true(b.melee.blocking)
	assert_eq(b.vitals.health, 100.0 - MeleeConfig.STRIKES.light.damage * MeleeConfig.BLOCK.damage_factor)
	assert_eq(b.melee.stats.block, 1)
	b.melee.stamina = 5.0
	b.melee._regen_wait = 99.0
	var before := b.vitals.health
	_play(a, b, InputCommand.Flag.RELOAD, 20, InputCommand.Flag.ADS)
	assert_eq(b.vitals.health, before - MeleeConfig.STRIKES.heavy.damage, "guard broken: the full heavy lands")
	_free(p)


func test_a_jab_cuts_a_heavy_short() -> void:
	var p: Array = await _pair()
	var a: PlayerBody = p[0]
	var b: PlayerBody = p[1]
	b.apply_command(_cmd(b, InputCommand.Flag.RELOAD), DT)   # b winds up a heavy (0.4 s)
	a.apply_command(_cmd(a, InputCommand.Flag.FIRE), DT)     # a jabs (0.14 s)
	for i in 6:
		a.apply_command(_cmd(a), DT)
		b.apply_command(_cmd(b), DT)
	assert_eq(b.melee.phase, MeleeState.Phase.STAGGER, "interrupted")
	for i in 15:
		a.apply_command(_cmd(a), DT)
		b.apply_command(_cmd(b), DT)
	assert_eq(a.vitals.health, 100.0, "the heavy never landed")
	_free(p)


func test_grapple_goes_through_a_block_but_not_a_dodge() -> void:
	var p: Array = await _pair()
	var a: PlayerBody = p[0]
	var b: PlayerBody = p[1]
	b.global_position = Vector3(0, 0.05, -1.0)
	_play(a, b, InputCommand.Flag.INTERACT, 8, InputCommand.Flag.ADS)
	assert_eq(b.melee.phase, MeleeState.Phase.DOWN, "thrown to the floor")
	assert_eq(b.vitals.health, 100.0 - MeleeConfig.GRAPPLE.damage)
	for i in 60:
		a.apply_command(_cmd(a), DT)
		b.apply_command(_cmd(b), DT)
	b.global_position = Vector3(0, 0.05, -1.0)
	a.melee.stamina = 100.0
	a.apply_command(_cmd(a, InputCommand.Flag.INTERACT), DT)
	b.apply_command(_cmd(b, InputCommand.Flag.CROUCH), DT)   # dodge back
	for i in 8:
		a.apply_command(_cmd(a), DT)
		b.apply_command(_cmd(b), DT)
	assert_eq(b.vitals.health, 100.0 - MeleeConfig.GRAPPLE.damage, "the dodge slipped the grab")
	assert_true(b.global_position.distance_to(a.global_position) > 1.5, "and moved away")
	_free(p)


func test_tired_fighters_cant_strike_and_the_bar_comes_back() -> void:
	var p: Array = await _pair()
	var a: PlayerBody = p[0]
	a.melee.stamina = 5.0
	a.apply_command(_cmd(a, InputCommand.Flag.FIRE), DT)
	assert_true(a.melee.free_to_act(), "too tired: nothing happens")
	for i in 60:
		a.apply_command(_cmd(a), DT)
	assert_true(a.melee.stamina > 20.0, "breath comes back")
	_free(p)


func test_knockout_never_kills_and_only_authority_decides() -> void:
	var p: Array = await _pair()
	var a: PlayerBody = p[0]
	var b: PlayerBody = p[1]
	b.vitals.health = 5.0
	var ko := []
	b.melee.knocked_out.connect(func(by: PlayerBody) -> void: ko.append(by))
	_play(a, b, InputCommand.Flag.FIRE, 6)
	assert_true(b.melee.is_ko())
	assert_true(b.is_alive(), "knocked out, not dead")
	assert_eq(ko, [a])
	b.melee.reset()
	b.vitals.health = 100.0
	a.authority = false   # a predicted body on a phone shows the move but never hits
	a.melee.stamina = 100.0
	_play(a, b, InputCommand.Flag.FIRE, 6)
	assert_eq(b.vitals.health, 100.0)
	_free(p)


func test_bot_fighters_finish_a_duel_and_skill_shows() -> void:
	var wins := 0
	var ended := 0
	for round_i in 4:
		var a := _fighter(Vector3(0, 0.05, 1.5), 0, Vector3(0, 0, -1))
		var b := _fighter(Vector3(0, 0.05, -1.5), 1, Vector3(0, 0, 1))
		var ba := FightBrain.new()
		var bb := FightBrain.new()
		add_child(ba)
		add_child(bb)
		ba.setup(a, 100 + round_i, 0.9)
		bb.setup(b, 200 + round_i, 0.15)
		ba.opponent = b
		bb.opponent = a
		for i in 30 * 40:
			await get_tree().physics_frame
			if a.melee.is_ko() or b.melee.is_ko():
				break
		if a.melee.is_ko() or b.melee.is_ko():
			ended += 1
			wins += int(b.melee.is_ko())
		_free([ba, bb, a, b])
	assert_true(ended >= 3, "duels end in a knockout (%d of 4)" % ended)
	assert_true(wins >= 3, "the better fighter wins most (%d of %d)" % [wins, ended])
