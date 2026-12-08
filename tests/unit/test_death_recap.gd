extends "res://tests/test_case.gd"
## CBT-015 AC3: the death recap (who, weapon, distance; or the blackout / a bleed-out).

const PlayerScene := preload("res://game/actors/player.tscn")
const KESTREL := preload("res://game/data/weapons/kestrel_ar.tres")

var _world: Node3D


func _body(team: int, pos: Vector3, id: int) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.team = team
	b.shooter_id = id
	b.display_name = "P%d" % id
	_world.add_child(b)
	b.global_position = pos
	b.give_weapon(KESTREL)
	return b


func _setup() -> void:
	_world = Node3D.new()
	add_child(_world)
	await get_tree().physics_frame


func test_killed_by_a_player_with_weapon_and_distance() -> void:
	await _setup()
	var me := _body(0, Vector3.ZERO, 1)
	var foe := _body(1, Vector3(0, 0, 24), 2)
	var got := []
	me.died.connect(func(by: Node) -> void: got.append(DeathRecap.of(me, by)))
	me.take_hit(500.0, "head", foe, KESTREL.display_name)
	assert_eq(got.size(), 1, "solo → dead at once")
	var r: Dictionary = got[0]
	assert_eq(r, {"cause": "player", "killer": "P2", "weapon": KESTREL.display_name, "distance": 24})
	assert_eq(DeathRecap.text(r), "Eliminated by P2\n%s · 24 m" % KESTREL.display_name)
	_world.free()


func test_blackout_and_bleed_out() -> void:
	await _setup()
	var me := _body(0, Vector3.ZERO, 1)
	me.take_hit(500.0, "torso", null, "blackout")
	var r := DeathRecap.of(me, null)
	assert_eq(r.cause, "environment")
	assert_eq(DeathRecap.text(r), "Taken out by the blackout", "edge case: killed by the environment")
	var other := _body(0, Vector3(3, 0, 0), 3)
	assert_eq(DeathRecap.text(DeathRecap.of(other, null)), "You bled out")
	var foe := _body(1, Vector3(3, 0, 10), 4)
	other.last_hit = {"from": foe, "cause": "Frag grenade", "distance": 10.2}
	var b := DeathRecap.of(other, null)
	assert_eq(b, {"cause": "bleed_out", "killer": "P4", "weapon": "Frag grenade", "distance": 10})
	assert_eq(DeathRecap.text(b), "Bled out — downed by P4\nFrag grenade · 10 m")
	_world.free()


func test_network_recap_is_cleaned() -> void:
	assert_eq(DeathRecap.clean("nope"), {})
	assert_eq(DeathRecap.clean({"cause": "hack"}), {})
	var r := DeathRecap.clean({"cause": "player", "killer": "x".repeat(99), "weapon": 7, "distance": 99999, "extra": 1})
	assert_eq(r.keys().size(), 4, "only the known fields")
	assert_eq(str(r.killer).length(), 32)
	assert_eq(r.distance, 5000)


func test_hud_shows_recap() -> void:
	var hud := CombatHud.new()
	add_child(hud)
	hud.show_recap({"cause": "player", "killer": "nova", "weapon": "", "distance": 7})
	assert_eq(hud.recap_text(), "Eliminated by nova\n7 m")
	hud.show_recap({})
	assert_eq(hud.recap_text(), "Eliminated by nova\n7 m", "an empty recap changes nothing")
	hud.free()
