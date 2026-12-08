class_name ItemTable
extends RefCounted
## Every loot item in one readable table (CBT-013/014, LC-004). Edit numbers here; no code changes needed.
## kind: weapon | ammo | vest | helmet | med | cash

const ITEMS := {
	# Weapons (stats live in game/data/weapons/*.tres)
	"vesper9": {"kind": "weapon", "name": "Vesper 9", "weapon": "res://game/data/weapons/vesper9.tres"},
	"mamba": {"kind": "weapon", "name": "Mamba", "weapon": "res://game/data/weapons/mamba.tres"},
	"kestrel_ar": {"kind": "weapon", "name": "Kestrel AR", "weapon": "res://game/data/weapons/kestrel_ar.tres"},
	"longshot": {"kind": "weapon", "name": "Longshot", "weapon": "res://game/data/weapons/longshot.tres"},
	"breaker": {"kind": "weapon", "name": "Breaker", "weapon": "res://game/data/weapons/breaker.tres"},
	# Ammo boxes
	"ammo_9mm": {"kind": "ammo", "name": "9mm rounds", "ammo": "9mm", "amount": 30},
	"ammo_rifle": {"kind": "ammo", "name": "Rifle rounds", "ammo": "rifle", "amount": 30},
	"ammo_marksman": {"kind": "ammo", "name": "Marksman rounds", "ammo": "marksman", "amount": 10},
	"ammo_shell": {"kind": "ammo", "name": "Shells", "ammo": "shell", "amount": 8},
	# Armor (vest protects the torso, helmet the head)
	"vest_1": {"kind": "vest", "name": "Vest L1", "level": 1},
	"vest_2": {"kind": "vest", "name": "Vest L2", "level": 2},
	"vest_3": {"kind": "vest", "name": "Vest L3", "level": 3},
	"helmet_1": {"kind": "helmet", "name": "Helmet L1", "level": 1},
	"helmet_2": {"kind": "helmet", "name": "Helmet L2", "level": 2},
	"helmet_3": {"kind": "helmet", "name": "Helmet L3", "level": 3},
	# Meds
	"bandage": {"kind": "med", "name": "Bandage", "med": "bandage", "amount": 2},
	"medkit": {"kind": "med", "name": "Medkit", "med": "medkit", "amount": 1},
	"adrenaline": {"kind": "med", "name": "Adrenaline", "med": "adrenaline", "amount": 1},
	# Throwables (CBT-009 v1)
	"frag": {"kind": "throwable", "name": "Frag grenade", "throwable": "frag", "amount": 1},
	"smoke": {"kind": "throwable", "name": "Smoke grenade", "throwable": "smoke", "amount": 1},
	"flash": {"kind": "throwable", "name": "Flashbang", "throwable": "flash", "amount": 1},
	# Attachments (CBT-008): found only in matches; they snap onto a fitting weapon automatically.
	"optic_reddot": {"kind": "attachment", "name": "Red dot", "attachment": "optic_reddot"},
	"optic_2x": {"kind": "attachment", "name": "2× scope", "attachment": "optic_2x"},
	"optic_4x": {"kind": "attachment", "name": "4× scope", "attachment": "optic_4x"},
	"muzzle_comp": {"kind": "attachment", "name": "Compensator", "attachment": "muzzle_comp"},
	"grip_vertical": {"kind": "attachment", "name": "Vertical grip", "attachment": "grip_vertical"},
	"mag_ext": {"kind": "attachment", "name": "Extended mag", "attachment": "mag_ext"},
	# LAST CALL score
	"cash_small": {"kind": "cash", "name": "Cash", "amount": 250},
	"cash_bundle": {"kind": "cash", "name": "Cash bundle", "amount": 1000},
	# LAST CALL: an eliminated player's tag — take it to a payphone to bring them back (LC-009)
	"tag": {"kind": "tag", "name": "Partner tag", "amount": 1},
	"clue": {"kind": "clue", "name": "Clue", "amount": 1},   # SYS-M3: the clue id and kind live on the LootItem
}

## Meds: heal amount, use time (s), carry limit, and the most HP it can heal you up to.
## Adrenaline heals over time instead of at once.
const MEDS := {
	"bandage": {"heal": 15.0, "time": 3.0, "limit": 10, "cap": 75.0},
	"medkit": {"heal": 100.0, "time": 6.0, "limit": 2, "cap": 100.0},
	"adrenaline": {"heal": 40.0, "time": 4.0, "limit": 2, "cap": 100.0, "over": 15.0},
}

## Throwables: fuse (s), radius (m), carry limit; frag damage at the centre; how long a smoke cloud lasts (s).
const THROWABLES := {
	"frag": {"fuse": 3.0, "radius": 7.0, "damage": 110.0, "limit": 3},
	"smoke": {"fuse": 1.5, "radius": 5.0, "duration": 18.0, "limit": 3},
	"flash": {"fuse": 1.8, "radius": 14.0, "blind": 3.0, "limit": 2},   ## blind: most seconds of white-out
}

## Attachments: slot, which weapon slots it fits, and what it changes (× = multiply, = = set).
## Order matters: it is the network bit order (NetProtocol).
const ATTACHMENTS := {
	"optic_reddot": {"slot": "optic", "fits": ["primary", "sidearm"], "mul": {"ads_spread_deg": 0.8}},
	"optic_2x": {"slot": "optic", "fits": ["primary"], "set": {"ads_fov": 36.0}, "add": {"ads_time": 0.05}},
	"optic_4x": {"slot": "optic", "fits": ["primary"], "set": {"ads_fov": 20.0}, "add": {"ads_time": 0.1}, "mul": {"ads_move_factor": 0.85}},
	"muzzle_comp": {"slot": "muzzle", "fits": ["primary", "sidearm"], "mul": {"recoil_vertical_deg": 0.8, "recoil_horizontal_deg": 0.75}},
	"grip_vertical": {"slot": "grip", "fits": ["primary"], "mul": {"recoil_vertical_deg": 0.85, "recoil_recovery_deg_s": 1.25, "hip_spread_deg": 0.9}},
	"mag_ext": {"slot": "mag", "fits": ["primary", "sidearm"], "mul": {"mag_size": 1.5}},
}

## Most rounds you can carry of each ammo type (outside the gun).
const AMMO_LIMIT := {"9mm": 180, "rifle": 180, "marksman": 60, "shell": 40, "taser": 6}


static func item(id: String) -> Dictionary:
	return ITEMS.get(id, {})
