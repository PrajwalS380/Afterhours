extends "res://tests/test_case.gd"
## Spectating after elimination (CBT-016): partner first, then the killer.

const PlayerScene := preload("res://game/actors/player.tscn")


func test_partner_then_killer() -> void:
	var world := Node3D.new()
	add_child(world)
	var me: PlayerBody = PlayerScene.instantiate()
	var mate: PlayerBody = PlayerScene.instantiate()
	var killer: PlayerBody = PlayerScene.instantiate()
	for b in [me, mate, killer]:
		world.add_child(b)
	assert_eq(LastCallRules.spectate_target(me, mate, killer, me), mate, "partner while they're in")
	mate.extracted = true
	assert_eq(LastCallRules.spectate_target(me, mate, killer, mate), killer, "then the killer")
	killer.extracted = true
	assert_eq(LastCallRules.spectate_target(me, mate, killer, killer), killer, "nobody left: keep the view")
	assert_eq(LastCallRules.spectate_target(me, mate, null, me), me)
	world.free()
