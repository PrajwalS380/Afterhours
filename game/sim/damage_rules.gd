class_name DamageRules
extends RefCounted
## How much damage a bullet does (CBT-004). Lethal and realistic: fights end fast.
## Armor arrives with loot (Step 1.4); the maths for it is already here.

const ZONE_MULTIPLIER := {
	"head": 2.2,
	"torso": 1.0,
	"limb": 0.75,
}

## Share of damage each armor level absorbs (0 = no armor). Vest → torso, helmet → head.
const ARMOR_ABSORB := [0.0, 0.3, 0.4, 0.55]


## `vest_level` protects the torso, `helmet_level` the head; limbs are never protected.
static func damage_for(weapon: WeaponData, zone: String, distance: float, vest_level: int = 0, helmet_level: int = 0) -> float:
	var falloff := 1.0
	if distance > weapon.falloff_start:
		var t := clampf((distance - weapon.falloff_start) / maxf(weapon.falloff_end - weapon.falloff_start, 0.001), 0.0, 1.0)
		falloff = lerpf(1.0, weapon.falloff_min, t)
	var zone_mult: float = ZONE_MULTIPLIER.get(zone, 1.0)
	var level := 0
	if zone == "torso":
		level = vest_level
	elif zone == "head":
		level = helmet_level
	var absorb: float = ARMOR_ABSORB[clampi(level, 0, ARMOR_ABSORB.size() - 1)]
	return weapon.damage * falloff * zone_mult * (1.0 - absorb)
