extends "res://tests/test_case.gd"
## Weapon attachments (CBT-008): fitting, stat changes, pickup, dropping with the weapon, network bits.

const PlayerScene := preload("res://game/actors/player.tscn")
const RIFLE := "res://game/data/weapons/kestrel_ar.tres"
const PISTOL := "res://game/data/weapons/vesper9.tres"


func test_fits_and_changes_numbers() -> void:
	var w := WeaponState.new(load(RIFLE))
	var base_mag := w.data.mag_size
	var base_kick := w.data.recoil_vertical_deg
	assert_eq(w.attach("mag_ext"), "")
	assert_eq(w.data.mag_size, roundi(base_mag * 1.5))
	assert_eq(w.base.mag_size, base_mag, "the weapon as found is untouched")
	w.attach("muzzle_comp")
	w.attach("grip_vertical")
	assert_near(w.data.recoil_vertical_deg, base_kick * 0.8 * 0.85, 0.001, "recoil reductions stack")
	w.attach("optic_4x")
	assert_eq(w.data.ads_fov, 20.0)
	assert_false(w.can_attach("optic_2x"), "optic slot taken")
	assert_eq(w.attach("optic_2x", true), "optic_4x", "replacing returns the old one")
	var p := WeaponState.new(load(PISTOL))
	assert_false(p.can_attach("optic_4x"), "no 4× on a pistol")
	assert_true(p.can_attach("optic_reddot"))


func test_pickup_snaps_on_and_drops_with_the_weapon() -> void:
	var world := Node3D.new()
	add_child(world)
	var b: PlayerBody = PlayerScene.instantiate()
	world.add_child(b)
	b.give_weapon(load(RIFLE))
	await get_tree().physics_frame
	var l := LootItem.spawn(world, "optic_2x", b.global_position)
	await get_tree().physics_frame
	b.apply_command(InputCommand.new(), 1.0 / 30.0)
	assert_eq(b.weapons[0].attachments, {"optic": "optic_2x"})
	assert_false(is_instance_valid(l) and l.is_inside_tree() and not l.is_queued_for_deletion(), "taken")
	b.give_weapon(load("res://game/data/weapons/mamba.tres"))
	var dropped := b.give_weapon(load("res://game/data/weapons/longshot.tres"))
	assert_eq(dropped.id, "kestrel_ar")
	assert_eq(b.dropped_attachments, ["optic_2x"], "its scope comes off with it")
	world.free()


func test_network_bits_roundtrip() -> void:
	var mask := NetProtocol.attachment_mask({"optic": "optic_4x", "mag": "mag_ext"})
	var back := NetProtocol.attachments_from_mask(mask)
	back.sort()
	assert_eq(back, ["mag_ext", "optic_4x"])
	assert_eq(NetProtocol.attachments_from_mask(0), [])
