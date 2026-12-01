extends "res://tests/test_case.gd"
## Weapon rules (CBT-003/004/006/007): fire rate, ammo, reload, recoil, damage, spread, bullet drop.

const KESTREL := preload("res://game/data/weapons/kestrel_ar.tres")
const VESPER := preload("res://game/data/weapons/vesper9.tres")
const DT := 1.0 / 30.0


func _hold(w: WeaponState, held: bool, ticks: int) -> int:
	var shots := 0
	for i in ticks:
		var n := w.tick(held, DT)
		for k in n:
			w.add_shot_recoil()
		shots += n
	return shots


func test_auto_fire_rate() -> void:
	var w := WeaponState.new(KESTREL)
	var shots := _hold(w, true, 30)   # one second held
	assert_between(shots, 9, 11, "600 rpm ≈ 10 shots in 1 s")
	assert_eq(w.ammo, KESTREL.mag_size - shots)


func test_semi_needs_a_tap_per_shot() -> void:
	var w := WeaponState.new(VESPER)
	assert_eq(_hold(w, true, 30), 1, "holding the trigger fires once")
	_hold(w, false, 1)
	assert_eq(_hold(w, true, 1), 1, "a new tap fires again")


func test_empty_mag_auto_reloads_and_refills() -> void:
	var w := WeaponState.new(VESPER)
	w.ammo = 0
	assert_eq(w.tick(true, DT), 0)
	assert_true(w.is_reloading(), "pulling the trigger on empty starts a reload")
	_hold(w, false, int(ceil(VESPER.reload_time / DT)) + 1)
	assert_false(w.is_reloading())
	assert_eq(w.ammo, VESPER.mag_size)


func test_cannot_fire_while_reloading() -> void:
	var w := WeaponState.new(KESTREL)
	w.ammo = 5
	w.start_reload()
	assert_eq(_hold(w, true, 10), 0)


func test_recoil_climbs_then_recovers() -> void:
	var w := WeaponState.new(KESTREL)
	_hold(w, true, 15)
	var peak := w.recoil.x
	assert_true(peak > KESTREL.recoil_vertical_deg * 3.0, "view kicks up while spraying (%.2f°)" % peak)
	_hold(w, false, 30)
	assert_true(w.recoil.x < peak * 0.3, "kick settles after letting go")


func test_recoil_pattern_is_the_same_every_burst() -> void:
	var a := WeaponState.new(KESTREL)
	var b := WeaponState.new(KESTREL)
	_hold(a, true, 12)
	_hold(b, true, 12)
	assert_true(a.recoil.distance_to(b.recoil) < 0.0001, "learnable pattern")


func test_damage_zones_and_falloff() -> void:
	assert_near(DamageRules.damage_for(KESTREL, "torso", 10.0), 30.0, 0.001)
	assert_near(DamageRules.damage_for(KESTREL, "head", 10.0), 66.0, 0.001)
	assert_near(DamageRules.damage_for(KESTREL, "limb", 10.0), 22.5, 0.001)
	assert_near(DamageRules.damage_for(VESPER, "torso", 100.0), 26.0 * 0.55, 0.001, "beyond falloff end")
	assert_near(DamageRules.damage_for(KESTREL, "torso", 10.0, 2), 18.0, 0.001, "level-2 vest absorbs 40%")
	assert_near(DamageRules.damage_for(KESTREL, "limb", 10.0, 3, 3), 22.5, 0.001, "armor doesn't cover limbs")
	assert_near(DamageRules.damage_for(KESTREL, "head", 10.0, 3, 0), 66.0, 0.001, "a vest doesn't protect the head")
	assert_near(DamageRules.damage_for(KESTREL, "head", 10.0, 0, 1), 66.0 * 0.7, 0.001, "helmet L1 absorbs 30%")


func test_kestrel_kills_unarmored_torso_in_four_hits() -> void:
	var hits := ceili(100.0 / DamageRules.damage_for(KESTREL, "torso", 10.0))
	assert_eq(hits, 4, "lethal: ~0.3 s time-to-kill at 600 rpm")


func test_spread_is_seeded_and_inside_cone() -> void:
	var fwd := Vector3.FORWARD
	var a := ShotResolver.spread_direction(fwd, 2.0, 1234)
	assert_true(a.is_equal_approx(ShotResolver.spread_direction(fwd, 2.0, 1234)), "same seed, same bullet")
	for s in 50:
		var d := ShotResolver.spread_direction(fwd, 2.0, s)
		assert_true(rad_to_deg(d.angle_to(fwd)) <= 2.0001, "inside the 2° cone")
	assert_true(ShotResolver.spread_direction(fwd, 0.0, 9).is_equal_approx(fwd))
