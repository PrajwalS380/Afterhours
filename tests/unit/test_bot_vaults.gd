extends "res://tests/test_case.gd"
## LC-005 AC4: bots attempt vaults: each bot of a duo takes one terminal and holds Interact; a bot with a human
## partner only joins once the human stands at a terminal; never too early or too late in the match.


func _match() -> LastCallMatch:
	var m := LastCallMatch.new()
	m.with_environment = false
	m.human_seats = {0: "You"}
	add_child(m)
	m.setup(11)
	return m


func test_bot_duo_splits_the_terminals_and_holds() -> void:
	var m := _match()
	var a: PlayerBody = m.bodies[2]   # team 1: two bots
	var b: PlayerBody = m.bodies[3]
	var v: Dictionary = m.map.vaults[0]
	a.global_position = v.front + Vector3(0, 0, -5)
	b.global_position = v.front + Vector3(0, 0, -5)
	m.rules.time = 10.0
	assert_eq(m.vault_objective(a), {}, "not in the first minute")
	m.rules.time = 120.0
	var oa := m.vault_objective(a)
	var ob := m.vault_objective(b)
	assert_true(oa.get("hold", false) and ob.get("hold", false))
	assert_eq(oa.vault, v.id)
	assert_true(oa.pos != ob.pos, "one terminal each")
	b.vitals.life = Vitals.Life.DOWNED
	assert_eq(m.vault_objective(a), {}, "not while the partner is down")
	b.vitals.life = Vitals.Life.ALIVE
	m.rules.vault_open[v.id] = true
	assert_true(m.vault_objective(a).get("vault", "") != v.id, "an open vault is done")
	m.rules.time = 500.0
	assert_eq(m.vault_objective(a), {}, "late in the match: extraction matters more")
	m.free()


func test_partner_bot_only_follows_a_human_lead() -> void:
	var m := _match()
	var human: PlayerBody = m.bodies[0]
	var bot: PlayerBody = m.bodies[1]
	m.rules.time = 120.0
	human.global_position = Vector3(0, 0, 0)
	assert_eq(m.vault_objective(bot), {}, "the human isn't at a vault: the bot doesn't start one")
	var v: Dictionary = m.map.vaults[1]
	human.global_position = v.terminals[0]
	var o := m.vault_objective(bot)
	assert_eq(o.get("pos"), v.terminals[1], "takes the other terminal")
	m.free()


func test_brain_holds_interact_at_the_terminal() -> void:
	var m := _match()
	var a: PlayerBody = m.bodies[2]
	var brain: BotBrain = m.brain_of[a]
	var v: Dictionary = m.map.vaults[0]
	m.rules.time = 120.0
	a.global_position = v.terminals[0]
	m.bodies[3].global_position = v.terminals[1] + Vector3(0, 0, -3)
	brain.objective_provider = func(_b: PlayerBody) -> Dictionary: return {"pos": v.terminals[0], "hold": true}
	var cmd := brain.think(1.0 / 30.0)
	assert_true(cmd.is_held(InputCommand.Flag.INTERACT), "holds Interact once there")
	assert_eq(cmd.move, Vector2.ZERO, "and stands still")
	m.free()
